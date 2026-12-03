"""Tests for the Admin AI assistant: the read-only tools (real ORM, real RLS
connection) and the chat endpoint (Anthropic client mocked — tests never
call the real API). Fixture style follows reports/tests/test_reports.py.
"""

import uuid
from datetime import timedelta
from types import SimpleNamespace
from unittest import mock

import pytest
from django.db import transaction as db_transaction
from django.utils import timezone
from rest_framework.test import APIClient

from assistant import tools
from assistant.tools import ToolContext, ToolInputError, ToolPermissionError
from common.context import apply_org_context
from course.models import Course
from finance.models import Invoice, Payment
from foundation.models import AuditLog, Organization, Role, User, UserRole
from groups.models import Group
from schedule.models import Lesson
from student.models import StudentProfile
from teacher.models import TeacherProfile

pytestmark = pytest.mark.django_db(databases=["default", "auth_bypass_rls"], transaction=True)

BYPASS_ALIAS = "auth_bypass_rls"
CHAT_URL = "/api/v1/assistant/chat/"
STATUS_URL = "/api/v1/assistant/status/"


def _make_org():
    org_id = uuid.uuid4()
    with db_transaction.atomic():
        apply_org_context(str(org_id))
        return Organization.objects.using(BYPASS_ALIAS).create(
            id=org_id, name="Org", slug=f"org-assistant-test-{uuid.uuid4().hex[:8]}", email="a@example.com"
        )


def _make_user(org, phone, role_slug, first_name="U"):
    user = User.objects.db_manager(BYPASS_ALIAS).create_user(
        organization=org, first_name=first_name, last_name=phone[-4:], password="pw123456", phone=phone, status="active",
    )
    role = Role.objects.using(BYPASS_ALIAS).get(organization=org, slug=role_slug)
    UserRole.objects.using(BYPASS_ALIAS).create(user=user, role=role, organization=org)
    return user


def _make_teacher(org, phone):
    user = _make_user(org, phone, "teacher", "Teach")
    profile = TeacherProfile.objects.using(BYPASS_ALIAS).create(
        organization=org, user=user, teacher_code=f"TCH-{phone[-9:]}", status="active"
    )
    return user, profile


def _make_group(org, teacher, code, room="Room A", **extra):
    course = Course.objects.using(BYPASS_ALIAS).create(
        organization=org, name=f"Course {code}", code=f"CRS-{code}", category="General"
    )
    return Group.objects.using(BYPASS_ALIAS).create(
        organization=org, course=course, teacher=teacher, code=code, name=f"Group {code}",
        start_date="2026-08-01", status="active", room=room, **extra,
    )


def _lesson(org, group, day, start, end, room, status="scheduled", topic=None):
    return Lesson.objects.using(BYPASS_ALIAS).create(
        organization=org, group=group, date=day, start_time=start, end_time=end, room=room, status=status, topic=topic
    )


def _login(login_id):
    client = APIClient()
    response = client.post("/api/v1/auth/login/", {"login_id": login_id, "password": "pw123456"}, format="json")
    assert response.status_code == 200
    return client


def _run(org, user, name, args):
    """Runs a tool the way a request does: inside the org's RLS context."""
    with db_transaction.atomic():
        apply_org_context(str(org.id), str(user.id))
        return tools.run_tool(ToolContext(user=user, organization_id=str(org.id)), name, args)


LESSON_ARGS = {"start_time": "", "end_time": "", "room": "", "group": "", "teacher": ""}


# ─── tools ───────────────────────────────────────────────────────────────────


def test_list_lessons_answers_is_room_busy_at_a_time():
    org = _make_org()
    _teacher_user, teacher = _make_teacher(org, "+998930000001")
    admin = _make_user(org, "+998930000002", "center_admin")
    group = _make_group(org, teacher, "GRP-AS1")
    day = timezone.localdate() + timedelta(days=1)
    _lesson(org, group, day, "11:00", "13:00", "Room A")
    _lesson(org, group, day, "15:00", "16:00", "Room A")

    at_noon = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": day.isoformat(), "start_time": "12:00", "room": " room a "})
    assert [(row["start_time"], row["room"]) for row in at_noon["lessons"]] == [("11:00", "Room A")]
    assert at_noon["lessons"][0]["teacher"] == "Teach 0001"

    other_room = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": day.isoformat(), "start_time": "12:00", "room": "Room B"})
    assert other_room["lessons"] == []

    # A lesson ending at 13:00 is not running at 13:00.
    at_one = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": day.isoformat(), "start_time": "13:00"})
    assert at_one["lessons"] == []


def test_tools_never_return_another_organizations_rows():
    org = _make_org()
    other_org = _make_org()
    admin = _make_user(org, "+998930000003", "center_admin")
    _u, other_teacher = _make_teacher(other_org, "+998930000004")
    other_group = _make_group(other_org, other_teacher, "GRP-AS2", room="Secret Room")
    day = timezone.localdate()
    _lesson(other_org, other_group, day, "09:00", "10:00", "Secret Room")

    lessons = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": day.isoformat()})
    assert lessons["lessons"] == []
    assert _run(org, admin, "list_rooms", {})["rooms"] == []
    assert _run(org, admin, "search_groups", {"query": "", "status": ""})["groups"] == []


def test_find_free_rooms_ignores_cancelled_lessons():
    org = _make_org()
    _tu, teacher = _make_teacher(org, "+998930000005")
    admin = _make_user(org, "+998930000006", "center_admin")
    group_a = _make_group(org, teacher, "GRP-AS3", room="A")
    group_b = _make_group(org, teacher, "GRP-AS4", room="B")
    day = timezone.localdate()
    _lesson(org, group_a, day, "12:00", "13:00", "A")
    _lesson(org, group_b, day, "12:00", "13:00", "B", status="cancelled")

    result = _run(org, admin, "find_free_rooms", {"date": day.isoformat(), "start_time": "12:30", "end_time": ""})
    assert [b["room"] for b in result["busy_rooms"]] == ["A"]
    assert result["free_rooms"] == ["B"]


def test_list_debtors_nets_payments_and_flags_overdue():
    org = _make_org()
    admin = _make_user(org, "+998930000007", "center_admin")
    student_user = _make_user(org, "+998930000008", "student", "Debt")
    student = StudentProfile.objects.using(BYPASS_ALIAS).create(
        organization=org, user=student_user, student_code="STU-AS1", status="active"
    )
    today = timezone.localdate()
    current = Invoice.objects.using(BYPASS_ALIAS).create(
        organization=org, student_profile=student, invoice_number="INV-AS1", total_amount="200000.00",
        due_date=today + timedelta(days=5),
    )
    Payment.objects.using(BYPASS_ALIAS).create(organization=org, invoice=current, student_profile=student, amount="50000.00")
    Invoice.objects.using(BYPASS_ALIAS).create(
        organization=org, student_profile=student, invoice_number="INV-AS2", total_amount="75000.00",
        due_date=today - timedelta(days=3),
    )
    Invoice.objects.using(BYPASS_ALIAS).create(
        organization=org, student_profile=student, invoice_number="INV-AS3", total_amount="999.00",
        due_date=today - timedelta(days=3), status="cancelled",
    )

    result = _run(org, admin, "list_debtors", {"overdue_only": False, "group": ""})
    assert result["debtor_count"] == 1
    debtor = result["debtors"][0]
    assert debtor["name"] == "Debt 0008"
    assert debtor["balance"] == "225000.00"
    assert debtor["overdue_balance"] == "75000.00"

    overdue = _run(org, admin, "list_debtors", {"overdue_only": True, "group": ""})
    assert overdue["total_balance"] == "75000.00"


def test_bad_tool_input_is_reported_not_raised_as_500():
    org = _make_org()
    admin = _make_user(org, "+998930000009", "center_admin")
    with pytest.raises(ToolInputError):
        _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": "tomorrow"})
    with pytest.raises(ToolInputError):
        _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": "2026-12-01", "start_time": "14:00", "end_time": "13:00"})
    with pytest.raises(ToolInputError):
        _run(org, admin, "no_such_tool", {})


def test_tool_requires_the_data_pages_own_permission():
    """A teacher has schedule:view but not finance:view — so even if a role
    were given assistant:use, it could not read debts through it."""
    org = _make_org()
    teacher_user, _teacher = _make_teacher(org, "+998930000010")
    names = {tool.name for tool in tools.tools_for(teacher_user)}
    assert "list_lessons" in names
    assert "list_debtors" not in names
    with pytest.raises(ToolPermissionError):
        _run(org, teacher_user, "list_debtors", {"overdue_only": False, "group": ""})


# ─── chat endpoint ───────────────────────────────────────────────────────────


def _text(text):
    return SimpleNamespace(type="text", text=text)


def _tool_use(name, args, block_id="toolu_1"):
    return SimpleNamespace(type="tool_use", name=name, input=args, id=block_id)


def _response(content, stop_reason):
    usage = SimpleNamespace(input_tokens=100, output_tokens=20, cache_read_input_tokens=0, cache_creation_input_tokens=0)
    return SimpleNamespace(content=content, stop_reason=stop_reason, usage=usage, model="claude-opus-5-5")


def _fake_anthropic(*responses, intent=()):
    """`responses` feed the chat loop; `intent` is what the intent check
    (service._requested_actions, a separate non-beta call) returns."""
    client = mock.MagicMock()
    client.beta.messages.create.side_effect = list(responses)
    client.messages.create.return_value = _response(
        [_tool_use("record_intent", {"actions": list(intent)}, block_id="toolu_intent")], "tool_use"
    )
    return mock.patch("assistant.service.anthropic.Anthropic", return_value=client), client


def test_chat_runs_tool_loop_and_audits_the_question(settings):
    settings.ASSISTANT_ANTHROPIC_API_KEY = "test-key"
    org = _make_org()
    _tu, teacher = _make_teacher(org, "+998930000011")
    admin = _make_user(org, "+998930000012", "center_admin")
    group = _make_group(org, teacher, "GRP-AS5")
    day = timezone.localdate()
    _lesson(org, group, day, "12:00", "13:30", "Room A")

    patcher, client = _fake_anthropic(
        _response(
            [_tool_use("list_lessons", {**LESSON_ARGS, "date": day.isoformat(), "start_time": "12:00", "room": "Room A"})],
            "tool_use",
        ),
        _response([_text("Ha, 12:00 da A xonada Group GRP-AS5 darsi bor.")], "end_turn"),
    )
    api = _login(admin.login_id)
    with patcher:
        response = api.post(CHAT_URL, {"question": "Bugun 12:00 da A xonada dars bormi?"}, format="json")

    assert response.status_code == 200, response.json()
    data = response.json()["data"]
    assert data["answer"].startswith("Ha, 12:00")
    assert data["tools_used"] == ["list_lessons"]

    # The tool really ran and its result went back to the model.
    second_call = client.beta.messages.create.call_args_list[1].kwargs
    tool_result = second_call["messages"][-1]["content"][0]
    assert tool_result["type"] == "tool_result" and "is_error" not in tool_result
    assert "GRP-AS5" in tool_result["content"]
    # A plain question: every read tool the admin may use, no propose_* tool
    # (the intent check found no requested change).
    offered = {tool["name"] for tool in second_call["tools"]}
    assert offered == {tool.name for tool in tools.TOOLS if tool.action_kind is None}

    log = AuditLog.objects.using(BYPASS_ALIAS).get(user=admin, entity_type="assistant_query")
    assert log.action == "read"
    assert log.metadata["tools"] == ["list_lessons"]
    assert log.metadata["input_tokens"] == 200


def test_chat_is_center_admin_only():
    org = _make_org()
    teacher_user, _teacher = _make_teacher(org, "+998930000013")
    api = _login(teacher_user.login_id)
    assert api.post(CHAT_URL, {"question": "salom"}, format="json").status_code == 403
    assert api.get(STATUS_URL).status_code == 403


def test_chat_without_api_key_says_it_is_not_configured():
    org = _make_org()
    admin = _make_user(org, "+998930000014", "center_admin")
    api = _login(admin.login_id)
    response = api.post(CHAT_URL, {"question": "salom"}, format="json")
    assert response.status_code == 503
    assert "not configured" in response.json()["message"]
    assert api.get(STATUS_URL).json()["data"]["enabled"] is False


def test_chat_enforces_daily_limit(settings):
    settings.ASSISTANT_ANTHROPIC_API_KEY = "test-key"
    settings.ASSISTANT_DAILY_LIMIT_PER_USER = 1
    org = _make_org()
    admin = _make_user(org, "+998930000015", "center_admin")
    api = _login(admin.login_id)

    patcher, _client = _fake_anthropic(_response([_text("Salom!")], "end_turn"))
    with patcher:
        assert api.post(CHAT_URL, {"question": "salom"}, format="json").status_code == 200
        second = api.post(CHAT_URL, {"question": "yana"}, format="json")
    assert second.status_code == 429
    assert api.get(STATUS_URL).json()["data"]["used_today"] == 1


def test_chat_rejects_malformed_history(settings):
    settings.ASSISTANT_ANTHROPIC_API_KEY = "test-key"
    org = _make_org()
    admin = _make_user(org, "+998930000016", "center_admin")
    api = _login(admin.login_id)
    history = [{"role": "user", "content": "a"}, {"role": "user", "content": "b"}]
    response = api.post(CHAT_URL, {"question": "c", "history": history}, format="json")
    assert response.status_code == 400


@pytest.mark.parametrize("model, expects_fallback", [("claude-opus-5-5", True), ("claude-haiku-5-5", False)])
def test_refusal_fallback_is_only_sent_to_models_that_support_it(settings, model, expects_fallback):
    settings.ASSISTANT_ANTHROPIC_API_KEY = "test-key"
    settings.ASSISTANT_MODEL = model
    org = _make_org()
    admin = _make_user(org, "+998930000017" if expects_fallback else "+998930000018", "center_admin")
    api = _login(admin.login_id)
    patcher, client = _fake_anthropic(_response([_text("Salom!")], "end_turn"))
    with patcher:
        assert api.post(CHAT_URL, {"question": "salom"}, format="json").status_code == 200
    sent = client.beta.messages.create.call_args.kwargs
    assert sent["model"] == model
    assert ("fallbacks" in sent) is expects_fallback


# ─── weekly schedules ────────────────────────────────────────────────────────


def _next(weekday_index):
    """The next date (from tomorrow) falling on that weekday, Mon=0."""
    day = timezone.localdate() + timedelta(days=1)
    return day + timedelta(days=(weekday_index - day.weekday()) % 7)


def test_weekly_schedule_occupies_the_room_without_any_lesson_rows():
    """The reported bug: a group meeting Mon/Wed/Fri 12:00-13:30 in room A,
    with no lessons entered in the Schedule page, made room A look free."""
    org = _make_org()
    _tu, teacher = _make_teacher(org, "+998930000020")
    admin = _make_user(org, "+998930000021", "center_admin")
    _make_group(org, teacher, "GRP-WK1", room="A", days_of_week=["Mon", "Wed", "Fri"],
                start_time="12:00", end_time="13:30")
    monday, tuesday = _next(0), _next(1)

    lessons = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": monday.isoformat(), "start_time": "12:30", "room": "a"})
    assert [(row["start_time"], row["source"]) for row in lessons["lessons"]] == [("12:00", "weekly_schedule")]
    assert _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": tuesday.isoformat()})["lessons"] == []

    free = _run(org, admin, "find_free_rooms", {"date": monday.isoformat(), "start_time": "12:00", "end_time": "12:15"})
    assert free["free_rooms"] == []
    assert free["busy_rooms"][0]["room"] == "A"
    assert "GRP-WK1" in free["busy_rooms"][0]["used_by"][0]


def test_a_lesson_row_overrides_that_dates_weekly_schedule():
    org = _make_org()
    _tu, teacher = _make_teacher(org, "+998930000022")
    admin = _make_user(org, "+998930000023", "center_admin")
    group = _make_group(org, teacher, "GRP-WK2", room="A", days_of_week=["Mon", "Tue"],
                        start_time="12:00", end_time="13:00")
    monday, tuesday = _next(0), _next(1)
    # Monday's session moved to room B at 15:00; Tuesday's cancelled.
    _lesson(org, group, monday, "15:00", "16:00", "B")
    _lesson(org, group, tuesday, "12:00", "13:00", "A", status="cancelled")

    monday_rows = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": monday.isoformat()})["lessons"]
    assert [(r["start_time"], r["room"], r["source"]) for r in monday_rows] == [("15:00", "B", "lesson")]

    free = _run(org, admin, "find_free_rooms", {"date": tuesday.isoformat(), "start_time": "12:30", "end_time": ""})
    assert "A" in free["free_rooms"]


def test_weekly_schedule_respects_group_dates_and_status():
    org = _make_org()
    _tu, teacher = _make_teacher(org, "+998930000024")
    admin = _make_user(org, "+998930000025", "center_admin")
    monday = _next(0)
    weekly = {"days_of_week": ["Mon"], "start_time": "09:00", "end_time": "10:00"}
    _make_group(org, teacher, "GRP-WK3", room="A", **weekly)
    Group.objects.using(BYPASS_ALIAS).filter(code="GRP-WK3").update(status="completed")
    _make_group(org, teacher, "GRP-WK4", room="B", **weekly)
    Group.objects.using(BYPASS_ALIAS).filter(code="GRP-WK4").update(start_date=monday + timedelta(days=7))
    _make_group(org, teacher, "GRP-WK5", room="C", **weekly)
    Group.objects.using(BYPASS_ALIAS).filter(code="GRP-WK5").update(end_date=monday - timedelta(days=1))
    _make_group(org, teacher, "GRP-WK6", room="D", **weekly)

    rows = _run(org, admin, "list_lessons", {**LESSON_ARGS, "date": monday.isoformat()})["lessons"]
    assert [r["room"] for r in rows] == ["D"]


def test_a_failing_tool_does_not_break_the_request(settings):
    """A database error inside one tool must not poison the request's
    transaction — the answer and its audit row still go through."""
    settings.ASSISTANT_ANTHROPIC_API_KEY = "test-key"
    org = _make_org()
    admin = _make_user(org, "+998930000026", "center_admin")
    api = _login(admin.login_id)

    def broken(ctx, args):
        from django.db import connection
        with connection.cursor() as cursor:
            cursor.execute("SELECT * FROM no_such_table")

    patcher, client = _fake_anthropic(
        _response([_tool_use("list_rooms", {})], "tool_use"),
        _response([_text("Tekshira olmadim.")], "end_turn"),
    )
    broken_tool = tools.Tool(**{**tools.TOOLS_BY_NAME["list_rooms"].__dict__, "run": broken})
    with patcher, mock.patch.dict(tools.TOOLS_BY_NAME, {"list_rooms": broken_tool}):
        response = api.post(CHAT_URL, {"question": "xonalar?"}, format="json")

    assert response.status_code == 200, response.json()
    result = client.beta.messages.create.call_args_list[1].kwargs["messages"][-1]["content"][0]
    assert result["is_error"] is True
    assert AuditLog.objects.using(BYPASS_ALIAS).filter(user=admin, entity_type="assistant_query").count() == 1
