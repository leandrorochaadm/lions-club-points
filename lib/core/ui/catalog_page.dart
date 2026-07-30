import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';

/// Um item de catálogo: nome e valor padrão em pontos.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.points,
    required this.isOffered,
  });

  final String id;
  final String name;
  final int points;
  final bool isOffered;
}

/// Tela de manutenção de um catálogo de pontuação.
///
/// Serve a **tipos de atividade** e a **motivos de pontos avulsos**: as duas
/// telas são a mesma coisa — nome, valor padrão, e a mesma nota explicando que
/// alterar o valor não muda o que já foi lançado. Uma tela só evita que as duas
/// divirjam com o tempo.
class CatalogPage extends StatelessWidget {
  const CatalogPage({
    required this.title,
    required this.footnote,
    required this.items,
    required this.onRetry,
    required this.onSave,
    required this.onArchive,
    super.key,
  });

  final String title;
  final String footnote;
  final AsyncValue<List<CatalogItem>> items;
  final VoidCallback onRetry;

  /// [id] nulo cria; preenchido, altera.
  final Future<Result<void>> Function({
    String? id,
    required String name,
    required int points,
  })
  onSave;

  final Future<Result<void>> Function(String id) onArchive;

  Future<void> _edit(BuildContext context, {CatalogItem? item}) async {
    final result = await _askItem(context, item: item);
    if (result == null || !context.mounted) return;

    final saved = await onSave(
      id: item?.id,
      name: result.name,
      points: result.points,
    );
    if (!context.mounted) return;
    if (saved case Failed(:final failure)) showDone(context, failure.message);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: title,
      actions: [
        IconButton(
          key: CatalogPageKeys.addButton,
          icon: const Icon(Icons.add),
          tooltip: S.add,
          onPressed: () => _edit(context),
        ),
      ],
      body: AsyncView(
        value: items,
        onRetry: onRetry,
        data: (items) => Column(
          children: [
            Expanded(
              child: items.isEmpty
                  ? EmptyView(
                      icon: Icons.label_outline,
                      title: 'Nada cadastrado ainda',
                      hint: 'Cadastre o primeiro para começar a pontuar.',
                      actionLabel: S.add,
                      onAction: () => _edit(context),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) => _Row(
                        key: CatalogPageKeys.row(items[index].id),
                        item: items[index],
                        onEdit: () => _edit(context, item: items[index]),
                        onArchive: () async {
                          final result = await onArchive(items[index].id);
                          if (!context.mounted) return;
                          if (result case Failed(:final failure)) {
                            showDone(context, failure.message);
                          }
                        },
                      ),
                    ),
            ),
            const Divider(),
            Footnote(footnote),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.onEdit,
    required this.onArchive,
    super.key,
  });

  final CatalogItem item;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppTheme.screenPadding,
        right: AppTheme.space4,
      ),
      title: Text(
        // Arquivado aparece em palavra: a informação não pode depender de cor.
        item.isOffered ? item.name : '${item.name} (${S.archived})',
        style: theme.textTheme.bodyLarge,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${item.points} ${S.pointsShort}', style: theme.tabularNumber),
          PopupMenuButton<String>(
            key: CatalogPageKeys.rowMenu(item.id),
            onSelected: (value) => value == 'edit' ? onEdit() : onArchive(),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text(S.edit)),
              if (item.isOffered)
                const PopupMenuItem(value: 'archive', child: Text(S.archive)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pergunta nome e valor padrão.
Future<({String name, int points})?> _askItem(
  BuildContext context, {
  CatalogItem? item,
}) {
  final name = TextEditingController(text: item?.name ?? '');
  final points = TextEditingController(text: item?.points.toString() ?? '');
  final formKey = GlobalKey<FormState>();

  return showDialog<({String name, int points})>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(item == null ? S.add : S.edit),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: CatalogPageKeys.dialogName,
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: S.name),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? S.requiredField : null,
            ),
            const SizedBox(height: AppTheme.space16),
            TextFormField(
              key: CatalogPageKeys.dialogPoints,
              controller: points,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: S.defaultPoints),
              validator: (value) {
                final parsed = int.tryParse((value ?? '').trim());
                if (parsed == null) return S.requiredField;
                if (parsed <= 0) return S.pointsMustBePositive;
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: CatalogPageKeys.dialogBack,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.back),
        ),
        ElevatedButton(
          key: CatalogPageKeys.dialogSave,
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop((
              name: name.text.trim(),
              points: int.parse(points.text.trim()),
            ));
          },
          child: const Text(S.save),
        ),
      ],
    ),
  );
}
