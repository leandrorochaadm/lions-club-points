#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["httpx>=0.27"]
# ///
"""Testa a autorização do PocketBase por HTTP, num servidor descartável.

    uv run tool/pb_permissions_test.py
    uv run tool/pb_permissions_test.py --keep-data      # não apaga a pasta temporária

Substitui `supabase/test/rls_test.sql`. O teste sobe um PocketBase novo (pasta
temporária, porta livre, `migrate up` com as migrations do repositório) e:

1. prova que o e-mail sintético `<dígitos>@clube.invalid` e a senha de 6
   caracteres são aceitos;
2. prova que cada sub-request de um batch enxerga o que os anteriores gravaram
   (cadastro do clube e aceite de convite), e que um batch com falha não grava nada;
3. prova o isolamento: anônimo, conta logada sem clube, clube A × clube B
   (inclusive relações e troca de clube) e superuser.

Toda recusa tem um controle positivo ao lado (mesmo formato de corpo, referência
do próprio clube) e, nas escritas, a conferência do superuser de que nada mudou.

Nunca toca um servidor existente: o binário é só o de `.pocketbase/`, e os dados
ficam numa pasta temporária apagada no fim.

Códigos de saída:
    0  tudo certo
    1  alguma verificação falhou
    2  ambiente (binário ausente, migration ou servidor que não sobe)
    4  o batch não enxerga as escritas anteriores (parar e relatar)
    5  o PocketBase recusou o e-mail sintético
"""

from __future__ import annotations

import argparse
import itertools
import secrets
import shutil
import socket
import string
import subprocess
import sys
import tempfile
import time
from collections.abc import Callable
from dataclasses import dataclass, field, replace
from datetime import UTC, datetime, timedelta
from enum import IntEnum, StrEnum
from pathlib import Path
from typing import Any

import httpx

ROOT = Path(__file__).resolve().parent.parent
PASSWORD = '123456'
EMAIL_DOMAIN = 'clube.invalid'
CURRENT_YEAR = 2026  # julho/2026 → junho/2027
PAST_YEAR = 2025
OLD_YEAR = 2024
ACTIVITY_DATE = '2026-08-15 00:00:00.000Z'
TYPE_COUNT = 11
BACKOFF_SECONDS = (1, 2, 4, 8, 16, 32)
REQUEST_TIMEOUT = 15.0
HEALTH_TIMEOUT = 20.0
SERVER_LOG: Path | None = None
UNIQUE_CODES: frozenset[str] = frozenset({'validation_not_unique'})
PK_CODES: frozenset[str] = frozenset({
    'validation_not_unique', 'validation_pk_not_unique', 'validation_invalid_or_existing_id',
})
RESET_PASSWORD = 'novasenha1'
CHANGED_PASSWORD = 'outra1234'


class Exit(IntEnum):
    OK = 0
    FAILED = 1
    ENVIRONMENT = 2
    BATCH_BLIND = 4
    EMAIL_REJECTED = 5


class Collection(StrEnum):
    USERS = 'users'
    CLUB = 'club'
    CLUB_INVITE = 'club_invite'
    CLUB_INVITE_CONTACT = 'club_invite_contact'
    MEMBER = 'member'
    CLUB_ACCESS = 'club_access'
    TERM = 'term'
    GLOBAL_CAUSE = 'global_cause'
    ACTIVITY_TYPE = 'activity_type'
    ACTIVITY = 'activity'
    ATTENDANCE = 'attendance'
    LIONS_YEAR_STATUS = 'lions_year_status'
    PUBLIC_CLUB = 'public_club'
    PUBLIC_YEAR = 'public_year'
    SUPERUSERS = '_superusers'


class Op(StrEnum):
    LIST = 'list'
    VIEW = 'view'
    CREATE = 'create'
    UPDATE = 'update'
    DELETE = 'delete'


class Role(StrEnum):
    PRESIDENT = 'president'
    SECRETARY = 'secretary'

    @property
    def opposite(self) -> Role:
        return Role.SECRETARY if self is Role.PRESIDENT else Role.PRESIDENT


class InviteKind(StrEnum):
    FOUNDER = 'founder'
    PARTNER = 'partner'


PUBLIC_COLLECTIONS = (Collection.PUBLIC_CLUB, Collection.PUBLIC_YEAR)


def record_id() -> str:
    alphabet = string.ascii_lowercase + string.digits
    return ''.join(secrets.choice(alphabet) for _ in range(15))


def invite_id() -> str:
    alphabet = string.ascii_lowercase + string.digits
    return ''.join(secrets.choice(alphabet) for _ in range(6))


def digits(size: int) -> str:
    return ''.join(secrets.choice(string.digits) for _ in range(size))


def pb_date(moment: datetime) -> str:
    utc = moment.astimezone(UTC)
    return utc.strftime('%Y-%m-%d %H:%M:%S.') + f'{utc.microsecond // 1000:03d}Z'


_TICKS = itertools.count(1)


def now() -> str:
    """Instante atual; cada chamada soma 1 ms para nunca repetir um valor."""
    return pb_date(datetime.now(UTC) + timedelta(milliseconds=next(_TICKS)))


def in_days(days: int) -> str:
    return pb_date(datetime.now(UTC) + timedelta(days=days))


def unique_name() -> str:
    return f'Nome {record_id()}'


@dataclass(frozen=True)
class Response:
    status: int
    body: Any
    request: str = ''

    def describe(self) -> str:
        text = str(self.body)
        if len(text) > 700:
            text = text[:700] + '…'
        return f'{self.request} → {self.status} {text}'

    @property
    def data(self) -> Any:
        return self.body.get('data') if isinstance(self.body, dict) else None

    @property
    def total(self) -> int | None:
        return self.body.get('totalItems') if isinstance(self.body, dict) else None


@dataclass(frozen=True)
class BatchOp:
    method: str
    url: str
    body: dict[str, Any] | None = None


def batch_failure(response: Response) -> tuple[int, Response] | None:
    """Índice e resposta do sub-request que falhou (`data.requests` lista ou objeto)."""
    data = response.data
    requests = data.get('requests') if isinstance(data, dict) else None
    entries: dict[int, Any] = {}
    if isinstance(requests, list):
        entries = {index: entry for index, entry in enumerate(requests) if entry}
    elif isinstance(requests, dict):
        entries = {int(key): entry for key, entry in requests.items() if str(key).isdigit()}
    if not entries:
        return None
    index = min(entries)
    entry = entries[index] if isinstance(entries[index], dict) else {}
    inner = entry.get('response') if isinstance(entry.get('response'), dict) else {}
    return index, Response(inner.get('status', 0), inner, f'{response.request} [sub-request {index}]')


def unique_fields(body: Any, codes: frozenset[str] = UNIQUE_CODES) -> set[str]:
    """Campos de `data` cujo código de erro é de unicidade."""
    data = body.get('data') if isinstance(body, dict) else None
    if not isinstance(data, dict):
        return set()
    return {
        name for name, error in data.items()
        if isinstance(error, dict) and error.get('code') in codes
    }


def password_works(base_url: str, email: str, password: str) -> bool:
    return Pb(base_url).auth(Collection.USERS, email, password).status == 200


def record_url(collection: Collection, record: str | None = None) -> str:
    base = f'/api/collections/{collection}/records'
    return f'{base}/{record}' if record else base


def environment_failure(message: str) -> None:
    print(message)
    if SERVER_LOG is not None and SERVER_LOG.exists():
        lines = SERVER_LOG.read_text(errors='replace').splitlines()[-30:]
        print('\n'.join(lines))
    sys.exit(Exit.ENVIRONMENT)


class Pb:
    def __init__(
        self,
        base_url: str,
        token: str | None = None,
        label: str = 'anônimo',
        user_id: str = '',
    ) -> None:
        self.base_url = base_url
        self.token = token
        self.label = label
        self.user_id = user_id
        self._client = httpx.Client(base_url=base_url, timeout=REQUEST_TIMEOUT)

    def send(
        self,
        method: str,
        path: str,
        *,
        params: dict[str, str] | None = None,
        body: dict[str, Any] | None = None,
        retry_429: bool = True,
    ) -> Response:
        headers = {'Authorization': self.token} if self.token else {}
        waits = list(BACKOFF_SECONDS) if retry_429 else []
        while True:
            try:
                raw = self._client.request(method, path, params=params, json=body, headers=headers)
            except httpx.TransportError as error:
                environment_failure(f'Sem resposta do servidor em {self.base_url} ({type(error).__name__}).')
            if raw.status_code == 429 and waits:
                wait = waits.pop(0)
                print(f'429 em {path}: aguardando {wait} s')
                time.sleep(wait)
                continue
            parsed: Any = None
            if raw.status_code != 204 and raw.content:
                try:
                    parsed = raw.json()
                except ValueError:
                    parsed = raw.text
            return Response(raw.status_code, parsed, f'{self.label} {method} {path}')

    def send_op(self, op: BatchOp) -> Response:
        return self.send(op.method, op.url, body=op.body)

    def list(
        self,
        collection: Collection,
        *,
        filter: str | None = None,
        query: dict[str, str] | None = None,
        retry_429: bool = True,
    ) -> Response:
        params = {**(query or {}), 'perPage': '200'}
        if filter:
            params['filter'] = filter
        return self.send('GET', record_url(collection), params=params, retry_429=retry_429)

    def view(
        self,
        collection: Collection,
        record: str,
        *,
        query: dict[str, str] | None = None,
        retry_429: bool = True,
    ) -> Response:
        return self.send('GET', record_url(collection, record), params=query, retry_429=retry_429)

    def create(self, collection: Collection, body: dict[str, Any], *, retry_429: bool = True) -> Response:
        return self.send('POST', record_url(collection), body=body, retry_429=retry_429)

    def update(
        self, collection: Collection, record: str, body: dict[str, Any], *, retry_429: bool = True
    ) -> Response:
        return self.send('PATCH', record_url(collection, record), body=body, retry_429=retry_429)

    def delete(self, collection: Collection, record: str, *, retry_429: bool = True) -> Response:
        return self.send('DELETE', record_url(collection, record), retry_429=retry_429)

    def batch(self, ops: list[BatchOp], *, retry_429: bool = True) -> Response:
        requests = [{'method': op.method, 'url': op.url, 'body': op.body or {}} for op in ops]
        return self.send('POST', '/api/batch', body={'requests': requests}, retry_429=retry_429)

    def auth(self, collection: Collection, identity: str, password: str) -> Response:
        return self.send(
            'POST',
            f'/api/collections/{collection}/auth-with-password',
            body={'identity': identity, 'password': password},
        )

    def login(
        self, collection: Collection, identity: str, password: str, label: str | None = None
    ) -> Pb:
        response = self.auth(collection, identity, password)
        if response.status != 200:
            print(f'FALHOU login de {identity}: {response.describe()}')
            sys.exit(Exit.FAILED)
        return Pb(
            self.base_url,
            token=response.body['token'],
            label=label or identity.split('@')[0],
            user_id=response.body['record']['id'],
        )


class Server:
    def __init__(self, binary: Path, migrations_dir: Path, keep_data: bool) -> None:
        self.binary = binary
        self.migrations_dir = migrations_dir
        self.keep_data = keep_data
        self.base_url = ''
        self.superuser: Pb
        self._data_dir: Path | None = None
        self._process: subprocess.Popen[bytes] | None = None

    def __enter__(self) -> Server:
        global SERVER_LOG
        if not self.binary.is_file() or not self.binary.stat().st_mode & 0o111:
            print('Rode antes: tool/pb.sh install')
            sys.exit(Exit.ENVIRONMENT)
        self._data_dir = Path(tempfile.mkdtemp(prefix='pb_permissions_'))
        try:
            email = f'admin-{secrets.token_hex(4)}@test.invalid'
            password = secrets.token_urlsafe(16)
            common = ['--dir', str(self._data_dir), '--migrationsDir', str(self.migrations_dir)]
            for command in (
                ['migrate', 'up', *common],
                ['superuser', 'upsert', email, password, '--dir', str(self._data_dir)],
            ):
                done = subprocess.run(
                    [str(self.binary), *command],
                    capture_output=True,
                    text=True,
                    stdin=subprocess.DEVNULL,
                )
                if done.returncode != 0:
                    print(done.stdout + done.stderr)
                    sys.exit(Exit.ENVIRONMENT)
            with socket.socket() as probe:
                probe.bind(('127.0.0.1', 0))
                port = probe.getsockname()[1]
            self.base_url = f'http://127.0.0.1:{port}'
            SERVER_LOG = self._data_dir / 'server.log'
            log = SERVER_LOG.open('wb')
            self._process = subprocess.Popen(
                [
                    str(self.binary), 'serve', *common, '--automigrate=false',
                    '--http', f'127.0.0.1:{port}',
                ],
                stdout=log,
                stderr=subprocess.STDOUT,
                stdin=subprocess.DEVNULL,
            )
            self._wait_healthy()
            self.superuser = Pb(self.base_url, label='superuser').login(
                Collection.SUPERUSERS, email, password, label='superuser'
            )
        except BaseException:
            self.__exit__()
            raise
        return self

    def _wait_healthy(self) -> None:
        deadline = time.monotonic() + HEALTH_TIMEOUT
        while time.monotonic() < deadline:
            if self._process is not None and self._process.poll() is not None:
                break
            try:
                if httpx.get(f'{self.base_url}/api/health', timeout=2).status_code == 200:
                    return
            except httpx.HTTPError:
                pass
            time.sleep(0.2)
        environment_failure('O servidor não ficou saudável em 20 s.')

    def __exit__(self, *exc: object) -> None:
        if self._process is not None:
            self._process.terminate()
            try:
                self._process.wait(5)
            except subprocess.TimeoutExpired:
                self._process.kill()
        if self._data_dir is not None:
            if self.keep_data:
                print(f'Dados mantidos em {self._data_dir}')
            else:
                shutil.rmtree(self._data_dir, ignore_errors=True)


class Report:
    def __init__(self, superuser: Pb) -> None:
        self.superuser = superuser
        self.total = 0
        self.failed = 0

    def start(self, case: str) -> None:
        print(f'\n== {case} ==')

    def check(self, name: str, ok: bool, detail: str = '') -> bool:
        self.total += 1
        if ok:
            print(f'ok   {name}')
        else:
            self.failed += 1
            print(f'FALHOU {name}: {detail}')
        return ok

    def failures(self) -> int:
        return self.failed

    def allowed(self, name: str, response: Response, status: int = 200) -> bool:
        return self.check(name, response.status == status, response.describe())

    def _exists(self, collection: Collection, target_id: str) -> bool:
        return self.superuser.view(collection, target_id).status == 200

    def denied_list(
        self, actor: Pb, collection: Collection, target_id: str, *, query: dict[str, str] | None = None
    ) -> None:
        name = f'{actor.label} não lista {collection}/{target_id}'
        if not self._exists(collection, target_id):
            self.check(name, False, 'alvo não existe (o superuser não o encontra)')
            return
        response = actor.list(collection, filter=f'id="{target_id}"', query=query)
        ok = response.status == 403 or (response.status == 200 and response.total == 0)
        self.check(name, ok, response.describe())

    def allowed_list(
        self, actor: Pb, collection: Collection, target_id: str, *, query: dict[str, str] | None = None
    ) -> None:
        response = actor.list(collection, filter=f'id="{target_id}"', query=query)
        ok = response.status == 200 and response.total == 1
        self.check(f'[controle] {actor.label} lista {collection}/{target_id}', ok, response.describe())

    def denied_view(self, actor: Pb, collection: Collection, target_id: str) -> None:
        name = f'{actor.label} não lê {collection}/{target_id}'
        if not self._exists(collection, target_id):
            self.check(name, False, 'alvo não existe (o superuser não o encontra)')
            return
        response = actor.view(collection, target_id)
        self.check(name, response.status in (404, 403), response.describe())

    def denied_create(self, actor: Pb, collection: Collection, body: dict[str, Any]) -> None:
        name = f'{actor.label} não cria em {collection}'
        if 'id' not in body:
            self.check(name, False, 'corpo sem id (erro do harness)')
            return
        response = actor.create(collection, body)
        if response.status == 400 and response.data:
            self.check(name, False, f'400 com data preenchido (erro de validação, não da regra): {response.describe()}')
            return
        refused = response.status == 403 or (response.status == 400 and not response.data)
        if not self.check(name, refused, response.describe()):
            return
        after = self.superuser.view(collection, body['id'])
        self.check(f'{name} (nada gravado)', after.status == 404, after.describe())

    def denied_update(
        self, actor: Pb, collection: Collection, target_id: str, body: dict[str, Any]
    ) -> None:
        name = f'{actor.label} não altera {collection}/{target_id}'
        before = self.superuser.view(collection, target_id)
        if before.status != 200:
            self.check(name, False, f'alvo não existe: {before.describe()}')
            return
        same = [key for key, value in body.items() if before.body.get(key) == value]
        if same:
            self.check(name, False, f'corpo igual ao valor atual em {same}')
            return
        response = actor.update(collection, target_id, body)
        if not self.check(name, response.status in (404, 403), response.describe()):
            return
        after = self.superuser.view(collection, target_id)
        unchanged = after.status == 200 and all(after.body.get(k) == before.body.get(k) for k in body)
        self.check(f'{name} (nada mudou)', unchanged, after.describe())

    def denied_delete(self, actor: Pb, collection: Collection, target_id: str) -> None:
        name = f'{actor.label} não apaga {collection}/{target_id}'
        if not self._exists(collection, target_id):
            self.check(name, False, 'alvo não existe (o superuser não o encontra)')
            return
        response = actor.delete(collection, target_id)
        if not self.check(name, response.status in (404, 403), response.describe()):
            return
        self.check(f'{name} (segue existindo)', self._exists(collection, target_id))

    def denied_status(self, name: str, response: Response, statuses: frozenset[int]) -> bool:
        return self.check(name, response.status in statuses, response.describe())

    def not_unique(
        self, name: str, response: Response, fields: frozenset[str], codes: frozenset[str] = UNIQUE_CODES
    ) -> bool:
        got = unique_fields(response.body, codes)
        print(f'     campos com código de unicidade: {sorted(got)}')
        return self.check(name, response.status == 400 and bool(got & fields), response.describe())

    def batch_not_unique(
        self, name: str, response: Response, index: int, field: str, codes: frozenset[str] = UNIQUE_CODES
    ) -> bool:
        print(f'batch error body: {response.body}')
        failure = batch_failure(response)
        ok = False
        detail = response.describe()
        if response.status == 400 and failure is not None and failure[0] == index:
            got = unique_fields(failure[1].body, codes)
            codes_seen = {
                name_: error.get('code') for name_, error in (failure[1].data or {}).items()
                if isinstance(error, dict)
            } if isinstance(failure[1].data, dict) else {}
            print(f'     {field}: código {codes_seen.get(field)}')
            ok = field in got
        return self.check(name, ok, detail)


@dataclass(frozen=True)
class Person:
    first_name: str
    last_name: str
    whatsapp: str

    @property
    def full_name(self) -> str:
        return f'{self.first_name} {self.last_name}'


@dataclass(frozen=True)
class ClubIds:
    club: str
    slug: str
    cnpj: str
    founder_access: str
    founder_member: str
    founder_term: str
    partner_access: str
    partner_member: str
    partner_term: str
    type_ids: list[str]


def new_club_ids() -> ClubIds:
    return ClubIds(
        club=record_id(),
        slug=f'clube-{record_id()}',
        cnpj=digits(14),
        founder_access=record_id(),
        founder_member=record_id(),
        founder_term=record_id(),
        partner_access=record_id(),
        partner_member=record_id(),
        partner_term=record_id(),
        type_ids=[record_id() for _ in range(TYPE_COUNT)],
    )


def founder_accept_ops(invite: str, role: Role, person: Person, user_id: str) -> list[BatchOp]:
    return [
        BatchOp(
            'PATCH',
            record_url(Collection.CLUB_INVITE, invite),
            {'claimed_by': user_id, 'claimed_at': now(), 'role': role},
        ),
        BatchOp(
            'POST',
            record_url(Collection.CLUB_INVITE_CONTACT),
            {
                'id': invite, 'invite': invite, 'first_name': person.first_name,
                'last_name': person.last_name, 'whatsapp': person.whatsapp,
            },
        ),
    ]


def register_ops(
    ids: ClubIds, founder: Person, invite: str, role: Role, partner_invite: str, user_id: str,
    label: str = 'X',
) -> list[BatchOp]:
    club_name = f'Lions Clube {label} (teste)'
    club_body: dict[str, Any] = {
        'id': ids.club, 'founder_invite': invite, 'name': club_name, 'city': 'Ji-Paraná',
        'state': 'RO', 'division': 'A', 'district': 'LD-1', 'cnpj': ids.cnpj,
        'address': 'Rua Teste, 1', 'slug': ids.slug,
        'president_name': '', 'president_whatsapp': '', 'secretary_name': '', 'secretary_whatsapp': '',
        f'{role}_name': founder.full_name, f'{role}_whatsapp': founder.whatsapp,
    }
    ops = [
        BatchOp('POST', record_url(Collection.CLUB), club_body),
        BatchOp(
            'POST', record_url(Collection.CLUB_ACCESS),
            {
                'id': ids.founder_access, 'club': ids.club, 'role': role, 'user': user_id,
                'invite': invite, 'created_by': user_id,
            },
        ),
        BatchOp(
            'POST', record_url(Collection.MEMBER),
            {
                'id': ids.founder_member, 'club': ids.club, 'first_name': founder.first_name,
                'last_name': founder.last_name, 'active': True,
            },
        ),
        BatchOp(
            'PATCH', record_url(Collection.CLUB_ACCESS, ids.founder_access),
            {'member': ids.founder_member},
        ),
        BatchOp(
            'POST', record_url(Collection.TERM),
            {
                'id': ids.founder_term, 'club': ids.club, 'lions_year': CURRENT_YEAR,
                'role': role, 'member': ids.founder_member,
            },
        ),
    ]
    for index, type_id in enumerate(ids.type_ids):
        ops.append(BatchOp(
            'POST', record_url(Collection.ACTIVITY_TYPE),
            {'id': type_id, 'club': ids.club, 'name': f'Tipo {index}', 'default_points': 5},
        ))
    ops.append(BatchOp(
        'POST', record_url(Collection.CLUB_INVITE),
        {
            'id': partner_invite, 'kind': InviteKind.PARTNER, 'role': role.opposite,
            'club': ids.club, 'club_name': club_name, 'created_by': user_id,
            'expires_at': in_days(7),
        },
    ))
    return ops


def partner_accept_ops(
    ids: ClubIds, invite: str, role: Role, person: Person, user_id: str
) -> list[BatchOp]:
    return [
        BatchOp(
            'PATCH', record_url(Collection.CLUB_INVITE, invite),
            {'claimed_by': user_id, 'claimed_at': now()},
        ),
        BatchOp(
            'POST', record_url(Collection.CLUB_INVITE_CONTACT),
            {
                'id': invite, 'invite': invite, 'first_name': person.first_name,
                'last_name': person.last_name, 'whatsapp': person.whatsapp,
            },
        ),
        BatchOp(
            'POST', record_url(Collection.CLUB_ACCESS),
            {
                'id': ids.partner_access, 'club': ids.club, 'role': role, 'user': user_id,
                'invite': invite, 'created_by': user_id,
            },
        ),
        BatchOp(
            'POST', record_url(Collection.MEMBER),
            {
                'id': ids.partner_member, 'club': ids.club, 'first_name': person.first_name,
                'last_name': person.last_name, 'active': True,
            },
        ),
        BatchOp(
            'PATCH', record_url(Collection.CLUB_ACCESS, ids.partner_access),
            {'member': ids.partner_member},
        ),
        BatchOp(
            'POST', record_url(Collection.TERM),
            {
                'id': ids.partner_term, 'club': ids.club, 'lions_year': CURRENT_YEAR,
                'role': role, 'member': ids.partner_member,
            },
        ),
        BatchOp(
            'PATCH', record_url(Collection.CLUB, ids.club),
            {f'{role}_name': person.full_name, f'{role}_whatsapp': person.whatsapp},
        ),
    ]


@dataclass
class Account:
    pb: Pb
    user_id: str
    email: str
    person: Person


@dataclass
class Club:
    ids: ClubIds
    label: str
    founder: Account
    partner: Account
    founder_invite: str
    partner_invite: str
    activity: str = ''
    attendance: str = ''
    public_year: str = ''
    year_status: str = ''
    pending: str = ''
    spare: str = ''
    type_extra: str = ''


@dataclass
class Context:
    server: Server
    report: Report
    anonymous: Pb
    outsider: Account = field(init=False)
    a: Club = field(init=False)
    b: Club = field(init=False)
    c_account: Account = field(init=False)
    c_invite: str = field(init=False)
    spare_b: str = field(init=False)
    founder_d: Account = field(init=False)
    claimer: Account = field(init=False)
    d_invite: str = field(init=False)
    d_ids: ClubIds = field(init=False)
    d_partner_invite: str = field(init=False)
    partner_a_password: str = PASSWORD

    @property
    def superuser(self) -> Pb:
        return self.server.superuser


def fail(message: str, response: Response | None = None) -> None:
    print(f'FALHOU {message}' + (f': {response.describe()}' if response else ''))
    sys.exit(Exit.FAILED)


def signup_body(email: str, password: str) -> dict[str, Any]:
    return {
        'email': email, 'password': password, 'passwordConfirm': password,
        'emailVisibility': True, 'must_change_password': False,
    }


def sign_up(ctx: Context, suffix: str, label: str) -> Account:
    whatsapp = f'119999900{suffix}'
    email = f'{whatsapp}@{EMAIL_DOMAIN}'
    response = ctx.anonymous.create(Collection.USERS, signup_body(email, PASSWORD))
    if response.status != 200:
        fail(f'cadastro de {label}', response)
    pb = ctx.anonymous.login(Collection.USERS, email, PASSWORD, label=label)
    return Account(pb, pb.user_id, email, Person('Pessoa', label, whatsapp))


# ── Provas ──────────────────────────────────────────────────────────────────


def synthetic_email(ctx: Context) -> None:
    ctx.report.start('synthetic_email')
    email = f'11999990000@{EMAIL_DOMAIN}'
    response = ctx.anonymous.create(Collection.USERS, signup_body(email, PASSWORD))
    if response.status == 400 and isinstance(response.data, dict) and 'email' in response.data:
        print('synthetic email domain rejected')
        print(response.describe())
        sys.exit(Exit.EMAIL_REJECTED)
    if response.status != 200:
        fail('cadastro com e-mail sintético', response)
    ctx.report.check('e-mail sintético aceito no cadastro', True)
    auth = ctx.anonymous.auth(Collection.USERS, email, PASSWORD)
    record = auth.body.get('record', {}) if isinstance(auth.body, dict) else {}
    ctx.report.check(
        '[controle] login com o e-mail sintético', auth.status == 200 and record.get('email') == email,
        auth.describe(),
    )
    short = ctx.anonymous.create(
        Collection.USERS, signup_body(f'11999990099@{EMAIL_DOMAIN}', '12345')
    )
    ctx.report.check(
        'senha de 5 caracteres recusada (mínimo é 6)',
        short.status == 400 and isinstance(short.data, dict) and 'password' in short.data,
        short.describe(),
    )
    pb = ctx.anonymous.login(Collection.USERS, email, PASSWORD, label='outsider')
    ctx.outsider = Account(pb, pb.user_id, email, Person('Pessoa', 'outsider', '11999990000'))


def seed_identities(ctx: Context) -> None:
    ctx.report.start('seed_identities')
    founder_b = sign_up(ctx, '01', 'founder_b')
    partner_b = sign_up(ctx, '02', 'partner_b')
    founder_a = sign_up(ctx, '03', 'founder_a')
    partner_a = sign_up(ctx, '04', 'partner_a')
    ctx.c_account = sign_up(ctx, '05', 'founder_c')
    ctx.founder_d = sign_up(ctx, '06', 'founder_d')
    ctx.claimer = sign_up(ctx, '07', 'claimer')
    invites: dict[str, str] = {}
    for key in ('A', 'B', 'C', 'D'):
        invites[key] = invite_id()
        response = ctx.superuser.create(
            Collection.CLUB_INVITE,
            {
                'id': invites[key], 'kind': InviteKind.FOUNDER, 'role': '', 'club': '',
                'club_name': f'Lions Clube {key} (teste)', 'note': 'teste',
                'created_by': ctx.superuser.user_id, 'expires_at': in_days(30),
            },
        )
        ctx.report.allowed(f'superuser cria o convite de fundador {key}', response)
    ctx.c_invite = invites['C']
    ctx.d_invite = invites['D']
    ctx.a = Club(new_club_ids(), 'A', founder_a, partner_a, invites['A'], invite_id())
    ctx.b = Club(new_club_ids(), 'B', founder_b, partner_b, invites['B'], invite_id())


def sequential_control(ctx: Context) -> None:
    ctx.report.start('sequential_control')
    b = ctx.b
    steps = [
        (b.founder, founder_accept_ops(b.founder_invite, Role.PRESIDENT, b.founder.person, b.founder.user_id)),
        (b.founder, register_ops(
            b.ids, b.founder.person, b.founder_invite, Role.PRESIDENT, b.partner_invite,
            b.founder.user_id, 'B',
        )),
        (b.partner, partner_accept_ops(
            b.ids, b.partner_invite, Role.SECRETARY, b.partner.person, b.partner.user_id,
        )),
    ]
    for account, ops in steps:
        for index, op in enumerate(ops):
            response = account.pb.send_op(op)
            if response.status != 200:
                print(f'sequential control failed at {index}: {op.method} {op.url}')
                fail('pedido solto do clube B', response)
    ctx.report.check('cadastro e aceite do clube B, um pedido por vez', True)


def failed_sub_request(response: Response) -> tuple[int, dict[str, Any]] | None:
    data = response.data
    requests = data.get('requests') if isinstance(data, dict) else None
    if not isinstance(requests, dict) or not requests:
        return None
    index = min(int(key) for key in requests)
    entry = requests[str(index)]
    return index, entry if isinstance(entry, dict) else {}


def execute_batch(actor: Pb, ops: list[BatchOp], name: str, report: Report) -> Response:
    """Roda o batch; recusa de regra num sub-request = batch cego (código 4)."""
    waits = list(BACKOFF_SECONDS)
    while True:
        response = actor.batch(ops)
        if response.status == 200:
            answers = response.body if isinstance(response.body, list) else []
            ok = len(answers) == len(ops) and all(a.get('status') == 200 for a in answers)
            report.check(f'{name}: {len(ops)} sub-requests, todos 200', ok, response.describe())
            if not ok:
                sys.exit(Exit.FAILED)
            return response
        failure = failed_sub_request(response)
        if failure is None:
            fail(f'{name}: batch recusado sem detalhe de sub-request', response)
        assert failure is not None
        index, entry = failure
        inner = entry.get('response') if isinstance(entry.get('response'), dict) else {}
        status, data = inner.get('status'), inner.get('data')
        if status == 429 and waits:
            wait = waits.pop(0)
            print(f'429 dentro do batch: aguardando {wait} s')
            time.sleep(wait)
            continue
        if status == 404 or (status == 400 and not data):
            print('batch rules do not see prior writes')
            print(f'{name}: sub-request {index}: {ops[index].method} {ops[index].url}')
            print(f'response: {entry}')
            sys.exit(Exit.BATCH_BLIND)
        fail(f'{name}: sub-request {index} ({ops[index].method} {ops[index].url}) com erro de payload ou massa', response)


def sup_get(ctx: Context, collection: Collection, record: str) -> dict[str, Any]:
    response = ctx.superuser.view(collection, record)
    if response.status != 200:
        ctx.report.check(f'superuser lê {collection}/{record}', False, response.describe())
        return {}
    return response.body


def verify_registration(ctx: Context, club: Club, role: Role) -> None:
    ids = club.ids
    report = ctx.report
    row = sup_get(ctx, Collection.CLUB, ids.club)
    report.check(f'{club.label}: club.founder_invite gravado', row.get('founder_invite') == club.founder_invite)
    report.check(
        f'{club.label}: nome do fundador no clube',
        row.get(f'{role}_name') == club.founder.person.full_name,
    )
    invite = sup_get(ctx, Collection.CLUB_INVITE, club.founder_invite)
    report.check(f'{club.label}: convite de fundador reivindicado', invite.get('claimed_by') == club.founder.user_id)
    access = sup_get(ctx, Collection.CLUB_ACCESS, ids.founder_access)
    report.check(f'{club.label}: acesso do fundador com associado', access.get('member') == ids.founder_member)
    for collection, record in (
        (Collection.MEMBER, ids.founder_member),
        (Collection.TERM, ids.founder_term),
        (Collection.CLUB_INVITE, club.partner_invite),
        (Collection.CLUB_INVITE_CONTACT, club.founder_invite),
        *[(Collection.ACTIVITY_TYPE, type_id) for type_id in ids.type_ids],
    ):
        report.check(f'{club.label}: {collection}/{record} existe', bool(sup_get(ctx, collection, record)))


def verify_partner_accept(ctx: Context, club: Club, role: Role) -> None:
    ids = club.ids
    report = ctx.report
    invite = sup_get(ctx, Collection.CLUB_INVITE, club.partner_invite)
    report.check(f'{club.label}: convite parceiro reivindicado', invite.get('claimed_by') == club.partner.user_id)
    access = sup_get(ctx, Collection.CLUB_ACCESS, ids.partner_access)
    report.check(f'{club.label}: acesso do parceiro com associado', access.get('member') == ids.partner_member)
    for collection, record in (
        (Collection.MEMBER, ids.partner_member),
        (Collection.TERM, ids.partner_term),
        (Collection.CLUB_INVITE_CONTACT, club.partner_invite),
    ):
        report.check(f'{club.label}: {collection}/{record} existe', bool(sup_get(ctx, collection, record)))
    row = sup_get(ctx, Collection.CLUB, ids.club)
    report.check(
        f'{club.label}: nome do parceiro no clube', row.get(f'{role}_name') == club.partner.person.full_name
    )


def batch_proof(ctx: Context) -> None:
    ctx.report.start('batch_proof')
    a = ctx.a
    execute_batch(
        a.founder.pb,
        founder_accept_ops(a.founder_invite, Role.PRESIDENT, a.founder.person, a.founder.user_id),
        'aceite do fundador de A (batch)', ctx.report,
    )
    execute_batch(
        a.founder.pb,
        register_ops(
            a.ids, a.founder.person, a.founder_invite, Role.PRESIDENT, a.partner_invite,
            a.founder.user_id, 'A',
        ),
        'cadastro do clube A (batch)', ctx.report,
    )
    verify_registration(ctx, a, Role.PRESIDENT)
    membership_intrusion(ctx)
    ctx.report.start('batch_proof (aceite do parceiro)')
    execute_batch(
        a.partner.pb,
        partner_accept_ops(a.ids, a.partner_invite, Role.SECRETARY, a.partner.person, a.partner.user_id),
        'aceite do parceiro de A (batch, controle da invasão)', ctx.report,
    )
    verify_partner_accept(ctx, a, Role.SECRETARY)


def membership_intrusion(ctx: Context) -> None:
    ctx.report.start('membership_intrusion')
    a, b, outsider = ctx.a, ctx.b, ctx.outsider
    spare = invite_id()
    ctx.spare_b = spare
    ctx.report.allowed('founder_b cria o convite parceiro reserva', b.founder.pb.create(
        Collection.CLUB_INVITE,
        {
            'id': spare, 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': b.ids.club,
            'club_name': 'Lions Clube B (teste)', 'created_by': b.founder.user_id,
            'expires_at': in_days(7),
        },
    ))
    ctx.report.allowed('outsider reivindica o convite reserva (fluxo normal)', outsider.pb.update(
        Collection.CLUB_INVITE, spare, {'claimed_by': outsider.user_id, 'claimed_at': now()},
    ))

    def intrusion(user_id: str, invite: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'club': a.ids.club, 'role': Role.SECRETARY, 'user': user_id,
            'invite': invite,
        }

    report = ctx.report
    report.denied_create(outsider.pb, Collection.CLUB_ACCESS, intrusion(outsider.user_id, ''))
    report.denied_create(b.founder.pb, Collection.CLUB_ACCESS, intrusion(b.founder.user_id, ''))
    report.denied_create(outsider.pb, Collection.CLUB_ACCESS, intrusion(outsider.user_id, spare))
    report.denied_create(outsider.pb, Collection.CLUB_ACCESS, intrusion(a.founder.user_id, ''))
    report.denied_create(ctx.anonymous, Collection.CLUB_ACCESS, intrusion(outsider.user_id, spare))


def batch_atomicity(ctx: Context) -> None:
    ctx.report.start('batch_atomicity')
    c, b = ctx.c_account, ctx.b
    ids = new_club_ids()
    partner_invite = invite_id()
    execute_batch(
        c.pb, founder_accept_ops(ctx.c_invite, Role.PRESIDENT, c.person, c.user_id),
        'aceite do fundador de C (batch)', ctx.report,
    )
    ops = register_ops(ids, c.person, ctx.c_invite, Role.PRESIDENT, partner_invite, c.user_id, 'C')
    last = len(ops) - 1
    bad_body = {**(ops[last].body or {}), 'club': b.ids.club}
    ops[last] = BatchOp(ops[last].method, ops[last].url, bad_body)
    time.sleep(5)  # deixa a janela de 20 criações / 5 s esvaziar
    for wait in (*BACKOFF_SECONDS, 0):
        response = c.pb.batch(ops)
        failure = failed_sub_request(response) if response.status == 400 else None
        inner = failure[1].get('response', {}) if failure else {}
        if not (isinstance(inner, dict) and inner.get('status') == 429):
            break
        time.sleep(wait)
    ctx.report.check(
        f'batch com o último sub-request ({last}) recusado volta 400 no índice {last}',
        failure is not None and failure[0] == last, response.describe(),
    )
    leftovers = [
        (collection, record)
        for collection, record in (
            (Collection.CLUB, ids.club), (Collection.CLUB_ACCESS, ids.founder_access),
            (Collection.MEMBER, ids.founder_member), (Collection.TERM, ids.founder_term),
            *[(Collection.ACTIVITY_TYPE, type_id) for type_id in ids.type_ids],
        )
        if ctx.superuser.view(collection, record).status != 404
    ]
    ctx.report.check('batch is atomic (nada ficou gravado)', not leftovers, f'sobrou: {leftovers}')


# ── Massa e casos de isolamento ─────────────────────────────────────────────


def seed_fixtures(ctx: Context) -> None:
    ctx.report.start('seed_fixtures')
    report = ctx.report
    a, b = ctx.a, ctx.b
    public_club_body = {
        'id': a.ids.club, 'club': a.ids.club, 'name': 'Lions Clube A (teste)',
        'points_table': [], 'years': [],
    }
    for actor in (ctx.anonymous, ctx.outsider.pb, b.founder.pb):
        report.denied_create(actor, Collection.PUBLIC_CLUB, {**public_club_body})
    for club in (a, b):
        pb = club.founder.pb
        user = club.founder.user_id
        club.activity, club.attendance, club.public_year = record_id(), record_id(), record_id()
        report.allowed(f'{club.label}: cria atividade', pb.create(Collection.ACTIVITY, {
            'id': club.activity, 'club': club.ids.club, 'activity_type': club.ids.type_ids[0],
            'name': 'Reunião', 'date': ACTIVITY_DATE, 'lions_year': CURRENT_YEAR, 'points': 5,
            'created_by': user,
        }))
        report.allowed(f'{club.label}: cria presença', pb.create(Collection.ATTENDANCE, {
            'id': club.attendance, 'club': club.ids.club, 'activity': club.activity,
            'member': club.ids.founder_member,
        }))
        report.allowed(f'{club.label}: cria public_club', pb.create(Collection.PUBLIC_CLUB, {
            'id': club.ids.club, 'club': club.ids.club, 'name': f'Lions Clube {club.label} (teste)',
            'points_table': [], 'years': [CURRENT_YEAR],
        }))
        report.allowed(f'{club.label}: cria public_year', pb.create(Collection.PUBLIC_YEAR, {
            'id': club.public_year, 'club': club.ids.club, 'lions_year': CURRENT_YEAR,
            'status': {}, 'scores': [], 'statements': {},
        }))
        club.year_status = record_id()
        report.allowed(f'{club.label}: cria lions_year_status', pb.create(Collection.LIONS_YEAR_STATUS, {
            'id': club.year_status, 'club': club.ids.club,
            'lions_year': PAST_YEAR if club is b else OLD_YEAR, 'closed_at': now(), 'closed_by': user,
        }))
    a.pending = invite_id()
    report.allowed('A: cria o convite parceiro pendente', a.founder.pb.create(Collection.CLUB_INVITE, {
        'id': a.pending, 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': a.ids.club,
        'club_name': 'Lions Clube A (teste)', 'created_by': a.founder.user_id, 'expires_at': in_days(7),
    }))
    a.spare = invite_id()
    report.allowed('A: cria o convite parceiro reserva', a.founder.pb.create(Collection.CLUB_INVITE, {
        'id': a.spare, 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': a.ids.club,
        'club_name': 'Lions Clube A (teste)', 'created_by': a.founder.user_id, 'expires_at': in_days(7),
    }))
    report.allowed('C reivindica o convite reserva de A (fluxo normal)', ctx.c_account.pb.update(
        Collection.CLUB_INVITE, a.spare, {'claimed_by': ctx.c_account.user_id, 'claimed_at': now()},
    ))
    b.type_extra = record_id()
    report.allowed('B: cria o segundo tipo de atividade', b.founder.pb.create(Collection.ACTIVITY_TYPE, {
        'id': b.type_extra, 'club': b.ids.club, 'name': 'Tipo B2', 'default_points': 5,
    }))


@dataclass
class Spec:
    """Um alvo de A e os corpos usados nas recusas e nos controles."""

    collection: Collection
    target: str
    create: Callable[[str], dict[str, Any]] | None = None
    update: dict[str, Any] | None = None
    update_target: str | None = None
    delete_mode: str = 'null'  # null | created | self_recreate
    update_null: bool = False  # regra de update `null`: recusa também para o dono
    control_actor: str = 'a'  # quem faz o controle de create (a | c)
    update_control: dict[str, Any] | None = None  # corpo do controle de update, se diferir
    create_null: bool = False  # regra de create `null`: recusa também para o dono


def build_specs(ctx: Context) -> list[Spec]:
    a, b = ctx.a, ctx.b
    club = a.ids.club
    cause = ctx.superuser.list(Collection.GLOBAL_CAUSE).body['items'][0]['id']

    def club_body(_who: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'founder_invite': ctx.c_invite, 'name': unique_name(),
            'cnpj': digits(14), 'slug': f'x{record_id()}',
        }

    def member_body(_who: str) -> dict[str, Any]:
        return {'id': record_id(), 'club': club, 'first_name': 'Novo', 'last_name': 'Associado', 'active': True}

    def invite_body(who: str) -> dict[str, Any]:
        return {
            'id': invite_id(), 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': club,
            'club_name': 'Lions Clube A (teste)', 'created_by': who, 'expires_at': in_days(7),
        }

    def contact_body(_who: str) -> dict[str, Any]:
        return {
            'id': a.spare, 'invite': a.spare, 'first_name': 'Fulano', 'last_name': 'Teste',
            'whatsapp': '11999990000',
        }

    def term_body(_who: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'club': club, 'lions_year': PAST_YEAR, 'role': Role.PRESIDENT,
            'member': a.ids.founder_member,
        }

    def type_body(_who: str) -> dict[str, Any]:
        return {'id': record_id(), 'club': club, 'name': 'Tipo extra', 'default_points': 3}

    def activity_body(_who: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'club': club, 'activity_type': a.ids.type_ids[0], 'name': unique_name(),
            'date': ACTIVITY_DATE, 'lions_year': CURRENT_YEAR, 'points': 5,
        }

    def attendance_body(_who: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'club': club, 'activity': a.activity, 'member': a.ids.partner_member,
        }

    def status_body(who: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'club': club, 'lions_year': PAST_YEAR, 'closed_at': now(),
            'closed_by': who,
        }

    def public_year_body(_who: str) -> dict[str, Any]:
        return {
            'id': record_id(), 'club': club, 'lions_year': PAST_YEAR, 'status': {}, 'scores': [],
            'statements': {},
        }

    def cause_body(_who: str) -> dict[str, Any]:
        return {'id': record_id(), 'name': 'Causa extra'}

    return [
        Spec(Collection.USERS, a.founder.user_id, update={'saw_officer_notice': True}),
        Spec(Collection.CLUB, club, create=club_body, update={'name': unique_name()}, control_actor='c'),
        Spec(Collection.MEMBER, a.ids.founder_member, create=member_body,
             update={'first_name': unique_name()}, delete_mode='created'),
        Spec(Collection.CLUB_INVITE, a.partner_invite, create=invite_body,
             update={'revoked_at': now()}, update_target=a.pending),
        Spec(Collection.CLUB_INVITE_CONTACT, a.partner_invite, create=contact_body,
             update={'first_name': 'Outro'}, update_null=True, control_actor='c'),
        Spec(Collection.CLUB_ACCESS, a.ids.founder_access,
             update={'member': b.ids.founder_member},
             update_control={'member': a.ids.partner_member}),
        Spec(Collection.TERM, a.ids.founder_term, create=term_body,
             update={'member': a.ids.partner_member}, delete_mode='created'),
        Spec(Collection.ACTIVITY_TYPE, a.ids.type_ids[0], create=type_body,
             update={'name': 'Tipo renomeado'}, delete_mode='created'),
        Spec(Collection.ACTIVITY, a.activity, create=activity_body,
             update={'name': unique_name()}, delete_mode='created'),
        Spec(Collection.ATTENDANCE, a.attendance, create=attendance_body,
             update={'member': a.ids.partner_member}, delete_mode='created', update_null=True),
        Spec(Collection.LIONS_YEAR_STATUS, a.year_status, create=status_body,
             update={'closed_at': now()}, delete_mode='created'),
        Spec(Collection.PUBLIC_CLUB, club, update={'name': 'Outro nome'}, delete_mode='self_recreate'),
        Spec(Collection.PUBLIC_YEAR, a.public_year, create=public_year_body,
             update={'scores': [{'member': 'x', 'points': 1}]}, delete_mode='created'),
        Spec(Collection.GLOBAL_CAUSE, cause, create=cause_body, update={'name': 'Outro'}, update_null=True,
             create_null=True),
    ]


def sweep(ctx: Context, actor: Pb, anonymous: bool) -> None:
    report = ctx.report
    slug = {'slug': ctx.a.ids.slug}
    for spec in build_specs(ctx):
        collection, target = spec.collection, spec.target
        if collection is Collection.CLUB_INVITE:
            report.allowed(f'{actor.label} lê o convite pendente (exceção pública)',
                           actor.view(collection, ctx.a.pending))
            if anonymous:
                listed = actor.list(collection)
                report.check('anônimo não enumera convites', listed.status == 200 and listed.total == 0,
                             listed.describe())
            report.denied_list(actor, collection, target)
            report.denied_view(actor, collection, target)
        elif collection in PUBLIC_COLLECTIONS:
            report.denied_list(actor, collection, target)
            report.denied_view(actor, collection, target)
            report.allowed_list(actor, collection, target, query=slug)
            report.allowed(f'{actor.label} lê {collection} com o slug (exceção pública)',
                           actor.view(collection, target, query=slug))
        elif collection is Collection.GLOBAL_CAUSE:
            if anonymous:
                report.denied_list(actor, collection, target)
                report.denied_view(actor, collection, target)
            else:
                listed = actor.list(collection)
                report.check('[controle] logado lista as 8 causas', listed.status == 200 and listed.total == 8,
                             listed.describe())
        else:
            report.denied_list(actor, collection, target)
            report.denied_view(actor, collection, target)
        if spec.create:
            report.denied_create(actor, collection, spec.create(actor.user_id or 'anonimo'))
        if spec.update:
            report.denied_update(actor, collection, spec.update_target or target, spec.update)
        report.denied_delete(actor, collection, target)


def anonymous_sweep(ctx: Context) -> None:
    ctx.report.start('anonymous_sweep')
    sweep(ctx, ctx.anonymous, anonymous=True)


def outsider_sweep(ctx: Context) -> None:
    ctx.report.start('outsider_sweep')
    sweep(ctx, ctx.outsider.pb, anonymous=False)


def with_actor(body: dict[str, Any], user_id: str) -> dict[str, Any]:
    return {k: (user_id if k in ('created_by', 'closed_by') else v) for k, v in body.items()}


def club_a_vs_b(ctx: Context) -> None:
    ctx.report.start('club_a_vs_b')
    report = ctx.report
    a, b = ctx.a, ctx.b
    pb_a, pb_b = a.founder.pb, b.founder.pb
    for spec in build_specs(ctx):
        collection, target = spec.collection, spec.target
        print(f'-- {collection}')
        # leitura
        if collection is Collection.GLOBAL_CAUSE:
            listed = pb_b.list(collection)
            report.check('[controle] B lista as 8 causas', listed.status == 200 and listed.total == 8,
                         listed.describe())
        elif collection is Collection.USERS:
            report.denied_list(pb_b, collection, target)
            report.denied_view(pb_b, collection, target)
            report.allowed_list(pb_a, collection, a.partner.user_id)
        elif collection in PUBLIC_COLLECTIONS:
            report.denied_list(pb_b, collection, target)
            report.denied_view(pb_b, collection, target)
            report.allowed_list(pb_a, collection, target)
            report.allowed(f'{pb_b.label} lê {collection} de A com o slug (exceção pública)',
                           pb_b.view(collection, target, query={'slug': a.ids.slug}))
        else:
            if collection is Collection.CLUB_INVITE:
                report.allowed('B lê o convite pendente de A (exceção pública)',
                               pb_b.view(collection, a.pending))
            report.denied_list(pb_b, collection, target)
            report.denied_view(pb_b, collection, target)
            report.allowed_list(pb_a, collection, target)
            report.allowed(f'{pb_a.label} lê {collection}/{target}', pb_a.view(collection, target))
        # criar
        created: str | None = None
        if spec.create:
            denied_body = spec.create(pb_b.user_id)
            report.denied_create(pb_b, collection, denied_body)
            if spec.create_null:
                report.denied_create(pb_a, collection, spec.create(pb_a.user_id))
            else:
                control_pb = ctx.c_account.pb if spec.control_actor == 'c' else pb_a
                control = spec.create(control_pb.user_id)
                report.allowed(f'[controle] {control_pb.label} cria em {collection}',
                               control_pb.create(collection, control))
                created = control['id']
        # alterar
        if spec.update:
            update_target = spec.update_target or target
            report.denied_update(pb_b, collection, update_target, spec.update)
            if spec.update_null:
                report.denied_update(pb_a, collection, update_target, spec.update)
            else:
                report.allowed(f'[controle] {pb_a.label} altera {collection}/{update_target}',
                               pb_a.update(collection, update_target, spec.update_control or spec.update))
        # apagar
        if spec.delete_mode == 'null':
            report.denied_delete(pb_b, collection, target)
            report.denied_delete(pb_a, collection, target)
        elif spec.delete_mode == 'created' and created:
            if collection is Collection.LIONS_YEAR_STATUS:
                report.allowed('superuser reabre o ano (só ele reabre)', ctx.superuser.update(
                    collection, created, {'reopened_at': now()}))
            report.denied_delete(pb_b, collection, created)
            report.allowed(f'[controle] {pb_a.label} apaga {collection}/{created}',
                           pb_a.delete(collection, created), 204)
        elif spec.delete_mode == 'self_recreate':
            report.denied_delete(pb_b, collection, target)
            report.allowed(f'[controle] {pb_a.label} apaga {collection}/{target}',
                           pb_a.delete(collection, target), 204)
            report.allowed(f'{pb_a.label} recria {collection}/{target}', pb_a.create(collection, {
                'id': target, 'club': a.ids.club, 'name': 'Lions Clube A (teste)',
                'points_table': [], 'years': [CURRENT_YEAR],
            }))
    # A revoga o convite pendente por último (já feito no update de club_invite)


def cross_club_relations(ctx: Context) -> None:
    ctx.report.start('cross_club_relations')
    report = ctx.report
    a, b = ctx.a, ctx.b
    pb = b.founder.pb
    club = b.ids.club

    def refuse_then_allow(collection: Collection, bad: dict[str, Any], good: dict[str, Any]) -> None:
        report.denied_create(pb, collection, bad)
        report.allowed(f'[controle] B cria em {collection} com a referência de B',
                       pb.create(collection, good))

    base_activity = {
        'club': club, 'name': unique_name(), 'date': ACTIVITY_DATE, 'lions_year': CURRENT_YEAR, 'points': 5,
    }
    activity_id = record_id()
    refuse_then_allow(
        Collection.ACTIVITY,
        {'id': activity_id, **base_activity, 'activity_type': a.ids.type_ids[0]},
        {'id': activity_id, **base_activity, 'activity_type': b.ids.type_ids[0]},
    )
    report.denied_update(pb, Collection.ACTIVITY, b.activity, {'activity_type': a.ids.type_ids[0]})
    report.allowed('[controle] B troca o tipo da atividade por um tipo de B',
                   pb.update(Collection.ACTIVITY, b.activity, {'activity_type': b.type_extra}))
    attendance_id = record_id()
    report.denied_create(pb, Collection.ATTENDANCE, {
        'id': attendance_id, 'club': club, 'activity': a.activity, 'member': b.ids.founder_member})
    report.denied_create(pb, Collection.ATTENDANCE, {
        'id': attendance_id, 'club': club, 'activity': b.activity, 'member': a.ids.founder_member})
    report.allowed('[controle] B cria presença com atividade e associado de B', pb.create(
        Collection.ATTENDANCE,
        {'id': attendance_id, 'club': club, 'activity': b.activity, 'member': b.ids.founder_member}))
    term_id = record_id()
    term_base = {'id': term_id, 'club': club, 'lions_year': PAST_YEAR, 'role': Role.PRESIDENT}
    refuse_then_allow(
        Collection.TERM,
        {**term_base, 'member': a.ids.founder_member},
        {**term_base, 'member': b.ids.founder_member},
    )
    report.denied_update(pb, Collection.CLUB_ACCESS, b.ids.founder_access, {'member': a.ids.founder_member})
    report.allowed('[controle] B aponta o acesso para um associado de B', pb.update(
        Collection.CLUB_ACCESS, b.ids.founder_access, {'member': b.ids.founder_member}))

    # troca de clube: o corpo da recusa é o do controle mais `club: A`
    swaps: list[tuple[Collection, str, dict[str, Any]]] = [
        (Collection.MEMBER, b.ids.founder_member, {'first_name': unique_name()}),
        (Collection.CLUB_ACCESS, b.ids.founder_access, {'member': b.ids.partner_member}),
        (Collection.TERM, b.ids.founder_term, {'member': b.ids.partner_member}),
        (Collection.ACTIVITY_TYPE, b.ids.type_ids[0], {'name': unique_name()}),
        (Collection.ACTIVITY, b.activity, {'name': unique_name()}),
        (Collection.LIONS_YEAR_STATUS, b.year_status, {'closed_at': now()}),
        (Collection.PUBLIC_CLUB, b.ids.club, {'name': unique_name()}),
        (Collection.PUBLIC_YEAR, b.public_year, {'scores': [{'member': 'y', 'points': 2}]}),
    ]
    for collection, record, control in swaps:
        report.denied_update(pb, collection, record, {**control, 'club': a.ids.club})
        report.allowed(f'[controle] B altera {collection}/{record} sem trocar o clube',
                       pb.update(collection, record, control))


def superuser_reads_all(ctx: Context) -> None:
    ctx.report.start('superuser_reads_all')
    report = ctx.report
    a, b = ctx.a, ctx.b
    both = f'club="{a.ids.club}" || club="{b.ids.club}"'
    filters = {
        Collection.USERS: f'id="{a.founder.user_id}" || id="{b.founder.user_id}"',
        Collection.CLUB: f'id="{a.ids.club}" || id="{b.ids.club}"',
        Collection.CLUB_INVITE_CONTACT: f'id="{a.founder_invite}" || id="{b.founder_invite}"',
        Collection.GLOBAL_CAUSE: '',
    }
    for collection in Collection:
        if collection is Collection.SUPERUSERS:
            continue
        response = ctx.superuser.list(collection, filter=filters.get(collection, both) or None)
        items = response.body.get('items', []) if isinstance(response.body, dict) else []
        if collection is Collection.GLOBAL_CAUSE:
            ok = response.status == 200 and len(items) == 8
        elif collection in (Collection.USERS, Collection.CLUB, Collection.CLUB_INVITE_CONTACT):
            ok = response.status == 200 and len(items) == 2
        else:
            clubs = {item.get('club') for item in items}
            ok = response.status == 200 and {a.ids.club, b.ids.club} <= clubs
        report.check(f'superuser lista {collection} de A e de B', ok, response.describe())
    invite = ctx.superuser.view(Collection.CLUB_INVITE, a.founder_invite)
    report.check(
        'superuser lê a note oculta do convite de fundador',
        invite.status == 200 and invite.body.get('note') == 'teste', invite.describe(),
    )


# ── Casos do passo 03 ───────────────────────────────────────────────────────


def claim_body(user_id: str) -> dict[str, Any]:
    return {'claimed_by': user_id, 'claimed_at': now()}


def items_of(response: Response) -> list[dict[str, Any]]:
    return response.body.get('items', []) if isinstance(response.body, dict) else []


def run_batch(actor: Pb, ops: list[BatchOp]) -> Response:
    """Batch que espera a janela de criações esvaziar e repete se o 429 vier de dentro."""
    time.sleep(5)
    for wait in (*BACKOFF_SECONDS, 0):
        response = actor.batch(ops)
        failure = batch_failure(response) if response.status == 400 else None
        if not (failure and failure[1].status == 429):
            break
        time.sleep(wait)
    return response


def public_slug_scoping(ctx: Context) -> None:
    ctx.report.start('public_slug_scoping')
    report = ctx.report
    a, b = ctx.a, ctx.b
    slug_a, slug_b = a.ids.slug, b.ids.slug
    for collection in PUBLIC_COLLECTIONS:
        rows = items_of(ctx.superuser.list(collection))
        ids_a = {row['id'] for row in rows if row['club'] == a.ids.club}
        ids_b = {row['id'] for row in rows if row['club'] == b.ids.club}
        report.check(f'{collection}: há snapshots de A e de B', bool(ids_a) and bool(ids_b), f'{ids_a} {ids_b}')

        def only(name: str, response: Response, expected: set[str]) -> None:
            got = {row['id'] for row in items_of(response)}
            report.check(name, response.status == 200 and got == expected and response.total == len(expected),
                         response.describe())

        anon = ctx.anonymous
        empty = anon.list(collection)
        report.check(f'{collection}: anônimo sem chave → vazio', empty.status == 200 and empty.total == 0,
                     empty.describe())
        only(f'[controle] {collection}: anônimo com slug de A → só A',
             anon.list(collection, query={'slug': slug_a}), ids_a)
        only(f'{collection}: anônimo com slug de B → só B',
             anon.list(collection, query={'slug': slug_b}), ids_b)
        for label, value in (('inexistente', 'nao-existe-9z'), ('vazio', ''), ('injeção', 'x" || "1"="1')):
            response = anon.list(collection, query={'slug': value})
            report.check(f'{collection}: anônimo com slug {label} → vazio',
                         response.status == 200 and response.total == 0, response.describe())
        only(f'{collection}: founder_b com slug de A → só A (B não aparece)',
             b.founder.pb.list(collection, query={'slug': slug_a}), ids_a)
        only(f'{collection}: founder_b sem chave → só B', b.founder.pb.list(collection), ids_b)
        only(f'{collection}: founder_a sem chave → só A', a.founder.pb.list(collection), ids_a)
        target = sorted(ids_a)[0]
        report.allowed(f'[controle] {collection}: anônimo vê o de A com slug_a',
                       anon.view(collection, target, query={'slug': slug_a}))
        report.denied_status(f'{collection}: anônimo vê o de A com slug_b → 404',
                             anon.view(collection, target, query={'slug': slug_b}), frozenset({404}))
        report.denied_status(f'{collection}: anônimo vê o de A sem chave → 404',
                             anon.view(collection, target), frozenset({404}))


def invite_contact_visibility(ctx: Context) -> None:
    ctx.report.start('invite_contact_visibility')
    report = ctx.report
    a, outsider = ctx.a, ctx.outsider
    pending = invite_id()
    report.allowed('founder_a cria o convite parceiro pendente novo', a.founder.pb.create(
        Collection.CLUB_INVITE,
        {
            'id': pending, 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': a.ids.club,
            'club_name': 'Lions Clube A (teste)', 'created_by': a.founder.user_id, 'expires_at': in_days(7),
        },
    ))
    report.allowed('[controle] anônimo vê o convite pendente', ctx.anonymous.view(Collection.CLUB_INVITE, pending))
    listed = ctx.anonymous.list(Collection.CLUB_INVITE_CONTACT, filter=f'invite = "{pending}"')
    report.check('anônimo não lista contato', listed.status == 200 and listed.total == 0, listed.describe())
    report.denied_status('anônimo não vê o contato do parceiro de A',
                         ctx.anonymous.view(Collection.CLUB_INVITE_CONTACT, a.partner_invite), frozenset({404}))
    contact = {'first_name': 'Fulano', 'last_name': 'Teste', 'whatsapp': '11999990000'}
    report.denied_create(outsider.pb, Collection.CLUB_INVITE_CONTACT,
                         {'id': pending, 'invite': pending, **contact})
    report.allowed('[controle] outsider cria o contato do convite que reivindicou',
                   outsider.pb.create(Collection.CLUB_INVITE_CONTACT,
                                      {'id': ctx.spare_b, 'invite': ctx.spare_b, **contact}))
    listed = outsider.pb.list(Collection.CLUB_INVITE_CONTACT)
    report.check('outsider lista só o próprio contato', listed.status == 200 and listed.total == 1,
                 listed.describe())
    report.denied_status('outsider não vê o contato do parceiro de A',
                         outsider.pb.view(Collection.CLUB_INVITE_CONTACT, a.partner_invite), frozenset({404}))
    own = a.partner.pb.view(Collection.CLUB_INVITE_CONTACT, a.partner_invite)
    report.check('[controle] partner_a vê o próprio contato',
                 own.status == 200 and own.body.get('first_name') == a.partner.person.first_name, own.describe())
    report.allowed('[controle] founder_a vê o contato do parceiro',
                   a.founder.pb.view(Collection.CLUB_INVITE_CONTACT, a.partner_invite))


def invite_lifecycle(ctx: Context) -> None:
    ctx.report.start('invite_lifecycle')
    report = ctx.report
    a, b, claimer, outsider = ctx.a, ctx.b, ctx.claimer, ctx.outsider
    ids = {name: invite_id() for name in ('expired', 'fresh', 'to_revoke', 'forged', 'noted')}
    for name, expires in (
        ('expired', pb_date(datetime.now(UTC) - timedelta(minutes=1))),
        ('fresh', in_days(7)), ('to_revoke', in_days(7)), ('forged', in_days(7)), ('noted', in_days(7)),
    ):
        report.allowed(f'superuser cria o convite {name}', ctx.superuser.create(Collection.CLUB_INVITE, {
            'id': ids[name], 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': a.ids.club,
            'club_name': 'Lions Clube A (teste)', 'note': 'segredo', 'created_by': ctx.superuser.user_id,
            'expires_at': expires,
        }))
    invite = Collection.CLUB_INVITE
    report.denied_update(claimer.pb, invite, ids['expired'], claim_body(claimer.user_id))
    report.allowed('[controle] founder_a revoga o convite', a.founder.pb.update(
        invite, ids['to_revoke'], {'revoked_at': now()}))
    report.denied_update(claimer.pb, invite, ids['to_revoke'], claim_body(claimer.user_id))
    report.denied_update(claimer.pb, invite, ids['forged'], claim_body(outsider.user_id))
    report.denied_update(ctx.anonymous, invite, ids['forged'], claim_body(claimer.user_id))
    report.denied_update(claimer.pb, invite, ids['fresh'], {'claimed_by': claimer.user_id})
    locked = {
        'kind': InviteKind.FOUNDER, 'club': b.ids.club, 'expires_at': in_days(60),
        'revoked_at': now(), 'created_by': 'x', 'club_name': 'Outro', 'role': Role.PRESIDENT,
    }
    for name, value in locked.items():
        report.denied_update(claimer.pb, invite, ids['fresh'], {**claim_body(claimer.user_id), name: value})
    # campo oculto: o PocketBase pode recusar ou ignorar o valor; o que importa é a note não mudar
    claimer.pb.update(invite, ids['noted'], {**claim_body(claimer.user_id), 'note': 'outra'})
    report.check('note oculta não é sobrescrita pelo claimer',
                 sup_get(ctx, invite, ids['noted']).get('note') == 'segredo')
    report.allowed('[controle] claimer reivindica o convite válido',
                   claimer.pb.update(invite, ids['fresh'], claim_body(claimer.user_id)))
    report.denied_update(outsider.pb, invite, ids['fresh'], claim_body(outsider.user_id))
    before = sup_get(ctx, invite, ids['fresh'])
    again = claimer.pb.update(invite, ids['fresh'], claim_body(claimer.user_id))
    report.denied_status('claimer não reivindica de novo', again, frozenset({404}))
    after = sup_get(ctx, invite, ids['fresh'])
    report.check('reivindicação repetida não mudou claimed_at', after.get('claimed_at') == before.get('claimed_at'))
    report.denied_update(a.founder.pb, invite, ids['fresh'], {'revoked_at': now()})
    report.denied_update(a.founder.pb, invite, ids['forged'], {'revoked_at': now(), 'expires_at': in_days(60)})
    report.allowed('[controle] founder_a revoga só com revoked_at',
                   a.founder.pb.update(invite, ids['forged'], {'revoked_at': now()}))
    seen = claimer.pb.view(invite, ids['fresh'])
    report.check('claimer vê o convite sem a note', seen.status == 200 and 'note' not in seen.body, seen.describe())
    seen = a.founder.pb.view(invite, ids['fresh'])
    report.check('founder_a vê o convite sem a note', seen.status == 200 and 'note' not in seen.body,
                 seen.describe())
    club = a.founder.pb.view(Collection.CLUB, a.ids.club, query={'expand': 'founder_invite'})
    expanded = club.body.get('expand', {}).get('founder_invite') if isinstance(club.body, dict) else None
    report.check('expand de founder_invite não traz a note',
                 club.status == 200 and (expanded is None or 'note' not in expanded), club.describe())
    by_note = a.founder.pb.list(invite, filter='note = "segredo"')
    report.check('note oculta não serve de filtro',
                 not (by_note.status == 200 and (by_note.total or 0) >= 1), by_note.describe())
    report.check('[controle] superuser lê a note', sup_get(ctx, invite, ids['fresh']).get('note') == 'segredo')


def immutable_club_fields(ctx: Context) -> None:
    ctx.report.start('immutable_club_fields')
    report = ctx.report
    a, b = ctx.a, ctx.b
    name = unique_name()
    locked = [
        {'name': name, 'slug': 'outro-endereco-9z9z'},
        {'name': name, 'blocked_at': now()},
        {'name': name, 'founder_invite': b.founder_invite},
    ]
    for actor in (a.founder.pb, a.partner.pb):
        for body in locked:
            report.denied_update(actor, Collection.CLUB, a.ids.club, body)
    report.allowed('[controle] founder_a altera só o nome',
                   a.founder.pb.update(Collection.CLUB, a.ids.club, {'name': name}))


def year_reopen(ctx: Context) -> None:
    ctx.report.start('year_reopen')
    report = ctx.report
    a = ctx.a
    pb = a.founder.pb
    status = Collection.LIONS_YEAR_STATUS
    target = a.year_status
    report.denied_update(pb, status, target, {'closed_at': ''})
    report.denied_update(pb, status, target, {'closed_at': '', 'reopened_at': now()})
    report.denied_update(pb, status, target, {'reopened_at': now()})
    report.denied_update(pb, status, target, {'closed_at': now(), 'lions_year': PAST_YEAR})
    report.allowed('[controle] founder_a encerra de novo com valor novo',
                   pb.update(status, target, {'closed_at': now()}))
    year = 2023
    report.denied_create(pb, status, {'id': record_id(), 'club': a.ids.club, 'lions_year': year, 'closed_at': ''})
    report.allowed('[controle] founder_a cria status encerrado', pb.create(status, {
        'id': record_id(), 'club': a.ids.club, 'lions_year': year, 'closed_at': now(),
    }))
    report.allowed('superuser reabre o ano', ctx.superuser.update(
        status, target, {'closed_at': '', 'reopened_at': now()}))
    report.allowed('founder_a encerra o ano de novo', pb.update(status, target, {'closed_at': now()}))


def term_member_swap(ctx: Context) -> None:
    ctx.report.start('term_member_swap')
    report = ctx.report
    a, b = ctx.a, ctx.b
    pb = b.founder.pb
    target = b.ids.founder_term
    current = sup_get(ctx, Collection.TERM, target).get('member')
    other = next(m for m in (b.ids.founder_member, b.ids.partner_member) if m != current)
    report.denied_update(pb, Collection.TERM, target, {'member': a.ids.founder_member})
    report.denied_update(pb, Collection.TERM, target, {'member': other, 'role': Role.SECRETARY})
    report.denied_update(pb, Collection.TERM, target, {'member': other, 'lions_year': PAST_YEAR})
    report.allowed('[controle] founder_b troca o associado por outro de B',
                   pb.update(Collection.TERM, target, {'member': other}))
    report.allowed('founder_b volta ao associado original',
                   pb.update(Collection.TERM, target, {'member': current}))


def batch_error_shape(ctx: Context) -> None:
    ctx.report.start('batch_error_shape')
    report = ctx.report
    a, b = ctx.a, ctx.b
    d = ctx.founder_d
    execute_batch(
        d.pb, founder_accept_ops(ctx.d_invite, Role.PRESIDENT, d.person, d.user_id),
        'aceite do fundador de D (batch)', report,
    )

    def attempt(ids: ClubIds, partner_invite: str) -> tuple[Response, list[BatchOp]]:
        ops = register_ops(ids, d.person, ctx.d_invite, Role.PRESIDENT, partner_invite, d.user_id, 'D')
        return run_batch(d.pb, ops), ops

    def nothing_left(label: str, ids: ClubIds) -> None:
        left = [
            (c, r) for c, r in ((Collection.CLUB, ids.club), (Collection.CLUB_ACCESS, ids.founder_access))
            if ctx.superuser.view(c, r).status != 404
        ]
        report.check(f'{label}: nada ficou gravado', not left, f'sobrou: {left}')

    ids = replace(new_club_ids(), cnpj=a.ids.cnpj)
    response, _ = attempt(ids, invite_id())
    report.batch_not_unique('batch com CNPJ repetido', response, 0, 'cnpj')
    nothing_left('CNPJ repetido', ids)
    ids = replace(new_club_ids(), slug=a.ids.slug)
    response, _ = attempt(ids, invite_id())
    report.batch_not_unique('batch com slug repetido', response, 0, 'slug')
    nothing_left('slug repetido', ids)
    ids = new_club_ids()
    response, _ = attempt(ids, b.partner_invite)
    report.batch_not_unique('batch com código de convite repetido', response, 16, 'id', PK_CODES)
    nothing_left('código de convite repetido', ids)
    ctx.d_ids = new_club_ids()
    ctx.d_partner_invite = invite_id()
    response, ops = attempt(ctx.d_ids, ctx.d_partner_invite)
    report.check('[controle] batch de D com tudo novo',
                 response.status == 200 and isinstance(response.body, list) and len(response.body) == len(ops),
                 response.describe())


def club_access_member_relation(ctx: Context) -> None:
    ctx.report.start('club_access_member_relation')
    report = ctx.report
    a, d, claimer = ctx.a, ctx.d_ids, ctx.claimer
    report.allowed('claimer reivindica o convite parceiro de D', claimer.pb.update(
        Collection.CLUB_INVITE, ctx.d_partner_invite, claim_body(claimer.user_id)))
    body = {
        'id': record_id(), 'club': d.club, 'role': Role.SECRETARY, 'user': claimer.user_id,
        'invite': ctx.d_partner_invite, 'created_by': claimer.user_id,
    }
    report.denied_create(claimer.pb, Collection.CLUB_ACCESS, {**body, 'member': a.ids.founder_member})
    report.allowed('[controle] claimer cria o acesso sem member', claimer.pb.create(Collection.CLUB_ACCESS, body))
    report.denied_update(claimer.pb, Collection.CLUB_ACCESS, body['id'], {'member': a.ids.partner_member})
    report.allowed('[controle] claimer aponta o acesso para um associado de D', claimer.pb.update(
        Collection.CLUB_ACCESS, body['id'], {'member': d.founder_member}))


def uniqueness(ctx: Context) -> None:
    ctx.report.start('uniqueness')
    report = ctx.report
    a, outsider = ctx.a, ctx.outsider
    pb = a.founder.pb
    club = a.ids.club
    f = frozenset
    report.not_unique('lions_year_status (club, lions_year)', pb.create(Collection.LIONS_YEAR_STATUS, {
        'id': record_id(), 'club': club, 'lions_year': OLD_YEAR, 'closed_at': now(),
        'closed_by': a.founder.user_id,
    }), f({'club', 'lions_year'}))
    report.not_unique('public_year (club, lions_year)', pb.create(Collection.PUBLIC_YEAR, {
        'id': record_id(), 'club': club, 'lions_year': CURRENT_YEAR, 'status': {}, 'scores': [],
        'statements': {},
    }), f({'club', 'lions_year'}))
    report.not_unique('public_club.club', pb.create(Collection.PUBLIC_CLUB, {
        'id': record_id(), 'club': club, 'name': 'Outro', 'points_table': [], 'years': [],
    }), f({'club'}))
    report.not_unique('term (club, lions_year, role)', pb.create(Collection.TERM, {
        'id': record_id(), 'club': club, 'lions_year': CURRENT_YEAR, 'role': Role.PRESIDENT,
        'member': a.ids.founder_member,
    }), f({'club', 'lions_year', 'role'}))
    report.not_unique('club.founder_invite', pb.create(Collection.CLUB, {
        'id': record_id(), 'founder_invite': a.founder_invite, 'name': unique_name(),
        'cnpj': digits(14), 'slug': f'x{record_id()}',
    }), f({'founder_invite'}))
    report.not_unique('club_invite_contact.invite', a.partner.pb.create(Collection.CLUB_INVITE_CONTACT, {
        'id': invite_id(), 'invite': a.partner_invite, 'first_name': 'Outro', 'last_name': 'Contato',
        'whatsapp': '11999990000',
    }), f({'invite'}))

    taken = invite_id()
    report.allowed('founder_a cria convite parceiro de cargo ocupado', pb.create(Collection.CLUB_INVITE, {
        'id': taken, 'kind': InviteKind.PARTNER, 'role': Role.PRESIDENT, 'club': club,
        'club_name': 'Lions Clube A (teste)', 'created_by': a.founder.user_id, 'expires_at': in_days(7),
    }))
    report.allowed('outsider reivindica esse convite', outsider.pb.update(
        Collection.CLUB_INVITE, taken, claim_body(outsider.user_id)))
    report.not_unique('club_access (club, role)', outsider.pb.create(Collection.CLUB_ACCESS, {
        'id': record_id(), 'club': club, 'role': Role.PRESIDENT, 'user': outsider.user_id, 'invite': taken,
        'created_by': outsider.user_id,
    }), f({'club', 'role'}))
    mine = ctx.superuser.list(
        Collection.CLUB_ACCESS, filter=f'club = "{club}" && user = "{outsider.user_id}"')
    report.check('outsider não ganhou acesso em A', mine.status == 200 and mine.total == 0, mine.describe())
    report.allowed('superuser revoga o convite deixado (limpeza)', ctx.superuser.update(
        Collection.CLUB_INVITE, taken, {'revoked_at': now()}))

    found = items_of(ctx.superuser.list(Collection.CLUB, filter=f'founder_invite = "{ctx.c_invite}"'))
    if found:
        club_c = found[0]['id']
    else:
        club_c = record_id()
        report.allowed('superuser cria o clube C descartável', ctx.superuser.create(Collection.CLUB, {
            'id': club_c, 'name': 'Clube C', 'cnpj': digits(14), 'slug': f'c{record_id()}',
        }))
    taken_access = sup_get(ctx, Collection.CLUB_ACCESS, a.ids.partner_access)
    other = record_id()
    response = ctx.superuser.create(Collection.CLUB_ACCESS, {
        'id': other, 'club': club_c, 'role': Role.PRESIDENT, 'user': outsider.user_id,
        'invite': taken_access.get('invite'),
    })
    report.not_unique('club_access.invite (superuser)', response, f({'invite'}))
    report.denied_status('o acesso duplicado não existe', ctx.superuser.view(Collection.CLUB_ACCESS, other),
                         frozenset({404}))


def blocked_club(ctx: Context) -> None:
    ctx.report.start('blocked_club')
    report = ctx.report
    a = ctx.a
    pb = a.founder.pb
    club = a.ids.club
    slug = {'slug': a.ids.slug}
    anon = ctx.anonymous

    def member_body() -> dict[str, Any]:
        return {'id': record_id(), 'club': club, 'first_name': 'Durante', 'last_name': 'Bloqueio', 'active': True}

    def activity_body() -> dict[str, Any]:
        return {
            'id': record_id(), 'club': club, 'activity_type': a.ids.type_ids[0], 'name': unique_name(),
            'date': ACTIVITY_DATE, 'lions_year': CURRENT_YEAR, 'points': 5,
        }

    member = member_body()
    report.allowed('[controle] founder_a cria associado', pb.create(Collection.MEMBER, member))
    presence = {'id': record_id(), 'club': club, 'activity': a.activity, 'member': member['id']}
    report.allowed('[controle] founder_a cria presença', pb.create(Collection.ATTENDANCE, presence))
    seen = anon.list(Collection.PUBLIC_CLUB, query=slug)
    report.check('[controle] anônimo vê public_club de A', seen.status == 200 and seen.total == 1, seen.describe())
    years = anon.list(Collection.PUBLIC_YEAR, query=slug)
    report.check('[controle] anônimo vê public_year de A', years.status == 200 and (years.total or 0) >= 1,
                 years.describe())
    public_year = items_of(years)[0]['id'] if items_of(years) else a.public_year

    report.allowed('superuser bloqueia o clube A', ctx.superuser.update(Collection.CLUB, club, {'blocked_at': now()}))
    report.denied_create(pb, Collection.MEMBER, member_body())
    report.denied_create(pb, Collection.ACTIVITY, activity_body())
    report.denied_create(pb, Collection.ATTENDANCE, {
        'id': record_id(), 'club': club, 'activity': a.activity, 'member': member['id']})
    report.denied_update(pb, Collection.MEMBER, member['id'], {'first_name': unique_name()})
    report.denied_update(pb, Collection.ACTIVITY, a.activity, {'name': unique_name()})
    report.denied_delete(pb, Collection.ATTENDANCE, presence['id'])
    report.denied_update(pb, Collection.CLUB, club, {'blocked_at': ''})
    report.allowed_list(pb, Collection.MEMBER, a.ids.founder_member)
    for collection in PUBLIC_COLLECTIONS:
        hidden = anon.list(collection, query=slug)
        report.check(f'{collection}: clube bloqueado some da página pública',
                     hidden.status == 200 and hidden.total == 0, hidden.describe())
    report.denied_status('public_club de clube bloqueado → 404', anon.view(
        Collection.PUBLIC_CLUB, club, query=slug), frozenset({404}))
    report.denied_status('public_year de clube bloqueado → 404', anon.view(
        Collection.PUBLIC_YEAR, public_year, query=slug), frozenset({404}))

    report.allowed('superuser desbloqueia o clube A', ctx.superuser.update(Collection.CLUB, club, {'blocked_at': ''}))
    member = member_body()
    report.allowed('[controle] depois: cria associado', pb.create(Collection.MEMBER, member))
    report.allowed('[controle] depois: cria atividade', pb.create(Collection.ACTIVITY, activity_body()))
    again = {'id': record_id(), 'club': club, 'activity': a.activity, 'member': member['id']}
    report.allowed('[controle] depois: cria presença', pb.create(Collection.ATTENDANCE, again))
    report.allowed('[controle] depois: apaga a presença', pb.delete(Collection.ATTENDANCE, again['id']), 204)
    seen = anon.list(Collection.PUBLIC_CLUB, query=slug)
    report.check('[controle] depois: public_club volta', seen.status == 200 and seen.total == 1, seen.describe())
    years = anon.list(Collection.PUBLIC_YEAR, query=slug)
    report.check('[controle] depois: public_year volta', years.status == 200 and (years.total or 0) >= 1,
                 years.describe())


def pending_password_change(ctx: Context) -> None:
    ctx.report.start('pending_password_change')
    report = ctx.report
    a, b = ctx.a, ctx.b
    partner = a.partner
    base = ctx.server.base_url
    reset = {'password': RESET_PASSWORD, 'passwordConfirm': RESET_PASSWORD, 'must_change_password': True}
    refused = frozenset({403, 404})

    def old_password_still_works(label: str, account: Account, password: str) -> None:
        report.check(f'{label}: a senha antiga segue valendo', password_works(base, account.email, password))

    report.denied_status('founder_b não redefine a senha de partner_a',
                         b.founder.pb.update(Collection.USERS, partner.user_id, reset), refused)
    old_password_still_works('após founder_b', partner, ctx.partner_a_password)
    response = a.founder.pb.update(Collection.USERS, partner.user_id, {
        'password': RESET_PASSWORD, 'passwordConfirm': RESET_PASSWORD})
    report.denied_status('founder_a não redefine a senha sem a flag', response, refused)
    old_password_still_works('após redefinir sem a flag', partner, ctx.partner_a_password)
    report.denied_update(a.founder.pb, Collection.USERS, partner.user_id, {
        'email': '11999990099@clube.invalid', 'must_change_password': True})
    own = a.founder.pb.update(Collection.USERS, a.founder.user_id, reset)
    report.denied_status('founder_a não troca a própria senha sem oldPassword', own, frozenset({400}))
    old_password_still_works('após o pedido sem oldPassword', a.founder, PASSWORD)
    report.allowed('[controle] founder_a redefine a senha de partner_a',
                   a.founder.pb.update(Collection.USERS, partner.user_id, reset))
    pending = ctx.anonymous.login(Collection.USERS, partner.email, RESET_PASSWORD, label='partner_a')
    report.check('partner_a entra com a senha nova e a flag ligada',
                 sup_get(ctx, Collection.USERS, partner.user_id).get('must_change_password') is True)

    member = a.ids.founder_member
    report.denied_list(pending, Collection.MEMBER, member)
    report.denied_view(pending, Collection.CLUB, a.ids.club)
    report.denied_create(pending, Collection.MEMBER, {
        'id': record_id(), 'club': a.ids.club, 'first_name': 'Pendente', 'last_name': 'Teste', 'active': True})
    report.denied_update(pending, Collection.MEMBER, member, {'first_name': unique_name()})
    listed = pending.list(Collection.USERS)
    report.check('conta pendente lista só o próprio registro', listed.status == 200 and listed.total == 1,
                 listed.describe())
    report.denied_status('conta pendente não vê o dirigente',
                         pending.view(Collection.USERS, a.founder.user_id), frozenset({404}))
    report.denied_status('conta pendente não redefine a senha de founder_a',
                         pending.update(Collection.USERS, a.founder.user_id, reset), refused)
    old_password_still_works('após a conta pendente', a.founder, PASSWORD)
    report.denied_update(pending, Collection.USERS, partner.user_id, {'must_change_password': False})
    report.allowed('[controle] conta pendente altera outro campo próprio',
                   pending.update(Collection.USERS, partner.user_id, {'saw_officer_notice': True}))
    report.allowed('[controle] conta pendente troca a senha', pending.update(Collection.USERS, partner.user_id, {
        'password': CHANGED_PASSWORD, 'passwordConfirm': CHANGED_PASSWORD, 'oldPassword': RESET_PASSWORD,
        'must_change_password': False,
    }))
    partner.pb = ctx.anonymous.login(Collection.USERS, partner.email, CHANGED_PASSWORD, label='partner_a')
    ctx.partner_a_password = CHANGED_PASSWORD
    report.allowed_list(partner.pb, Collection.MEMBER, member)


def revoked_access_stays_out(ctx: Context) -> None:
    ctx.report.start('revoked_access_stays_out')
    report = ctx.report
    a, d = ctx.a, ctx.founder_d
    partner = a.partner
    invite = Collection.CLUB_INVITE
    report.allowed_list(partner.pb, Collection.MEMBER, a.ids.founder_member)
    access = sup_get(ctx, Collection.CLUB_ACCESS, a.ids.partner_access)
    old_invite = access.get('invite', '')
    report.allowed('superuser apaga o acesso de partner_a',
                   ctx.superuser.delete(Collection.CLUB_ACCESS, a.ids.partner_access), 204)
    report.allowed('superuser revoga o convite de partner_a',
                   ctx.superuser.update(invite, old_invite, {'revoked_at': now()}))
    report.denied_list(partner.pb, Collection.MEMBER, a.ids.founder_member)
    report.denied_create(partner.pb, Collection.CLUB_ACCESS, {
        'id': record_id(), 'club': a.ids.club, 'role': Role.SECRETARY, 'user': partner.user_id,
        'invite': old_invite, 'created_by': partner.user_id,
    })
    report.denied_update(partner.pb, invite, old_invite, {'revoked_at': ''})
    before = sup_get(ctx, invite, old_invite)
    response = partner.pb.update(invite, old_invite, claim_body(partner.user_id))
    report.denied_status('partner_a não reivindica o convite antigo', response, frozenset({404}))
    after = sup_get(ctx, invite, old_invite)
    report.check('o convite antigo não mudou',
                 all(after.get(k) == before.get(k) for k in ('claimed_at', 'revoked_at')))

    fresh = invite_id()
    report.allowed('[controle] founder_a cria convite parceiro novo', a.founder.pb.create(invite, {
        'id': fresh, 'kind': InviteKind.PARTNER, 'role': Role.SECRETARY, 'club': a.ids.club,
        'club_name': 'Lions Clube A (teste)', 'created_by': a.founder.user_id, 'expires_at': in_days(7),
    }))
    report.allowed('[controle] partner_a reivindica o convite novo',
                   partner.pb.update(invite, fresh, claim_body(partner.user_id)))
    report.allowed('[controle] partner_a recria o acesso com o convite novo',
                   partner.pb.create(Collection.CLUB_ACCESS, {
                       'id': record_id(), 'club': a.ids.club, 'role': Role.SECRETARY, 'user': partner.user_id,
                       'invite': fresh, 'created_by': partner.user_id, 'member': a.ids.partner_member,
                   }))
    report.allowed_list(partner.pb, Collection.MEMBER, a.ids.founder_member)

    # fundador: a recusa vem da revogação, não de outra coisa
    ids = ctx.d_ids
    recreate = {
        'club': ids.club, 'role': Role.PRESIDENT, 'user': d.user_id, 'invite': ctx.d_invite,
        'created_by': d.user_id,
    }
    report.allowed('superuser apaga o acesso de founder_d (convite intacto)',
                   ctx.superuser.delete(Collection.CLUB_ACCESS, ids.founder_access), 204)
    again = {'id': record_id(), **recreate}
    report.allowed('[controle] founder_d recria o acesso com a prova ainda válida',
                   d.pb.create(Collection.CLUB_ACCESS, again))
    report.allowed('superuser apaga o acesso de novo', ctx.superuser.delete(Collection.CLUB_ACCESS, again['id']), 204)
    report.allowed('superuser revoga o convite de fundador de D',
                   ctx.superuser.update(invite, ctx.d_invite, {'revoked_at': now()}))
    report.denied_create(d.pb, Collection.CLUB_ACCESS, {'id': record_id(), **recreate})


def rate_limit_429(ctx: Context) -> None:
    ctx.report.start('rate_limit_429')
    report = ctx.report
    statuses: list[int] = []
    for _ in range(40):
        response = ctx.anonymous.view(Collection.CLUB_INVITE, invite_id(), retry_429=False)
        statuses.append(response.status)
        if response.status == 429:
            break
    report.check(f'429 em até 31 pedidos (veio no {len(statuses)}º)',
                 statuses[-1] == 429 and len(statuses) <= 31, str(statuses))
    report.check('os pedidos antes do 429 deram 404', all(s == 404 for s in statuses[:-1]), str(statuses))
    listed = ctx.a.founder.pb.list(Collection.MEMBER)
    report.check('o limite é só da rota de convite (founder_a lista associados)',
                 listed.status == 200, listed.describe())


CASES: list[Callable[[Context], None]] = [
    synthetic_email,
    seed_identities,
    sequential_control,
    batch_proof,
    batch_atomicity,
    seed_fixtures,
    anonymous_sweep,
    outsider_sweep,
    club_a_vs_b,
    cross_club_relations,
    superuser_reads_all,
    public_slug_scoping,
    invite_contact_visibility,
    invite_lifecycle,
    immutable_club_fields,
    year_reopen,
    term_member_swap,
    batch_error_shape,
    club_access_member_relation,
    uniqueness,
    blocked_club,
    pending_password_change,
    revoked_access_stays_out,
    rate_limit_429,
]


def main() -> int:
    parser = argparse.ArgumentParser(description='Teste de permissões do PocketBase por HTTP.')
    parser.add_argument('--binary', default='.pocketbase/pocketbase')
    parser.add_argument('--migrations-dir', default='pb_migrations')
    parser.add_argument('--keep-data', action='store_true')
    args = parser.parse_args()
    with Server(ROOT / args.binary, ROOT / args.migrations_dir, args.keep_data) as server:
        ctx = Context(server, Report(server.superuser), Pb(server.base_url))
        for case in CASES:
            case(ctx)
        print(f'\n{ctx.report.total} verificações, {ctx.report.failures()} falhas')
        return Exit.FAILED if ctx.report.failures() else Exit.OK


if __name__ == '__main__':
    sys.exit(main())
