"""POST /attendance/bulk/ (one group's roll-call, all-or-nothing) and GET
/attendance/statuses/. Fixture helpers and DB setup are shared with
test_attendance_authorization.py — see its module docstring.
"""

from datetime import timedelta

import pytest
from django.utils import timezone
from rest_framework.test import APIClient

from attendance.models import Attendance
from attendance.tests.test_attendance_authorization import (
    BYPASS_ALIAS,
    _make_org,
    _make_student_login,
    _make_teacher_login,
)
from course.models import Course
from groups.models import Group, GroupMember

pytestmark = pytest.mark.django_db(databases=["default", "auth_bypass_rls"], transaction=True)


@pytest.fixture
def setup():
    org = _make_org()
    course = Course.objects.using(BYPASS_ALIAS).create(organization=org, name="Course", code="CRS-1", category="General")
    teacher_user, teacher = _make_teacher_login(org, "+998900000101")
    group = Group.objects.using(BYPASS_ALIAS).create(
        organization=org, course=course, teacher=teacher, code="GRP-A", name="Group A", start_date="2026-09-01"
    )
    students = []
    for i in range(3):
        _user, profile = _make_student_login(org, f"+99890000020{i}")
        GroupMember.objects.using(BYPASS_ALIAS).create(organization=org, group=group, student_profile=profile)
        students.append(profile)
    return {"org": org, "course": course, "teacher_user": teacher_user, "group": group, "students": students}


def _client(user):
    client = APIClient()
    login = client.post("/api/v1/auth/mobile/login/", {"login_id": user.login_id, "password": "pw123456"}, format="json")
    assert login.status_code == 200
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {login.json()['data']['tokens']['access']}")
    return client


def _roll_call(group, students, statuses, date=None):
    return {
        "group": str(group.id),
        "date": (date or timezone.localdate()).isoformat(),
        "records": [{"student_profile": str(s.id), "status": st} for s, st in zip(students, statuses, strict=True)],
    }


def _today_rows(group):
    return {
        a.student_profile_id: a
        for a in Attendance.all_objects.using(BYPASS_ALIAS).filter(group=group, date=timezone.localdate())
    }


def test_teacher_saves_whole_roll_call_creating_updating_and_restoring(setup):
    group, (s1, s2, s3) = setup["group"], setup["students"]
    today = timezone.localdate()
    Attendance.objects.using(BYPASS_ALIAS).create(
        organization=setup["org"], group=group, student_profile=s1, date=today, status="present"
    )
    Attendance.all_objects.using(BYPASS_ALIAS).create(
        organization=setup["org"], group=group, student_profile=s2, date=today, status="late",
        deleted_at=timezone.now(),
    )

    response = _client(setup["teacher_user"]).post(
        "/api/v1/attendance/bulk/", _roll_call(group, [s1, s2, s3], ["absent", "present", "late"]), format="json"
    )

    assert response.status_code == 200, response.json()
    assert len(response.json()["data"]) == 3
    rows = _today_rows(group)
    assert len(rows) == 3
    assert rows[s1.id].status == "absent"
    assert rows[s2.id].status == "present" and rows[s2.id].deleted_at is None
    assert rows[s3.id].status == "late"
    assert all(r.marked_by == setup["teacher_user"].id for r in rows.values())


def test_roll_call_with_a_non_member_saves_nothing(setup):
    group, students = setup["group"], setup["students"]
    _user, outsider = _make_student_login(setup["org"], "+998900000299")

    response = _client(setup["teacher_user"]).post(
        "/api/v1/attendance/bulk/",
        _roll_call(group, [*students, outsider], ["present", "present", "present", "absent"]),
        format="json",
    )

    assert response.status_code == 400
    assert str(outsider.id) in str(response.json())
    assert _today_rows(group) == {}


def test_teacher_cannot_roll_call_another_teachers_group(setup):
    other_user, _other = _make_teacher_login(setup["org"], "+998900000102")

    response = _client(other_user).post(
        "/api/v1/attendance/bulk/", _roll_call(setup["group"], setup["students"], ["present"] * 3), format="json"
    )

    assert response.status_code == 403
    assert _today_rows(setup["group"]) == {}


def test_teacher_cannot_roll_call_a_past_day(setup):
    yesterday = timezone.localdate() - timedelta(days=1)

    response = _client(setup["teacher_user"]).post(
        "/api/v1/attendance/bulk/",
        _roll_call(setup["group"], setup["students"], ["present"] * 3, date=yesterday),
        format="json",
    )

    assert response.status_code == 400
    assert "date" in response.json()["data"]


def test_student_cannot_roll_call(setup):
    student_user = setup["students"][0].user

    response = _client(student_user).post(
        "/api/v1/attendance/bulk/", _roll_call(setup["group"], setup["students"], ["present"] * 3), format="json"
    )

    assert response.status_code == 403


@pytest.mark.parametrize(
    "mutate",
    [
        lambda body: body.update(records=[]),
        lambda body: body["records"].append(dict(body["records"][0])),
        lambda body: body["records"][0].update(status="sleeping"),
    ],
    ids=["empty", "duplicate-student", "unknown-status"],
)
def test_invalid_roll_call_is_rejected(setup, mutate):
    body = _roll_call(setup["group"], setup["students"], ["present"] * 3)
    mutate(body)

    response = _client(setup["teacher_user"]).post("/api/v1/attendance/bulk/", body, format="json")

    assert response.status_code == 400
    assert _today_rows(setup["group"]) == {}


def test_statuses_lists_every_choice(setup):
    response = _client(setup["teacher_user"]).get("/api/v1/attendance/statuses/")

    assert response.status_code == 200
    values = [c["value"] for c in response.json()["data"]]
    assert values == ["present", "absent", "late", "excused", "early_leave", "sick"]
