"""Students and teachers list lessons and assignments of their own groups
only; admins see the whole center. See groups/scoping.py. DB setup as in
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
from student.models import StudentProfile

pytestmark = pytest.mark.django_db(databases=["default", "auth_bypass_rls"], transaction=True)


@pytest.fixture
def world():
    org = _make_org()
    course = Course.objects.using(BYPASS_ALIAS).create(organization=org, name="Course", code="CRS-1", category="General")
    teacher_user, teacher = _make_teacher_login(org, "+998900000301")
    mine = Group.objects.using(BYPASS_ALIAS).create(
        organization=org, course=course, teacher=teacher, code="GRP-M", name="Mine", start_date="2026-09-01"
    )
    other_teacher_user, other_teacher = _make_teacher_login(org, "+998900000303")
    other = Group.objects.using(BYPASS_ALIAS).create(
        organization=org, course=course, teacher=other_teacher, code="GRP-O", name="Other", start_date="2026-09-01"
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
    return {
        "org": org,
        "teacher_user": teacher_user,
        "other_teacher_user": other_teacher_user,
        "student_user": student_user,
        "lessons": lessons,
        "assignments": assignments,
    }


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


@pytest.mark.parametrize("who,expected", [("teacher_user", "mine"), ("other_teacher_user", "other")])
def test_teacher_lists_only_groups_they_teach(world, who, expected):
    client = _client(world[who])

    assert _ids(client.get("/api/v1/schedule/lessons/")) == {str(world["lessons"][expected].id)}
    assert _ids(client.get("/api/v1/homework/assignments/")) == {str(world["assignments"][expected].id)}


def test_teacher_cannot_open_another_teachers_lesson_or_assignment(world):
    client = _client(world["teacher_user"])

    assert client.get(f"/api/v1/schedule/lessons/{world['lessons']['other'].id}/").status_code == 404
    assert client.get(f"/api/v1/homework/assignments/{world['assignments']['other'].id}/").status_code == 404


def test_teacher_who_is_also_a_student_sees_both_sets(world):
    teacher_user = world["teacher_user"]
    profile = StudentProfile.objects.using(BYPASS_ALIAS).create(
        organization=world["org"], user=teacher_user, student_code="STU-DUAL"
    )
    other_group = world["lessons"]["other"].group
    GroupMember.objects.using(BYPASS_ALIAS).create(organization=world["org"], group=other_group, student_profile=profile)

    client = _client(teacher_user)

    assert len(_ids(client.get("/api/v1/schedule/lessons/"))) == 2
    assert len(_ids(client.get("/api/v1/homework/assignments/"))) == 2


def test_center_admin_sees_every_group(world):
    from foundation.models import Role, User, UserRole

    admin = User.objects.db_manager(BYPASS_ALIAS).create_user(
        organization=world["org"], first_name="A", last_name="Dmin", password="pw123456", phone="+998900000309",
        status="active",
    )
    role = Role.objects.using(BYPASS_ALIAS).get(organization=world["org"], slug="center_admin")
    UserRole.objects.using(BYPASS_ALIAS).create(user=admin, role=role, organization=world["org"])

    client = _client(admin)

    assert len(_ids(client.get("/api/v1/schedule/lessons/"))) == 2
    assert len(_ids(client.get("/api/v1/homework/assignments/"))) == 2
