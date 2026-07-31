# Lions Pontos

Plataforma **multi-clube** de pontos de participação de associados de clubes de
serviço, a começar pelo Lions Clube de Ji-Paraná. PWA em Flutter Web, com
Supabase como backend — sem backend próprio.

O clube premia anualmente o **associado mais atuante**. Hoje isso é apurado
relendo as atas em papel e somando presenças à mão numa planilha, no fim do ano
leonístico. Aqui, presidente e secretário lançam presença logo após cada
atividade, o ranking fica público por um link que nunca muda, e cada lançamento
carrega rastro de autoria e data.

## Rodar

Tudo pelo **fvm** — a versão do Flutter está fixada em `.fvmrc` (3.44.8). Nunca
rode `flutter upgrade` global: a resolução de dependências depende dessa versão
exata.

```bash
fvm flutter pub get

fvm flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=PUBLIC_HOST=lions-pontos.pages.dev

fvm flutter analyze
fvm flutter test
fvm flutter test --coverage && fvm dart run tool/check_coverage.dart

# Geração de código (freezed + json_serializable + riverpod_generator).
# Os arquivos gerados são versionados: clonar e rodar funciona sem gerar nada.
fvm dart run build_runner build
fvm dart run build_runner watch
```

Uma vez por clone, ligue os hooks — o Git não os traz sozinho, ficam em
`tool/hooks/`. O `pre-commit` regenera o código e inclui no commit o que tiver
mudado, para que o CI não descubra depois do push que um `*.g.dart` ficou para
trás:

```bash
git config core.hooksPath tool/hooks
```

## Onde está o quê

```
lib/
  core/
    config/     ambiente, estratégia de URL, download e convite de instalação
    data/       base dos datasources
    domain/     ano leonístico
    error/      exceções, falhas, Result e as peças de fronteira
    providers/  cliente do Supabase e relógio
    routing/    endereços e roteador
    theme/      o único arquivo que declara cor, raio e tamanho de fonte
    ui/         AsyncView, SubmitBar, estados, andaime de tela
    utils/      formatação e validação de forma
    strings.dart  todos os textos da interface
  features/
    activities/ tipos de atividade, atividades e presença
    admin/      as três ações excepcionais do administrador
    auth/       entrada no sistema
    bonus/      motivos e lançamentos avulsos
    club/       cadastro, acessos, mandatos e encerramento do ano
    members/    associados
    ranking/    ranking, extrato, tabela de pontos, compartilhamento e planilha
supabase/       esquema versionado, RLS, gatilhos e massa de dados
tool/           geração de ícones e conferência de cobertura
```

Cada feature tem `domain/` (entidades, contratos, casos de uso), `data/`
(datasource Supabase, models, implementação) e `presentation/` (providers,
páginas, widgets). As dependências apontam só para dentro.

## As três coisas que mais importam neste código

**Regra de negócio mora em `domain/`.** Não é preferência de estilo. Ordenação
do ranking, posições compartilhadas, derivação do ano leonístico, exclusão de
dirigentes e o texto compartilhado no WhatsApp são casos de uso ou métodos de
entidade — todos testáveis sem widget e sem banco. Um `if` num widget que
consulta cargo, ano encerrado ou pontuação é a violação típica.

**As cinco fronteiras têm um arquivo cada.** Erro do SDK → exceção tipada
(`error_mapper`), exceção → `Result` (`guard`), `Result` → `AsyncValue`
(`result_x`), leitura → tela (`AsyncView`), escrita → tela (`SubmitBar`).
Encontrar-se escrevendo à mão o que uma dessas peças já faz é sinal de que a
peça não foi usada.

**O isolamento entre clubes é RLS, não filtro no app.** O `where club_id` no
Dart é conveniência de consulta; a garantia é a política no Postgres. E o
visitante anônimo não enxerga tabela alguma: a leitura pública sai por funções
que exigem o slug, que é o que mantém o endereço não-enumerável.

## Estado

Implementados os 18 requisitos da 1ª versão, com 291 testes e cobertura de
80,6%. O que ainda **não** existe:

- [ ] **O projeto Supabase.** O esquema está versionado em `supabase/`, mas não
      foi aplicado a lugar nenhum — nada foi executado contra um banco real.
      Ver `supabase/README.md`.
- [ ] **Teste de isolamento entre clubes contra o banco**, exigido no CI. O
      passo está descrito em `.github/workflows/ci.yml` e depende do item
      acima.
- [ ] **Validação dos requisitos com a diretoria do clube.** Quem respondeu ao
      levantamento foi o solicitante; o secretário, que usará o sistema toda
      semana, ainda não viu nada. É o maior risco do projeto.
- [ ] **Medição da carga inicial do PWA em celular real**, em conexão móvel
      ruim. A tela de abertura em `web/index.html` reduz a tela branca, mas não
      substitui a medição.
