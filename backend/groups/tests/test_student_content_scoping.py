"""A student lists lessons and assignments of their own groups only;
teachers and admins are unaffected. See groups/scoping.py. DB setup as in
attendance/tests/test_attendance_authorization.py (its docstring explains
transaction=True and the BYPASS alias).
"""

import pytest
from rest_framework.test import APIClient

from attendance.tests.test_attendance_authorization import (
    BYPASS_ALIAS,
    _make_org,
    _make_student_login,
    _make_teacher_login,
)
from course.models import Course
from groups.models import Group, GroupMember
from homework.models import Assignment
from schedule.models import Lesson

pytestmark = pytest.mark.django_db(databases=["default", "auth_bypass_rls"], transaction=True)


@pytest.fixture
def world():
    org = _make_org()
    course = Course.objects.using(BYPASS_ALIAS).create(organization=org, name="Course", code="CRS-1", category="General")
    teacher_user, teacher = _make_teacher_login(org, "+998900000301")
    mine = Group.objects.using(BYPASS_ALIAS).create(
        organization=org, course=course, teacher=teacher, code="GRP-M", name="Mine", start_date="2026-09-01"
    )
    other = Group.objects.using(BYPASS_ALIAS).create(
        organization=org, course=course, teacher=teacher, code="GRP-O", name="Other", start_date="2026-09-01"
    )
    student_user, student = _make_student_login(org, "+998900000302")
    GroupMember.objects.using(BYPASS_ALIAS).create(organization=org, group=mine, student_profile=student)

    lessons, assignments = {}, {}
    for key, group in (("mine", mine), ("other", other)):
        lessons[key] = Lesson.objects.using(BYPASS_ALIAS).create(
            organization=org, group=group, date="2026-12-20", start_time="09:00", end_time="10:00"
        )
        assignments[key] = Assignment.objects.using(BYPASS_ALIAS).create(
            organization=org, group=group, title=f"HW {key}", due_date="2026-12-20"
        )
    return {"teacher_user": teacher_user, "student_user": student_user, "lessons": lessons, "assignments": assignments}


def _client(user):
    client = APIClient()
    assert client.post(
        "/api/v1/auth/login/", {"login_id": user.login_id, "password": "pw123456"}, format="json"
    ).status_code == 200
    return client


def _ids(response):
    assert response.status_code == 200, response.json()
    return {row["id"] for row in response.json()["data"]["results"]}


def test_student_lists_only_own_groups_lessons_and_assignments(world):
    client = _client(world["student_user"])

    assert _ids(client.get("/api/v1/schedule/lessons/")) == {str(world["lessons"]["mine"].id)}
    assert _ids(client.get("/api/v1/homework/assignments/")) == {str(world["assignments"]["mine"].id)}


def test_student_cannot_open_another_groups_lesson_or_assignment(world):
    client = _client(world["student_user"])

    assert client.get(f"/api/v1/schedule/lessons/{world['lessons']['other'].id}/").status_code == 404
    assert client.get(f"/api/v1/homework/assignments/{world['assignments']['other'].id}/").status_code == 404


def test_teacher_listing_is_unchanged(world):
    client = _client(world["teacher_user"])

    assert len(_ids(client.get("/api/v1/schedule/lessons/"))) == 2
    assert len(_ids(client.get("/api/v1/homework/assignments/"))) == 2
