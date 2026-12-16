"""Row scoping for group-owned content a student must only see for their
own groups (lessons, assignments).

`schedule:view` and `assignments:view` are module-wide grants, so without
this any student could list every group's timetable and homework in their
center. Same idea as student/views.py::visible_student_profiles.
"""

from __future__ import annotations

from common.permissions import user_has_permission


def restrict_to_student_groups(qs, user, *, group_field: str = "group"):
    """Narrows `qs` to the groups `user` is (or was) enrolled in when the
    caller is only a student. Admins, and anyone who also teaches, keep the
    queryset unchanged — a dual-role teacher's portal needs other groups
    too. Past memberships still count, so a student keeps the history of a
    group they finished or left.
    """
    from groups.models import GroupMember  # local import: avoids app-loading cycle

    student_profile = getattr(user, "student_profile", None)
    if student_profile is None:
        return qs
    if getattr(user, "teacher_profile", None) is not None or user_has_permission(user, "groups", "create"):
        return qs
    my_groups = GroupMember.objects.filter(student_profile=student_profile).values("group_id")
    return qs.filter(**{f"{group_field}__in": my_groups})
