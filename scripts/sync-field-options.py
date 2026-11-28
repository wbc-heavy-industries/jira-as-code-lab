#!/usr/bin/env python3
"""Workaround for GAP G1 (see COMPARISON.md).

Neither procorp-solutions/jira nor gothub97/atlassian can manage the OPTIONS of
a select custom field -- both create the field shell only. This script
reconciles the options of the "Data Classification" field with the desired
state, using the Jira REST API directly.

Both the field ID and the desired option list are read from the stack's
Terraform outputs (`data_classification_field_id` and
`unmanaged_field_options`), so baseline.yaml stays the single source of truth
and nothing is duplicated here.

Additive and idempotent: missing options are created, existing ones are left
alone. It NEVER deletes an option -- deleting one rewrites the stored value on
every issue that used it.

Usage
-----
    scripts/sync-field-options.py --stack procorp              # dry run
    scripts/sync-field-options.py --stack procorp --apply      # write
    scripts/sync-field-options.py --field-id customfield_10050 \
        --options Public,Internal,Confidential,Restricted --apply

Credentials come from the same environment variables the providers use:
JIRA_URL / JIRA_EMAIL / JIRA_API_TOKEN, or the ATLASSIAN_* equivalents.

Requires only a stock python3 -- no pip install.
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import pathlib
import subprocess
import sys
import urllib.error
import urllib.request

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
TIMEOUT = 30


def fail(msg: str, code: int = 1) -> "typing.NoReturn":  # noqa: F821
    print(f"error: {msg}", file=sys.stderr)
    raise SystemExit(code)


def creds() -> tuple[str, str, str]:
    url = os.environ.get("JIRA_URL") or os.environ.get("ATLASSIAN_URL")
    email = os.environ.get("JIRA_EMAIL") or os.environ.get("ATLASSIAN_EMAIL")
    token = os.environ.get("JIRA_API_TOKEN") or os.environ.get(
        "ATLASSIAN_API_TOKEN"
    )
    missing = [
        name
        for name, value in (
            ("JIRA_URL", url),
            ("JIRA_EMAIL", email),
            ("JIRA_API_TOKEN", token),
        )
        if not value
    ]
    if missing:
        fail(
            f"{', '.join(missing)} not set. Source your .envrc first "
            "(cp .envrc.example .envrc && direnv allow).",
            78,
        )
    return url.rstrip("/"), email, token


def api(method: str, path: str, payload: dict | None = None) -> dict:
    url, email, token = CREDS
    auth = base64.b64encode(f"{email}:{token}".encode()).decode()
    body = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(
        f"{url}{path}",
        data=body,
        method=method,
        headers={
            "Authorization": f"Basic {auth}",
            "Accept": "application/json",
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
            raw = resp.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", "replace")[:600]
        fail(f"{method} {path} -> HTTP {exc.code}\n{detail}", 70)
    except urllib.error.URLError as exc:
        fail(f"{method} {path} -> {exc.reason}", 70)


def tf_output(stack: str, name: str) -> object:
    """Read one output from a stack, without needing the backend configured."""
    stack_dir = REPO_ROOT / "stacks" / stack
    if not stack_dir.is_dir():
        fail(f"no such stack: {stack_dir}")
    try:
        proc = subprocess.run(
            ["terraform", f"-chdir={stack_dir}", "output", "-json", name],
            capture_output=True,
            text=True,
            timeout=120,
            check=False,
        )
    except FileNotFoundError:
        fail("terraform is not on PATH", 69)
    if proc.returncode != 0:
        fail(
            f"terraform output {name} failed for stack {stack}:\n"
            f"{proc.stderr.strip()[:600]}\n"
            "Has the stack been applied yet?",
            70,
        )
    return json.loads(proc.stdout)


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "--stack",
        choices=("procorp", "gothub97"),
        help="read the field ID and desired options from this stack's outputs",
    )
    parser.add_argument(
        "--field-id",
        help="field ID, e.g. customfield_10050 (overrides --stack)",
    )
    parser.add_argument(
        "--options",
        help="comma-separated desired options (overrides --stack)",
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="actually create the missing options (default is a dry run)",
    )
    args = parser.parse_args()

    if not args.stack and not (args.field_id and args.options):
        parser.error("pass --stack, or both --field-id and --options")

    field_id = args.field_id or tf_output(
        args.stack, "data_classification_field_id"
    )
    desired = (
        [o.strip() for o in args.options.split(",") if o.strip()]
        if args.options
        else list(tf_output(args.stack, "unmanaged_field_options"))
    )
    if not desired:
        fail("desired option list is empty", 65)

    global CREDS
    CREDS = creds()

    print(f"site     : {CREDS[0]}")
    print(f"field    : {field_id}")
    print(f"desired  : {', '.join(desired)}")
    print(f"mode     : {'apply' if args.apply else 'dry run'}\n")

    # A custom field's options hang off a "context", not off the field itself.
    contexts = api("GET", f"/rest/api/3/field/{field_id}/context").get(
        "values", []
    )
    if not contexts:
        fail(
            f"field {field_id} has no context -- is it a select-list field?",
            65,
        )
    context_id = contexts[0]["id"]
    print(f"context  : {context_id}")

    existing = [
        o["value"]
        for o in api(
            "GET",
            f"/rest/api/3/field/{field_id}/context/{context_id}/option",
        ).get("values", [])
    ]
    print(f"existing : {', '.join(existing) or '<none>'}\n")

    missing = [v for v in desired if v not in existing]
    if not missing:
        print("In sync. Nothing to do.")
        return 0

    print(f"to create: {', '.join(missing)}")
    if not args.apply:
        print("\nDry run. Re-run with --apply to create the options above.")
        return 0

    api(
        "POST",
        f"/rest/api/3/field/{field_id}/context/{context_id}/option",
        {"options": [{"value": v, "disabled": False} for v in missing]},
    )
    print(f"\nCreated {len(missing)} option(s).")

    extra = [v for v in existing if v not in desired]
    if extra:
        print(
            "\nnote: these options exist in Jira but not in baseline.yaml, "
            "and were left alone on purpose:\n  " + ", ".join(extra)
        )
    return 0


CREDS: tuple[str, str, str] = ("", "", "")

if __name__ == "__main__":
    raise SystemExit(main())
