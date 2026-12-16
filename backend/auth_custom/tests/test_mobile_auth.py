"""Mobile token flow (auth/mobile/login, auth/mobile/refresh, logout with a
body refresh token). Same DB setup as test_login.py — see its module
docstring for why transaction=True and the BYPASS alias are needed.
"""

import uuid

import pytest
from django.db import transaction as db_transaction
from rest_framework.test import APIClient

from auth_custom.models import RefreshToken
from common.context import apply_org_context
from foundation.models import Organization, Role, User, UserRole
from student.models import StudentProfile

pytestmark = pytest.mark.django_db(databases=["default", "auth_bypass_rls"], transaction=True)

BYPASS_ALIAS = "auth_bypass_rls"
PASSWORD = "s3cret-pass"


@pytest.fixture
def org():
    org_id = uuid.uuid4()
    with db_transaction.atomic():
        apply_org_context(str(org_id))
        return Organization.objects.using(BYPASS_ALIAS).create(
            id=org_id, name="Org", slug=f"org-mobile-auth-{uuid.uuid4().hex[:8]}", email="a@example.com"
        )


@pytest.fixture
def student(org):
    user = User.objects.db_manager(BYPASS_ALIAS).create_user(
        organization=org, first_name="Ali", last_name="Valiyev", password=PASSWORD, status="active",
        phone="+998901112233",
    )
    role = Role.objects.using(BYPASS_ALIAS).get(organization=org, slug="student")
    UserRole.objects.using(BYPASS_ALIAS).create(user=user, role=role, organization=org)
    profile = StudentProfile.objects.using(BYPASS_ALIAS).create(organization=org, user=user, student_code="STU-MOB-1")
    return user, profile


def _login(client, user, password=PASSWORD):
    return client.post("/api/v1/auth/mobile/login/", {"login_id": user.login_id, "password": password}, format="json")


def test_mobile_login_returns_tokens_in_body_and_sets_no_cookies(student):
    user, profile = student
    response = _login(APIClient(), user)

    assert response.status_code == 200
    data = response.json()["data"]
    assert data["tokens"]["access"] and data["tokens"]["refresh"]
    assert data["tokens"]["access_expires_in"] == 15 * 60
    assert data["user"]["role"] == "student"
    assert data["user"]["student_profile_id"] == str(profile.id)
    assert data["user"]["teacher_profile_id"] is None
    assert not response.cookies


def test_mobile_login_with_wrong_password_is_rejected(student):
    user, _ = student
    response = _login(APIClient(), user, password="wrong-pass")

    assert response.status_code == 401
    assert "tokens" not in (response.json().get("data") or {})


def test_bearer_access_token_authenticates(student):
    user, _ = student
    access = _login(APIClient(), user).json()["data"]["tokens"]["access"]

    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {access}")
    response = client.get("/api/v1/auth/sessions/")

    assert response.status_code == 200
    assert len(response.json()["data"]) == 1


def test_mobile_refresh_rotates_and_old_token_is_single_use(student):
    user, _ = student
    first = _login(APIClient(), user).json()["data"]["tokens"]

    client = APIClient()
    rotated = client.post("/api/v1/auth/mobile/refresh/", {"refresh": first["refresh"]}, format="json")
    assert rotated.status_code == 200
    body = rotated.json()["data"]
    assert body["role"] == "student"
    assert body["tokens"]["refresh"] != first["refresh"]
    assert not rotated.cookies

    replay = client.post("/api/v1/auth/mobile/refresh/", {"refresh": first["refresh"]}, format="json")
    assert replay.status_code == 401
    assert replay.json()["success"] is False


@pytest.mark.parametrize("payload", [{}, {"refresh": ""}, {"refresh": "not-a-token"}, {"refresh": 123}])
def test_mobile_refresh_rejects_missing_or_bad_token(payload):
    response = APIClient().post("/api/v1/auth/mobile/refresh/", payload, format="json")
    assert response.status_code == 401


def test_logout_with_bearer_revokes_session_and_body_refresh_token(student):
    user, _ = student
    tokens = _login(APIClient(), user).json()["data"]["tokens"]

    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {tokens['access']}")
    assert client.post("/api/v1/auth/logout/", {"refresh": tokens["refresh"]}, format="json").status_code == 200

    assert client.get("/api/v1/auth/sessions/").status_code == 401
    assert not RefreshToken.objects.using(BYPASS_ALIAS).filter(user=user, status="active").exists()
    retry = APIClient().post("/api/v1/auth/mobile/refresh/", {"refresh": tokens["refresh"]}, format="json")
    assert retry.status_code == 401


def test_web_login_still_keeps_tokens_out_of_the_body(student):
    user, _ = student
    response = APIClient().post(
        "/api/v1/auth/login/", {"login_id": user.login_id, "password": PASSWORD}, format="json"
    )

    assert response.status_code == 200
    assert "tokens" not in response.json()["data"]
    assert "student_profile_id" not in response.json()["data"]["user"]
    assert "refresh_token" in response.cookies
