import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Manutenção do catálogo de tipos de participação do clube.
///
/// **Uma tela, um catálogo.** Ela nasceu de `CatalogPage`, que morava em
/// `core/ui/` e era genérica porque servia a dois catálogos gêmeos — tipos de
/// atividade e motivos de pontos avulsos. Com a unificação sobrou um, e uma
/// abstração que serve a um caso único só esconde o caso.
///
/// Alterar o valor vale para as próximas participações; as já lançadas mantêm o
/// que tinham, porque a pontuação é copiada no lançamento.
class ActivityTypesPage extends ConsumerWidget {
  const ActivityTypesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final types = ref.watch(allActivityTypesProvider(club.id));
        final repository = ref.watch(activityTypeRepositoryProvider);
        final createType = ref.watch(createActivityTypeProvider);

        void refresh() {
          ref
            ..invalidate(allActivityTypesProvider(club.id))
            ..invalidate(offeredActivityTypesProvider(club.id))
            ..invalidate(clubPointsTableProvider(club.id));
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
          refresh();
          if (!context.mounted) return;
          if (saved case Failed(:final failure)) showDone(context, failure.message);
        }

        // A tela **pergunta** ao domínio; ela não conta nem decide. Enquanto os
        // tipos carregam, o botão fica habilitado: desabilitar durante o
        // carregamento faria o `+` piscar de cinza a cada abertura da tela.
        final loaded = types.value;
        final canAdd = loaded == null || ActivityType.canOfferMore(loaded);

        return AppScaffold(
          key: ActivityTypesKeys.page,
          title: S.activityTypesTitle,
          actions: [
            IconButton(
              key: ActivityTypesKeys.addButton,
              icon: const Icon(Icons.add),
              tooltip: S.add,
              onPressed: canAdd ? () => edit() : null,
            ),
          ],
          body: AsyncView(
            value: types,
            onRetry: refresh,
            data: (types) => Column(
              children: [
                Expanded(
                  child: types.isEmpty
                      ? EmptyView(
                          icon: Icons.label_outline,
                          title: S.catalogEmptyTitle,
                          hint: S.catalogEmptyHint,
                          actionLabel: S.add,
                          onAction: () => edit(),
                        )
                      : ListView.separated(
                          itemCount: types.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) => _Row(
                            key: ActivityTypesKeys.row(types[index].id),
                            type: types[index],
                            onEdit: () => edit(type: types[index]),
                            onArchive: () async {
                              final result = await repository.archive(types[index].id);
                              refresh();
                              if (!context.mounted) return;
                              if (result case Failed(:final failure)) {
                                showDone(context, failure.message);
                              }
                            },
                          ),
                        ),
                ),
                const Divider(),
                // O aviso do teto **ocupa o lugar** da nota de rodapé, e não se
                // soma a ela: quem alcançou o teto precisa saber por que o `+`
                // está cinza, e duas notas empilhadas em 360 px empurram a última
                // linha da lista para fora da tela.
                if (!ActivityType.canOfferMore(types))
                  const Footnote(S.activityTypeLimitReached, key: ActivityTypesKeys.limitNotice)
                else
                  const Footnote(S.activityTypesFootnote),
              ],
            ),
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
    super.key,
  });

  final ActivityType type;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = type.description;

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppTheme.screenPadding,
        right: AppTheme.space4,
      ),
      title: Text(
        // Arquivado aparece em palavra: a informação não pode depender de cor.
        type.isOffered ? type.name : '${type.name} (${S.archived})',
        style: theme.textTheme.bodyLarge,
      ),
      // Sem descrição não há subtítulo — e não há espaço reservado para ele.
      subtitle: description == null
          ? null
          : Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${type.defaultPoints} ${S.pointsShort}', style: theme.tabularNumber),
          PopupMenuButton<String>(
            key: ActivityTypesKeys.rowMenu(type.id),
            onSelected: (value) => value == 'edit' ? onEdit() : onArchive(),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text(S.edit)),
              if (type.isOffered) const PopupMenuItem(value: 'archive', child: Text(S.archive)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pergunta nome, descrição e valor padrão.
Future<({String name, String? description, int points})?> _askType(
  BuildContext context, {
  ActivityType? type,
}) {
  final name = TextEditingController(text: type?.name ?? '');
  final description = TextEditingController(text: type?.description ?? '');
  final points = TextEditingController(text: type?.defaultPoints.toString() ?? '');
  final formKey = GlobalKey<FormState>();

  return showDialog<({String name, String? description, int points})>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(type == null ? S.newActivityType : S.edit),
      content: Form(
        key: formKey,
        // Três campos com o teclado aberto passam da altura útil de um celular
        // pequeno: sem a rolagem, o diálogo estoura e o botão de salvar fica
        // inalcançável — que é o defeito que o campo novo introduziria.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: ActivityTypesKeys.dialogName,
                controller: name,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: S.name),
                validator: (value) => (value ?? '').trim().isEmpty ? S.requiredField : null,
              ),
              const SizedBox(height: AppTheme.space16),
              TextFormField(
                key: ActivityTypesKeys.dialogDescription,
                controller: description,
                maxLines: 2,
                maxLength: 128,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: '${S.typeDescription} ${S.optionalField}',
                  helperText: S.typeDescriptionHint,
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: AppTheme.space16),
              TextFormField(
                key: ActivityTypesKeys.dialogPoints,
                controller: points,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: S.defaultPoints),
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null) return S.requiredField;
                  // Pergunta ao domínio: quem define o mínimo é `ActivityType`.
                  if (!ActivityType.isValidPoints(parsed)) return S.pointsMustBePositive;
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: ActivityTypesKeys.dialogBack,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.back),
        ),
        ElevatedButton(
          key: ActivityTypesKeys.dialogSave,
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            final typed = description.text.trim();
            Navigator.of(context).pop((
              name: name.text.trim(),
              // Vazio vira nulo: ausência, não string vazia disfarçada de
              // conteúdo — que o `check` do banco recusaria de todo modo.
              description: typed.isEmpty ? null : typed,
              points: int.parse(points.text.trim()),
            ));
          },
          child: const Text(S.save),
        ),
      ],
    ),
  );
}
