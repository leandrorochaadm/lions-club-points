#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["pytest", "httpx", "psycopg[binary]"]
# ///
"""Testes das conversões e do `build_plan` do script de cópia de dados.

Não usam Postgres nem PocketBase: a origem é montada em memória.
Rodar: uv run tool/test_migrate_postgres_to_pocketbase.py
"""

from __future__ import annotations

import random
import sys
from datetime import UTC, date, datetime, timedelta, timezone
from pathlib import Path
from typing import Any
from uuid import UUID, uuid4

import pytest

sys.path.insert(0, str(Path(__file__).parent))

import migrate_postgres_to_pocketbase as m  # noqa: E402

NOW = datetime(2026, 10, 21, 15, tzinfo=UTC)
MIGRATED_EMAIL = "69999990001@clube.invalid"
CLUB_A = uuid4()
MEMBER_A = uuid4()
USER_A = uuid4()


def _rng() -> random.Random:
    return random.Random(1)


def _ids() -> m.IdMap:
    return m.IdMap(pb_url="http://127.0.0.1:8090")


def _user(user_id: UUID = USER_A, email: str = MIGRATED_EMAIL, meta: dict[str, Any] | None = None) -> dict[str, Any]:
    return {"id": user_id, "email": email, "raw_user_meta_data": meta, "created_at": NOW}


def _club(club_id: UUID = CLUB_A) -> dict[str, Any]:
    return {
        "id": club_id, "name": "Modelo", "city": "Cidade", "state": "RO", "division": "A",
        "district": "LD-4", "cnpj": "11222333000181", "address": "Rua 1",
        "president_name": "Maria", "president_whatsapp": "1", "secretary_name": "Carlos",
        "secretary_whatsapp": "2", "slug": "modelo", "blocked_at": None,
    }


def _member(member_id: UUID = MEMBER_A, club_id: UUID = CLUB_A, active: bool = True) -> dict[str, Any]:
    return {"id": member_id, "club_id": club_id, "first_name": "Maria", "last_name": "Silva", "active": active}


def _invite(code: str, **over: Any) -> dict[str, Any]:
    base: dict[str, Any] = {
        "code": code, "kind": "partner", "role": "secretary", "club_id": CLUB_A, "note": None,
        "created_by": None, "expires_at": None, "revoked_at": None, "claimed_at": None,
        "claimed_by": None, "first_name": None, "last_name": None, "whatsapp": None,
    }
    return {**base, **over}


def _access(user_id: UUID = USER_A, role: str = "secretary") -> dict[str, Any]:
    return {
        "id": uuid4(), "club_id": CLUB_A, "role": role, "member_id": MEMBER_A,
        "auth_user_id": user_id, "created_by": None,
    }


def _source(**over: Any) -> m.Source:
    base: dict[str, Any] = {
        "users": [], "admin_ids": set(), "clubs": [_club()], "invites": [], "members": [_member()],
        "accesses": [], "terms": [], "causes": [], "activity_types": [], "activities": [],
        "attendances": [], "year_statuses": [],
    }
    return m.Source(**{**base, **over})


def _plan(source: m.Source, dest_causes: dict[str, str] | None = None, ids: m.IdMap | None = None) -> m.Plan:
    return m.build_plan(source, ids or _ids(), dest_causes or {}, NOW, _rng())


def _all(plan: m.Plan, collection: str) -> list[dict[str, Any]]:
    return [r for s, rs in plan.records.items() if m.collection_of(s) == collection for r in rs]


def test_to_record_id() -> None:
    for raw in ("LIONS-AB23CD", " lions-ab23cd ", "AB23CD"):
        assert m.to_record_id(raw) == "ab23cd"


def test_new_record_id() -> None:
    rid = m.new_record_id(_rng())
    assert len(rid) == 15 and rid.isalnum() and rid == rid.lower()
    assert m.new_record_id(random.Random(7)) == m.new_record_id(random.Random(7))


def test_id_map(tmp_path: Path) -> None:
    ids = _ids()
    first = ids.id_for("club", "k", _rng())
    assert ids.id_for("club", "k", _rng()) == first
    path = tmp_path / "map.json"
    ids.save(path)
    assert m.IdMap.load(path, ids.pb_url).id_for("club", "k", _rng()) == first
    with pytest.raises(ValueError):
        m.IdMap.load(path, "http://outro:8090")


def test_pb_date_and_datetime() -> None:
    assert m.pb_date(date(2026, 7, 1)) == "2026-07-01 00:00:00.000Z"
    local = datetime(2026, 7, 1, 21, 30, tzinfo=timezone(timedelta(hours=-3)))
    assert m.pb_datetime(local) == "2026-07-02 00:30:00.000Z"
    assert m.pb_datetime(None) == ""
    with pytest.raises(ValueError):
        m.pb_datetime(datetime(2026, 7, 1))


def test_is_local_host() -> None:
    for url in ("http://127.0.0.1:8090", "http://localhost:1", "http://[::1]:8090", "[::1]"):
        assert m.is_local_host(url)
    assert not m.is_local_host("https://x-api.exemplo.com")


def test_platform_admin_skipped() -> None:
    plan = _plan(_source(users=[_user()], admin_ids={USER_A}))
    assert _all(plan, "users") == []
    assert plan.skipped["users"] and MIGRATED_EMAIL not in plan.skipped["users"][0]


def test_other_domain_skipped() -> None:
    plan = _plan(_source(users=[_user(email="fulano@exemplo.com")]))
    assert _all(plan, "users") == [] and plan.skipped["users"] and not plan.errors
    assert "fulano@exemplo.com" not in plan.skipped["users"][0]


def test_other_domain_owning_access_is_error() -> None:
    plan = _plan(_source(users=[_user(email="fulano@exemplo.com")], accesses=[_access()]))
    assert plan.errors


def test_regular_user() -> None:
    user = _all(_plan(_source(users=[_user()])), "users")[0]
    assert user["password"] == user["passwordConfirm"] == "69999990001"
    assert user["must_change_password"] is True and user["emailVisibility"] is True


def test_officer_notice() -> None:
    seen = _all(_plan(_source(users=[_user(meta={"aviso_dirigente_lido": True})])), "users")[0]
    unseen = _all(_plan(_source(users=[_user()])), "users")[0]
    assert seen["saw_officer_notice"] is True and unseen["saw_officer_notice"] is False


def test_short_login_is_error() -> None:
    assert _plan(_source(users=[_user(email="12345@clube.invalid")])).errors


def test_founder_with_club() -> None:
    inv = _invite("LIONS-FNDA23", kind="founder", role="president")
    plan = _plan(_source(invites=[inv]))
    invite = plan.records[m.STAGE_INVITE_FOUNDER][0]
    assert _all(plan, "club")[0]["founder_invite"] == invite["id"] == "fnda23"
    assert invite["club"] == "" and invite["club_name"] == ""


def test_partner() -> None:
    plan = _plan(_source(invites=[_invite("LIONS-PRTA45")]))
    invite = plan.records[m.STAGE_INVITE_PARTNER][0]
    assert invite["club"] == _all(plan, "club")[0]["id"] and invite["club_name"] == "Modelo"


def _claimed(code: str, when: datetime, **over: Any) -> dict[str, Any]:
    return _invite(code, claimed_by=USER_A, claimed_at=when, **over)


def test_access_links_invite() -> None:
    src = _source(users=[_user()], invites=[_claimed("LIONS-PRTA45", NOW)], accesses=[_access()])
    assert _all(_plan(src), "club_access")[0]["invite"] == "prta45"


def test_two_candidates_latest_wins() -> None:
    older = _claimed("LIONS-PRTA45", NOW - timedelta(days=2))
    newer = _claimed("LIONS-PRTB67", NOW)
    plan = _plan(_source(users=[_user()], invites=[older, newer], accesses=[_access()]))
    assert _all(plan, "club_access")[0]["invite"] == "prtb67"
    by_id = {r["id"]: r for r in plan.records[m.STAGE_INVITE_PARTNER]}
    assert by_id["prta45"]["revoked_at"] == m.pb_datetime(NOW) and by_id["prtb67"]["revoked_at"] == ""


def test_orphan_claimed_invite_revoked() -> None:
    plan = _plan(_source(users=[_user()], invites=[_claimed("LIONS-PRTA45", NOW)]))
    assert plan.records[m.STAGE_INVITE_PARTNER][0]["revoked_at"] == m.pb_datetime(NOW)


def test_founder_without_club_not_revoked() -> None:
    inv = _claimed("LIONS-FNDP23", NOW, kind="founder", club_id=None)
    plan = _plan(_source(users=[_user()], invites=[inv]))
    assert plan.records[m.STAGE_INVITE_FOUNDER][0]["revoked_at"] == ""


def test_already_revoked_keeps_original() -> None:
    original = NOW - timedelta(days=9)
    plan = _plan(_source(invites=[_invite("LIONS-RVKB45", revoked_at=original, claimed_at=original)]))
    assert plan.records[m.STAGE_INVITE_PARTNER][0]["revoked_at"] == m.pb_datetime(original)


def test_contact() -> None:
    with_contact = _invite("LIONS-PRTA45", first_name="Ana", last_name="Costa", whatsapp="1")
    plan = _plan(_source(invites=[with_contact, _invite("LIONS-PRTB67")]))
    contacts = _all(plan, "club_invite_contact")
    assert len(contacts) == 1 and contacts[0]["id"] == contacts[0]["invite"] == "prta45"


def test_by_fields_of_missing_users_are_blank() -> None:
    admin = uuid4()
    inv = _invite("LIONS-PRTA45", created_by=admin, claimed_by=admin, claimed_at=NOW)
    plan = _plan(_source(users=[_user(admin, "admin@exemplo.com")], admin_ids={admin}, invites=[inv]))
    invite = plan.records[m.STAGE_INVITE_PARTNER][0]
    assert invite["created_by"] == "" and invite["claimed_by"] == ""


def test_inactive_member_explicit() -> None:
    member = _all(_plan(_source(members=[_member(active=False)])), "member")[0]
    assert member["active"] is False


def _type(club_id: UUID = CLUB_A) -> dict[str, Any]:
    return {
        "id": uuid4(), "club_id": club_id, "name": "T", "description": None,
        "default_points": 10, "archived_at": None,
    }


def _activity(type_id: UUID, **over: Any) -> dict[str, Any]:
    base: dict[str, Any] = {
        "id": uuid4(), "club_id": CLUB_A, "activity_type_id": type_id, "name": "Reunião",
        "date": date(2026, 6, 30), "lions_year": 2025, "points": 10, "note": None,
        "global_cause_id": None, "canceled_at": None, "canceled_by": None, "created_by": None,
    }
    return {**base, **over}


def test_activity() -> None:
    atype, cause_id = _type(), uuid4()
    cause = {"id": cause_id, "name": "Visão", "archived_at": None}
    src = _source(causes=[cause], activity_types=[atype],
                  activities=[_activity(atype["id"], global_cause_id=cause_id)])
    plan = _plan(src, {"Visão": "causaaaaaaaaaaa"})
    activity = _all(plan, "activity")[0]
    assert activity["lions_year"] == 2025 and activity["date"] == "2026-06-30 00:00:00.000Z"
    assert activity["note"] == "" and activity["global_cause"] == "causaaaaaaaaaaa"


def test_causes() -> None:
    seeded = {"id": uuid4(), "name": "Visão", "archived_at": None}
    new = {"id": uuid4(), "name": "Nova", "archived_at": None}
    archived = {"id": uuid4(), "name": "Fome", "archived_at": NOW}
    plan = _plan(_source(causes=[seeded, new, archived]), {"Visão": "v" * 15, "Fome": "f" * 15})
    assert [r["name"] for r in _all(plan, "global_cause")] == ["Nova"]
    assert plan.cause_updates == [{"id": "f" * 15, "archived_at": m.pb_datetime(NOW)}]


def test_reopened_year_status() -> None:
    status = {"club_id": CLUB_A, "lions_year": 2025, "closed_at": None, "closed_by": None, "reopened_at": NOW}
    ids = _ids()
    plan = _plan(_source(year_statuses=[status]), ids=ids)
    record = _all(plan, "lions_year_status")[0]
    assert record["closed_at"] == "" and record["reopened_at"] == m.pb_datetime(NOW)
    assert f"{CLUB_A}:2025" in ids.ids["lions_year_status"]


def test_orphan_relation_is_error() -> None:
    atype = _type()
    activity = _activity(atype["id"])
    attendance = {"id": uuid4(), "club_id": CLUB_A, "activity_id": activity["id"], "member_id": uuid4()}
    plan = _plan(_source(activity_types=[atype], activities=[activity], attendances=[attendance]))
    assert plan.errors and "attendance" in plan.errors[0]


def test_stage_order() -> None:
    src = _source(invites=[_invite("LIONS-FNDA23", kind="founder"), _invite("LIONS-PRTA45")])
    keys = list(_plan(src).records)
    assert keys == list(m.COLLECTION_ORDER)
    assert keys.index(m.STAGE_INVITE_FOUNDER) < keys.index("club") < keys.index(m.STAGE_INVITE_PARTNER)


def test_bad_invite_code() -> None:
    assert _plan(_source(invites=[_invite("LIONS-AB")])).errors


def test_no_forbidden_words() -> None:
    forbidden = ("supa" + "base", "post" + "grest", "go" + "true", "rp" + "c(")
    here = Path(__file__).parent
    for name in ("migrate_postgres_to_pocketbase.py", "test_migrate_postgres_to_pocketbase.py",
                 "fixtures/migration_rehearsal.sql"):
        text = (here / name).read_text(encoding="utf-8").lower()
        assert not [w for w in forbidden if w in text], name


if __name__ == "__main__":
    raise SystemExit(pytest.main([__file__, "-q"]))
