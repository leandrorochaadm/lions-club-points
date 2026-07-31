import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Novo lançamento avulso.
///
/// Vale para um associado ou para vários — uma comissão de cinco pessoas vira
/// cinco lançamentos com a mesma observação, de uma vez.
class BonusEntryFormPage extends ConsumerWidget {
  const BonusEntryFormPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      key: BonusEntryFormKeys.clubAsyncView,
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final reasons = ref.watch(offeredBonusReasonsProvider(club.id));
        final members = ref.watch(activeMembersProvider(club.id));

        return AsyncView(
          key: BonusEntryFormKeys.reasonsAsyncView,
          value: reasons,
          onRetry: () => ref.invalidate(offeredBonusReasonsProvider(club.id)),
          data: (reasons) => AsyncView(
            key: BonusEntryFormKeys.membersAsyncView,
            value: members,
            onRetry: () => ref.invalidate(activeMembersProvider(club.id)),
            data: (members) =>
                _BonusForm(clubId: club.id, reasons: reasons, members: members),
          ),
        );
      },
    );
  }
}

class _BonusForm extends ConsumerStatefulWidget {
  const _BonusForm({
    required this.clubId,
    required this.reasons,
    required this.members,
  });

  final String clubId;
  final List<BonusReason> reasons;
  final List<Member> members;

  @override
  ConsumerState<_BonusForm> createState() => _BonusFormState();
}

class _BonusFormState extends ConsumerState<_BonusForm> {
  final _note = TextEditingController();
  final _selected = <String>{};

  late String? _reasonId = widget.reasons.isEmpty
      ? null
      : widget.reasons.first.id;
  late DateTime _date = ref.read(nowProvider);

  AsyncValue<void> _submitting = const AsyncData(null);
  String? _noteError;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  BonusReason? get _reason =>
      widget.reasons.where((reason) => reason.id == _reasonId).firstOrNull;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 5),
      lastDate: DateTime(_date.year + 1, 12, 31),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<bool> _submit() async {
    setState(() {
      _noteError = null;
      _submitting = const AsyncLoading();
    });

    final draft = BonusEntryDraft(
      clubId: widget.clubId,
      bonusReasonId: _reasonId!,
      date: _date,
      note: _note.text,
      memberIds: _selected.toList(),
    );

    final state = await AsyncValue.guard(() async {
      await ref.read(createBonusEntriesProvider)(draft).unwrap();
      ref.invalidate(clubBonusEntriesProvider);
      ref.invalidate(clubRankingProvider);
    });

    if (mounted) setState(() => _submitting = state);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = LionsYear.fromDate(_date);
    final status = ref.watch(yearStatusProvider(widget.clubId, year)).value;
    final blocked = (status?.isClosed ?? false) ? YearClosed(year.label) : null;

    final sorted = [...widget.members]
      ..sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );

    return AppScaffold(
      title: S.newBonusEntry,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        children: [
          DropdownButtonFormField<String>(
            key: BonusEntryFormKeys.reasonField,
            // Sem `isExpanded`, um nome de motivo longo estoura a largura em
            // 360 px — e o projeto não admite rolagem horizontal.
            isExpanded: true,
            initialValue: _reasonId,
            decoration: const InputDecoration(labelText: S.bonusReason),
            items: [
              for (final reason in widget.reasons)
                DropdownMenuItem(
                  value: reason.id,
                  child: Text(reason.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() => _reasonId = value),
          ),
          const SizedBox(height: AppTheme.space8),
          // O valor vem do motivo e **não há onde digitar outro**: aparece como
          // texto, não como campo.
          if (_reason != null)
            Text(
              S.bonusFixedValue(_reason!.defaultPoints),
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: AppTheme.space16),
          InputDecorator(
            key: BonusEntryFormKeys.dateField,
            decoration: const InputDecoration(labelText: S.date),
            child: InkWell(
              onTap: _pickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
                child: Row(
                  children: [
                    Expanded(child: Text(Fmt.date(_date))),
                    const Icon(Icons.calendar_today_outlined, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space16),
          TextField(
            key: BonusEntryFormKeys.noteField,
            controller: _note,
            decoration: InputDecoration(
              labelText: '${S.bonusNote}  ${S.bonusNoteRequired}',
              errorText: _noteError,
            ),
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) {
              if (_noteError != null) setState(() => _noteError = null);
            },
          ),
          const SizedBox(height: AppTheme.space24),
          Text(S.bonusRecipients, style: theme.textTheme.titleSmall),
          // Comissão inteira do clube: marcar um por um em 360 px é lento e o
          // secretário faz isso de pé. Os dois botões desabilitam quando não
          // teriam efeito, para não sugerir uma ação que não muda nada.
          // `Wrap`, não `Row`: com fonte grande os dois rótulos não cabem em
          // 360 px, e a segunda linha é preferível ao estouro.
          Wrap(
            spacing: AppTheme.space8,
            children: [
              TextButton(
                key: BonusEntryFormKeys.selectAllButton,
                onPressed: _selected.length == sorted.length
                    ? null
                    : () => setState(
                        () => _selected.addAll(sorted.map((m) => m.id)),
                      ),
                child: const Text(S.selectAll),
              ),
              TextButton(
                key: BonusEntryFormKeys.clearSelectionButton,
                onPressed: _selected.isEmpty
                    ? null
                    : () => setState(_selected.clear),
                child: const Text(S.clearSelection),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space8),
          for (final member in sorted)
            CheckboxListTile(
              key: BonusEntryFormKeys.memberCheckbox(member.id),
              value: _selected.contains(member.id),
              title: Text(member.fullName),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              onChanged: (_) => setState(() {
                if (!_selected.remove(member.id)) _selected.add(member.id);
              }),
            ),
          const SizedBox(height: AppTheme.space8),
          Text(
            S.selectedCount(_selected.length),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      bottomBar: SubmitBar(
        label: S.submitBonus,
        state: _submitting,
        blockedBy: blocked,
        // O botão só habilita com motivo e pelo menos um associado; a
        // observação em branco é recusada pelo domínio e volta apontando o
        // campo.
        enabled: _reasonId != null && _selected.isNotEmpty,
        onSubmit: _submit,
        onFieldError: (failure) {
          // Só a observação é campo desta tela; qualquer outro cai na faixa.
          if (failure.field != 'note') return false;
          setState(() => _noteError = failure.message);
          return true;
        },
        onSuccess: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
