import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/attendance_form.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

/// Marcar presença — o ponto em que o projeto vive ou morre.
///
/// A meta é resolver 40 associados com poucos toques: "marcar todos" e
/// desmarcar os faltantes, ou "desmarcar" e marcar os poucos presentes. O
/// contador do topo dá a conferência com a sala.
///
/// A regra mais cara da tela é o que **não** acontece: falha ao salvar não
/// limpa a marcação. O secretário está de pé, na frente de todos; perder a
/// seleção seria recomeçar a chamada.
class AttendancePage extends ConsumerWidget {
  const AttendancePage({required this.activityId, super.key});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(activityByIdProvider(activityId));

    return AsyncView(
      key: AttendanceKeys.activityAsyncView,
      value: activity,
      onRetry: () => ref.invalidate(activityByIdProvider(activityId)),
      data: (activity) => _AttendanceBody(activity: activity),
    );
  }
}

class _AttendanceBody extends ConsumerWidget {
  const _AttendanceBody({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // O clube vem da própria atividade, não da sessão: a atividade só é
    // alcançável por quem tem acesso ao clube dela, e ler `currentClub` aqui
    // acrescentaria um carregamento a mais antes da chamada.
    final clubId = activity.clubId;
    final members = ref.watch(activeMembersProvider(clubId));
    final saved = ref.watch(activityAttendanceProvider(activity.id));

    // As duas leituras semeiam o formulário. Depois disso, quem é dono do
    // estado é o formulário — o provider não volta a ser lido.
    return AsyncView(
      key: AttendanceKeys.membersAsyncView,
      value: members,
      onRetry: () => ref.invalidate(activeMembersProvider(clubId)),
      data: (members) => AsyncView(
        key: AttendanceKeys.attendanceAsyncView,
        value: saved,
        onRetry: () => ref.invalidate(activityAttendanceProvider(activity.id)),
        data: (saved) => _AttendanceForm(
          activity: activity,
          members: members,
          initiallyPresent: saved,
        ),
      ),
    );
  }
}

/// O formulário propriamente dito.
///
/// `StatefulWidget` porque o estado de quem está marcado é **local**: não é
/// regra de negócio, é o que o usuário digitou. Copia a semente no `initState`
/// e nunca mais lê o provider.
class _AttendanceForm extends ConsumerStatefulWidget {
  const _AttendanceForm({
    required this.activity,
    required this.members,
    required this.initiallyPresent,
  });

  final Activity activity;
  final List<Member> members;
  final Set<String> initiallyPresent;

  @override
  ConsumerState<_AttendanceForm> createState() => _AttendanceFormState();
}

class _AttendanceFormState extends ConsumerState<_AttendanceForm> {
  late Set<String> _present = {...widget.initiallyPresent};

  /// Ordem alfabética: é como o secretário confere com a sala.
  late final List<Member> _members = [...widget.members]
    ..sort(
      (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
    );

  void _toggle(String memberId) => setState(() {
    if (!_present.remove(memberId)) _present.add(memberId);
  });

  void _markAll() => setState(() {
    _present = _members.map((member) => member.id).toSet();
  });

  void _unmarkAll() => setState(() => _present = {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formKey = (widget.activity.id, widget.activity.clubId);
    final state = ref.watch(attendanceFormProvider(formKey.$1, formKey.$2));

    // Ano encerrado é sabido antes do toque: o botão já nasce desabilitado,
    // com o motivo visível.
    final yearStatus = ref
        .watch(
          yearStatusProvider(widget.activity.clubId, widget.activity.lionsYear),
        )
        .value;
    final blocked = (yearStatus?.isClosed ?? false)
        ? YearClosed(widget.activity.lionsYear.label)
        : null;

    return AppScaffold(
      titleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.activity.name,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${Fmt.date(widget.activity.date)} · '
            '${S.pointsLabel(widget.activity.points)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onPrimary,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _BulkActions(
            present: _present.length,
            total: _members.length,
            onMarkAll: _markAll,
            onUnmarkAll: _unmarkAll,
          ),
          const Divider(),
          Expanded(
            child: _members.isEmpty
                ? const EmptyView(
                    icon: Icons.people_outline,
                    title: S.membersEmptyTitle,
                    hint: S.membersEmptyHint,
                  )
                : ListView.separated(
                    key: AttendanceKeys.list,
                    itemCount: _members.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final member = _members[index];
                      return _MemberRow(
                        key: AttendanceKeys.row(member.id),
                        name: member.fullName,
                        checked: _present.contains(member.id),
                        checkboxKey: AttendanceKeys.checkbox(member.id),
                        onChanged: () => _toggle(member.id),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomBar: SubmitBar(
        label: S.saveAttendance,
        state: state,
        blockedBy: blocked,
        onSubmit: () async {
          await ref
              .read(attendanceFormProvider(formKey.$1, formKey.$2).notifier)
              .save(_present);
          return true;
        },
        onSuccess: () {
          showDone(context, S.attendanceSaved);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }
}

/// Marcar e desmarcar todos, com o contador logo abaixo.
class _BulkActions extends StatelessWidget {
  const _BulkActions({
    required this.present,
    required this.total,
    required this.onMarkAll,
    required this.onUnmarkAll,
  });

  final int present;
  final int total;
  final VoidCallback onMarkAll;
  final VoidCallback onUnmarkAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: AttendanceKeys.markAllButton,
                  onPressed: onMarkAll,
                  child: const Text(S.markAll),
                ),
              ),
              const SizedBox(width: AppTheme.space12),
              Expanded(
                child: OutlinedButton(
                  key: AttendanceKeys.unmarkAllButton,
                  onPressed: onUnmarkAll,
                  child: const Text(S.unmarkAll),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space12),
          Text(
            S.attendanceCounter(present, total),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Uma linha da chamada.
///
/// **A linha inteira é tocável**, não só a caixinha: o público é de idade mais
/// avançada, usando celular em pé, e o alvo precisa dos 48 px inteiros.
class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.checked,
    required this.onChanged,
    this.checkboxKey,
    super.key,
  });

  final String name;
  final bool checked;
  final VoidCallback onChanged;
  final Key? checkboxKey;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppTheme.listRowHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space8,
            vertical: AppTheme.space4,
          ),
          child: Row(
            children: [
              Checkbox(
                key: checkboxKey,
                value: checked,
                // O toque já é tratado pela linha inteira; a caixa apenas
                // reflete o estado.
                onChanged: (_) => onChanged(),
              ),
              const SizedBox(width: AppTheme.space4),
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.bodyLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
