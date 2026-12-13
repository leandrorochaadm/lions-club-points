import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activities/presentation/widgets/menu_entry.dart';
import 'package:lions_club_points/features/activities/presentation/widgets/tappable_row.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppListView,
        AppFab,
        AppFilterChip,
        AppIcons,
        AppSheetHeader,
        AppSizes,
        AppSpacing,
        AppSwitchTile,
        AppTextField,
        HairlineDivider,
        Reveal,
        ThemeContext,
        showAppBottomSheet;

/// Manutenção do catálogo de tipos de participação do clube.
///
/// **Uma tela, um catálogo.** Ela nasceu de `CatalogPage`, que morava em
/// `core/ui/` e era genérica porque servia a dois catálogos gêmeos — tipos de
/// atividade e motivos de pontos avulsos. Com a unificação sobrou um, e uma
/// abstração que serve a um caso único só esconde o caso.
///
/// Alterar o valor vale para as próximas participações; as já lançadas mantêm o
/// que tinham, porque a pontuação é copiada no lançamento.
class ActivityTypesPage extends ConsumerStatefulWidget {
  const ActivityTypesPage({super.key});

  @override
  ConsumerState<ActivityTypesPage> createState() => _ActivityTypesPageState();
}

class _ActivityTypesPageState extends ConsumerState<ActivityTypesPage> {
  /// Mostrar ou não os tipos desativados. **Estado local de tela**, não regra: a
  /// lista carregada é sempre a mesma (o teto precisa dela inteira), e isto só
  /// escolhe o que se vê.
  ///
  /// Começa escondido porque o uso comum da tela é mexer no que está em uso;
  /// desativado é histórico, e listá-lo por padrão faria o catálogo crescer para
  /// sempre em uma tela de 360 px.
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final types = ref.watch(allActivityTypesProvider(club.id));
        final repository = ref.watch(activityTypeRepositoryProvider);
        final createType = ref.watch(createActivityTypeProvider);
        final restoreType = ref.watch(restoreActivityTypeProvider);

        void refresh() {
          ref
            ..invalidate(allActivityTypesProvider(club.id))
            ..invalidate(offeredActivityTypesProvider(club.id))
            ..invalidate(clubPointsTableProvider(club.id));
        }

        /// Recarrega e, se a operação falhou, mostra o motivo. Um só lugar,
        /// porque arquivar e reativar terminam do mesmo jeito.
        Future<void> run(Future<Result<void>> operation) async {
          final result = await operation;
          refresh();
          if (!context.mounted) return;
          if (result case Failed(:final failure)) showProblem(context, failure.message);
        }

        /// Reativar um tipo arquivado: a única operação da tela com etapa
        /// própria além da criação — as duas dizem que o catálogo do clube
        /// mudou.
        ///
        /// **Só conta quando deu certo.** O `run` engole o resultado para
        /// mostrar a mensagem, então o resultado é lido aqui: uma reativação
        /// recusada pelo teto de tipos não mudou catálogo nenhum, e contá-la
        /// estragaria justamente o número que este evento existe para medir.
        Future<void> restore(Future<Result<void>> operation) async {
          final result = await operation;
          refresh();
          if (result is Success) {
            ref.read(telemetryProvider).track(AppEvent.activityTypeRestored);
          }
          if (!context.mounted) return;
          if (result case Failed(:final failure)) showProblem(context, failure.message);
        }

        Future<void> edit({ActivityType? type}) async {
          final result = await _askType(context, type: type);
          if (result == null || !context.mounted) return;

          // Criar passa pelo usecase, porque criar tem decisão — o teto. Alterar
          // não tem: renomear ou corrigir os pontos de um tipo que já é oferecido
          // não consome vaga, e o gatilho do banco também não dispara aí.
          final saved = type == null
              ? await createType(
                  clubId: club.id,
                  name: result.name,
                  description: result.description,
                  defaultPoints: result.points,
                )
              : await repository.update(
                  id: type.id,
                  name: result.name,
                  description: result.description,
                  defaultPoints: result.points,
                );
          // Só a criação é etapa: alterar um tipo que já existe não muda o
          // tamanho do catálogo, que é o que o número responde.
          if (type == null && saved is Success) {
            ref.read(telemetryProvider).track(AppEvent.activityTypeCreated);
          }
          refresh();
          if (!context.mounted) return;
          if (saved case Failed(:final failure)) showProblem(context, failure.message);
        }

        // A tela **pergunta** ao domínio; ela não conta nem decide. Enquanto os
        // tipos carregam, o botão fica habilitado: desabilitar durante o
        // carregamento faria o `+` piscar de cinza a cada abertura da tela.
        final loaded = types.value;
        final canAdd = loaded == null || ActivityType.canOfferMore(loaded);

        return AppScaffold(
          key: ActivityTypesKeys.page,
          title: S.activityTypesTitle,
          // Creating a record is always a floating button (rule 16 of `CLAUDE.md`); at the ceiling it is disabled.
          floatingActionButton: AppFab.extended(
            key: ActivityTypesKeys.addButton,
            icon: AppIcons.add.regular,
            label: S.newActivityType,
            onPressed: canAdd ? () => edit() : null,
          ),
          body: AsyncView(
            value: types,
            onRetry: refresh,
            data: (types) {
              // A lista carregada continua inteira — o teto conta por ela. O
              // filtro é só do que se vê, e quem sabe dizer se um tipo está ativo
              // é o domínio (`isOffered`), não um `archivedAt == null` escrito
              // aqui.
              final visible = [
                for (final type in types)
                  if (_showArchived || type.isOffered) type,
              ];

              // Quantos tipos o chip revela. Vem do domínio (`isOffered`), e
              // aparece no rótulo porque "Mostrar desativados (3)" responde
              // sozinho a pergunta que o chip levanta — há algo escondido? —
              // sem obrigar a tocar para descobrir.
              final archivedCount = types.length - ActivityType.countOffered(types);

              return Column(
                children: [
                  // **Palavra, não só ícone.** O olho na barra do topo era
                  // discreto e ambíguo: quem não é de tecnologia não sabe se ele
                  // esconde, mostra ou procura. O chip diz o que faz, fica no
                  // caminho do olhar (acima da lista, não no canto) e mostra
                  // marcado quando está ligado.
                  //
                  // Some quando não há nenhum desativado: um filtro que não
                  // filtra nada é ruído, e some sozinho no clube que nunca
                  // desativou tipo algum.
                  if (archivedCount > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s16,
                          AppSpacing.s8,
                          AppSpacing.s16,
                          AppSpacing.s8,
                        ),
                        child: Reveal(
                          id: 'activity-types-filter',
                          child: AppFilterChip(
                            key: ActivityTypesKeys.toggleArchived,
                            selected: _showArchived,
                            label: S.showArchivedCount(archivedCount),
                            onSelected: (value) => setState(() => _showArchived = value),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: visible.isEmpty
                        ? EmptyView(
                            icon: AppIcons.tag.regular,
                            title: S.catalogEmptyTitle,
                            // Catálogo vazio de verdade e catálogo só com
                            // desativados são situações diferentes: na segunda, a
                            // saída é o interruptor, não cadastrar outro tipo.
                            hint: types.isEmpty ? S.catalogEmptyHint : S.catalogOnlyArchivedHint,
                            actionLabel: S.add,
                            onAction: () => edit(),
                          )
                        : AppListView.separated(
                            // Keeps the last row clear of the floating button.
                            padding: const EdgeInsets.only(bottom: AppSizes.fab + AppSpacing.s16),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) => const HairlineDivider(),
                            // AppListView copies the key of the top widget to its entrance wrapper, so the row test key stays one level
                            // below the item key.
                            itemBuilder: (context, index) => KeyedSubtree(
                              key: ValueKey(visible[index].id),
                              child: _Row(
                                key: ActivityTypesKeys.row(visible[index].id),
                                type: visible[index],
                                onDetails: () => _showDetails(
                                  context,
                                  type: visible[index],
                                  onEdit: () => edit(type: visible[index]),
                                  onToggle: () => visible[index].isOffered
                                      ? run(repository.archive(visible[index].id))
                                      : restore(restoreType(clubId: club.id, id: visible[index].id)),
                                ),
                                onEdit: () => edit(type: visible[index]),
                                // Desativar é repasse puro — libera vaga, não decide
                                // nada. Ativar consome vaga, e por isso passa pelo
                                // usecase, que confere o teto antes.
                                onArchive: () => run(repository.archive(visible[index].id)),
                                onRestore: () => restore(
                                  restoreType(clubId: club.id, id: visible[index].id),
                                ),
                              ),
                            ),
                          ),
                  ),
                  const HairlineDivider(),
                  // O aviso do teto **ocupa o lugar** da nota de rodapé, e não se
                  // soma a ela: quem alcançou o teto precisa saber por que o `+`
                  // está cinza, e duas notas empilhadas em 360 px empurram a
                  // última linha da lista para fora da tela.
                  if (!ActivityType.canOfferMore(types))
                    const Footnote(S.activityTypeLimitReached, key: ActivityTypesKeys.limitNotice)
                  else
                    const Footnote(S.activityTypesFootnote),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.type,
    required this.onEdit,
    required this.onArchive,
    required this.onRestore,
    required this.onDetails,
    super.key,
  });

  final ActivityType type;
  final VoidCallback onEdit;
  final VoidCallback onDetails;
  final VoidCallback onArchive;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = type.description;

    // Desativado é **atenuado**, não colorido de outra cor: a lista mistura os
    // dois estados, e o olho precisa separá-los antes de ler. Vem do
    // `ColorScheme` — nada de cor literal — e a opacidade é sobre o `onSurface`
    // do tema, para valer no claro e no escuro.
    //
    // **A cor é reforço, nunca a informação.** O sufixo "(desativado)" continua
    // no nome: quem não distingue a diferença de tom — daltonismo, tela ao sol,
    // brilho no mínimo — lê a palavra e sabe o mesmo.
    final atenuado = theme.colorScheme.onSurface.withValues(alpha: 0.55);
    final color = type.isOffered ? null : atenuado;

    final secondary = color ?? theme.colorScheme.onSurfaceVariant;

    return TappableRow(
      // A linha inteira abre a ficha: em 360 px o `⋮` é um alvo pequeno, e a
      // descrição aqui vem cortada — a ficha é onde ela cabe.
      onTap: onDetails,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            type.isOffered ? type.name : '${type.name} (${S.archived})',
            style: theme.textTheme.bodyLarge?.copyWith(color: color),
          ),
          // Sem descrição não há subtítulo — e não há espaço reservado para ele.
          if (description != null)
            Text(
              description,
              // **Sem teto de linhas: a linha cresce com o texto.** Havia
              // `maxLines: 2`, e em 360 px isso cortava a maioria das descrições
              // no meio — o corte não é escolha de layout, é informação perdida.
              // O texto é limitado na origem (128 caracteres no formulário), que
              // é o lugar certo de limitar: cabe em quatro linhas de celular
              // pequeno, e a lista continua legível.
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // REQ-082: a quiet mark for the types that count in the meeting
          // streak. Its own reading node (like the menu button beside it), so
          // a screen reader says what the icon means instead of skipping it.
          if (type.countsForStreak)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.s8),
              child: Semantics(
                container: true,
                label: S.countsForStreak,
                child: ExcludeSemantics(
                  child: Icon(
                    AppIcons.repeat.regular,
                    key: ActivityTypesKeys.countsForStreakMark(type.id),
                    size: theme.iconTheme.size,
                    color: secondary,
                  ),
                ),
              ),
            ),
          // A pontuação atenua junto: um valor em destaque ao lado de um nome
          // apagado é lido como "este tipo ainda vale isso".
          Text(
            '${type.defaultPoints} ${S.pointsShort}',
            style: theme.tabularNumber.copyWith(color: color),
          ),
          PopupMenuButton<String>(
            key: ActivityTypesKeys.rowMenu(type.id),
            icon: Icon(AppIcons.moreVertical.regular),
            onSelected: (value) => switch (value) {
              'edit' => onEdit(),
              'archive' => onArchive(),
              _ => onRestore(),
            },
            // A tela **pergunta** ao domínio em que estado o tipo está: um item
            // ou o outro, nunca os dois — as duas ações são opostas.
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',
                child: MenuEntry(icon: AppIcons.edit.regular, label: S.edit),
              ),
              if (type.isOffered)
                PopupMenuItem(
                  key: ActivityTypesKeys.menuArchive,
                  value: 'archive',
                  child: MenuEntry(icon: AppIcons.archive.regular, label: S.archive),
                )
              else
                PopupMenuItem(
                  key: ActivityTypesKeys.menuRestore,
                  value: 'restore',
                  child: MenuEntry(icon: AppIcons.refresh.regular, label: S.restore),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Ficha do tipo: mostra o que a linha corta e reúne as duas ações.
///
/// **É onde a descrição aparece inteira.** Na lista ela vem truncada para a
/// linha caber em 360 px; aqui não há corte — o texto ocupa quantas linhas
/// precisar, e a folha rola se passar da altura útil.
Future<void> _showDetails(
  BuildContext context, {
  required ActivityType type,
  required VoidCallback onEdit,
  required VoidCallback onToggle,
}) {
  return showAppBottomSheet<void>(
    context,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final description = type.description;

      return SingleChildScrollView(
        key: ActivityTypesKeys.detailsSheet,
        child: Reveal(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              0,
              AppSpacing.s16,
              AppSpacing.s16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(type.name, style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.s16),
                Text(
                  key: ActivityTypesKeys.detailsDescription,
                  // Sem descrição, a frase ocupa o lugar do texto: o campo vazio
                  // deixaria a ficha parecendo carregada pela metade.
                  description ?? S.noDescription,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: description == null ? theme.colorScheme.onSurfaceVariant : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                _DetailLine(label: S.defaultPoints, value: S.pointsLabel(type.defaultPoints)),
                _DetailLine(
                  label: S.typeStatus,
                  // Pergunta ao domínio; não compara `archivedAt` por conta
                  // própria.
                  value: type.isOffered ? S.typeStatusActive : S.typeStatusArchived,
                ),
                const SizedBox(height: AppSpacing.s8),
                _CountsForStreakSwitch(type: type),
                const SizedBox(height: AppSpacing.s16),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        key: ActivityTypesKeys.detailsEdit,
                        label: S.edit,
                        variant: AppButtonVariant.outline,
                        expand: true,
                        // Fecha antes de agir: as duas ações abrem diálogo ou
                        // recarregam a lista atrás da folha.
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onEdit();
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s16),
                    Expanded(
                      child: AppButton(
                        key: ActivityTypesKeys.detailsToggle,
                        label: type.isOffered ? S.archive : S.restore,
                        expand: true,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onToggle();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// REQ-082: the Conta na sequência switch of the type sheet.
///
/// Keeps its own value so the open sheet shows the change right away; the list
/// behind it reloads on success. Locked while saving (no double write), and a
/// failure shows inside the sheet, since a SnackBar would sit behind it.
class _CountsForStreakSwitch extends ConsumerStatefulWidget {
  const _CountsForStreakSwitch({required this.type});

  final ActivityType type;

  @override
  ConsumerState<_CountsForStreakSwitch> createState() => _CountsForStreakSwitchState();
}

class _CountsForStreakSwitchState extends ConsumerState<_CountsForStreakSwitch> {
  late bool _value = widget.type.countsForStreak;
  bool _saving = false;
  String? _error;

  Future<void> _change(bool next) async {
    if (_saving) return;
    final previous = _value;
    // Moves at once (a switch that waits feels broken) and rolls back on failure.
    setState(() {
      _value = next;
      _saving = true;
      _error = null;
    });
    try {
      final result = await ref.read(setActivityTypeCountsForStreakProvider)(id: widget.type.id, value: next);
      if (result is Success) ref.invalidate(allActivityTypesProvider(widget.type.clubId));
      if (!mounted) return;
      if (result case Failed(:final failure)) {
        setState(() {
          _value = previous;
          _error = failure.message;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = _error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSwitchTile(
          key: ActivityTypesKeys.countsForStreakSwitch(widget.type.id),
          title: S.countsForStreak,
          subtitle: S.countsForStreakHint,
          value: _value,
          onChanged: _saving ? null : _change,
        ),
        // The error slides in under the switch, in the error color and in words.
        AnimatedSize(
          duration: context.duration((motion) => motion.medium),
          curve: context.motion.enter,
          alignment: Alignment.topLeft,
          child: error == null
              ? const SizedBox.shrink()
              : Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        ),
      ],
    );
  }
}

/// Uma linha 'rótulo: valor' da ficha.
class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: theme.textTheme.labelLarge),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// Pergunta nome, descrição e valor padrão.
Future<({String name, String? description, int points})?> _askType(
  BuildContext context, {
  ActivityType? type,
}) => showAppBottomSheet<({String name, String? description, int points})>(
  context,
  builder: (_) => _TypeForm(type: type),
);

/// The name, description and default points of a type.
class _TypeForm extends StatefulWidget {
  const _TypeForm({this.type});

  final ActivityType? type;

  @override
  State<_TypeForm> createState() => _TypeFormState();
}

class _TypeFormState extends State<_TypeForm> {
  /// The description stays readable in the list row.
  static const _descriptionMaxLength = 128;

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.type?.name ?? '');
  late final _description = TextEditingController(text: widget.type?.description ?? '');
  late final _points = TextEditingController(text: widget.type?.defaultPoints.toString() ?? '');

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _points.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final typed = _description.text.trim();
    Navigator.of(context).pop((
      name: _name.text.trim(),
      // Vazio vira nulo: ausência, não string vazia disfarçada de conteúdo — que
      // o `check` do banco recusaria de todo modo.
      description: typed.isEmpty ? null : typed,
      points: int.parse(_points.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) => Padding(
    // Keeps the fields and the buttons above the keyboard.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHeader(title: widget.type == null ? S.newActivityType : S.edit),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s8, AppSpacing.s24, AppSpacing.s16),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    key: ActivityTypesKeys.dialogName,
                    controller: _name,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    labelText: S.name,
                    validator: (value) => (value ?? '').trim().isEmpty ? S.requiredField : null,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  AppTextField(
                    key: ActivityTypesKeys.dialogDescription,
                    controller: _description,
                    maxLines: 2,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(_descriptionMaxLength)],
                    decoration: const InputDecoration(
                      labelText: '${S.typeDescription} ${S.optionalField}',
                      helperText: S.typeDescriptionHint,
                      helperMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  AppTextField(
                    key: ActivityTypesKeys.dialogPoints,
                    controller: _points,
                    keyboardType: TextInputType.number,
                    labelText: S.defaultPoints,
                    validator: (value) {
                      final parsed = int.tryParse((value ?? '').trim());
                      if (parsed == null) return S.requiredField;
                      // Pergunta ao domínio: quem define o mínimo é `ActivityType`.
                      if (!ActivityType.isValidPoints(parsed)) return S.pointsMustBePositive;
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          key: ActivityTypesKeys.dialogBack,
                          label: S.back,
                          variant: AppButtonVariant.text,
                          expand: true,
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s16),
                      Expanded(
                        child: AppButton(
                          key: ActivityTypesKeys.dialogSave,
                          label: S.save,
                          expand: true,
                          onPressed: _save,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
