/// <reference path="../.pocketbase/pb_data/types.d.ts" />
// Semente das 8 causas globais e configurações do servidor.
//
// Batch 300 pedidos / 10 s: uma reunião com 60 presenças, ou a importação de
// 60 nomes, vira um lote só (o padrão é 50 pedidos e 3 s).
// Limite de 30 pedidos por minuto em `club_invite`: o `view` anônimo por
// código não pode virar tentativa em massa. Ligar `rateLimits` também ativa as
// regras padrão do servidor, que ficam como estão.

const CAUSES = [
  'Câncer Infantil', 'Diabetes', 'Esforços Humanitários', 'Fome',
  'Juventude', 'Meio Ambiente', 'Socorro em Catástrofes', 'Visão',
]
const INVITE_LABEL = '/api/collections/club_invite/records/'

migrate((app) => {
  const col = app.findCollectionByNameOrId('global_cause')
  for (const name of CAUSES) {
    const record = new Record(col)
    record.set('name', name)
    app.save(record)
  }

  const settings = app.settings()
  settings.batch.enabled = true
  settings.batch.maxRequests = 300
  settings.batch.timeout = 10
  settings.rateLimits.enabled = true
  settings.rateLimits.rules = [
    ...settings.rateLimits.rules,
    { label: INVITE_LABEL, maxRequests: 30, duration: 60, audience: '' },
  ]
  app.save(settings)
}, (app) => {
  for (const name of CAUSES) {
    const record = app.findFirstRecordByData('global_cause', 'name', name)
    app.delete(record)
  }

  const settings = app.settings()
  settings.batch.enabled = false
  settings.batch.maxRequests = 50
  settings.batch.timeout = 3
  settings.rateLimits.rules = settings.rateLimits.rules.filter((r) => r.label !== INVITE_LABEL)
  settings.rateLimits.enabled = false
  app.save(settings)
})
