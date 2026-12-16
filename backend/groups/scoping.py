"""Row scoping for group-owned content (lessons, assignments) that a
student or teacher must only see for their own groups.

`schedule:view` and `assignments:view` are module-wide grants, so without
this any student or teacher could list every group's timetable and
homework in their center. Same idea as student/views.py::
visible_student_profiles.
"""

from __future__ import annotations

from django.db.models import Q

from common.permissions import user_has_permission


def restrict_to_own_groups(qs, user, *, group_field: str = "group"):
    """Admins (anyone holding `groups:create`) keep `qs` unchanged.
    Everyone else sees rows of the groups they teach plus the groups they
    are or were enrolled in — both, for a user holding a TeacherProfile and
    a StudentProfile. Past memberships still count, so a student keeps the
    history of a group they finished or left.
    """
    from groups.models import GroupMember  # local import: avoids app-loading cycle

    if user_has_permission(user, "groups", "create"):
        return qs
    q = Q(pk__in=[])
    teacher_profile = getattr(user, "teacher_profile", None)
    if teacher_profile is not None:
        q |= Q(**{f"{group_field}__teacher": teacher_profile})
    student_profile = getattr(user, "student_profile", None)
    if student_profile is not None:
        my_groups = GroupMember.objects.filter(student_profile=student_profile).values("group_id")
        q |= Q(**{f"{group_field}__in": my_groups})
    return qs.filter(q)
