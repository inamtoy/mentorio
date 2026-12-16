import hmac
import json
import logging
from datetime import timedelta

from django.conf import settings
from django.utils import timezone
from rest_framework import status
from rest_framework.exceptions import AuthenticationFailed
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from auth_custom.models import LoginAttempt, Session
from auth_custom.serializers import (
    LoginSerializer,
    PasswordResetConfirmSerializer,
    PasswordResetStartSerializer,
    SessionSerializer,
)
from auth_custom.services import password_reset_service, telegram_bot, telegram_client, token_service
from auth_custom.services.session_service import BYPASS_ALIAS, revoke_session
from common.audit import audit_log, get_client_ip
from common.cookies import REFRESH_COOKIE, clear_auth_cookies, set_auth_cookies
from foundation.models import User
from foundation.services import get_platform_setting, primary_role_slug

logger = logging.getLogger(__name__)

# How far back "recent failures" looks for the Max Login Attempts lockout —
# self-recovers once a login_id's failures age out of this window, rather
# than needing an admin "unlock" action.
LOGIN_LOCKOUT_WINDOW = timedelta(minutes=30)


class LoginView(APIView):
    """No email — login_id + password (see plan decision 2). This whole
    request runs before any org context exists (that's what it establishes),
    so every DB access here deliberately goes through the BYPASSRLS
    connection alias, not just the initial lookup.
    """

    authentication_classes: list = []
    permission_classes = [AllowAny]

    def get_authenticate_header(self, request):
        # With authentication_classes=[], DRF's default exception handler
        # has no WWW-Authenticate header to report and silently downgrades
        # AuthenticationFailed (bad login_id/password, suspended account)
        # from 401 to 403 — this restores the correct 401.
        return "Bearer"

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        login_id = serializer.validated_data["login_id"]
        password = serializer.validated_data["password"]

        self._enforce_lockout(request, login_id)

        user = User.objects.using(BYPASS_ALIAS).filter(login_id=login_id).first()

        if user is None:
            # Hash anyway so an unknown login_id costs as much time as a
            # wrong password — otherwise the faster reply alone tells a
            # scanner which login_ids exist (same trick as Django's
            # ModelBackend.authenticate).
            User().set_password(password)
        if user is None or not user.check_password(password):
            self._log_attempt(request, login_id, user, "failed", "invalid_credentials")
            raise AuthenticationFailed("Invalid login ID or password.")

        if user.status != "active":
            self._log_attempt(request, login_id, user, "blocked", f"account_{user.status}")
            raise AuthenticationFailed(f"Account is {user.status}.")

        tokens = token_service.issue_tokens_for_new_session(user=user, request=request)
        role = primary_role_slug(user, using=BYPASS_ALIAS)

        User.objects.using(BYPASS_ALIAS).filter(pk=user.pk).update(last_login=timezone.now())
        self._log_attempt(request, login_id, user, "success", None)
        audit_log(request, action="login", entity_type="user", entity_id=str(user.id), user=user, using=BYPASS_ALIAS)

        return self.build_response(user=user, role=role, tokens=tokens)

    @staticmethod
    def user_payload(user, role: str | None) -> dict:
        return {
            "id": str(user.id),
            "login_id": user.login_id,
            "full_name": user.get_full_name(),
            "organization_id": str(user.organization_id),
            "status": user.status,
            "role": role,
            # Seeds the frontend's locale cookie on a device that
            # hasn't picked one yet — see lib/api/auth.ts's login().
            "language": user.language,
            # The portal is off-limits until this is cleared —
            # see SessionValidatingJWTAuthentication.
            "must_change_password": user.must_change_password,
        }

    def build_response(self, *, user, role: str | None, tokens: dict) -> Response:
        """Web: the tokens travel only as httpOnly cookies, never in the
        body. MobileLoginView overrides this one step."""
        response = Response({"success": True, "message": "Logged in", "data": {"user": self.user_payload(user, role)}})
        set_auth_cookies(response, access=tokens["access"], refresh=tokens["refresh"], role=role)
        return response

    def _enforce_lockout(self, request, login_id: str) -> None:
        """Max Login Attempts (Super-Admin Settings' Security panel) —
        counts recent `failed` LoginAttempt rows for this (login_id,
        ip_address) pair (already written on every attempt by _log_attempt
        below) within a rolling window and blocks further tries once the
        threshold's hit. 0 or unset disables the check entirely.

        Scoped by IP as well as login_id, not login_id alone: a lockout
        keyed only on login_id would let anyone who merely knows a victim's
        login_id (their phone number) lock them out of their own account
        by spamming wrong passwords from anywhere — the legitimate user's
        own attempts, from their own IP, would then also be blocked. This
        doesn't stop a *distributed* brute force (an attacker rotating IPs
        never accumulates enough failures on any single one to trip the
        lockout) — that's a materially harder problem than what Max Login
        Attempts is meant to cheaply solve here.

        Deliberately NO address-wide block (all login_ids from one IP): a
        school Wi-Fi or a mobile carrier's NAT puts hundreds of students
        behind one address, so a handful of forgotten passwords would lock
        out every classmate who types theirs correctly. Floods from one
        address are slowed by nginx's login rate limit instead
        (deploy/nginx-mentorio-limits.conf), which delays but never locks
        anyone out.
        """
        max_attempts = get_platform_setting("security", using=BYPASS_ALIAS).get("maxLoginAttempts", 5)
        if not max_attempts or max_attempts <= 0:
            return
        window_start = timezone.now() - LOGIN_LOCKOUT_WINDOW
        # get_client_ip, not REMOTE_ADDR: behind nginx REMOTE_ADDR is always
        # 127.0.0.1, which silently made this a login_id-only lockout — the
        # exact "lock a victim out by knowing their login_id" hole the
        # docstring above describes.
        recent_failures = LoginAttempt.objects.using(BYPASS_ALIAS).filter(
            login_id=login_id, ip_address=get_client_ip(request), status="failed", created_at__gte=window_start
        ).count()
        if recent_failures >= max_attempts:
            self._log_attempt(request, login_id, None, "blocked", "too_many_attempts")
            raise AuthenticationFailed(
                f"Too many failed login attempts. Try again in {int(LOGIN_LOCKOUT_WINDOW.total_seconds() // 60)} minutes."
            )

    @staticmethod
    def _log_attempt(request, login_id: str, user, status_value: str, reason: str | None) -> None:
        LoginAttempt.objects.using(BYPASS_ALIAS).create(
            organization=user.organization if user else None,
            user=user,
            login_id=login_id,
            status=status_value,
            ip_address=get_client_ip(request),
            user_agent=request.META.get("HTTP_USER_AGENT", ""),
            failure_reason=reason,
        )


class RefreshView(APIView):
    """SIMPLE_JWT ROTATE_REFRESH_TOKENS=True means the client gets a new
    refresh token on every call too (single-use) — this reuses the existing
    Session row rather than creating a new one, so the Active Sessions UI
    doesn't get a new "device" entry every 15 minutes.
    """

    authentication_classes: list = []
    permission_classes = [AllowAny]

    def get_authenticate_header(self, request):
        # Same fix as LoginView.get_authenticate_header — otherwise an
        # invalid/expired refresh token would 403 instead of 401.
        return "Bearer"

    def post(self, request):
        raw_refresh = request.COOKIES.get(REFRESH_COOKIE)
        if not raw_refresh:
            raise AuthenticationFailed("No refresh token cookie present.")

        try:
            tokens = token_service.rotate_tokens(raw_refresh_token=raw_refresh, request=request)
        except ValueError as exc:
            # A dead refresh token (expired/revoked) must not linger in the
            # browser: proxy.ts treats its mere presence as "signed in" and
            # would keep rendering portal shells instead of /login.
            response = Response(
                {"success": False, "message": f"{exc} Please sign in again.", "data": None},
                status=status.HTTP_401_UNAUTHORIZED,
            )
            clear_auth_cookies(response)
            return response

        response = Response({"success": True, "message": "", "data": None})
        set_auth_cookies(response, access=tokens["access"], refresh=tokens["refresh"], role=tokens.get("role"))
        return response


def _token_body(tokens: dict) -> dict:
    return {
        "access": tokens["access"],
        "refresh": tokens["refresh"],
        "access_expires_in": int(settings.SIMPLE_JWT["ACCESS_TOKEN_LIFETIME"].total_seconds()),
    }


class MobileLoginView(LoginView):
    """Same login as LoginView — lockout, timing-safe lookup, LoginAttempt
    and audit rows, a new Session — but for the native app, which has no
    browser cookie jar: the token pair comes back in the body for the app
    to keep in the OS keystore, and is sent back as `Authorization: Bearer`
    (already accepted by SessionValidatingJWTAuthentication). No cookies
    are set. Which roles may use the app is the app's own UX decision;
    every request stays authorized by RBAC and RLS exactly as on the web.
    """

    def build_response(self, *, user, role: str | None, tokens: dict) -> Response:
        from student.models import StudentProfile  # local import: avoids app-loading cycle
        from teacher.models import TeacherProfile

        payload = self.user_payload(user, role)
        # No /me endpoint exists; both portals otherwise list profiles to
        # find their own row. One lookup each here saves every app start.
        student = StudentProfile.objects.using(BYPASS_ALIAS).filter(user=user).values_list("id", flat=True).first()
        teacher = TeacherProfile.objects.using(BYPASS_ALIAS).filter(user=user).values_list("id", flat=True).first()
        payload["student_profile_id"] = str(student) if student else None
        payload["teacher_profile_id"] = str(teacher) if teacher else None
        return Response({"success": True, "message": "Logged in", "data": {"user": payload, "tokens": _token_body(tokens)}})


class MobileRefreshView(APIView):
    """RefreshView for the native app: the refresh token arrives in the
    body instead of a cookie, and the rotated pair goes back in the body.
    Same single-use rotation and same Session row as the web flow."""

    authentication_classes: list = []
    permission_classes = [AllowAny]

    def get_authenticate_header(self, request):
        return "Bearer"  # same 401-not-403 fix as LoginView

    def post(self, request):
        raw_refresh = request.data.get("refresh") if isinstance(request.data, dict) else None
        if not raw_refresh or not isinstance(raw_refresh, str):
            raise AuthenticationFailed("Send the refresh token as `refresh`. Please sign in again.")
        try:
            tokens = token_service.rotate_tokens(raw_refresh_token=raw_refresh, request=request)
        except ValueError as exc:
            raise AuthenticationFailed(f"{exc} Please sign in again.") from exc
        return Response({"success": True, "message": "", "data": {"role": tokens.get("role"), "tokens": _token_body(tokens)}})


class LogoutView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        # The mobile app has no cookie: it sends its refresh token in the
        # body so that token is revoked too, not only left dead by the
        # ended session.
        raw_refresh = request.COOKIES.get(REFRESH_COOKIE)
        if not raw_refresh and isinstance(request.data, dict) and isinstance(request.data.get("refresh"), str):
            raw_refresh = request.data["refresh"]
        if raw_refresh:
            token_service.revoke_refresh_token(raw_refresh, reason="logout")

        session_id = request.auth.get("session_id") if request.auth else None
        if session_id:
            # Deliberately the default (RLS, non-bypass) connection, not
            # BYPASS_ALIAS: by this point the request is already
            # authenticated and org-scoped, so RLS's own-org policy already
            # covers it. Using BYPASS_ALIAS here previously deadlocked —
            # SessionValidatingJWTAuthentication's last_activity_at UPDATE
            # on this exact row (via `default`, inside the request-wide
            # transaction.atomic() from OrganizationContextMiddleware) holds
            # a row lock until the request finishes, and a second UPDATE on
            # the SAME row from a second, separate connection (BYPASS_ALIAS)
            # then blocks waiting for a commit that can't happen until that
            # second UPDATE itself returns — a guaranteed self-deadlock on
            # every logout call.
            session = Session.objects.filter(pk=session_id).first()
            if session:
                revoke_session(session, reason="logout")

        audit_log(request, action="logout", entity_type="user", entity_id=str(request.user.id))
        response = Response({"success": True, "message": "Logged out", "data": None})
        clear_auth_cookies(response)
        return response


class SessionListView(APIView):
    def get(self, request):
        sessions = Session.objects.filter(user=request.user, is_active=True).order_by("-last_activity_at")
        current_session_id = request.auth.get("session_id") if request.auth else None
        serializer = SessionSerializer(sessions, many=True, context={"current_session_id": current_session_id})
        return Response({"success": True, "message": "", "data": serializer.data})


class SessionRevokeView(APIView):
    def post(self, request, session_id):
        session = Session.objects.filter(pk=session_id, user=request.user, is_active=True).first()
        if session is None:
            return Response(
                {"success": False, "message": "Session not found.", "data": None},
                status=status.HTTP_404_NOT_FOUND,
            )

        current_session_id = request.auth.get("session_id") if request.auth else None
        if str(session.id) == str(current_session_id):
            return Response(
                {"success": False, "message": "Cannot revoke your current session — use logout instead.", "data": None},
                status=status.HTTP_400_BAD_REQUEST,
            )

        revoke_session(session, reason="user_revoked")
        audit_log(request, action="update", entity_type="session", entity_id=str(session.id))
        return Response({"success": True, "message": "Session revoked", "data": None})


class PasswordResetStartView(APIView):
    """Step 1 of the Telegram reset (see password_reset_service's docstring
    for the whole flow). Always 200 with a bot link, whether or not the
    login_id exists."""

    authentication_classes: list = []
    permission_classes = [AllowAny]

    def post(self, request):
        if not telegram_client.is_configured():
            return Response(
                {
                    "success": False,
                    "message": "Password reset via Telegram isn't available right now. Please contact your administrator.",
                    "data": None,
                },
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        serializer = PasswordResetStartSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        started = password_reset_service.start_reset(
            login_id=serializer.validated_data["login_id"], ip_address=get_client_ip(request)
        )
        return Response(
            {
                "success": True,
                "message": "Open the Telegram bot to receive your code.",
                "data": {
                    "token": started.token,
                    "bot_url": started.bot_url,
                    "expires_in_seconds": started.expires_in_seconds,
                },
            }
        )


class PasswordResetConfirmView(APIView):
    authentication_classes: list = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = PasswordResetConfirmSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        password_reset_service.confirm_reset(
            token=serializer.validated_data["token"],
            code=serializer.validated_data["code"],
            new_password=serializer.validated_data["new_password"],
            request=request,
        )
        return Response(
            {"success": True, "message": "Password changed. Sign in with your new password.", "data": None}
        )


class TelegramWebhookView(APIView):
    """Production transport for bot updates (local dev polls instead — see
    `manage.py run_telegram_bot`). Telegram proves itself only through the
    secret it echoes back in this header, so a missing/blank configured
    secret refuses everything rather than trusting anyone.

    Always 200 once authenticated: a non-2xx makes Telegram redeliver the
    same update over and over.
    """

    authentication_classes: list = []
    permission_classes = [AllowAny]

    def post(self, request):
        expected = settings.TELEGRAM_WEBHOOK_SECRET
        received = request.headers.get("X-Telegram-Bot-Api-Secret-Token", "")
        if not expected or not hmac.compare_digest(expected, received):
            return Response({"success": False, "message": "Forbidden.", "data": None}, status=status.HTTP_403_FORBIDDEN)

        try:
            update = request.data if isinstance(request.data, dict) else json.loads(request.body)
            telegram_bot.handle_update(update)
        except Exception:  # noqa: BLE001 — see docstring: never make Telegram retry
            logger.exception("Telegram update handling failed")
        return Response({"success": True, "message": "", "data": None})
