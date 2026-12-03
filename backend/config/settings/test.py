from .base import *  # noqa: F401,F403

DEBUG = False
PASSWORD_HASHERS = ["django.contrib.auth.hashers.MD5PasswordHasher"]

DATABASES["default"]["NAME"] = env("TEST_DB_NAME", default="educore_test")  # noqa: F405

# Tests never call the real Anthropic API, whatever the local .env holds;
# assistant tests mock the client and set a key explicitly where needed.
ASSISTANT_ANTHROPIC_API_KEY = ""
