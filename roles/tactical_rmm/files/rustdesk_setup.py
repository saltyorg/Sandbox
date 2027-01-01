# Runs in the Django shell of Tactical RMM. Adds what is missing, and keeps the two scripts up to date.
# Everything else is only created once, so changes made in Tactical RMM are kept.
import json
import os
from datetime import datetime, timezone

from automation.models import Policy
from autotasks.models import AutomatedTask
from core.models import CustomField, URLAction
from django.db import transaction
from scripts.models import Script

setup = json.loads(os.environ["RUSTDESK_SETUP"])
changed = []


def add_script(guid, name, description, body, timeout, env_vars):
    for placeholder, value in setup["values"].items():
        body = body.replace(placeholder, value)
    values = {
        "name": name,
        "description": description + " Updated by Saltbox, so make a copy if you want to change it.",
        "shell": "powershell",
        "category": "RustDesk",
        "script_body": body,
        "default_timeout": timeout,
        "supported_platforms": ["windows"],
        "env_vars": env_vars,
    }
    script = Script.objects.filter(guid=guid).first() or Script(guid=guid)
    if script.pk is None or any(getattr(script, key) != value for key, value in values.items()):
        for key, value in values.items():
            setattr(script, key, value)
        script.save()
        script.script_hash = script.hash_script_body()
        script.save(update_fields=["script_hash"])
        changed.append(name)
    return script


with transaction.atomic():
    password_env = ["RUSTDESK_PASSWORD={{agent.rustdeskpwd}}"]
    install = add_script(
        "saltbox-rustdesk-install",
        "RustDesk - Install",
        "Installs or updates RustDesk, connects it to your server and prints its ID.",
        setup["install"],
        400,
        [],
    )
    password = add_script(
        "saltbox-rustdesk-password",
        "RustDesk - Set Password",
        "Sets the password in the rustdeskpwd field of the computer, or a new random one, and prints it.",
        setup["password"],
        120,
        password_env,
    )

    fields = {}
    for name in ("rustdeskid", "rustdeskpwd"):
        fields[name], created = CustomField.objects.get_or_create(model="agent", name=name, defaults={"type": "text"})
        if created:
            changed.append(name)

    for name, kind in (
        ("RustDesk", "connection/new"),
        ("RustDesk - File Transfer", "file-transfer"),
        ("RustDesk - Terminal", "terminal"),
    ):
        if not URLAction.objects.filter(name=name).exists():
            URLAction.objects.create(
                name=name,
                desc="Opens the RustDesk app on your computer",
                pattern="rustdesk://" + kind + "/{{agent.rustdeskid}}?password={{agent.rustdeskpwd}}",
            )
            changed.append(name)

    # Does nothing until it is assigned to a client, a site or a computer
    policy, created = Policy.objects.get_or_create(
        name="RustDesk",
        defaults={"desc": "Installs RustDesk, and saves the ID and password of each computer", "active": True},
    )
    if created:
        changed.append("policy")
        for script, field, hour, minute, env_vars in (
            (install, "rustdeskid", 12, 0, []),
            (password, "rustdeskpwd", 12, 20, password_env),
        ):
            AutomatedTask.objects.create(
                policy=policy,
                name=script.name,
                custom_field=fields[field],
                task_type="daily",
                daily_interval=1,
                run_time_date=datetime(2026, 1, 1, hour, minute, tzinfo=timezone.utc),
                run_asap_after_missed=True,
                actions=[
                    {
                        "type": "script",
                        "script": script.pk,
                        "name": script.name,
                        "timeout": script.default_timeout,
                        "script_args": [],
                        "env_vars": env_vars,
                        "run_as_user": False,
                    }
                ],
            )

if changed:
    print("RUSTDESK CHANGED", ", ".join(changed))
print("RUSTDESK DONE")
