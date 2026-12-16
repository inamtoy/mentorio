from django.db import transaction
from django.utils import timezone
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import PermissionDenied, ValidationError
from rest_framework.response import Response

from attendance.filters import AttendanceFilter
from attendance.models import Attendance
from attendance.serializers import AttendanceBulkSerializer, AttendanceSerializer
from common.audit import audit_log, audited
from common.permissions import HasModulePermission, user_has_permission
from foundation.views import SoftDeleteDestroyMixin
from groups.models import Group, GroupMember
from notifications.services import events as notification_events

ATTENDANCE_PERMISSION_MAP = {
    "list": ("attendance", "view"),
    "retrieve": ("attendance", "view"),
    "create": ("attendance", "create"),
    "update": ("attendance", "update"),
    "partial_update": ("attendance", "update"),
    "destroy": ("attendance", "delete"),
    # bulk both creates new rows and updates existing ones — it needs both
    # grants; "create" is gated here, "update" inside the action itself.
    "bulk": ("attendance", "create"),
    "statuses": ("attendance", "view"),
}


class AttendanceViewSet(SoftDeleteDestroyMixin, viewsets.ModelViewSet):
    serializer_class = AttendanceSerializer
    permission_classes = [HasModulePermission]
    filterset_class = AttendanceFilter
    search_fields = ["student_profile__user__first_name", "student_profile__user__last_name"]
    entity_type = "attendance"
    permission_map = ATTENDANCE_PERMISSION_MAP

    def get_queryset(self):
        """`attendance:view` is module-wide per HasModulePermission, but a
        record carries another student's status/notes — same sensitivity
        class as Submission's grade. Row-level scoping here mirrors
        homework.views.SubmissionViewSet.get_queryset() exactly: a student
        sees only their own records, a teacher only the groups they teach,
        and anyone else (center_admin) is unrestricted.
        """
        qs = Attendance.objects.all().select_related("student_profile__user", "group__course").order_by("-date")
        user = self.request.user
        student_profile = getattr(user, "student_profile", None)
        teacher_profile = getattr(user, "teacher_profile", None)
        if student_profile is not None:
            return qs.filter(student_profile=student_profile)
        if teacher_profile is not None:
            return qs.filter(group__teacher=teacher_profile)
        return qs

    def _check_owns_group(self, group):
        """A teacher may only mark attendance for groups they teach — center
        admins (no linked teacher_profile) aren't restricted. HasModulePermission
        only gates the module+action, not which group, so this fills the gap.
        """
        teacher_profile = getattr(self.request.user, "teacher_profile", None)
        if teacher_profile is not None and group.teacher_id != teacher_profile.id:
            raise PermissionDenied("You can only mark attendance for groups you teach.")

    def _check_date_allowed(self, date):
        """A teacher marks attendance for the lesson they're giving today —
        back-dating (or re-editing yesterday's sheet) would let a missed
        roll-call be filled in from memory later, which defeats the record.
        Center admins (no linked teacher_profile) can still correct any past
        day; the future is blocked for everyone in AttendanceSerializer.
        "Today" is the Tashkent calendar day (settings.TIME_ZONE).
        """
        teacher_profile = getattr(self.request.user, "teacher_profile", None)
        today = timezone.localdate()
        if teacher_profile is not None and date != today:
            raise ValidationError(
                {
                    "date": (
                        f"Teachers can only mark attendance for today ({today.isoformat()}). "
                        "Ask a center admin to correct an earlier day."
                    )
                }
            )

    def perform_create(self, serializer):
        self._check_owns_group(serializer.validated_data["group"])
        self._check_date_allowed(serializer.validated_data["date"])
        attendance = serializer.save()
        if attendance.status == "absent":
            notification_events.student_absent(attendance)

    def perform_update(self, serializer):
        group = serializer.validated_data.get("group", serializer.instance.group)
        self._check_owns_group(group)
        # Both the record's current day and any day it's being moved to —
        # otherwise a teacher could PATCH an old record's status unchecked.
        self._check_date_allowed(serializer.instance.date)
        self._check_date_allowed(serializer.validated_data.get("date", serializer.instance.date))
        was_absent = serializer.instance.status == "absent"
        attendance = serializer.save()
        # Only the transition into "absent" notifies; editing notes on an
        # already-absent record doesn't. Re-marking after a correction is
        # covered by the event's dedupe (one notice per record).
        if attendance.status == "absent" and not was_absent:
            notification_events.student_absent(attendance)

    @action(detail=False, methods=["get"])
    def statuses(self, request):
        """The status values a record may hold, so clients don't hard-code
        them. Labels are English; clients localize by `value`."""
        choices = Attendance._meta.get_field("status").choices
        return Response(
            {"success": True, "message": "", "data": [{"value": v, "label": str(label)} for v, label in choices]}
        )

    @action(detail=False, methods=["post"])
    def bulk(self, request):
        """Saves one group's roll-call for one day in a single transaction:
        each student's row is created, updated, or restored if it had been
        soft-deleted (the unique (group, student, date) constraint also
        covers deleted rows). Same rules as one-by-one marking — the
        teacher must teach the group and may mark only today — plus every
        student must be an active member of the group. Absence
        notifications fire only on a transition into "absent", as in
        perform_update.
        """
        if not user_has_permission(request.user, "attendance", "update"):
            raise PermissionDenied("You don't have permission to update attendance.")
        payload = AttendanceBulkSerializer(data=request.data)
        payload.is_valid(raise_exception=True)
        data = payload.validated_data

        group = Group.objects.filter(pk=data["group"]).first()
        if group is None:
            raise ValidationError({"group": ["Group not found."]})
        self._check_owns_group(group)
        self._check_date_allowed(data["date"])

        wanted = {r["student_profile"]: r for r in data["records"]}
        members = set(
            GroupMember.objects.filter(group=group, status="active", student_profile_id__in=wanted).values_list(
                "student_profile_id", flat=True
            )
        )
        outsiders = sorted(str(sid) for sid in wanted if sid not in members)
        if outsiders:
            raise ValidationError(
                {"records": [f"Not active members of {group.name}: {', '.join(outsiders)}. Refresh the roster and try again."]}
            )

        now = timezone.now()
        absent_now = []
        with transaction.atomic():
            existing = {
                a.student_profile_id: a
                for a in Attendance.all_objects.select_for_update().filter(
                    group=group, date=data["date"], student_profile_id__in=wanted
                )
            }
            saved_ids = []
            for student_id, record in wanted.items():
                row = existing.get(student_id)
                was_absent = row is not None and row.deleted_at is None and row.status == "absent"
                if row is None:
                    row = Attendance(organization_id=group.organization_id, group=group, student_profile_id=student_id, date=data["date"])
                row.status = record["status"]
                if "notes" in record:
                    row.notes = record["notes"] or None
                row.deleted_at = None
                row.marked_by = request.user.id
                row.marked_at = now
                row.save()
                saved_ids.append(row.pk)
                if row.status == "absent" and not was_absent:
                    absent_now.append(row.pk)

        rows = Attendance.objects.filter(pk__in=saved_ids).select_related("student_profile__user", "group__course")
        for row in rows:
            if row.pk in absent_now:
                notification_events.student_absent(row)
        audit_log(
            request, action="update", entity_type="attendance", entity_id=str(group.id),
            metadata={"bulk": True, "date": data["date"].isoformat(), "count": len(saved_ids)},
        )
        return Response(
            {
                "success": True,
                "message": f"Attendance saved for {len(saved_ids)} students.",
                "data": AttendanceSerializer(rows.order_by("student_profile__user__first_name"), many=True).data,
            }
        )

    @audited(action="create", entity_type="attendance")
    def create(self, request, *args, **kwargs):
        return super().create(request, *args, **kwargs)

    @audited(action="delete", entity_type="attendance")
    def destroy(self, request, *args, **kwargs):
        return super().destroy(request, *args, **kwargs)
