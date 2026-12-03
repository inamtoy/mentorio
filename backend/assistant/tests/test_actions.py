"""Assistant write actions: propose (validate, save nothing) -> confirm
(the page's own create path, once). Fixtures from test_assistant.py."""

from datetime import timedelta
from unittest import mock

import pytest
from django.core import signing
from django.utils import timezone

from assistant import actions
from assistant.tests.test_assistant import (
    BYPASS_ALIAS,
    CHAT_URL,
    _fake_anthropic,
    _lesson,
    _login,
    _make_group,
    _make_org,
    _make_teacher,
    _make_user,
    _response,
    _run,
    _text,
    _tool_use,
)
from assistant.tools import ToolInputError
from course.models import Course
from finance.models import Invoice
from foundation.models import AuditLog
from groups.models import Group, GroupMember
from schedule.models import Lesson
from student.models import StudentProfile

pytestmark = pytest.mark.django_db(databases=["default", "auth_bypass_rls"], transaction=True)

CONFIRM_URL = "/api/v1/assistant/actions/confirm/"
COURSE_ARGS = {
    "name": "IELTS Foundation", "category": "English", "level": "intermediate", "status": "active",
    "price": "450000", "duration_weeks": 12, "total_lessons": 0, "description": "",
}


def _admin(phone="+998940000001"):
    org = _make_org()
    admin = _make_user(org, phone, "center_admin")
    return org, admin


def test_propose_saves_nothing_and_confirm_creates_once():
    org, admin = _admin()
    result = _run(org, admin, "propose_create_course", COURSE_ARGS)
    assert result["status"] == "awaiting_confirmation"
    assert result["summary"]["price"] == "450000.00 UZS"
    assert not Course.objects.using(BYPASS_ALIAS).filter(organization=org).exists()

    api = _login(admin.login_id)
    token = result["_action"]["token"]
    response = api.post(CONFIRM_URL, {"token": token}, format="json")
    assert response.status_code == 201, response.json()
    course = Course.objects.using(BYPASS_ALIAS).get(organization=org)
    assert (course.name, course.level, str(course.price)) == ("IELTS Foundation", "intermediate", "450000.00")
    assert AuditLog.objects.using(BYPASS_ALIAS).filter(entity_type="course", entity_id=course.id, action="create").exists()

    again = api.post(CONFIRM_URL, {"token": token}, format="json")
    assert again.status_code == 400
    assert Course.objects.using(BYPASS_ALIAS).filter(organization=org).count() == 1


def test_chat_returns_the_card_but_not_the_token_to_the_model(settings):
    settings.ASSISTANT_ANTHROPIC_API_KEY = "test-key"
    org, admin = _admin("+998940000002")
    patcher, client = _fake_anthropic(
        _response([_tool_use("propose_create_course", COURSE_ARGS)], "tool_use"),
        _response([_text("Kurs tayyor, tasdiqlang.")], "end_turn"),
    )
    api = _login(admin.login_id)
    with patcher:
        response = api.post(CHAT_URL, {"question": "IELTS Foundation kursini yarat"}, format="json")
    assert response.status_code == 200, response.json()
    action = response.json()["data"]["actions"][0]
    assert action["kind"] == "create_course" and action["token"]
    assert {"key": "name", "value": "IELTS Foundation"} in action["fields"]

    to_model = client.beta.messages.create.call_args_list[1].kwargs["messages"][-1]["content"][0]["content"]
    assert "awaiting_confirmation" in to_model
    assert action["token"] not in to_model and "_action" not in to_model


def test_token_is_bound_to_its_admin_and_cannot_be_forged():
    org, admin = _admin("+998940000003")
    other_admin = _make_user(org, "+998940000004", "center_admin")
    token = _run(org, admin, "propose_create_course", COURSE_ARGS)["_action"]["token"]

    assert _login(other_admin.login_id).post(CONFIRM_URL, {"token": token}, format="json").status_code == 403

    forged = signing.dumps({"kind": "create_course", "payload": {}, "user": str(admin.id), "org": str(org.id), "jti": "x"}, salt="other")
    assert _login(admin.login_id).post(CONFIRM_URL, {"token": forged}, format="json").status_code == 400

    teacher_user, _t = _make_teacher(org, "+998940000005")
    assert _login(teacher_user.login_id).post(CONFIRM_URL, {"token": token}, format="json").status_code == 403
    assert not Course.objects.using(BYPASS_ALIAS).filter(organization=org).exists()


def test_expired_token_is_rejected():
    org, admin = _admin("+998940000006")
    token = _run(org, admin, "propose_create_course", COURSE_ARGS)["_action"]["token"]
    with mock.patch.object(actions, "TOKEN_MAX_AGE", -1):
        response = _login(admin.login_id).post(CONFIRM_URL, {"token": token}, format="json")
    assert response.status_code == 400
    assert "expired" in response.json()["message"]


def test_group_proposal_resolves_names_and_warns_about_weekly_room_clash():
    org, admin = _admin("+998940000007")
    _tu, teacher = _make_teacher(org, "+998940000008")
    _make_group(org, teacher, "GRP-ACT1", room="Room 1", days_of_week=["Mon", "Wed"], start_time="10:00", end_time="11:30")
    course = Course.objects.using(BYPASS_ALIAS).get(code="CRS-GRP-ACT1")
    args = {
        "name": "New Morning", "course": course.name, "teacher": "Teach", "start_date": "2026-12-14",
        "days_of_week": ["Wed", "Mon"], "start_time": "11:00", "end_time": "12:00", "room": "room 1",
        "max_students": 0, "price": "", "status": "forming",
    }
    result = _run(org, admin, "propose_create_group", args)
    assert result["summary"]["days"] == "Mon,Wed"
    assert result["warnings"] and "GRP-ACT1" in result["warnings"][0]

    response = _login(admin.login_id).post(CONFIRM_URL, {"token": result["_action"]["token"]}, format="json")
    assert response.status_code == 201, response.json()
    group = Group.objects.using(BYPASS_ALIAS).get(organization=org, name="New Morning")
    assert (group.teacher_id, group.days_of_week, group.max_students) == (teacher.id, ["Mon", "Wed"], 15)


def test_unknown_or_ambiguous_names_go_back_to_the_model_as_questions():
    org, admin = _admin("+998940000009")
    _make_teacher(org, "+998940000010")
    _make_teacher(org, "+998940000011")
    with pytest.raises(ToolInputError, match="No course"):
        _run(org, admin, "propose_create_group", {
            "name": "G", "course": "Nonexistent", "teacher": "Teach", "start_date": "2026-12-14",
            "days_of_week": ["Mon"], "start_time": "10:00", "end_time": "11:00", "room": "",
            "max_students": 0, "price": "", "status": "forming",
        })
    Course.objects.using(BYPASS_ALIAS).create(organization=org, name="Math", code="CRS-M", category="Math")
    with pytest.raises(ToolInputError, match="Several teachers"):
        _run(org, admin, "propose_create_group", {
            "name": "G", "course": "Math", "teacher": "Teach", "start_date": "2026-12-14",
            "days_of_week": ["Mon"], "start_time": "10:00", "end_time": "11:00", "room": "",
            "max_students": 0, "price": "", "status": "forming",
        })


def test_lesson_proposal_uses_the_pages_double_booking_check():
    org, admin = _admin("+998940000012")
    _tu, teacher = _make_teacher(org, "+998940000013")
    busy = _make_group(org, teacher, "GRP-ACT2", room="A")
    other = _make_group(org, teacher, "GRP-ACT3", room="A")
    day = timezone.localdate() + timedelta(days=2)
    _lesson(org, busy, day, "12:00", "13:00", "A")

    with pytest.raises(ToolInputError, match="reject"):
        _run(org, admin, "propose_create_lesson", {
            "group": "GRP-ACT3", "date": day.isoformat(), "start_time": "12:30", "end_time": "13:30", "room": "", "topic": "",
        })
    result = _run(org, admin, "propose_create_lesson", {
        "group": "GRP-ACT3", "date": day.isoformat(), "start_time": "14:00", "end_time": "15:00", "room": "", "topic": "Unit 3",
    })
    assert result["summary"]["room"] == "A"  # the group's usual room
    response = _login(admin.login_id).post(CONFIRM_URL, {"token": result["_action"]["token"]}, format="json")
    assert response.status_code == 201, response.json()
    assert Lesson.objects.using(BYPASS_ALIAS).filter(group=other, date=day, topic="Unit 3").exists()


def test_enrollment_issues_the_first_month_invoice_like_the_groups_page():
    org, admin = _admin("+998940000014")
    _tu, teacher = _make_teacher(org, "+998940000015")
    group = _make_group(org, teacher, "GRP-ACT4", price="300000.00")
    student_user = _make_user(org, "+998940000016", "student", "Malika")
    student = StudentProfile.objects.using(BYPASS_ALIAS).create(
        organization=org, user=student_user, student_code="STU-ACT1", status="active"
    )
    result = _run(org, admin, "propose_enroll_student", {"student": "Malika", "group": "GRP-ACT4"})
    assert result["summary"]["invoice"] == "300000.00 UZS"

    response = _login(admin.login_id).post(CONFIRM_URL, {"token": result["_action"]["token"]}, format="json")
    assert response.status_code == 201, response.json()
    assert response.json()["data"]["invoice_amount"] == "300000.00 UZS"
    assert GroupMember.objects.using(BYPASS_ALIAS).filter(group=group, student_profile=student, status="active").exists()
    assert Invoice.objects.using(BYPASS_ALIAS).filter(student_profile=student, group=group).count() == 1
