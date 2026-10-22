# /// script
# requires-python = ">=3.12"
# ///
# Cópia de ~/.claude/skills/pocketbase-db/scripts/pb_check.py, versionada para o CI. Atualizar copiando de novo; não editar aqui.
"""Rebuild a throwaway PocketBase from pb_migrations, audit every collection
(ownership-only API Rules, no business rules in the schema or in hooks) and
probe the rules over HTTP with two users and an anonymous client.

Usage:
    uv run pb_check.py [--project DIR] [--bin PATH] [--only SUBSTRING] [--keep]
        [--tenant COLLECTION [--membership COLLECTION.USER_FIELD]
         [--tenant-field FIELD] [--sample COLLECTION.FIELD=VALUE ...]]

Without --tenant the owner is a user (field `user`). With --tenant the owner is
a group: records carry a relation to the --tenant collection (field named after
it, or --tenant-field) and users reach them through the --membership collection.

Exit code: 0 when every check passes, 1 when any fails, 2 on setup errors,
3 when a migration does not apply.
"""

from __future__ import annotations

import argparse
import itertools
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from dataclasses import dataclass, field
from enum import IntEnum, StrEnum
from pathlib import Path
from typing import Any

MIGRATIONS_DIR = "pb_migrations"
HOOKS_DIR = "pb_hooks"
OWNER_FIELD = "user"
USERS_COLLECTION = "users"
SUPERUSER_EMAIL = "pb-check@local.test"
SUPERUSER_PASSWORD = "pb-check-password-123"
USER_PASSWORD = "user-password-123"
SERVER_WAIT_SECONDS = 30
HTTP_TIMEOUT_SECONDS = 15
SERVER_LOG = "pb_check_server.log"
OWNERSHIP_TOKEN = "@request.auth.id"
MISSING = object()
SAMPLE_COUNTER = itertools.count(1)
# list/view rule comparing a bare field of the collection itself with a query param.
QUERY_FILTERS = (
    re.compile(r"(?<![\w.@])(\w+)\s*=\s*@request\.query\.\w+"),
    re.compile(r"@request\.query\.\w+\s*=\s*(\w+)(?![\w.(])"),
)
INDEX_NAME = re.compile(r"INDEX\s+(?:IF\s+NOT\s+EXISTS\s+)?[`\"\[]?(\w+)", re.IGNORECASE)


class ExitCode(IntEnum):
    PASSED = 0
    CHECK_FAILED = 1
    SETUP_ERROR = 2
    MIGRATION_FAILED = 3


class Severity(StrEnum):
    FAIL = "FAIL"
    WARN = "WARN"
    INFO = "INFO"


class FieldType(StrEnum):
    TEXT = "text"
    EDITOR = "editor"
    NUMBER = "number"
    BOOL = "bool"
    EMAIL = "email"
    URL = "url"
    DATE = "date"
    AUTODATE = "autodate"
    SELECT = "select"
    JSON = "json"
    FILE = "file"
    RELATION = "relation"
    PASSWORD = "password"
    GEO_POINT = "geoPoint"


class RuleKind(StrEnum):
    LIST = "listRule"
    VIEW = "viewRule"
    CREATE = "createRule"
    UPDATE = "updateRule"
    DELETE = "deleteRule"


class UniqueSuffix(StrEnum):
    """Index-name suffixes that mark a justified UNIQUE index (see the skill's UNIQUE exceptions)."""

    UPSERT = "_upsert"
    GLOBAL = "_global"


# Field options that encode business rules; the schema only holds type + required.
BUSINESS_OPTIONS: dict[FieldType, tuple[str, ...]] = {
    FieldType.TEXT: ("min", "max", "pattern"),
    FieldType.EDITOR: ("maxSize",),
    FieldType.NUMBER: ("min", "max"),
    FieldType.DATE: ("min", "max"),
    FieldType.EMAIL: ("exceptDomains", "onlyDomains"),
    FieldType.URL: ("exceptDomains", "onlyDomains"),
}


class SetupError(Exception):
    pass


class CreateRejected(SetupError):
    """The server refused to create a record the probe needs."""


class MigrationError(Exception):
    pass


class UntestableError(Exception):
    """The probe cannot build a valid record for a collection (e.g. required file)."""


@dataclass
class Report:
    findings: list[tuple[Severity, str]] = field(default_factory=list)
    passed: int = 0

    def ok(self) -> None:
        self.passed += 1

    def fail(self, message: str) -> None:
        self.findings.append((Severity.FAIL, message))

    def warn(self, message: str) -> None:
        self.findings.append((Severity.WARN, message))

    def info(self, message: str) -> None:
        self.findings.append((Severity.INFO, message))

    def check(self, condition: bool, message: str) -> None:
        if condition:
            self.ok()
        else:
            self.fail(message)

    @property
    def failed(self) -> bool:
        return any(sev is Severity.FAIL for sev, _ in self.findings)


@dataclass(frozen=True)
class Response:
    status: int
    body: Any


class Client:
    def __init__(self, base_url: str, token: str | None = None) -> None:
        self.base_url = base_url
        self.token = token

    def request(self, method: str, path: str, body: dict[str, Any] | None = None) -> Response:
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(self.base_url + path, data=data, method=method)
        req.add_header("Content-Type", "application/json")
        if self.token:
            req.add_header("Authorization", self.token)
        try:
            with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT_SECONDS) as res:
                raw = res.read()
                return Response(res.status, json.loads(raw) if raw else None)
        except urllib.error.HTTPError as e:
            raw = e.read()
            try:
                parsed = json.loads(raw) if raw else None
            except json.JSONDecodeError:
                parsed = raw.decode(errors="replace")
            return Response(e.code, parsed)


def find_project(start: Path) -> Path:
    for candidate in (start, *start.parents):
        if (candidate / MIGRATIONS_DIR).is_dir():
            return candidate
    nested = sorted(p.parent for p in start.glob(f"*/{MIGRATIONS_DIR}"))
    nested += sorted(p.parent for p in start.glob(f"*/*/{MIGRATIONS_DIR}"))
    if len(nested) == 1:
        return nested[0]
    if nested:
        options = ", ".join(str(p) for p in nested)
        raise SetupError(f"more than one PocketBase project found, pass --project: {options}")
    raise SetupError(f"no {MIGRATIONS_DIR}/ found from {start}")


def find_binary(project: Path, explicit: str | None) -> Path:
    candidates = [explicit, os.environ.get("POCKETBASE_BIN"), str(project / "pocketbase"), shutil.which("pocketbase")]
    for candidate in candidates:
        if candidate and Path(candidate).is_file() and os.access(candidate, os.X_OK):
            return Path(candidate)
    raise SetupError("pocketbase binary not found: pass --bin, set POCKETBASE_BIN or put it on PATH")


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def apply_migrations(binary: Path, project: Path, data_dir: Path) -> None:
    result = subprocess.run(
        [str(binary), "migrate", "up", "--dir", str(data_dir), "--migrationsDir", str(project / MIGRATIONS_DIR)],
        capture_output=True,
        text=True,
        timeout=120,
    )
    if result.returncode != 0:
        raise MigrationError((result.stderr or result.stdout).strip())
    result = subprocess.run(
        [str(binary), "superuser", "upsert", SUPERUSER_EMAIL, SUPERUSER_PASSWORD, "--dir", str(data_dir)],
        capture_output=True,
        text=True,
        timeout=60,
    )
    if result.returncode != 0:
        raise SetupError(f"superuser upsert failed: {(result.stderr or result.stdout).strip()}")


def start_server(binary: Path, project: Path, data_dir: Path, port: int) -> subprocess.Popen[bytes]:
    cmd = [
        str(binary),
        "serve",
        "--http",
        f"127.0.0.1:{port}",
        "--dir",
        str(data_dir),
        "--migrationsDir",
        str(project / MIGRATIONS_DIR),
        "--automigrate=false",
        "--hooksWatch=false",
    ]
    hooks = project / HOOKS_DIR
    if hooks.is_dir():
        cmd += ["--hooksDir", str(hooks)]
    # A file, not a pipe: an unread pipe fills up and blocks the server.
    log_path = data_dir / SERVER_LOG
    with log_path.open("wb") as log:
        proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=log)
    deadline = time.monotonic() + SERVER_WAIT_SECONDS
    health = Client(f"http://127.0.0.1:{port}")
    while time.monotonic() < deadline:
        if proc.poll() is not None:
            raise SetupError(f"pocketbase exited: {log_path.read_text(errors='replace').strip()}")
        try:
            if health.request("GET", "/api/health").status == 200:
                return proc
        except OSError:
            pass
        time.sleep(0.2)
    proc.terminate()
    raise SetupError("pocketbase did not answer /api/health in time")


def login(base_url: str, collection: str, email: str, password: str) -> Client:
    res = Client(base_url).request(
        "POST", f"/api/collections/{collection}/auth-with-password", {"identity": email, "password": password}
    )
    if res.status != 200:
        raise SetupError(f"login failed for {email}: {res.status} {res.body}")
    return Client(base_url, res.body["token"])


# ---------- static audit ----------


@dataclass(frozen=True)
class Ownership:
    """Who owns a record: a user (field `user`) or, with --tenant, a group."""

    field: str
    target_id: str
    target_name: str
    tenant: bool = False

    @property
    def label(self) -> str:
        return "group" if self.tenant else "user"

    def relation(self, c: dict[str, Any]) -> dict[str, Any] | None:
        for f in c["fields"]:
            if f["name"] == self.field and f["type"] == FieldType.RELATION and f.get("collectionId") == self.target_id:
                return f
        return None

    def is_group_collection(self, c: dict[str, Any]) -> bool:
        return self.tenant and c["id"] == self.target_id

    def owns(self, c: dict[str, Any]) -> bool:
        return self.is_group_collection(c) or self.relation(c) is not None


@dataclass(frozen=True)
class Membership:
    collection: dict[str, Any]
    user_field: str


@dataclass(frozen=True)
class Actor:
    client: Client
    user_id: str
    owner_id: str  # the user id, or the group id with --tenant


def query_filtered_own_fields(rule: str, field_names: set[str]) -> set[str]:
    found: set[str] = set()
    for pattern in QUERY_FILTERS:
        found |= {name for name in pattern.findall(rule) if name in field_names}
    return found


def audit_collection(c: dict[str, Any], ownership: Ownership, report: Report) -> None:
    name = c["name"]
    owned = ownership.owns(c)
    for kind in RuleKind:
        rule = c.get(kind.value)
        if rule == "":
            report.fail(f"{name}.{kind.value} is public (\"\"): nobody may read or write without login")
        elif rule is not None and owned and OWNERSHIP_TOKEN not in rule:
            report.fail(f"{name}.{kind.value} does not check {OWNERSHIP_TOKEN}: {rule}")
        else:
            report.ok()
    if owned:
        update_rule = c.get(RuleKind.UPDATE.value) or ""
        keep = f"@request.body.{ownership.field}:isset = false"
        if update_rule and not ownership.is_group_collection(c) and keep not in update_rule:
            report.warn(f"{name}.updateRule does not block owner change ({keep})")
    elif c["type"] != "view":
        report.warn(f"{name} has no '{ownership.field}' relation to {ownership.target_name}: treated as shared catalog")

    if c.get(RuleKind.CREATE.value) is not None:
        field_names = {f["name"] for f in c["fields"]}
        for kind in (RuleKind.LIST, RuleKind.VIEW):
            for own in sorted(query_filtered_own_fields(c.get(kind.value) or "", field_names)):
                report.warn(
                    f"{name}.{kind.value} filters by '{own}', a field the writer sets: "
                    "traverse the relation instead (e.g. club.slug)"
                )

    for f in c["fields"]:
        if f.get("system") or f["name"] == "id":
            continue
        ftype = f["type"]
        for option in BUSINESS_OPTIONS.get(ftype, ()):
            value = f.get(option)
            if value not in (None, "", 0, [], False):
                report.fail(f"{name}.{f['name']} has business option {option}={value!r}: move it to the domain")
        if ftype == FieldType.SELECT:
            report.warn(f"{name}.{f['name']} is a select: its value list is a business rule, prefer text + domain enum")
        if ftype == FieldType.NUMBER and f.get("required"):
            report.warn(f"{name}.{f['name']} is a required number: PocketBase rejects 0 on required numbers")
        if ftype == FieldType.BOOL and f.get("required"):
            report.warn(f"{name}.{f['name']} is a required bool: PocketBase rejects false on required bools")

    for index in c.get("indexes", []):
        if "UNIQUE" not in index.upper():
            continue
        match = INDEX_NAME.search(index)
        index_name = match.group(1) if match else ""
        suffix = next((s for s in UniqueSuffix if index_name.endswith(s.value)), None)
        if suffix:
            report.ok()
            report.info(f"{name} unique index accepted ({suffix.value.lstrip('_')}): justify it in the report: {index}")
        else:
            report.warn(
                f"{name} has a unique index (business rule?): {index}; if this is an upsert key or "
                "cross-owner uniqueness, rename it uq_<collection>_<fields>_upsert|_global"
            )


def audit_hooks(project: Path, report: Report) -> None:
    hooks = sorted((project / HOOKS_DIR).glob("**/*.pb.js")) if (project / HOOKS_DIR).is_dir() else []
    for hook in hooks:
        report.fail(f"hook {hook.relative_to(project)} found: business rules belong to the app domain, not PocketBase")
    if not hooks:
        report.ok()


# ---------- dynamic probe ----------


def sample_value(f: dict[str, Any], collection: str, overrides: dict[tuple[str, str], Any]) -> Any:
    if (collection, f["name"]) in overrides:
        return overrides[(collection, f["name"])]
    try:
        ftype = FieldType(f["type"])
    except ValueError:
        return MISSING
    match ftype:
        case FieldType.TEXT | FieldType.EDITOR:
            return f"pb-check-{next(SAMPLE_COUNTER)}"  # unique, so UNIQUE indexes do not trip the probe
        case FieldType.NUMBER:
            return 1
        case FieldType.BOOL:
            return True
        case FieldType.EMAIL:
            return "pb-check@example.com"
        case FieldType.URL:
            return "https://example.com"
        case FieldType.DATE:
            return "2026-01-01 00:00:00.000Z"
        case FieldType.SELECT:
            return f["values"][0]
        case FieldType.JSON:
            return {}
        case FieldType.GEO_POINT:
            return {"lon": 0, "lat": 0}
        case _:
            return MISSING


class Prober:
    def __init__(
        self,
        collections: list[dict[str, Any]],
        targets: list[dict[str, Any]],
        users_id: str,
        ownership: Ownership,
        membership: Membership | None,
        admin: Client,
        report: Report,
        samples: dict[tuple[str, str], Any],
    ) -> None:
        # Every collection resolves relations; only `targets` are probed (--only).
        self.by_id = {c["id"]: c for c in collections}
        self.users_id = users_id
        self.ownership = ownership
        self.membership = membership
        self.admin = admin
        self.report = report
        self.samples = samples
        self.owned = [c for c in targets if ownership.owns(c)]

    def is_membership(self, c: dict[str, Any]) -> bool:
        return self.membership is not None and c["id"] == self.membership.collection["id"]

    def body_for(
        self, client: Client, actor: Actor, c: dict[str, Any], made: dict[str, str], only_required: bool = False
    ) -> dict[str, Any]:
        body: dict[str, Any] = {}
        for f in c["fields"]:
            if f.get("system") or f["type"] in (FieldType.AUTODATE, FieldType.PASSWORD):
                continue
            wanted = f.get("required") or (self.is_membership(c) and f["name"] == self.membership.user_field)
            if only_required and not wanted:
                continue
            if f["type"] == FieldType.RELATION:
                if f["collectionId"] == self.users_id:
                    body[f["name"]] = actor.user_id
                elif f["collectionId"] == self.ownership.target_id:
                    body[f["name"]] = actor.owner_id  # a group is never created by the probe
                elif f.get("required"):
                    target = self.by_id[f["collectionId"]]
                    # Shared catalogs and a membership row's proof are written by the superuser.
                    creator = client if self.ownership.owns(target) and not self.is_membership(c) else self.admin
                    body[f["name"]] = self.record_for(creator, actor, target, made, only_required)
                continue
            value = sample_value(f, c["name"], self.samples)
            if value is not MISSING:
                body[f["name"]] = value
            elif f.get("required"):
                raise UntestableError(f"required {f['type']} field '{f['name']}' cannot be filled by the probe")
        return body

    def record_for(
        self, client: Client, actor: Actor, c: dict[str, Any], made: dict[str, str], only_required: bool = False
    ) -> str:
        key = c["id"]
        if key not in made:
            body = self.body_for(client, actor, c, made, only_required)
            res = client.request("POST", f"/api/collections/{c['name']}/records", body)
            if res.status != 200:
                raise CreateRejected(f"owner could not create {c['name']}: {res.status} {res.body}")
            made[key] = res.body["id"]
        return made[key]

    def create_group(self, group: dict[str, Any]) -> str:
        """Create a group with the superuser, required fields only (an optional date could block the group)."""
        return self.record_for(self.admin, Actor(self.admin, "", ""), group, {}, only_required=True)

    def seed(self, actor: Actor) -> dict[str, str]:
        """Records made with the superuser before probing: the group itself and the actor's membership row."""
        made: dict[str, str] = {}
        if self.ownership.tenant:
            made[self.ownership.target_id] = actor.owner_id
            if self.membership:
                made[self.membership.collection["id"]] = self.record_for(
                    self.admin, actor, self.membership.collection, made, only_required=True
                )
        return made

    def run(self, alice: Actor, bob: Actor, anon: Client, alice_made: dict[str, str], bob_made: dict[str, str]) -> None:
        r = self.report
        field = self.ownership.field
        who = self.ownership.label
        seeded = set(alice_made)  # may be referenced by the seeded membership row (cannot be deleted)
        for c in self.owned:
            name = c["name"]
            base = f"/api/collections/{name}/records"
            is_group = self.ownership.is_group_collection(c)
            try:
                rec = self.record_for(alice.client, alice, c, alice_made)
                self.record_for(bob.client, bob, c, bob_made)
            except UntestableError as e:
                r.warn(f"{name}: not probed, {e}")
                continue
            except CreateRejected as e:
                if self.ownership.tenant:
                    r.warn(
                        f"{name}: not probed: owner create rejected (rule has extra conditions); "
                        f"use --sample or probe manually ({e})"
                    )
                else:
                    r.fail(f"{name}: {e}")
                continue
            except SetupError as e:
                r.fail(f"{name}: {e}")
                continue
            r.ok()

            res = alice.client.request("GET", f"{base}/{rec}")
            r.check(res.status == 200, f"{name}: owner cannot view own record ({res.status})")

            # Public collections must return nothing here: no lookup key, no list.
            res = anon.request("GET", base)
            r.check(res.status != 200 or res.body["totalItems"] == 0, f"{name}: anonymous list returns records")
            res = anon.request("GET", f"{base}/{rec}")
            r.check(res.status != 200, f"{name}: anonymous can view a record")
            if not is_group:
                res = anon.request("POST", base, self.body_for(alice.client, alice, c, dict(alice_made)))
                r.check(res.status != 200, f"{name}: anonymous can create")

            res = bob.client.request("GET", base)
            leaked = res.status == 200 and any(item["id"] == rec for item in res.body["items"])
            r.check(not leaked, f"{name}: other {who} lists owner's record")
            res = bob.client.request("GET", f"{base}/{rec}")
            r.check(res.status != 200, f"{name}: other {who} views owner's record")
            res = bob.client.request("PATCH", f"{base}/{rec}", {})
            r.check(res.status != 200, f"{name}: other {who} updates owner's record")
            res = bob.client.request("DELETE", f"{base}/{rec}")
            r.check(res.status != 204, f"{name}: other {who} deletes owner's record")
            if is_group:
                continue  # the group itself is never created, handed over or deleted by the probe

            spoof = self.body_for(bob.client, bob, c, dict(bob_made)) | {field: alice.owner_id}
            res = bob.client.request("POST", base, spoof)
            r.check(res.status != 200, f"{name}: {who} creates a record owned by someone else")

            if self.is_membership(c):
                join = self.body_for(bob.client, bob, c, dict(bob_made)) | {field: alice.owner_id}
                try:
                    for f in c["fields"]:
                        if f["type"] == FieldType.RELATION and f["collectionId"] not in (self.users_id, self.ownership.target_id):
                            target = self.by_id[f["collectionId"]]
                            if self.ownership.owns(target):
                                join[f["name"]] = self.record_for(alice.client, alice, target, alice_made)
                    res = bob.client.request("POST", base, join)
                    r.check(res.status != 200, f"{name}: user joins another group without proof")
                except (SetupError, UntestableError) as e:
                    r.warn(f"{name}: join-without-proof probe skipped ({e})")

            # Throwaway record: if the hand-off succeeds, the shared one stays intact.
            res = alice.client.request("POST", base, self.body_for(alice.client, alice, c, dict(alice_made)))
            if res.status == 200:
                res = alice.client.request("PATCH", f"{base}/{res.body['id']}", {field: bob.owner_id})
                r.check(res.status != 200, f"{name}: owner can hand the record to another {who}")

            for f in c["fields"]:
                if f["type"] != FieldType.RELATION or f["collectionId"] in (self.users_id, self.ownership.target_id):
                    continue
                target = self.by_id[f["collectionId"]]
                if not self.ownership.owns(target):
                    continue
                try:
                    foreign = self.record_for(alice.client, alice, target, alice_made)
                    body = self.body_for(bob.client, bob, c, dict(bob_made)) | {f["name"]: foreign}
                except CreateRejected as e:
                    if self.ownership.tenant:
                        r.warn(f"{name}.{f['name']}: not probed: cross-owner probe could not build a record ({e})")
                    else:
                        r.fail(f"{name}.{f['name']}: could not build the cross-owner probe: {e}")
                    continue
                except (SetupError, UntestableError) as e:
                    r.fail(f"{name}.{f['name']}: could not build the cross-owner probe: {e}")
                    continue
                res = bob.client.request("POST", base, body)
                r.check(res.status != 200, f"{name}.{f['name']}: {who} creates a record pointing to another {who}'s {target['name']}")
                own = bob_made.get(c["id"])
                if own:
                    res = bob.client.request("PATCH", f"{base}/{own}", {f["name"]: foreign})
                    r.check(res.status != 200, f"{name}.{f['name']}: {who} re-points a record to another {who}'s {target['name']}")

            if self.is_membership(c):
                continue  # seeded row: removed with the throwaway data dir
            to_delete: str | None = rec
            if c["id"] in seeded:
                res = alice.client.request("POST", base, self.body_for(alice.client, alice, c, dict(alice_made)))
                to_delete = res.body["id"] if res.status == 200 else None
            if to_delete:
                res = alice.client.request("DELETE", f"{base}/{to_delete}")
                r.check(res.status == 204, f"{name}: owner cannot delete own record ({res.status})")
            if c["id"] not in seeded:
                alice_made.pop(c["id"], None)


def check_users(alice: Client, bob_id: str, anon: Client, report: Report) -> None:
    base = f"/api/collections/{USERS_COLLECTION}/records"
    res = alice.request("GET", f"{base}/{bob_id}")
    report.check(res.status != 200, f"{USERS_COLLECTION}: user can view another user")
    res = alice.request("GET", base)
    leaked = res.status == 200 and any(item["id"] == bob_id for item in res.body["items"])
    report.check(not leaked, f"{USERS_COLLECTION}: user lists other users")
    res = anon.request("GET", base)
    report.check(res.status != 200 or res.body["totalItems"] == 0, f"{USERS_COLLECTION}: anonymous lists users")


def create_user(admin: Client, email: str) -> str:
    res = admin.request(
        "POST",
        f"/api/collections/{USERS_COLLECTION}/records",
        {"email": email, "password": USER_PASSWORD, "passwordConfirm": USER_PASSWORD, "verified": True},
    )
    if res.status != 200:
        raise SetupError(f"could not create test user {email}: {res.status} {res.body}")
    return res.body["id"]


def parse_samples(raw: list[str]) -> dict[tuple[str, str], Any]:
    samples: dict[tuple[str, str], Any] = {}
    for item in raw:
        key, sep, value = item.partition("=")
        collection, dot, field_name = key.partition(".")
        if not sep or not dot:
            raise SetupError(f"--sample expects COLLECTION.FIELD=VALUE, got {item!r}")
        try:
            samples[(collection, field_name)] = json.loads(value)
        except json.JSONDecodeError:
            samples[(collection, field_name)] = value
    return samples


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--project", type=Path, help="directory that holds pb_migrations/ (default: search from cwd)")
    parser.add_argument("--bin", help="pocketbase binary (default: --bin, $POCKETBASE_BIN, ./pocketbase, PATH)")
    parser.add_argument("--only", help="only probe collections whose name contains this text")
    parser.add_argument("--keep", action="store_true", help="keep the throwaway data dir and print its path")
    parser.add_argument("--tenant", help="group collection: records belong to a group instead of a user")
    parser.add_argument("--tenant-field", help="relation field that points to the group (default: the --tenant name)")
    parser.add_argument("--membership", help="COLLECTION.USER_FIELD that links users to groups (e.g. club_access.user)")
    parser.add_argument("--sample", action="append", default=[], help="COLLECTION.FIELD=VALUE for the probe (repeatable)")
    args = parser.parse_args()

    report = Report()
    data_dir = Path(tempfile.mkdtemp(prefix="pb_check_"))
    proc: subprocess.Popen[bytes] | None = None
    try:
        if (args.membership or args.tenant_field) and not args.tenant:
            raise SetupError("--membership and --tenant-field need --tenant")
        samples = parse_samples(args.sample)
        project = (args.project or find_project(Path.cwd())).resolve()
        binary = find_binary(project, args.bin)
        try:
            apply_migrations(binary, project, data_dir)
        except MigrationError as e:
            print(f"MIGRATION FAILED\n{e}")
            return ExitCode.MIGRATION_FAILED
        port = free_port()
        proc = start_server(binary, project, data_dir, port)
        base_url = f"http://127.0.0.1:{port}"
        admin = login(base_url, "_superusers", SUPERUSER_EMAIL, SUPERUSER_PASSWORD)

        res = admin.request("GET", "/api/collections?perPage=500")
        if res.status != 200:
            raise SetupError(f"could not list collections: {res.status} {res.body}")
        all_collections = res.body["items"]
        users = next((c for c in all_collections if c["name"] == USERS_COLLECTION), None)
        if users is None:
            raise SetupError(f"no '{USERS_COLLECTION}' auth collection")
        users_id = users["id"]
        mine = [c for c in all_collections if not c.get("system") and c["name"] != USERS_COLLECTION]
        targets = [c for c in mine if args.only in c["name"]] if args.only else mine
        if not targets:
            raise SetupError(f"--only {args.only!r} matched no collection")

        group: dict[str, Any] | None = None
        membership: Membership | None = None
        if args.tenant:
            group = next((c for c in mine if c["name"] == args.tenant), None)
            if group is None:
                raise SetupError(f"--tenant {args.tenant!r} is not a collection")
            ownership = Ownership(args.tenant_field or args.tenant, group["id"], args.tenant, tenant=True)
            if args.membership:
                member_name, _, user_field = args.membership.partition(".")
                member_c = next((c for c in mine if c["name"] == member_name), None)
                if member_c is None or not user_field:
                    raise SetupError(f"--membership expects COLLECTION.USER_FIELD of an existing collection, got {args.membership!r}")
                membership = Membership(member_c, user_field)
                if member_c.get(RuleKind.CREATE.value) is not None:
                    report.warn(
                        f"{member_name}: membership create rule must require proof (invite/founder): probe manually"
                    )
        else:
            ownership = Ownership(OWNER_FIELD, users_id, USERS_COLLECTION)

        for c in targets:
            audit_collection(c, ownership, report)
        audit_hooks(project, report)

        alice_id = create_user(admin, "alice@pb-check.test")
        bob_id = create_user(admin, "bob@pb-check.test")
        alice_client = login(base_url, USERS_COLLECTION, "alice@pb-check.test", USER_PASSWORD)
        bob_client = login(base_url, USERS_COLLECTION, "bob@pb-check.test", USER_PASSWORD)
        anon = Client(base_url)
        check_users(alice_client, bob_id, anon, report)

        prober = Prober(mine, targets, users_id, ownership, membership, admin, report, samples)
        if group is not None:
            alice = Actor(alice_client, alice_id, prober.create_group(group))
            bob = Actor(bob_client, bob_id, prober.create_group(group))
        else:
            alice = Actor(alice_client, alice_id, alice_id)
            bob = Actor(bob_client, bob_id, bob_id)
        prober.run(alice, bob, anon, prober.seed(alice), prober.seed(bob))
    except SetupError as e:
        print(f"SETUP ERROR: {e}")
        return ExitCode.SETUP_ERROR
    finally:
        if proc:
            proc.terminate()
            proc.wait(timeout=10)
        if args.keep:
            print(f"data dir kept: {data_dir}")
        else:
            shutil.rmtree(data_dir, ignore_errors=True)

    for severity, message in report.findings:
        print(f"{severity.value} {message}")
    fails = sum(1 for sev, _ in report.findings if sev is Severity.FAIL)
    warns = sum(1 for sev, _ in report.findings if sev is Severity.WARN)
    print(f"{report.passed}/{report.passed + fails} checks passed, {warns} warning(s)")
    return ExitCode.CHECK_FAILED if report.failed else ExitCode.PASSED


if __name__ == "__main__":
    sys.exit(main())
