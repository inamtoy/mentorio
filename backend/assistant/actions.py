"""Write actions the AI assistant can *propose* — never perform by itself.

Flow:
1. The model calls a `propose_*` tool with human-level arguments (names, not
   ids). We resolve the names inside the caller's organization, build the
   exact payload the matching Admin page would send, and validate it with
   that page's own serializer — without saving anything.
2. A valid proposal becomes a signed, short-lived action token plus a
   summary the admin sees as a confirmation card in the chat. The model is
   told the action is waiting for confirmation, not done.
3. Only the admin's "Confirm" click (POST /assistant/actions/confirm/)
   executes it — through the same ViewSet the page uses: its permission
   map, serializer validation (incl. lesson double-booking checks) and
   perform_create (incl. the first-month invoice on enrollment), plus the
   same audit row.

Why the click is required: the model reads text other people wrote (lesson
topics, notes, names), so a planted instruction must never be able to make
it change data on its own. Each token works once (audit-log `jti`),
expires after TOKEN_MAX_AGE, and only for the admin and organization it
was issued to.
"""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import date, time, timedelta
from decimal import Decimal, InvalidOperation
from typing import Callable

from django.core import signing
from django.db import connection
from django.db.models import Q
from django.utils import timezone
from rest_framework import serializers as drf_serializers
from rest_framework.exceptions import PermissionDenied, Throttled, ValidationError

from assistant.tools import (
    ToolContext,
    ToolInputError,
    _day_sessions,
    _full_name,
    _hhmm,
    _money,
    _normalize_room,
    _parse_date,
    _parse_time,
)
from common.audit import audit_log
from common.permissions import user_has_permission
from course.models import Course
from course.views import CourseViewSet
from finance.services import group_monthly_price
from foundation.models import AuditLog
from groups.models import Group
from groups.models.group import DAY_CHOICES
from groups.views import GroupMemberViewSet, GroupViewSet
from schedule.views import LessonViewSet
from student.models import StudentProfile
from teacher.models import TeacherProfile

TOKEN_SALT = "assistant.action.v1"
TOKEN_MAX_AGE = 15 * 60  # seconds
# Confirmations one admin can make per minute: a person reading each card
# can't click faster than this; a burst means cards are being rubber-stamped.
CONFIRMS_PER_MINUTE = 5
AUDIT_ACTION_ENTITY = "assistant_action"


@dataclass(frozen=True)
class Proposal:
    payload: dict
    summary: list[tuple[str, str]]  # (field key, display value) — keys are translated in the UI
    warnings: list[str]


@dataclass(frozen=True)
class ActionSpec:
    kind: str
    permission: tuple[str, str]
    viewset: type
    entity_type: str
    build: Callable[[ToolContext, dict], Proposal]


# ─── resolving names to rows (always inside the caller's organization) ──────


def _pick(queryset, query: str, *, label: str, exact: Q, fuzzy: Q, describe: Callable) -> object:
    query = (query or "").strip()
    if not query:
        raise ToolInputError(f"Which {label}? The {label} is required.")
    exact_rows = list(queryset.filter(exact)[:6])
    rows = exact_rows or list(queryset.filter(fuzzy)[:6])
    if len(rows) == 1:
        return rows[0]
    if not rows:
        raise ToolInputError(f"No {label} matches {query!r}. Ask the user to check the name.")
    options = "; ".join(describe(row) for row in rows[:5])
    raise ToolInputError(f"Several {label}s match {query!r}: {options}. Ask the user which one.")


def _name_tokens_q(query: str, first: str, last: str) -> Q:
    q = Q()
    for token in query.split():
        q &= Q(**{f"{first}__icontains": token}) | Q(**{f"{last}__icontains": token})
    return q


def _course(ctx: ToolContext, query: str) -> Course:
    return _pick(
        Course.objects.filter(organization_id=ctx.organization_id).exclude(status__in=["archived", "discontinued"]),
        query, label="course",
        exact=Q(name__iexact=query.strip()) | Q(code__iexact=query.strip()),
        fuzzy=Q(name__icontains=query.strip()),
        describe=lambda c: f"{c.name} ({c.code})",
    )


def _teacher(ctx: ToolContext, query: str) -> TeacherProfile:
    return _pick(
        TeacherProfile.objects.filter(organization_id=ctx.organization_id).select_related("user"),
        query, label="teacher",
        exact=Q(teacher_code__iexact=query.strip()),
        fuzzy=_name_tokens_q(query, "user__first_name", "user__last_name"),
        describe=lambda t: f"{_full_name(t.user)} ({t.teacher_code})",
    )


def _student(ctx: ToolContext, query: str) -> StudentProfile:
    digits = "".join(ch for ch in query if ch.isdigit())
    fuzzy = _name_tokens_q(query, "user__first_name", "user__last_name")
    if len(digits) >= 7:
        fuzzy |= Q(user__phone__contains=digits[-9:])
    return _pick(
        StudentProfile.objects.filter(organization_id=ctx.organization_id).select_related("user"),
        query, label="student",
        exact=Q(student_code__iexact=query.strip()),
        fuzzy=fuzzy,
        describe=lambda s: f"{_full_name(s.user)} ({s.student_code})",
    )


def _group(ctx: ToolContext, query: str) -> Group:
    return _pick(
        Group.objects.filter(organization_id=ctx.organization_id)
        .exclude(status__in=["completed", "cancelled", "archived"])
        .select_related("course", "teacher__user"),
        query, label="group",
        exact=Q(name__iexact=query.strip()) | Q(code__iexact=query.strip()),
        fuzzy=Q(name__icontains=query.strip()) | Q(code__icontains=query.strip()),
        describe=lambda g: f"{g.name} ({g.code})",
    )


def _decimal(value, field: str) -> Decimal | None:
    text = str(value or "").replace(" ", "").replace(",", ".").strip()
    if not text:
        return None
    try:
        amount = Decimal(text)
    except InvalidOperation:
        raise ToolInputError(f"`{field}` must be a number, got {value!r}.") from None
    if amount < 0:
        raise ToolInputError(f"`{field}` can't be negative.")
    return amount


def _required_time(value, field: str) -> time:
    parsed = _parse_time(value, field)
    if parsed is None:
        raise ToolInputError(f"`{field}` is required, as HH:MM.")
    return parsed


def _weekly_room_clashes(ctx: ToolContext, *, room, days: list[str], start: time, end: time, start_date: date,
                         exclude_group_id=None) -> list[str]:
    """Other groups whose weekly schedule uses the same room at an
    overlapping time on a shared weekday. Lesson double-booking is enforced
    by LessonSerializer; weekly schedules aren't checked anywhere, so the
    assistant at least warns before the admin confirms."""
    room_key = _normalize_room(room)
    if not room_key or not days:
        return []
    clashes = []
    others = (
        Group.objects.filter(organization_id=ctx.organization_id, status__in=["forming", "active"],
                             start_time__lt=end, end_time__gt=start)
        .filter(Q(end_date__isnull=True) | Q(end_date__gte=start_date))
        .exclude(id=exclude_group_id)
    )
    for other in others:
        shared = [d for d in days if d in (other.days_of_week or [])]
        if shared and _normalize_room(other.room) == room_key:
            clashes.append(
                f"{other.name} ({other.code}) uses {other.room} on {', '.join(shared)} "
                f"{_hhmm(other.start_time)}-{_hhmm(other.end_time)}"
            )
    return clashes


# ─── builders: arguments -> validated payload + summary ─────────────────────


def build_course(ctx: ToolContext, args: dict) -> Proposal:
    name = (args.get("name") or "").strip()
    category = (args.get("category") or "").strip()
    if not name or not category:
        raise ToolInputError("`name` and `category` are required (e.g. name 'IELTS Foundation', category 'English').")
    price = _decimal(args.get("price"), "price")
    payload = {
        "organization": ctx.organization_id,
        "name": name,
        "category": category,
        "level": args.get("level") or "beginner",
        "status": args.get("status") or "active",
        "description": (args.get("description") or "").strip() or None,
        "duration_weeks": args.get("duration_weeks") or None,
        "total_lessons": args.get("total_lessons") or None,
        "price": str(price) if price is not None else None,
    }
    summary = [("name", name), ("category", category), ("level", payload["level"]), ("status", payload["status"])]
    if price is not None:
        summary.append(("price", f"{_money(price)} UZS"))
    if payload["duration_weeks"]:
        summary.append(("durationWeeks", str(payload["duration_weeks"])))
    if payload["total_lessons"]:
        summary.append(("totalLessons", str(payload["total_lessons"])))
    return Proposal(payload, summary, [])


def build_group(ctx: ToolContext, args: dict) -> Proposal:
    name = (args.get("name") or "").strip()
    if not name:
        raise ToolInputError("`name` is required.")
    course = _course(ctx, args.get("course") or "")
    teacher = _teacher(ctx, args.get("teacher") or "")
    start_date = _parse_date(args.get("start_date"), "start_date")
    days = [d for d in DAY_CHOICES if d in (args.get("days_of_week") or [])]
    if not days:
        raise ToolInputError("`days_of_week` needs at least one of Mon..Sun.")
    start, end = _required_time(args.get("start_time"), "start_time"), _required_time(args.get("end_time"), "end_time")
    if end <= start:
        raise ToolInputError("`end_time` must be later than `start_time`.")
    room = (args.get("room") or "").strip() or None
    price = _decimal(args.get("price"), "price")
    payload = {
        "organization": ctx.organization_id,
        "name": name,
        "course": str(course.id),
        "teacher": str(teacher.id),
        "status": args.get("status") or "forming",
        "start_date": start_date.isoformat(),
        "days_of_week": days,
        "start_time": _hhmm(start),
        "end_time": _hhmm(end),
        "room": room,
        "max_students": args.get("max_students") or 15,
        "price": str(price) if price is not None else None,
    }
    monthly = price if price is not None else course.price
    summary = [
        ("name", name),
        ("course", course.name),
        ("teacher", _full_name(teacher.user)),
        ("startDate", start_date.isoformat()),
        ("days", ",".join(days)),
        ("time", f"{_hhmm(start)}–{_hhmm(end)}"),
        ("room", room or "—"),
        ("maxStudents", str(payload["max_students"])),
        ("status", payload["status"]),
        ("monthlyPrice", f"{_money(monthly)} UZS" if monthly is not None else "—"),
    ]
    warnings = _weekly_room_clashes(ctx, room=room, days=days, start=start, end=end, start_date=start_date)
    return Proposal(payload, summary, [f"Room clash: {w}" for w in warnings])


def build_lesson(ctx: ToolContext, args: dict) -> Proposal:
    group = _group(ctx, args.get("group") or "")
    day = _parse_date(args.get("date"), "date")
    start, end = _required_time(args.get("start_time"), "start_time"), _required_time(args.get("end_time"), "end_time")
    if end <= start:
        raise ToolInputError("`end_time` must be later than `start_time`.")
    room = (args.get("room") or "").strip() or group.room or None
    topic = (args.get("topic") or "").strip() or None
    payload = {
        "organization": ctx.organization_id,
        "group": str(group.id),
        "date": day.isoformat(),
        "start_time": _hhmm(start),
        "end_time": _hhmm(end),
        "room": room,
        "topic": topic,
        "status": "scheduled",
    }
    summary = [
        ("group", f"{group.name} ({group.code})"),
        ("teacher", _full_name(group.teacher.user)),
        ("date", day.isoformat()),
        ("time", f"{_hhmm(start)}–{_hhmm(end)}"),
        ("room", room or "—"),
    ]
    if topic:
        summary.append(("topic", topic))
    # Entered lessons are checked by LessonSerializer itself; this adds the
    # other groups' weekly schedules, which nothing else checks.
    warnings = []
    room_key = _normalize_room(room)
    for session in _day_sessions(ctx.organization_id, day):
        if (
            session["source"] == "weekly_schedule"
            and room_key
            and _normalize_room(session["room"]) == room_key
            and session["_start"] < end
            and session["_end"] > start
            and session["group"] != f"{group.name} ({group.code})"
        ):
            warnings.append(f"Room clash: {session['group']} uses {room} {session['start_time']}-{session['end_time']} (weekly schedule)")
    return Proposal(payload, summary, warnings)


def build_enrollment(ctx: ToolContext, args: dict) -> Proposal:
    student = _student(ctx, args.get("student") or "")
    group = _group(ctx, args.get("group") or "")
    payload = {
        "organization": ctx.organization_id,
        "group": str(group.id),
        "student_profile": str(student.id),
        "status": "active",
        "create_invoice": True,
    }
    summary = [
        ("student", f"{_full_name(student.user)} ({student.student_code})"),
        ("group", f"{group.name} ({group.code})"),
    ]
    monthly = group_monthly_price(group)
    if monthly and user_has_permission(ctx.user, "finance", "create"):
        summary.append(("invoice", f"{_money(monthly)} {group.currency}"))
    return Proposal(payload, summary, [])


SPECS: dict[str, ActionSpec] = {
    spec.kind: spec
    for spec in [
        ActionSpec("create_course", ("courses", "create"), CourseViewSet, "course", build_course),
        ActionSpec("create_group", ("groups", "create"), GroupViewSet, "group", build_group),
        ActionSpec("create_lesson", ("schedule", "create"), LessonViewSet, "lesson", build_lesson),
        ActionSpec("enroll_student", ("groups", "create"), GroupMemberViewSet, "group_member", build_enrollment),
    ]
}


# ─── propose / confirm ──────────────────────────────────────────────────────


def _error_text(detail) -> str:
    if isinstance(detail, dict):
        return "; ".join(f"{field}: {_error_text(value)}" for field, value in detail.items())
    if isinstance(detail, list):
        return " ".join(_error_text(item) for item in detail)
    return str(detail)


def propose(ctx: ToolContext, kind: str, args: dict) -> dict:
    spec = SPECS[kind]
    proposal = spec.build(ctx, args)
    serializer = spec.viewset.serializer_class(data=proposal.payload)
    if not serializer.is_valid():
        raise ToolInputError(f"The page would reject this: {_error_text(serializer.errors)}")

    action_id = uuid.uuid4().hex
    token = signing.dumps(
        {"kind": kind, "payload": proposal.payload, "user": str(ctx.user.id), "org": str(ctx.organization_id), "jti": action_id},
        salt=TOKEN_SALT,
        compress=True,
    )
    return {
        "status": "awaiting_confirmation",
        "summary": dict(proposal.summary),
        "warnings": proposal.warnings,
        "instruction": (
            "Nothing has been saved. The user now sees a confirmation card with these details and "
            "Confirm/Cancel buttons. Tell them briefly what will be created, mention any warnings, and "
            "ask them to press Confirm. Never say it was created."
        ),
        # Popped by the service before the result reaches the model.
        "_action": {
            "id": action_id,
            "token": token,
            "kind": kind,
            "fields": [{"key": key, "value": value} for key, value in proposal.summary],
            "warnings": proposal.warnings,
        },
    }


def confirm(request, token: str, organization_id: str) -> dict:
    try:
        data = signing.loads(token, salt=TOKEN_SALT, max_age=TOKEN_MAX_AGE)
    except signing.SignatureExpired:
        raise ValidationError({"token": ["This action expired. Ask the assistant again."]}) from None
    except signing.BadSignature:
        raise ValidationError({"token": ["Invalid action."]}) from None

    if data.get("user") != str(request.user.id) or data.get("org") != str(organization_id):
        raise PermissionDenied("This action was prepared for another account.")
    spec = SPECS.get(data.get("kind"))
    if spec is None:
        raise ValidationError({"token": ["Unknown action."]})

    recent = AuditLog.objects.filter(
        user=request.user, entity_type=AUDIT_ACTION_ENTITY, created_at__gte=timezone.now() - timedelta(minutes=1)
    ).count()
    if recent >= CONFIRMS_PER_MINUTE:
        raise Throttled(wait=60, detail="Too many confirmations in a minute. Check each card before confirming.")

    # One confirmation per token, even on a double click: serialize on the
    # token id, then look for an earlier confirmation.
    with connection.cursor() as cursor:
        cursor.execute("SELECT pg_advisory_xact_lock(hashtext(%s))", [f"assistant.action:{data['jti']}"])
    if AuditLog.objects.filter(entity_type=AUDIT_ACTION_ENTITY, metadata__jti=data["jti"]).exists():
        raise ValidationError({"token": ["This action was already confirmed."]})

    # Run the page's own create path: permission map, serializer, perform_create.
    viewset = spec.viewset(request=request, action="create", format_kwarg=None, args=(), kwargs={})
    viewset.check_permissions(request)
    viewset.issued_invoice = None  # GroupMemberViewSet.perform_create may set it
    serializer = viewset.get_serializer(data=data["payload"])
    try:
        serializer.is_valid(raise_exception=True)
    except drf_serializers.ValidationError as exc:
        raise ValidationError({"detail": _error_text(exc.detail)}) from None
    viewset.perform_create(serializer)
    instance = serializer.instance

    audit_log(request, action="create", entity_type=spec.entity_type, entity_id=str(instance.id), metadata={"via": "assistant"})
    audit_log(
        request, action="create", entity_type=AUDIT_ACTION_ENTITY, entity_id=str(instance.id),
        metadata={"jti": data["jti"], "kind": spec.kind},
    )
    invoice = getattr(viewset, "issued_invoice", None)
    return {
        "kind": spec.kind,
        "id": str(instance.id),
        "invoice_amount": f"{_money(invoice.total_amount)} {invoice.currency}" if invoice else None,
    }


# ─── tool definitions (registered into assistant.tools on import) ───────────

from assistant import tools as _tools  # noqa: E402

_TEXT = {"type": "string"}
_PROPOSE_NOTE = (
    " This only PROPOSES the action: nothing is saved until the user presses Confirm on the card "
    "shown in the chat. Ask the user for any missing required detail first instead of inventing it."
)


def _propose_tool(kind: str, name: str, description: str, properties: dict) -> "_tools.Tool":
    spec = SPECS[kind]
    return _tools.Tool(
        name=name,
        description=description + _PROPOSE_NOTE,
        input_schema={
            "type": "object",
            "properties": properties,
            "required": list(properties),
            "additionalProperties": False,
        },
        permission=spec.permission,
        run=lambda ctx, args: propose(ctx, kind, args),
        action_kind=kind,
    )


ACTION_TOOLS = [
    _propose_tool(
        "create_course",
        "propose_create_course",
        "Create a new course.",
        {
            "name": {**_TEXT, "description": "Course name, e.g. 'IELTS Foundation'."},
            "category": {**_TEXT, "description": "Subject area, e.g. 'English', 'Mathematics'."},
            "level": {"type": "string", "enum": ["beginner", "intermediate", "advanced"]},
            "status": {"type": "string", "enum": ["active", "draft"], "description": "'active' unless the user says draft."},
            "price": {**_TEXT, "description": "Monthly price in UZS as digits, or empty string if not given."},
            "duration_weeks": {"type": "integer", "description": "0 if not given."},
            "total_lessons": {"type": "integer", "description": "0 if not given."},
            "description": {**_TEXT, "description": "Empty string if not given."},
        },
    ),
    _propose_tool(
        "create_group",
        "propose_create_group",
        "Create a new group (class) of a course with a teacher and a weekly schedule.",
        {
            "name": {**_TEXT, "description": "Group name, e.g. 'IELTS Morning'."},
            "course": {**_TEXT, "description": "Course name or code."},
            "teacher": {**_TEXT, "description": "Teacher name or code."},
            "start_date": {**_TEXT, "description": "First day, YYYY-MM-DD."},
            "days_of_week": {
                "type": "array",
                "items": {"type": "string", "enum": DAY_CHOICES},
                "description": "Weekdays the group meets.",
            },
            "start_time": {**_TEXT, "description": "HH:MM"},
            "end_time": {**_TEXT, "description": "HH:MM"},
            "room": {**_TEXT, "description": "Room name, or empty string."},
            "max_students": {"type": "integer", "description": "0 for the default (15)."},
            "price": {**_TEXT, "description": "Monthly price in UZS; empty string to use the course price."},
            "status": {"type": "string", "enum": ["forming", "active"], "description": "'active' if classes already started, else 'forming'."},
        },
    ),
    _propose_tool(
        "create_lesson",
        "propose_create_lesson",
        "Add one dated lesson to the schedule for an existing group (also used for an extra or rescheduled lesson).",
        {
            "group": {**_TEXT, "description": "Group name or code."},
            "date": {**_TEXT, "description": "YYYY-MM-DD"},
            "start_time": {**_TEXT, "description": "HH:MM"},
            "end_time": {**_TEXT, "description": "HH:MM"},
            "room": {**_TEXT, "description": "Room name; empty string for the group's usual room."},
            "topic": {**_TEXT, "description": "Lesson topic, or empty string."},
        },
    ),
    _propose_tool(
        "enroll_student",
        "propose_enroll_student",
        "Enroll an existing student into a group. If the group has a monthly price, the first month's invoice "
        "is issued too (shown on the card).",
        {
            "student": {**_TEXT, "description": "Student name, student code or phone."},
            "group": {**_TEXT, "description": "Group name or code."},
        },
    ),
]

_tools.TOOLS.extend(ACTION_TOOLS)
_tools.TOOLS_BY_NAME.update({tool.name: tool for tool in ACTION_TOOLS})
