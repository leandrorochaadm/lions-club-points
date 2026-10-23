#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["httpx", "psycopg[binary]"]
# ///
"""Copia os dados do Postgres de origem (produção) para um PocketBase.

O PocketBase de destino já precisa ter as migrations de `pb_migrations/`.
A cópia usa o endpoint de batch e o token de superuser. Por padrão roda em
`--dry-run` (só lê e mostra o que faria); só grava com `--apply`.

Uso:
    uv run tool/migrate_postgres_to_pocketbase.py [--apply] [--map PATH] [--allow-remote HOST]

Variáveis de ambiente:
    PGHOST, PGPORT, PGUSER, PGDATABASE, PGPASSWORD  (lidas pela libpq; origem)
    PB_URL, PB_SUPERUSER_EMAIL, PB_SUPERUSER_PASSWORD  (destino)

Destino fora de 127.0.0.1/localhost/::1 exige `--allow-remote <host>` com o
mesmo host de `PB_URL`, inclusive no `--dry-run` (ele autentica como superuser).

Códigos de saída:
    0  tudo certo
    1  contagens diferentes entre o plano e o destino
    2  uso errado (variável faltando, destino remoto sem confirmação, login recusado)
    3  pré-checagem falhou (destino fora do esperado ou dado da origem inválido)
    4  escrita recusada pelo PocketBase

O que não migra, e por quê:
    audit_log, schema_migration  histórico do banco antigo, sem uso no app novo
    platform_admin               o superuser do PocketBase é criado à mão
    contas fora de @clube.invalid  só as contas sintéticas entram pelo app novo
    reopened_by                  não existe no destino
    created/updated              o PocketBase os preenche sozinho (autodate)

O mapa `migration_map.json` guarda uuid → id novo, o que permite retomar a
cópia. Ele fica fora do git e, em produção, deve ser guardado fora do repositório.
"""

from __future__ import annotations

import argparse
import json
import os
import random
import re
import string
import sys
import time
from collections.abc import Iterable
from dataclasses import dataclass, field
from datetime import UTC, date, datetime
from enum import IntEnum
from pathlib import Path
from typing import Any, Final
from urllib.parse import urlparse
from uuid import UUID

import httpx
import psycopg
from psycopg.rows import dict_row


class Col:
    """Nomes das coleções do PocketBase."""

    USERS: Final = "users"
    CLUB: Final = "club"
    CLUB_INVITE: Final = "club_invite"
    CLUB_INVITE_CONTACT: Final = "club_invite_contact"
    MEMBER: Final = "member"
    CLUB_ACCESS: Final = "club_access"
    TERM: Final = "term"
    GLOBAL_CAUSE: Final = "global_cause"
    ACTIVITY_TYPE: Final = "activity_type"
    ACTIVITY: Final = "activity"
    ATTENDANCE: Final = "attendance"
    LIONS_YEAR_STATUS: Final = "lions_year_status"
    SUPERUSERS: Final = "_superusers"


class Field:
    """Nomes dos campos do PocketBase."""

    ID: Final = "id"
    EMAIL: Final = "email"
    PASSWORD: Final = "password"
    PASSWORD_CONFIRM: Final = "passwordConfirm"
    EMAIL_VISIBILITY: Final = "emailVisibility"
    MUST_CHANGE_PASSWORD: Final = "must_change_password"
    SAW_OFFICER_NOTICE: Final = "saw_officer_notice"
    NAME: Final = "name"
    CITY: Final = "city"
    STATE: Final = "state"
    DIVISION: Final = "division"
    DISTRICT: Final = "district"
    CNPJ: Final = "cnpj"
    ADDRESS: Final = "address"
    PRESIDENT_NAME: Final = "president_name"
    PRESIDENT_WHATSAPP: Final = "president_whatsapp"
    SECRETARY_NAME: Final = "secretary_name"
    SECRETARY_WHATSAPP: Final = "secretary_whatsapp"
    SLUG: Final = "slug"
    BLOCKED_AT: Final = "blocked_at"
    FOUNDER_INVITE: Final = "founder_invite"
    KIND: Final = "kind"
    ROLE: Final = "role"
    CLUB: Final = "club"
    CLUB_NAME: Final = "club_name"
    NOTE: Final = "note"
    CREATED_BY: Final = "created_by"
    EXPIRES_AT: Final = "expires_at"
    REVOKED_AT: Final = "revoked_at"
    CLAIMED_AT: Final = "claimed_at"
    CLAIMED_BY: Final = "claimed_by"
    INVITE: Final = "invite"
    FIRST_NAME: Final = "first_name"
    LAST_NAME: Final = "last_name"
    WHATSAPP: Final = "whatsapp"
    ACTIVE: Final = "active"
    MEMBER: Final = "member"
    USER: Final = "user"
    LIONS_YEAR: Final = "lions_year"
    ARCHIVED_AT: Final = "archived_at"
    DESCRIPTION: Final = "description"
    DEFAULT_POINTS: Final = "default_points"
    ACTIVITY_TYPE: Final = "activity_type"
    DATE: Final = "date"
    POINTS: Final = "points"
    GLOBAL_CAUSE: Final = "global_cause"
    CANCELED_AT: Final = "canceled_at"
    CANCELED_BY: Final = "canceled_by"
    ACTIVITY: Final = "activity"
    CLOSED_AT: Final = "closed_at"
    CLOSED_BY: Final = "closed_by"
    REOPENED_AT: Final = "reopened_at"


class Env:
    """Variáveis de ambiente lidas pelo script."""

    PG: Final = ("PGHOST", "PGPORT", "PGUSER", "PGDATABASE", "PGPASSWORD")
    PGHOST: Final = "PGHOST"
    PGPORT: Final = "PGPORT"
    PGDATABASE: Final = "PGDATABASE"
    PB_URL: Final = "PB_URL"
    PB_SUPERUSER_EMAIL: Final = "PB_SUPERUSER_EMAIL"
    PB_SUPERUSER_PASSWORD: Final = "PB_SUPERUSER_PASSWORD"


class InviteKind:
    """Valores de `club_invite.kind`."""

    FOUNDER: Final = "founder"
    PARTNER: Final = "partner"


# Etapas de gravação. O convite de fundador vem antes do clube (não aponta
# para clube) e o parceiro depois (aponta para o clube).
STAGE_SEPARATOR: Final = "#"
STAGE_INVITE_FOUNDER: Final = f"{Col.CLUB_INVITE}{STAGE_SEPARATOR}{InviteKind.FOUNDER}"
STAGE_INVITE_PARTNER: Final = f"{Col.CLUB_INVITE}{STAGE_SEPARATOR}{InviteKind.PARTNER}"
COLLECTION_ORDER: Final[tuple[str, ...]] = (
    Col.USERS,
    STAGE_INVITE_FOUNDER,
    Col.CLUB,
    STAGE_INVITE_PARTNER,
    Col.CLUB_INVITE_CONTACT,
    Col.MEMBER,
    Col.CLUB_ACCESS,
    Col.TERM,
    Col.GLOBAL_CAUSE,
    Col.ACTIVITY_TYPE,
    Col.ACTIVITY,
    Col.ATTENDANCE,
    Col.LIONS_YEAR_STATUS,
)

BATCH_SIZE: Final = 100
USERS_BATCH_SIZE: Final = 10
MAX_RETRIES: Final = 5
HTTP_TIMEOUT: Final = 30
PAGE_SIZE: Final = 500
RECORD_ID_LENGTH: Final = 15
RECORD_ID_ALPHABET: Final = string.ascii_lowercase + string.digits
INVITE_ID_PATTERN: Final = re.compile(r"^[a-z0-9]{6}$")
INVITE_PREFIX: Final = "LIONS-"
SYNTHETIC_DOMAIN: Final = "@clube.invalid"
MIN_PASSWORD_LENGTH: Final = 6
OFFICER_NOTICE_KEY: Final = "aviso_dirigente_lido"
LOCAL_HOSTS: Final = frozenset({"127.0.0.1", "localhost", "::1"})
DEFAULT_MAP_PATH: Final = "migration_map.json"
HTTP_TOO_MANY_REQUESTS: Final = 429
HTTP_NOT_FOUND: Final = 404


class ExitCode(IntEnum):
    OK = 0
    COUNT_MISMATCH = 1
    USAGE = 2
    PRECHECK = 3
    WRITE_FAILED = 4


class WriteFailed(Exception):
    """O PocketBase recusou a escrita (ou o limite de pedidos acabou a paciência)."""


# ── Conversões ────────────────────────────────────────────────────────────────


def to_record_id(code: str) -> str:
    """`LIONS-AB23CD` → `ab23cd` (mesma regra de `InviteCode.toRecordId`)."""
    text = code.strip().upper()
    text = text.removeprefix(INVITE_PREFIX)
    return text.lower()


def new_record_id(rng: random.Random) -> str:
    return "".join(rng.choice(RECORD_ID_ALPHABET) for _ in range(RECORD_ID_LENGTH))


def pb_date(value: date) -> str:
    return f"{value.isoformat()} 00:00:00.000Z"


def pb_datetime(value: datetime | None) -> str:
    if value is None:
        return ""
    if value.tzinfo is None:
        raise ValueError("datetime sem fuso horário")
    utc = value.astimezone(UTC)
    return utc.strftime("%Y-%m-%d %H:%M:%S.") + f"{utc.microsecond // 1000:03d}Z"


def login_of(email: str) -> str:
    return email.split("@", 1)[0]


def is_local_host(url: str) -> bool:
    return host_of(url) in LOCAL_HOSTS


def host_of(url: str) -> str:
    parsed = urlparse(url if "://" in url else f"//{url}")
    return parsed.hostname or ""


def text_of(value: str | None) -> str:
    return "" if value is None else value


# ── Mapa de ids ───────────────────────────────────────────────────────────────


@dataclass
class IdMap:
    pb_url: str
    ids: dict[str, dict[str, str]] = field(default_factory=dict)

    @classmethod
    def load(cls, path: Path, pb_url: str) -> IdMap:
        if not path.exists():
            return cls(pb_url=pb_url)
        data = json.loads(path.read_text(encoding="utf-8"))
        if data["pb_url"] != pb_url:
            raise ValueError(
                f"O mapa {path} é de outro destino ({data['pb_url']}), não de {pb_url}."
            )
        return cls(pb_url=pb_url, ids=data["ids"])

    def id_for(self, collection: str, key: str, rng: random.Random) -> str:
        known = self.ids.setdefault(collection, {})
        if key in known:
            return known[key]
        taken = {rid for group in self.ids.values() for rid in group.values()}
        rid = new_record_id(rng)
        while rid in taken:
            rid = new_record_id(rng)
        known[key] = rid
        return rid

    def save(self, path: Path) -> None:
        payload = {"pb_url": self.pb_url, "ids": self.ids}
        path.write_text(json.dumps(payload, indent=2, sort_keys=True), encoding="utf-8")


# ── Origem ────────────────────────────────────────────────────────────────────


@dataclass(frozen=True)
class Source:
    users: list[dict[str, Any]]
    admin_ids: set[UUID]
    clubs: list[dict[str, Any]]
    invites: list[dict[str, Any]]
    members: list[dict[str, Any]]
    accesses: list[dict[str, Any]]
    terms: list[dict[str, Any]]
    causes: list[dict[str, Any]]
    activity_types: list[dict[str, Any]]
    activities: list[dict[str, Any]]
    attendances: list[dict[str, Any]]
    year_statuses: list[dict[str, Any]]


def read_source(conn: psycopg.Connection[dict[str, Any]]) -> Source:
    def rows(query: str) -> list[dict[str, Any]]:
        return list(conn.execute(query).fetchall())

    return Source(
        users=rows("select id, email, raw_user_meta_data, created_at from auth.users order by created_at, id"),
        admin_ids={r["user_id"] for r in rows("select user_id from platform_admin")},
        clubs=rows("select * from club order by created_at, id"),
        invites=rows("select * from club_invite order by created_at, code"),
        members=rows("select * from member order by created_at, id"),
        accesses=rows("select * from club_access order by created_at, id"),
        terms=rows("select * from term order by created_at, id"),
        causes=rows("select * from global_cause order by created_at, id"),
        activity_types=rows("select * from activity_type order by created_at, id"),
        activities=rows("select * from activity order by created_at, id"),
        attendances=rows("select * from attendance order by created_at, id"),
        year_statuses=rows("select * from lions_year_status order by club_id, lions_year"),
    )


# ── Plano ─────────────────────────────────────────────────────────────────────


@dataclass(frozen=True)
class Plan:
    records: dict[str, list[dict[str, Any]]]
    skipped: dict[str, list[str]]
    errors: list[str]
    cause_updates: list[dict[str, Any]]
    origins: dict[str, str] = field(default_factory=dict)
    cause_names: list[str] = field(default_factory=list)


def collection_of(stage: str) -> str:
    return stage.split(STAGE_SEPARATOR, 1)[0]


def origin_key(collection: str, rid: str) -> str:
    """Chave de `Plan.origins`; o contato do convite repete o id do convite."""
    return f"{collection}{STAGE_SEPARATOR}{rid}"


def build_plan(
    source: Source,
    ids: IdMap,
    dest_causes: dict[str, str],
    now: datetime,
    rng: random.Random,
) -> Plan:
    records: dict[str, list[dict[str, Any]]] = {stage: [] for stage in COLLECTION_ORDER}
    skipped: dict[str, list[str]] = {}
    errors: list[str] = []
    cause_updates: list[dict[str, Any]] = []
    origins: dict[str, str] = {}
    now_str = pb_datetime(now)

    def add(stage: str, rid: str, body: dict[str, Any], origin: str) -> None:
        records[stage].append({Field.ID: rid, **body})
        origins[origin_key(collection_of(stage), rid)] = origin

    def fail(origin: str, why: str) -> None:
        errors.append(f"{origin}: {why}")

    # users
    migrated: dict[UUID, str] = {}
    for user in source.users:
        origin = f"auth.users {user['id']}"
        if user["id"] in source.admin_ids:
            skipped.setdefault(Col.USERS, []).append(f"{origin}: platform_admin")
            continue
        email = user["email"] or ""
        if not email.lower().endswith(SYNTHETIC_DOMAIN):
            skipped.setdefault(Col.USERS, []).append(f"{origin}: domínio não sintético")
            continue
        login = login_of(email)
        if len(login) < MIN_PASSWORD_LENGTH:
            fail(origin, f"login com menos de {MIN_PASSWORD_LENGTH} caracteres")
            continue
        rid = ids.id_for(Col.USERS, str(user["id"]), rng)
        migrated[user["id"]] = rid
        meta = user["raw_user_meta_data"] or {}
        add(Col.USERS, rid, {
            Field.EMAIL: email,
            Field.PASSWORD: login,
            Field.PASSWORD_CONFIRM: login,
            Field.EMAIL_VISIBILITY: True,
            Field.MUST_CHANGE_PASSWORD: True,
            Field.SAW_OFFICER_NOTICE: meta.get(OFFICER_NOTICE_KEY) in (True, "true"),
        }, origin)

    def user_ref(user_id: UUID | None) -> str:
        return "" if user_id is None else migrated.get(user_id, "")

    club_ids = {c["id"] for c in source.clubs}
    club_names = {c["id"]: c["name"] for c in source.clubs}
    member_club = {m["id"]: m["club_id"] for m in source.members}
    type_club = {t["id"]: t["club_id"] for t in source.activity_types}
    activity_club = {a["id"]: a["club_id"] for a in source.activities}

    # Prova de pertencimento: convite que gerou cada acesso.
    linked_codes: set[str] = set()
    access_invite: dict[UUID, str] = {}
    for access in source.accesses:
        candidates = [
            i for i in source.invites
            if i["claimed_by"] == access["auth_user_id"]
            and i["club_id"] == access["club_id"]
            and i["role"] == access["role"]
            and i["claimed_at"] is not None
        ]
        if candidates:
            best = max(candidates, key=lambda i: i["claimed_at"])
            linked_codes.add(best["code"])
            access_invite[access["id"]] = to_record_id(best["code"])

    # club_invite (fundador) e club_invite (parceiro)
    invite_rid: dict[str, str] = {}
    founder_by_club: dict[UUID, str] = {}
    for invite in source.invites:
        origin = f"club_invite {invite['code']}"
        rid = to_record_id(invite["code"])
        if not INVITE_ID_PATTERN.match(rid):
            fail(origin, "código fora do formato")
            continue
        invite_rid[invite["code"]] = rid
        is_founder = invite["kind"] == InviteKind.FOUNDER
        revoked = invite["revoked_at"]
        orphan = (
            revoked is None
            and invite["claimed_at"] is not None
            and invite["code"] not in linked_codes
            and not (is_founder and invite["club_id"] is None)
        )
        if is_founder:
            club_ref, club_name = "", ""
            if invite["club_id"] is not None:
                founder_by_club.setdefault(invite["club_id"], rid)
        else:
            if invite["club_id"] not in club_ids:
                fail(origin, f"clube {invite['club_id']} fora do plano")
                continue
            club_ref = ids.id_for(Col.CLUB, str(invite["club_id"]), rng)
            club_name = club_names[invite["club_id"]]
        add(STAGE_INVITE_FOUNDER if is_founder else STAGE_INVITE_PARTNER, rid, {
            Field.KIND: invite["kind"],
            Field.ROLE: text_of(invite["role"]),
            Field.CLUB: club_ref,
            Field.CLUB_NAME: club_name,
            Field.NOTE: text_of(invite["note"]),
            Field.CREATED_BY: user_ref(invite["created_by"]),
            Field.EXPIRES_AT: pb_datetime(invite["expires_at"]),
            Field.REVOKED_AT: now_str if orphan else pb_datetime(revoked),
            Field.CLAIMED_AT: pb_datetime(invite["claimed_at"]),
            Field.CLAIMED_BY: user_ref(invite["claimed_by"]),
        }, origin)
        if invite["first_name"] is not None:
            add(Col.CLUB_INVITE_CONTACT, rid, {
                Field.INVITE: rid,
                Field.FIRST_NAME: text_of(invite["first_name"]),
                Field.LAST_NAME: text_of(invite["last_name"]),
                Field.WHATSAPP: text_of(invite["whatsapp"]),
            }, f"{origin} (contato)")

    # club
    for club in source.clubs:
        rid = ids.id_for(Col.CLUB, str(club["id"]), rng)
        add(Col.CLUB, rid, {
            Field.NAME: club["name"],
            Field.CITY: club["city"],
            Field.STATE: club["state"].strip(),
            Field.DIVISION: club["division"],
            Field.DISTRICT: club["district"],
            Field.CNPJ: club["cnpj"].strip(),
            Field.ADDRESS: club["address"],
            Field.PRESIDENT_NAME: club["president_name"],
            Field.PRESIDENT_WHATSAPP: club["president_whatsapp"],
            Field.SECRETARY_NAME: club["secretary_name"],
            Field.SECRETARY_WHATSAPP: club["secretary_whatsapp"],
            Field.SLUG: club["slug"],
            Field.BLOCKED_AT: pb_datetime(club["blocked_at"]),
            Field.FOUNDER_INVITE: founder_by_club.get(club["id"], ""),
        }, f"club {club['id']}")

    def club_ref(origin: str, club_id: UUID) -> str | None:
        if club_id not in club_ids:
            fail(origin, f"clube {club_id} fora do plano")
            return None
        return ids.id_for(Col.CLUB, str(club_id), rng)

    def member_ref(origin: str, member_id: UUID, club_id: UUID) -> str | None:
        if member_id not in member_club:
            fail(origin, f"associado {member_id} fora do plano")
            return None
        if member_club[member_id] != club_id:
            fail(origin, f"associado {member_id} é de outro clube")
            return None
        return ids.id_for(Col.MEMBER, str(member_id), rng)

    # member
    for member in source.members:
        origin = f"member {member['id']}"
        club = club_ref(origin, member["club_id"])
        if club is None:
            continue
        add(Col.MEMBER, ids.id_for(Col.MEMBER, str(member["id"]), rng), {
            Field.CLUB: club,
            Field.FIRST_NAME: member["first_name"],
            Field.LAST_NAME: member["last_name"],
            Field.ACTIVE: bool(member["active"]),
        }, origin)

    # club_access
    for access in source.accesses:
        origin = f"club_access {access['id']}"
        if access["auth_user_id"] not in migrated:
            fail(origin, f"dono {access['auth_user_id']} é conta que não migra")
            continue
        club = club_ref(origin, access["club_id"])
        member = member_ref(origin, access["member_id"], access["club_id"])
        if club is None or member is None:
            continue
        add(Col.CLUB_ACCESS, ids.id_for(Col.CLUB_ACCESS, str(access["id"]), rng), {
            Field.CLUB: club,
            Field.ROLE: access["role"],
            Field.MEMBER: member,
            Field.USER: migrated[access["auth_user_id"]],
            Field.INVITE: access_invite.get(access["id"], ""),
            Field.CREATED_BY: user_ref(access["created_by"]),
        }, origin)

    # term
    for term in source.terms:
        origin = f"term {term['id']}"
        club = club_ref(origin, term["club_id"])
        member = member_ref(origin, term["member_id"], term["club_id"])
        if club is None or member is None:
            continue
        add(Col.TERM, ids.id_for(Col.TERM, str(term["id"]), rng), {
            Field.CLUB: club,
            Field.LIONS_YEAR: term["lions_year"],
            Field.ROLE: term["role"],
            Field.MEMBER: member,
        }, origin)

    # global_cause
    cause_ids: dict[UUID, str] = {}
    for cause in source.causes:
        origin = f"global_cause {cause['id']}"
        archived = pb_datetime(cause["archived_at"])
        if cause["name"] in dest_causes:
            rid = dest_causes[cause["name"]]
            cause_ids[cause["id"]] = rid
            if archived:
                cause_updates.append({Field.ID: rid, Field.ARCHIVED_AT: archived})
            continue
        rid = ids.id_for(Col.GLOBAL_CAUSE, str(cause["id"]), rng)
        cause_ids[cause["id"]] = rid
        add(Col.GLOBAL_CAUSE, rid, {Field.NAME: cause["name"], Field.ARCHIVED_AT: archived}, origin)

    # activity_type
    for atype in source.activity_types:
        origin = f"activity_type {atype['id']}"
        club = club_ref(origin, atype["club_id"])
        if club is None:
            continue
        add(Col.ACTIVITY_TYPE, ids.id_for(Col.ACTIVITY_TYPE, str(atype["id"]), rng), {
            Field.CLUB: club,
            Field.NAME: atype["name"],
            Field.DESCRIPTION: text_of(atype["description"]),
            Field.DEFAULT_POINTS: atype["default_points"],
            Field.ARCHIVED_AT: pb_datetime(atype["archived_at"]),
        }, origin)

    # activity
    for activity in source.activities:
        origin = f"activity {activity['id']}"
        club = club_ref(origin, activity["club_id"])
        if club is None:
            continue
        if type_club.get(activity["activity_type_id"]) != activity["club_id"]:
            fail(origin, f"tipo {activity['activity_type_id']} fora do plano ou de outro clube")
            continue
        cause_id = activity["global_cause_id"]
        if cause_id is not None and cause_id not in cause_ids:
            fail(origin, f"causa {cause_id} fora do plano")
            continue
        add(Col.ACTIVITY, ids.id_for(Col.ACTIVITY, str(activity["id"]), rng), {
            Field.CLUB: club,
            Field.ACTIVITY_TYPE: ids.id_for(Col.ACTIVITY_TYPE, str(activity["activity_type_id"]), rng),
            Field.NAME: activity["name"],
            Field.DATE: pb_date(activity["date"]),
            Field.LIONS_YEAR: activity["lions_year"],
            Field.POINTS: activity["points"],
            Field.NOTE: text_of(activity["note"]),
            Field.GLOBAL_CAUSE: "" if cause_id is None else cause_ids[cause_id],
            Field.CANCELED_AT: pb_datetime(activity["canceled_at"]),
            Field.CANCELED_BY: user_ref(activity["canceled_by"]),
            Field.CREATED_BY: user_ref(activity["created_by"]),
        }, origin)

    # attendance
    for attendance in source.attendances:
        origin = f"attendance {attendance['id']}"
        club = club_ref(origin, attendance["club_id"])
        member = member_ref(origin, attendance["member_id"], attendance["club_id"])
        if activity_club.get(attendance["activity_id"]) != attendance["club_id"]:
            fail(origin, f"atividade {attendance['activity_id']} fora do plano ou de outro clube")
            continue
        if club is None or member is None:
            continue
        add(Col.ATTENDANCE, ids.id_for(Col.ATTENDANCE, str(attendance["id"]), rng), {
            Field.CLUB: club,
            Field.ACTIVITY: ids.id_for(Col.ACTIVITY, str(attendance["activity_id"]), rng),
            Field.MEMBER: member,
        }, origin)

    # lions_year_status
    for status in source.year_statuses:
        key = f"{status['club_id']}:{status['lions_year']}"
        origin = f"lions_year_status {key}"
        club = club_ref(origin, status["club_id"])
        if club is None:
            continue
        add(Col.LIONS_YEAR_STATUS, ids.id_for(Col.LIONS_YEAR_STATUS, key, rng), {
            Field.CLUB: club,
            Field.LIONS_YEAR: status["lions_year"],
            Field.CLOSED_AT: pb_datetime(status["closed_at"]),
            Field.CLOSED_BY: user_ref(status["closed_by"]),
            Field.REOPENED_AT: pb_datetime(status["reopened_at"]),
        }, origin)

    return Plan(
        records=records,
        skipped=skipped,
        errors=errors,
        cause_updates=cause_updates,
        origins=origins,
        cause_names=[c["name"] for c in source.causes],
    )


# ── Destino ───────────────────────────────────────────────────────────────────


class PocketBaseAdmin:
    def __init__(self, base_url: str, client: httpx.Client) -> None:
        self._base = base_url.rstrip("/")
        self._client = client

    def authenticate(self, email: str, password: str) -> None:
        response = self._client.post(
            f"{self._base}/api/collections/{Col.SUPERUSERS}/auth-with-password",
            json={"identity": email, "password": password},
        )
        response.raise_for_status()
        self._client.headers["Authorization"] = response.json()["token"]

    def _request(self, method: str, path: str, **kwargs: Any) -> httpx.Response:
        for attempt in range(MAX_RETRIES + 1):
            response = self._client.request(method, f"{self._base}{path}", **kwargs)
            if response.status_code != HTTP_TOO_MANY_REQUESTS:
                return response
            if attempt < MAX_RETRIES:
                time.sleep(2**attempt)
        raise WriteFailed("Limite de pedidos do PocketBase esgotou as tentativas.")

    def missing_collections(self, names: Iterable[str]) -> list[str]:
        missing: list[str] = []
        for name in names:
            response = self._request("GET", f"/api/collections/{name}")
            if response.status_code == HTTP_NOT_FOUND:
                missing.append(name)
            else:
                response.raise_for_status()
        return missing

    def batch_settings(self) -> tuple[bool, int]:
        response = self._request("GET", "/api/settings")
        response.raise_for_status()
        batch = response.json()["batch"]
        return bool(batch["enabled"]), int(batch["maxRequests"])

    def existing_ids(self, collection: str) -> set[str]:
        found: set[str] = set()
        page = 1
        while True:
            response = self._request(
                "GET",
                f"/api/collections/{collection}/records",
                params={"fields": "id", "perPage": PAGE_SIZE, "page": page, "skipTotal": 1},
            )
            response.raise_for_status()
            items = response.json()["items"]
            if not items:
                return found
            found.update(item["id"] for item in items)
            page += 1

    def count(self, collection: str) -> int:
        response = self._request(
            "GET", f"/api/collections/{collection}/records", params={"perPage": 1}
        )
        response.raise_for_status()
        return int(response.json()["totalItems"])

    def causes(self) -> dict[str, str]:
        response = self._request(
            "GET",
            f"/api/collections/{Col.GLOBAL_CAUSE}/records",
            params={"perPage": PAGE_SIZE, "fields": "id,name"},
        )
        response.raise_for_status()
        return {item[Field.NAME]: item[Field.ID] for item in response.json()["items"]}

    def batch(self, requests: list[dict[str, Any]]) -> None:
        response = self._request("POST", "/api/batch", json={"requests": requests})
        if response.is_success:
            return
        raise WriteFailed(response.text)


def _report_batch_error(raw: str, origins: list[str]) -> None:
    print("✗ O PocketBase recusou o lote.", file=sys.stderr)
    try:
        nested = json.loads(raw).get("data", {}).get("requests", {})
    except json.JSONDecodeError:
        nested = {}
    if not nested:
        print(f"  {raw}", file=sys.stderr)
        return
    for index, detail in nested.items():
        origin = origins[int(index)] if int(index) < len(origins) else "?"
        print(f"  {origin}: {json.dumps(detail.get('response', detail), ensure_ascii=False)}", file=sys.stderr)


def apply_plan(plan: Plan, pb: PocketBaseAdmin, ids: IdMap, map_path: Path) -> None:
    existing: dict[str, set[str]] = {}
    for stage in COLLECTION_ORDER:
        collection = collection_of(stage)
        records = plan.records[stage]
        if not records:
            continue
        if collection not in existing:
            existing[collection] = pb.existing_ids(collection)
        pending = [r for r in records if r[Field.ID] not in existing[collection]]
        size = USERS_BATCH_SIZE if collection == Col.USERS else BATCH_SIZE
        for start in range(0, len(pending), size):
            chunk = pending[start:start + size]
            requests = [
                {"method": "POST", "url": f"/api/collections/{collection}/records", "body": body}
                for body in chunk
            ]
            try:
                pb.batch(requests)
            except WriteFailed as error:
                _report_batch_error(str(error), [plan.origins[origin_key(collection, b[Field.ID])] for b in chunk])
                raise
            ids.save(map_path)
            print(f"  {collection}: +{len(chunk)}")
    for start in range(0, len(plan.cause_updates), BATCH_SIZE):
        chunk = plan.cause_updates[start:start + BATCH_SIZE]
        requests = [
            {
                "method": "PATCH",
                "url": f"/api/collections/{Col.GLOBAL_CAUSE}/records/{update[Field.ID]}",
                "body": {Field.ARCHIVED_AT: update[Field.ARCHIVED_AT]},
            }
            for update in chunk
        ]
        try:
            pb.batch(requests)
        except WriteFailed as error:
            _report_batch_error(str(error), [f"global_cause {u[Field.ID]}" for u in chunk])
            raise
        ids.save(map_path)


def planned_counts(plan: Plan) -> dict[str, int]:
    counts: dict[str, int] = {}
    for stage, records in plan.records.items():
        collection = collection_of(stage)
        counts[collection] = counts.get(collection, 0) + len(records)
    return counts


def compare_counts(plan: Plan, pb: PocketBaseAdmin) -> list[str]:
    problems: list[str] = []
    for collection, expected in planned_counts(plan).items():
        if collection == Col.GLOBAL_CAUSE:
            continue
        actual = pb.count(collection)
        if actual != expected:
            problems.append(f"{collection}: plano {expected} × destino {actual}")
    dest_names = set(pb.causes())
    for name in plan.cause_names:
        if name not in dest_names:
            problems.append(f"{Col.GLOBAL_CAUSE}: '{name}' não existe no destino")
    return problems


# ── Programa ──────────────────────────────────────────────────────────────────


def _print_table(plan: Plan, existing: dict[str, int]) -> None:
    print(f"{'coleção':<24}{'origem':>8}{'a criar':>9}{'no destino':>12}{'ignorados':>11}")
    for collection, planned in planned_counts(plan).items():
        skipped = len(plan.skipped.get(collection, []))
        found = existing.get(collection, 0)
        to_create = planned - min(found, planned)
        print(f"{collection:<24}{planned + skipped:>8}{to_create:>9}{found:>12}{skipped:>11}")
    for collection, reasons in plan.skipped.items():
        for reason in reasons:
            print(f"  ignorado ({collection}): {reason}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Copia os dados do Postgres de origem para o PocketBase.")
    parser.add_argument("--apply", action="store_true", help="grava no destino (sem isso, só simula)")
    parser.add_argument("--map", default=DEFAULT_MAP_PATH, help="arquivo do mapa de ids")
    parser.add_argument("--allow-remote", default="", help="host do destino remoto, para confirmar")
    args = parser.parse_args(argv)

    required = (*Env.PG, Env.PB_URL, Env.PB_SUPERUSER_EMAIL, Env.PB_SUPERUSER_PASSWORD)
    missing = [name for name in required if not os.environ.get(name)]
    if missing:
        print(f"✗ Falta definir: {', '.join(missing)}", file=sys.stderr)
        return ExitCode.USAGE
    pb_url = os.environ[Env.PB_URL]
    if not is_local_host(pb_url) and args.allow_remote != host_of(pb_url):
        print(
            f"✗ O destino {host_of(pb_url)} não é local. Confirme com --allow-remote {host_of(pb_url)}.",
            file=sys.stderr,
        )
        return ExitCode.USAGE

    print(f"── origem: {os.environ[Env.PGHOST]}:{os.environ[Env.PGPORT]}/{os.environ[Env.PGDATABASE]}")
    print(f"── destino: {pb_url}")
    print(f"── modo: {'APPLY' if args.apply else 'dry-run'}")

    map_path = Path(args.map)
    with httpx.Client(timeout=HTTP_TIMEOUT) as client:
        pb = PocketBaseAdmin(pb_url, client)
        try:
            pb.authenticate(os.environ[Env.PB_SUPERUSER_EMAIL], os.environ[Env.PB_SUPERUSER_PASSWORD])
        except httpx.HTTPError as error:
            print(f"✗ Não foi possível entrar como superuser: {error}", file=sys.stderr)
            return ExitCode.USAGE

        collections = list(dict.fromkeys(collection_of(s) for s in COLLECTION_ORDER))
        absent = pb.missing_collections(collections)
        if absent:
            print(f"✗ Rode antes as migrations do PocketBase. Faltam: {', '.join(absent)}", file=sys.stderr)
            return ExitCode.PRECHECK
        enabled, max_requests = pb.batch_settings()
        if not enabled or max_requests < BATCH_SIZE:
            print(f"✗ O batch do PocketBase precisa estar ligado com pelo menos {BATCH_SIZE} pedidos.", file=sys.stderr)
            return ExitCode.PRECHECK
        if not map_path.exists():
            filled = [c for c in collections if c != Col.GLOBAL_CAUSE and pb.count(c) > 0]
            if filled:
                print(f"✗ Destino não está vazio ({', '.join(filled)}) e não há mapa de ids.", file=sys.stderr)
                return ExitCode.PRECHECK
        try:
            ids = IdMap.load(map_path, pb_url)
        except ValueError as error:
            print(f"✗ {error}", file=sys.stderr)
            return ExitCode.PRECHECK

        with psycopg.connect(row_factory=dict_row) as conn:
            conn.isolation_level = psycopg.IsolationLevel.REPEATABLE_READ
            conn.read_only = True
            source = read_source(conn)

        plan = build_plan(source, ids, pb.causes(), datetime.now(UTC), random.SystemRandom())
        if plan.errors:
            print("✗ Dados da origem que não dá para copiar:", file=sys.stderr)
            for line in plan.errors:
                print(f"  {line}", file=sys.stderr)
            return ExitCode.PRECHECK

        existing: dict[str, int] = {}
        for collection in planned_counts(plan):
            if collection == Col.GLOBAL_CAUSE:
                continue
            wanted = {r[Field.ID] for s, rs in plan.records.items() if collection_of(s) == collection for r in rs}
            existing[collection] = len(wanted & pb.existing_ids(collection))
        _print_table(plan, existing)
        if not args.apply:
            print("Simulação concluída. Nada foi gravado. Use --apply para gravar.")
            return ExitCode.OK

        try:
            apply_plan(plan, pb, ids, map_path)
        except (WriteFailed, httpx.HTTPError) as error:
            print(f"✗ Escrita interrompida: {error}", file=sys.stderr)
            return ExitCode.WRITE_FAILED

        problems = compare_counts(plan, pb)
        if problems:
            print("✗ Contagens diferentes:", file=sys.stderr)
            for line in problems:
                print(f"  {line}", file=sys.stderr)
            return ExitCode.COUNT_MISMATCH
    print("✓ Cópia concluída; contagens conferem.")
    return ExitCode.OK


if __name__ == "__main__":
    sys.exit(main())
