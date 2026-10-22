/// <reference path="../.pocketbase/pb_data/types.d.ts" />
// Schema e autorização do Lions Pontos.
//
// Dono = clube: quem lê e escreve é o dirigente com linha em `club_access`.
// O servidor guarda só schema (tipo + obrigatório) e autorização; regra de
// negócio (formato, limites, ano encerrado) fica no domain do app.
// Exceções públicas: `users.create`, `club_invite.view` (convite ainda não
// reivindicado) e a leitura de `public_club`/`public_year` com `?slug=`.

const OFFICER_OK = '@request.auth.must_change_password = false'
const SIGNED_IN = '@request.auth.id != ""'
const IS_USER = '@request.auth.collectionName = "users"'
const CLUB_OFFICER = `club.club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`
const BODY_CLUB_OFFICER = `@request.body.club.club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`
const CLUB_ACTIVE = 'club.blocked_at = ""'
const BODY_CLUB_ACTIVE = '@request.body.club.blocked_at = ""'
const KEEP_CLUB = '@request.body.club:isset = false'
const COLLEAGUE = `id != @request.auth.id && club_access_via_user.club.club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`
const unset = (...fields) => fields.map((f) => `@request.body.${f}:isset = false`).join(' && ')
const any = (...parts) => parts.map((p) => `(${p})`).join(' || ')

const C = CLUB_OFFICER
const BC = BODY_CLUB_OFFICER
const USERS_ID = '_pb_users_auth_'
const AUTODATES = [
  { name: 'created', type: 'autodate', onCreate: true, onUpdate: false },
  { name: 'updated', type: 'autodate', onCreate: true, onUpdate: true },
]
const rel = (name, collectionId, { required = false, cascade = false } = {}) => ({
  name, type: 'relation', collectionId, maxSelect: 1, required, cascadeDelete: cascade,
})
const date = (name) => ({ name, type: 'date' })
const text = (name, extra = {}) => ({ name, type: 'text', ...extra })
const int = (name, required = false) => ({ name, type: 'number', onlyInt: true, required })
const roleField = (required) => ({
  name: 'role', type: 'select', maxSelect: 1, required, values: ['president', 'secretary'],
})
const CREATED_ORDER = [
  'club', 'club_invite', 'club_invite_contact', 'member', 'club_access', 'term', 'global_cause',
  'activity_type', 'activity', 'attendance', 'lions_year_status', 'public_club', 'public_year',
]

// Mesma regra para `public_club` e `public_year`: com `?slug=` só o ramo
// público; sem `?slug=`, o dirigente vê apenas os do próprio clube.
const PUBLIC_READ = any(
  'club.blocked_at = "" && club.slug = @request.query.slug',
  `@request.query.slug:isset = false && ${C}`,
)

migrate((app) => {
  // 1. users
  const users = app.findCollectionByNameOrId('users')
  users.fields.add(new BoolField({ name: 'must_change_password' }))
  users.fields.add(new BoolField({ name: 'saw_officer_notice' }))
  users.fields.getByName('password').min = 6
  app.save(users)

  // 2. coleções sem regras (travadas), na ordem das referências
  const make = (name, fields, indexes = []) => {
    const c = new Collection({ type: 'base', name, fields: [...fields, ...AUTODATES], indexes })
    app.save(c)
    return c
  }
  const club = make('club', [
    text('name'), text('city'), text('state'), text('division'), text('district'),
    text('cnpj', { required: true }), text('address'),
    text('president_name'), text('president_whatsapp'), text('secretary_name'), text('secretary_whatsapp'),
    text('slug', { required: true }), date('blocked_at'),
  ], [
    'CREATE UNIQUE INDEX idx_club_slug ON club (slug)',
    'CREATE UNIQUE INDEX idx_club_cnpj ON club (cnpj)',
  ])
  const invite = make('club_invite', [
    text('id', { min: 6, max: 6, primaryKey: true, system: true, autogeneratePattern: '' }),
    { name: 'kind', type: 'select', maxSelect: 1, required: true, values: ['founder', 'partner'] },
    roleField(false),
    rel('club', club.id, { cascade: true }),
    text('club_name'), { name: 'note', type: 'text', hidden: true },
    text('created_by'), date('expires_at'), date('revoked_at'), date('claimed_at'),
    rel('claimed_by', USERS_ID),
  ], [
    'CREATE INDEX idx_club_invite_club ON club_invite (club)',
    'CREATE INDEX idx_club_invite_claimed_by ON club_invite (claimed_by)',
  ])
  make('club_invite_contact', [
    text('id', { min: 6, max: 6, primaryKey: true, system: true, autogeneratePattern: '' }),
    rel('invite', invite.id, { required: true, cascade: true }),
    text('first_name'), text('last_name'), text('whatsapp'),
  ], ['CREATE UNIQUE INDEX idx_club_invite_contact_invite ON club_invite_contact (invite)'])
  const member = make('member', [
    rel('club', club.id, { required: true, cascade: true }),
    text('first_name'), text('last_name'), { name: 'active', type: 'bool' },
  ], ['CREATE INDEX idx_member_club ON member (club)'])
  make('club_access', [
    rel('club', club.id, { required: true, cascade: true }),
    roleField(true),
    rel('member', member.id),
    rel('user', USERS_ID, { required: true, cascade: true }),
    rel('invite', invite.id),
    text('created_by'),
  ], [
    'CREATE INDEX idx_club_access_club ON club_access (club)',
    'CREATE INDEX idx_club_access_user ON club_access (user)',
    'CREATE UNIQUE INDEX idx_club_access_club_role ON club_access (club, role)',
    "CREATE UNIQUE INDEX idx_club_access_invite ON club_access (invite) WHERE invite != ''",
  ])
  make('term', [
    rel('club', club.id, { required: true, cascade: true }),
    int('lions_year', true), roleField(true),
    rel('member', member.id, { required: true }),
  ], ['CREATE UNIQUE INDEX idx_term_club_year_role ON term (club, lions_year, role)'])
  const cause = make('global_cause', [text('name'), date('archived_at')])
  const type = make('activity_type', [
    rel('club', club.id, { required: true, cascade: true }),
    text('name'), text('description'), int('default_points'), date('archived_at'),
  ], ['CREATE INDEX idx_activity_type_club ON activity_type (club)'])
  const activity = make('activity', [
    rel('club', club.id, { required: true, cascade: true }),
    rel('activity_type', type.id, { required: true }),
    text('name'), { name: 'date', type: 'date', required: true }, int('lions_year', true), int('points'),
    text('note'), rel('global_cause', cause.id), date('canceled_at'), text('canceled_by'), text('created_by'),
  ], [
    'CREATE INDEX idx_activity_club_year ON activity (club, lions_year)',
    'CREATE INDEX idx_activity_activity_type ON activity (activity_type)',
  ])
  make('attendance', [
    rel('club', club.id, { required: true, cascade: true }),
    rel('activity', activity.id, { required: true, cascade: true }),
    rel('member', member.id, { required: true, cascade: true }),
  ], [
    'CREATE INDEX idx_attendance_club ON attendance (club)',
    'CREATE INDEX idx_attendance_activity ON attendance (activity)',
    'CREATE INDEX idx_attendance_member ON attendance (member)',
  ])
  make('lions_year_status', [
    rel('club', club.id, { required: true, cascade: true }),
    int('lions_year', true), date('closed_at'), text('closed_by'), date('reopened_at'),
  ], ['CREATE UNIQUE INDEX idx_lions_year_status_club_year ON lions_year_status (club, lions_year)'])
  make('public_club', [
    rel('club', club.id, { required: true, cascade: true }),
    text('name'),
    { name: 'points_table', type: 'json', maxSize: 2000000 },
    { name: 'years', type: 'json', maxSize: 2000000 },
  ], ['CREATE UNIQUE INDEX idx_public_club_club ON public_club (club)'])
  make('public_year', [
    rel('club', club.id, { required: true, cascade: true }),
    int('lions_year', true),
    { name: 'status', type: 'json', maxSize: 2000000 },
    { name: 'scores', type: 'json', maxSize: 2000000 },
    { name: 'statements', type: 'json', maxSize: 2000000 },
  ], ['CREATE UNIQUE INDEX idx_public_year_club_year ON public_year (club, lions_year)'])

  // 3. relação circular: club.founder_invite
  club.fields.add(new RelationField({
    name: 'founder_invite', collectionId: invite.id, maxSelect: 1, cascadeDelete: false,
  }))
  club.addIndex('idx_club_founder_invite', true, 'founder_invite', "founder_invite != ''")
  app.save(club)

  // 4. regras (cada operando de `||` entre parênteses)
  const CLAIM = [
    SIGNED_IN, IS_USER, 'claimed_at = ""', 'revoked_at = ""', '(expires_at = "" || expires_at > @now)',
    '@request.body.claimed_by = @request.auth.id', '@request.body.claimed_at != ""',
    unset('kind', 'club', 'expires_at', 'revoked_at', 'note', 'created_by', 'club_name'),
    '(@request.body.role:isset = false || role = "")',
  ].join(' && ')
  const REVOKE = [
    C, 'claimed_at = ""', '@request.body.revoked_at != ""',
    unset('kind', 'role', 'club', 'club_name', 'note', 'created_by', 'expires_at', 'claimed_at', 'claimed_by'),
  ].join(' && ')
  const OWN_CLAIM = `${SIGNED_IN} && claimed_by = @request.auth.id`
  const CONTACT_READ = any(
    `${SIGNED_IN} && invite.claimed_by = @request.auth.id`,
    `invite.club.club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`,
  )
  const USERS_READ = any(
    'id = @request.auth.id',
    `club_access_via_user.club.club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`,
  )
  const MEMBER_SAME = '@request.body.member.club = @request.body.club'
  const KEEP_OR_SAME_MEMBER = '(@request.body.member:isset = false || @request.body.member.club = club)'

  const rules = {
    users: {
      list: USERS_READ, view: USERS_READ, create: '',
      update: any(
        'id = @request.auth.id && (@request.body.must_change_password:isset = false || @request.body.must_change_password = true || @request.body.password:isset = true)',
        `${COLLEAGUE} && @request.body.must_change_password = true && @request.body.email:isset = false`),
      delete: null, manage: COLLEAGUE,
    },
    club: {
      list: `club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`,
      view: `club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK}`,
      create: [SIGNED_IN, IS_USER, '@request.body.founder_invite.kind = "founder"',
        '@request.body.founder_invite.claimed_by = @request.auth.id',
        '@request.body.founder_invite.revoked_at = ""', '@request.body.blocked_at:isset = false'].join(' && '),
      update: `club_access_via_club.user ?= @request.auth.id && ${OFFICER_OK} && ${unset('slug', 'blocked_at', 'founder_invite')}`,
    },
    member: { list: C, view: C, create: `${BC} && ${BODY_CLUB_ACTIVE}`, update: `${C} && ${CLUB_ACTIVE} && ${KEEP_CLUB}`,
      delete: `${C} && ${CLUB_ACTIVE}` },
    club_invite: {
      list: any(OWN_CLAIM, C),
      view: any('claimed_at = ""', OWN_CLAIM, C),
      create: `@request.body.kind = "partner" && ${BC} && @request.body.created_by = @request.auth.id && ${unset('claimed_by', 'claimed_at', 'revoked_at')}`,
      update: any(CLAIM, REVOKE),
    },
    club_invite_contact: {
      list: CONTACT_READ, view: CONTACT_READ,
      create: `${SIGNED_IN} && @request.body.invite.claimed_by = @request.auth.id`, update: null,
    },
    club_access: {
      list: C, view: C,
      create: [SIGNED_IN, '@request.body.user = @request.auth.id',
        '@request.body.invite.claimed_by = @request.auth.id', '@request.body.invite.revoked_at = ""',
        '@request.body.invite.role = @request.body.role',
        '(@request.body.invite.club = @request.body.club || @request.body.club.founder_invite = @request.body.invite)',
        '(@request.body.member:isset = false || @request.body.member.club = @request.body.club)',
      ].join(' && '),
      update: `${C} && ${KEEP_CLUB} && ${unset('user', 'role', 'invite')} && @request.body.member.club = club`,
    },
    term: {
      list: C, view: C, create: `${BC} && ${MEMBER_SAME}`,
      update: `${C} && ${KEEP_CLUB} && ${unset('lions_year', 'role')} && ${KEEP_OR_SAME_MEMBER}`,
      delete: C,
    },
    global_cause: { list: SIGNED_IN, view: SIGNED_IN, create: null, update: null },
    activity_type: { list: C, view: C, create: BC, update: `${C} && ${KEEP_CLUB}`, delete: C },
    activity: {
      list: C, view: C,
      create: `${BC} && ${BODY_CLUB_ACTIVE} && @request.body.activity_type.club = @request.body.club`,
      update: `${C} && ${CLUB_ACTIVE} && ${KEEP_CLUB} && (@request.body.activity_type:isset = false || @request.body.activity_type.club = club)`,
      delete: `${C} && ${CLUB_ACTIVE}`,
    },
    attendance: {
      list: C, view: C,
      create: `${BC} && ${BODY_CLUB_ACTIVE} && @request.body.activity.club = @request.body.club && ${MEMBER_SAME}`,
      update: null, delete: `${C} && ${CLUB_ACTIVE}`,
    },
    lions_year_status: {
      list: C, view: C, create: `${BC} && @request.body.closed_at != "" && ${unset('reopened_at')}`,
      update: `${C} && ${KEEP_CLUB} && @request.body.lions_year:isset = false && @request.body.closed_at != "" && ${unset('reopened_at')}`,
      // Só apaga linha já reaberta pelo admin: apagar não pode reabrir o ano.
      delete: `${C} && reopened_at != ""`,
    },
    public_club: { list: PUBLIC_READ, view: PUBLIC_READ, create: BC, update: `${C} && ${KEEP_CLUB}`, delete: C },
    public_year: { list: PUBLIC_READ, view: PUBLIC_READ, create: BC, update: `${C} && ${KEEP_CLUB}`, delete: C },
  }
  for (const [name, r] of Object.entries(rules)) {
    const c = app.findCollectionByNameOrId(name)
    c.listRule = r.list
    c.viewRule = r.view
    c.createRule = r.create
    c.updateRule = r.update
    c.deleteRule = r.delete ?? null
    if (name === 'users') c.manageRule = r.manage
    app.save(c)
  }
}, (app) => {
  // Só para ensaio local: não preserva dados.
  const club = app.findCollectionByNameOrId('club')
  club.removeIndex('idx_club_founder_invite')
  club.fields.removeByName('founder_invite')
  app.save(club)

  // Zera as regras antes, para nenhuma delas citar uma coleção já apagada.
  for (const name of [...CREATED_ORDER].reverse()) {
    const c = app.findCollectionByNameOrId(name)
    c.listRule = c.viewRule = c.createRule = c.updateRule = c.deleteRule = null
    app.save(c)
  }
  for (const name of [...CREATED_ORDER].reverse()) {
    app.delete(app.findCollectionByNameOrId(name))
  }

  const users = app.findCollectionByNameOrId('users')
  users.fields.removeByName('must_change_password')
  users.fields.removeByName('saw_officer_notice')
  users.fields.getByName('password').min = 8
  users.listRule = users.viewRule = users.updateRule = users.deleteRule = 'id = @request.auth.id'
  users.createRule = ''
  users.manageRule = null
  app.save(users)
})
