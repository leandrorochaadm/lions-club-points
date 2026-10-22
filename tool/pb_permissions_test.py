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
from dataclasses import dataclass, field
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
    invites: dict[str, str] = {}
    for key in ('A', 'B', 'C'):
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
