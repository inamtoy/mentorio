from django.db import migrations, transaction


def seed_permissions_and_backfill_roles(apps, schema_editor):
    """Same pattern as reports/migrations/0001_seed_permissions.py: seeds the
    (now assistant-inclusive) Permission catalog and re-runs
    provision_default_roles() for every existing org so their center_admin
    roles pick up `assistant:use`. Idempotent, safe to re-run.

    The assistant has no models of its own: usage is recorded in
    foundation.audit_logs (see assistant/views.py).
    """

    from common.context import apply_org_context
    from foundation.models import Organization as LiveOrganization
    from foundation.permissions_catalog import PERMISSIONS_CATALOG
    from foundation.services import provision_default_roles

    Permission = apps.get_model("foundation", "Permission")
    for module, action, description in PERMISSIONS_CATALOG:
        Permission.objects.get_or_create(module=module, action=action, defaults={"description": description})

    from django.db import connections

    connections["auth_bypass_rls"].settings_dict["NAME"] = connections["default"].settings_dict["NAME"]
    connections["auth_bypass_rls"].close()

    Organization = apps.get_model("foundation", "Organization")
    for org in Organization.objects.using("auth_bypass_rls").only("id"):
        with transaction.atomic():
            apply_org_context(str(org.id))
            provision_default_roles(LiveOrganization(id=org.id))


def unseed_permissions(apps, schema_editor):
    Permission = apps.get_model("foundation", "Permission")
    Permission.objects.filter(module="assistant").delete()


class Migration(migrations.Migration):
    dependencies = [
        ("foundation", "0015_user_phone_key_index"),
        ("reports", "0001_seed_permissions"),
    ]

    operations = [
        migrations.RunPython(seed_permissions_and_backfill_roles, reverse_code=unseed_permissions),
    ]
