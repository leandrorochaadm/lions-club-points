import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/funnel_timer.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys/activity_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/presentation/activity_poll_error_label.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// Lançamento, edição e marcação de presença de uma participação — **uma tela**.
///
/// Ela absorveu três: `AttendancePage`, `BonusEntryFormPage` e a versão anterior
/// desta. O que as separava era o número de participantes e a existência de uma
/// observação, e nenhuma das duas coisas justificava três formulários, três
/// caminhos de erro e três conjuntos de chaves de teste.
///
/// A data é livre, inclusive retroativa: é assim que as reuniões que já
/// aconteceram entram no sistema, a partir das atas. O ano leonístico não é
/// escolhido — sai da data.
class ActivityFormPage extends ConsumerWidget {
  const ActivityFormPage({this.activityId, super.key});

  /// Nulo no lançamento; preenchido na edição.
  final String? activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      key: ActivityFormKeys.clubAsyncView,
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final types = ref.watch(offeredActivityTypesProvider(club.id));
        return AsyncView(
          key: ActivityFormKeys.typesAsyncView,
          value: types,
          onRetry: () => ref.invalidate(offeredActivityTypesProvider(club.id)),
          data: (types) {
            final members = ref.watch(activeMembersProvider(club.id));
            return AsyncView(
              key: ActivityFormKeys.membersAsyncView,
              value: members,
              onRetry: () => ref.invalidate(activeMembersProvider(club.id)),
              data: (members) {
                // As causas globais **não** ganham `AsyncView` próprio: o campo é
                // opcional, e trocar a tela inteira por um esqueleto porque oito
                // nomes fixos não chegaram é gastar a tela com o campo menos
                // importante dela. Sem elas, o dropdown mostra só "Nenhuma".
                final causes = ref.watch(globalCausesProvider).value ?? const <GlobalCause>[];

                if (activityId == null) {
                  return _ActivityForm(
                    clubId: club.id,
                    types: types,
                    members: members,
                    causes: causes,
                    timeZone: club.timeZone,
                  );
                }

                // Os dois valores carregados **semeiam** o formulário e saem de
                // cena: a participação e quem já está marcado nela.
                return AsyncView(
                  key: ActivityFormKeys.activityAsyncView,
                  value: ref.watch(activityByIdProvider(activityId!)),
                  onRetry: () => ref.invalidate(activityByIdProvider(activityId!)),
                  data: (activity) => AsyncView(
                    value: ref.watch(activityAttendanceProvider(activityId!)),
                    onRetry: () => ref.invalidate(activityAttendanceProvider(activityId!)),
                    data: (present) => _ActivityForm(
                      clubId: club.id,
                      types: types,
                      members: members,
                      causes: causes,
                      timeZone: club.timeZone,
                      initial: activity,
                      initialParticipants: present,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ActivityForm extends ConsumerStatefulWidget {
  const _ActivityForm({
    required this.clubId,
    required this.types,
    required this.members,
    required this.causes,
    required this.timeZone,
    this.initial,
    this.initialParticipants = const {},
  });

  final String clubId;
  final List<ActivityType> types;
  final List<Member> members;
  final List<GlobalCause> causes;
  final ClubTimeZone timeZone;
  final Activity? initial;
  final Set<String> initialParticipants;

  @override
  ConsumerState<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends ConsumerState<_ActivityForm> {
  static const String _pollDeadlineField = 'pollDeadline';

  // REQ-058: the deadline has no date limit, but the picker demands a range
  static final DateTime _pollDeadlineFirstDate = DateTime(2000);
  static final DateTime _pollDeadlineLastDate = DateTime(2100);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _note;

  late String? _typeId;
  late DateTime _startDate;
  late DateTime _endDate;
  String? _endDateError;
  late String? _causeId;
  late Set<String> _participants;

  // REQ-058: without the choice, the activity has no poll
  bool _hasPoll = false;
  DateTime? _pollDeadlineDate;
  TimeOfDay? _pollDeadlineTime;
  String? _pollDeadlineError;

  /// Activity already stored whose poll failed: sending again updates it.
  String? _savedActivityId;

  AsyncValue<void> _submitting = const AsyncData(null);

  bool get _isEditing => widget.initial != null;

  // REQ-075
  bool get _datesLocked => !(widget.initial?.canChangeDates ?? true);

  /// The activity as the form opened it. `widget.initial` is read again after a save, and would hide from a retry
  /// that the dates moved while the poll was not restarted.
  // REQ-059
  Activity? _original;

  // REQ-059
  bool get _datesChanged {
    final original = _original;
    return original != null && !original.isSameDateRange(_startDate, _endDate);
  }

  /// Poll that starts over with this edit. Read only when the dates change; null while it is not known.
  // REQ-059
  ActivityPoll? _restartPoll() {
    final original = _original;
    if (original == null || !_datesChanged) return null;
    return ref.watch(activityPollProvider(original.id)).value;
  }

  @override
  void initState() {
    super.initState();
    // Copia a semente uma vez. Daqui em diante o formulário é dono do estado e
    // não volta a ler provider nenhum.
    final initial = widget.initial;
    _original = initial;
    _name = TextEditingController(text: initial?.name ?? '');
    _note = TextEditingController(text: initial?.note ?? '');
    _typeId = initial?.activityTypeId ?? (widget.types.isEmpty ? null : widget.types.first.id);
    _startDate = DateUtils.dateOnly(initial?.startDate ?? ref.read(nowProvider));
    _endDate = DateUtils.dateOnly(initial?.endDate ?? _startDate);
    _causeId = initial?.globalCauseId;
    _participants = {...widget.initialParticipants};

    // Começo do funil principal — o fluxo que justifica o produto. O cronômetro
    // é o `duration_ms` do evento final, e é ele que compara com o "antes":
    // somar ata de papel à mão.
    ref.read(funnelTimerProvider).start(FunnelTimer.participation);
    ref.read(telemetryProvider).track(AppEvent.participationStarted);
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  ActivityType? get _selectedType => widget.types.where((type) => type.id == _typeId).firstOrNull;

  /// Quantos pontos a participação vale — decidido pelo domínio, não pela tela.
  ///
  /// Nulo só enquanto nenhum tipo está escolhido (clube sem tipo cadastrado); aí
  /// o `validator` do dropdown é quem barra o envio.
  int? get _points {
    final type = _selectedType;
    if (type == null) return null;
    return Activity.pointsFromType(type, current: widget.initial);
  }

  Future<void> _pickStartDate() async {
    final picked = await _pickDate(_startDate);
    if (picked == null) return;
    // REQ-051: the end date follows the start date while both are the same day.
    setState(() {
      if (DateUtils.isSameDay(_endDate, _startDate)) _endDate = picked;
      _startDate = picked;
      _endDateError = null;
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await _pickDate(_endDate);
    if (picked == null) return;
    setState(() {
      _endDate = picked;
      _endDateError = null;
    });
  }

  /// Both pickers share the range around the start date. An end before the start
  /// is refused by the domain on submit, not by the picker.
  Future<DateTime?> _pickDate(DateTime current) async {
    // Past dates are the normal case here; the far future is not.
    final first = DateTime(_startDate.year - 5);
    final last = DateTime(_startDate.year + 1, 12, 31);
    final initialDate = current.isBefore(first) ? first : (current.isAfter(last) ? last : current);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: first,
      lastDate: last,
      locale: const Locale('pt', 'BR'),
    );
    return picked == null ? null : DateUtils.dateOnly(picked);
  }

  /// Deadline as shown by the club clock. Null while the date or the time is missing.
  // REQ-058
  DateTime? get _pollDeadline {
    final date = _pollDeadlineDate;
    final time = _pollDeadlineTime;
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  // REQ-058
  Future<void> _pickPollDeadlineDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _pollDeadlineDate ?? _startDate,
      firstDate: _pollDeadlineFirstDate,
      lastDate: _pollDeadlineLastDate,
      locale: const Locale('pt', 'BR'),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pollDeadlineDate = DateUtils.dateOnly(picked);
      _pollDeadlineError = null;
    });
  }

  // REQ-058
  Future<void> _pickPollDeadlineTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _pollDeadlineTime ?? TimeOfDay.fromDateTime(widget.timeZone.localDateTimeOf(ref.read(nowProvider))),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pollDeadlineTime = picked;
      _pollDeadlineError = null;
    });
  }

  /// The chosen deadline is kept, so that turning the poll on again shows it.
  void _setHasPoll(bool value) => setState(() {
    _hasPoll = value;
    _pollDeadlineError = null;
  });

  bool _showFieldError(FieldFailure failure) {
    switch (failure.field) {
      // REQ-051: an end before the start is shown on the end date field.
      case ActivityDraft.endDateField:
        setState(() => _endDateError = failure.message);
      // REQ-058
      case _pollDeadlineField:
        setState(() => _pollDeadlineError = failure.message);
      default:
        return false;
    }
    return true;
  }

  /// Asks before saving an activity that repeats another one. True means it may be saved.
  // REQ-056
  Future<bool> _confirmDuplicate() async {
    // The provider is read inside the guard: failing to build it is a failed search too.
    final search = await AsyncValue.guard(
      () => ref
          .read(findDuplicateActivityProvider)(
            clubId: widget.clubId,
            activityTypeId: _typeId!,
            startDate: _startDate,
            endDate: _endDate,
            original: widget.initial,
          )
          .unwrap(),
    );
    if (!mounted) return false;
    // A failed search does not block saving: this is only a warning, and a connection problem shows up on submit.
    if (search.value == null) return true;
    return confirmAction(
      context,
      title: S.duplicateActivityTitle,
      message: S.duplicateActivityWarning,
      confirmLabel: S.saveAnyway,
    );
  }

  Future<bool> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    // REQ-058: a blank deadline is refused before any question or write.
    if (_hasPoll && _pollDeadline == null) {
      setState(() => _pollDeadlineError = ActivityPollError.deadlineMissing.label);
      return false;
    }
    final original = _original;
    final datesChanged = _datesChanged;
    // REQ-059
    if (original != null &&
        datesChanged &&
        _pollDeadline == null &&
        ref.read(activityPollProvider(original.id)).value != null) {
      setState(() => _pollDeadlineError = ActivityPollError.deadlineMissing.label);
      return false;
    }
    // Before touching `_submitting`: going back to data after a refusal would read as a successful save.
    // An activity already stored by this form is not a duplicate of itself.
    if (_savedActivityId == null && !await _confirmDuplicate()) return false;
    if (!mounted) return false;

    setState(() {
      _endDateError = null;
      _pollDeadlineError = null;
      _submitting = const AsyncLoading();
    });

    final draft = ActivityDraft(
      id: widget.initial?.id ?? _savedActivityId,
      clubId: widget.clubId,
      activityTypeId: _typeId!,
      name: _name.text,
      // REQ-051
      startDate: _startDate,
      endDate: _endDate,
      points: _points!,
      participantIds: _participants,
      note: _note.text,
      globalCauseId: _causeId,
      // REQ-075
      original: original,
    );
    String? activityWithoutPoll;

    final state = await AsyncValue.guard(() async {
      // REQ-059
      if (original != null && datesChanged) {
        final outcome = await ref
            .read(rescheduleActivityWithPollProvider)(draft, timeZone: widget.timeZone, deadline: _pollDeadline)
            .unwrap();
        if (!mounted) return;
        if (outcome.error case final error?) {
          // The poll showed up only now: read it again, so that its deadline fields appear.
          ref.invalidate(activityPollProvider(original.id));
          throw ValidationFailure(error.label, field: _pollDeadlineField);
        }
        _invalidateSaved();
        if (outcome.pollFailure case final failure?) throw failure;
        return;
      }

      if (!_hasPoll) {
        await ref.read(saveActivityProvider)(draft).unwrap();
        _invalidateSaved();
        return;
      }

      // REQ-058
      final outcome = await ref
          .read(saveActivityWithPollProvider)(
            draft,
            hasPoll: true,
            timeZone: widget.timeZone,
            deadline: _pollDeadline,
          )
          .unwrap();
      if (outcome.error case final error?) {
        throw ValidationFailure(error.label, field: _pollDeadlineField);
      }
      _invalidateSaved();
      if (outcome.pollFailure case final failure?) {
        activityWithoutPoll = outcome.activityId;
        throw failure;
      }
    });

    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted) _report(state);
    if (mounted) {
      setState(() {
        _savedActivityId = activityWithoutPoll ?? _savedActivityId;
        _submitting = state;
      });
    }
    return true;
  }

  void _invalidateSaved() {
    ref
      ..invalidate(clubActivitiesProvider)
      ..invalidate(clubRankingProvider);
    // O provider da participação editada também: sem isto, voltar para a lista
    // e reabrir a edição semearia o formulário com o valor antigo.
    if (widget.initial case final initial?) {
      ref
        ..invalidate(activityByIdProvider(initial.id))
        ..invalidate(activityAttendanceProvider(initial.id))
        ..invalidate(activityPollProvider(initial.id));
    }
  }

  /// Fecha o funil: o que se consumou, ou a etapa em que se perdeu.
  ///
  /// A falha vira `reason` — o **tipo**, nunca a mensagem, que é texto de
  /// usuário em português e carrega ano e nome de campo.
  void _report(AsyncValue<void> state) {
    final telemetry = ref.read(telemetryProvider);
    final error = state.error;

    if (state.hasError) {
      // **O cronômetro não é zerado.** A pessoa continua no formulário, e o que
      // se mede é o tempo até concluir a tarefa — a tentativa que falhou faz
      // parte dele. Zerar aqui fazia a nova tentativa bem-sucedida sair sem
      // `duration_ms`, que é o único número deste plano que compara com o
      // "antes".
      telemetry.track(
        AppEvent.participationFailed,
        props: {
          EventProps.reason: error is Failure ? failureReasonOf(error) : 'unexpected',
        },
      );
      return;
    }

    telemetry.track(
      AppEvent.participationSaved,
      props: {
        EventProps.durationMs: ?ref.read(funnelTimerProvider).stop(FunnelTimer.participation),
        EventProps.attendeeCount: _participants.length,
        EventProps.editing: _isEditing,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // O ano encerrado que bloqueia é o **da data escolhida**, não o de hoje:
    // lançar em julho uma participação de junho esbarra no ano anterior.
    final year = LionsYear.fromDate(_startDate);
    final status = ref.watch(yearStatusProvider(widget.clubId, year)).value;
    final blocked = (status?.isClosed ?? false) ? YearClosed(year.label) : null;

    final description = _selectedType?.description;
    final restartPoll = _restartPoll();

    // REQ-055
    final fields = <Widget>[
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            key: ActivityFormKeys.typeField,
            // Sem `isExpanded`, um nome de tipo longo estoura a largura em
            // 360 px — e o projeto não admite rolagem horizontal.
            isExpanded: true,
            initialValue: _typeId,
            decoration: const InputDecoration(labelText: S.activityType),
            items: [
              for (final type in widget.types)
                DropdownMenuItem(
                  value: type.id,
                  child: Text(type.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            // **Trocar o tipo não escreve no nome.** O nome era semeado com o
            // nome do tipo, e o campo já chegava preenchido — o secretário
            // salvava sem tocar nele, e a lista virava dez linhas
            // 'Reunião ordinária' indistinguíveis. Em branco, o campo pede o
            // que só ele sabe: qual reunião é esta. O tipo continua visível na
            // lista, em linha própria.
            onChanged: (value) {
              setState(() => _typeId = value);
              ref.read(telemetryProvider).track(AppEvent.participationTypeSelected);
            },
            validator: (value) => value == null ? S.requiredField : null,
          ),
          // A descrição do tipo, logo abaixo do dropdown. **É o único momento
          // em que ela é lida enquanto uma decisão está sendo tomada** — na
          // tela de manutenção quem lê já escreveu, na tabela pública quem lê
          // não está lançando nada. Aqui ela responde "escolhi o tipo certo?"
          // antes de gravar, e errar o tipo é o erro que o clube mais paga:
          // muda a pontuação de todos os participantes.
          if (description != null)
            Padding(
              key: ActivityFormKeys.typeDescription,
              padding: const EdgeInsets.only(
                top: AppTheme.space8,
                left: AppTheme.space4,
              ),
              child: Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
      TextFormField(
        key: ActivityFormKeys.nameField,
        controller: _name,
        decoration: const InputDecoration(labelText: S.activityName),
        textCapitalization: TextCapitalization.sentences,
        validator: (value) => (value ?? '').trim().isEmpty ? S.requiredField : null,
      ),
      // **Pontos são leitura, não digitação.** Quem define o valor é o tipo
      // de participação: deixá-lo editável abria caminho para a mesma
      // reunião valer 10 num mês e 12 no outro por engano de digitação, e
      // o erro só apareceria no ranking, meses depois, sem rastro do
      // porquê. Cadastrar o valor uma vez, no tipo, é o que mantém o
      // critério igual para todo mundo.
      // The value fades in again on every change, to show that it follows the activity type. The animation wraps the
      // decorator so that the decorator keeps a plain `Text` as its value.
      TweenAnimationBuilder<double>(
        key: ValueKey(_points),
        tween: Tween(begin: 0, end: 1),
        duration: context.duration((motion) => motion.medium),
        curve: context.motion.enter,
        builder: (context, opacity, _) => InputDecorator(
          key: ActivityFormKeys.pointsField,
          decoration: const InputDecoration(labelText: S.activityPoints, helperText: S.activityPointsFromType),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
            child: Text(
              _points?.toString() ?? '—',
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: opacity)),
            ),
          ),
        ),
      ),
      DropdownButtonFormField<String?>(
        key: ActivityFormKeys.causeField,
        isExpanded: true,
        initialValue: _causeId,
        decoration: const InputDecoration(
          labelText: '${S.globalCause} ${S.optionalField}',
        ),
        items: [
          // "Nenhuma" é a primeira opção, e é o padrão: reunião ordinária
          // não serve causa nenhuma, e obrigar a escolher faria o
          // secretário marcar a primeira da lista só para poder salvar —
          // pior que campo vazio, porque parece dado.
          const DropdownMenuItem(value: null, child: Text(S.globalCauseNone)),
          for (final cause in widget.causes)
            DropdownMenuItem(
              value: cause.id,
              child: Text(cause.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (value) => setState(() => _causeId = value),
      ),
      TextFormField(
        key: ActivityFormKeys.noteField,
        controller: _note,
        decoration: const InputDecoration(
          labelText: '${S.activityNote} ${S.optionalField}',
          // O campo é público, e o rótulo sozinho não diz isso — ver o
          // comentário de `S.activityNoteHint`.
          helperText: S.activityNoteHint,
        ),
        textCapitalization: TextCapitalization.sentences,
        maxLines: 3,
        minLines: 2,
      ),
      _DateField(
        tapKey: ActivityFormKeys.startDateField,
        label: S.startDate,
        value: Fmt.date(_startDate),
        onTap: _pickStartDate,
        enabled: !_datesLocked,
      ),
      // The restart section grows inside the end date slot, which has already entered: a slot of its own would only
      // start its entrance after the date picker closes.
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DateField(
            tapKey: ActivityFormKeys.endDateField,
            label: S.endDate,
            value: DateUtils.isSameDay(_endDate, _startDate) ? S.endDateSameDay : Fmt.date(_endDate),
            errorText: _endDateError,
            onTap: _pickEndDate,
            enabled: !_datesLocked,
          ),
          // REQ-059
          _Resizing(
            child: restartPoll == null
                ? const SizedBox(width: double.infinity)
                : _PollRestartSection(
                    deadlineDate: _pollDeadlineDate,
                    deadlineTime: _pollDeadlineTime,
                    errorText: _pollDeadlineError,
                    onPickDate: _pickPollDeadlineDate,
                    onPickTime: _pickPollDeadlineTime,
                  ),
          ),
        ],
      ),
      // REQ-058: the poll is chosen only when the activity is registered
      if (!_isEditing)
        _PollSection(
          hasPoll: _hasPoll,
          deadlineDate: _pollDeadlineDate,
          deadlineTime: _pollDeadlineTime,
          errorText: _pollDeadlineError,
          onChanged: _setHasPoll,
          onPickDate: _pickPollDeadlineDate,
          onPickTime: _pickPollDeadlineTime,
        ),
      // REQ-075
      if (_datesLocked) const _DatesLockedNotice(),
    ];

    return AppScaffold(
      title: _isEditing ? S.edit : S.newActivity,
      body: Form(
        key: _formKey,
        // **A tela inteira rola; a lista de participantes não tem rolagem
        // própria.** Duas listas roláveis empilhadas em 360 px é a armadilha
        // clássica: o dedo que quer rolar a página rola a lista interna, e o
        // secretário fica preso num quadro com cinquenta nomes. O `SubmitBar`
        // fica fora desta área, fixo no rodapé.
        // A `Column`, not a lazy `ListView`: a field scrolled out of view must
        // stay mounted, or `Form.validate` would silently skip it.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppTheme.space16,
                children: [
                  for (final (index, field) in fields.indexed)
                    StaggeredEntrance(index: index, enabled: true, child: field),
                ],
              ),
              const SizedBox(height: AppTheme.space24),
              _Participants(
                members: widget.members,
                marked: _participants,
                onToggle: (id) {
                  setState(() {
                    if (_participants.contains(id)) {
                      _participants.remove(id);
                    } else {
                      _participants.add(id);
                    }
                  });
                  // Quantos, nunca quem: o nome do associado não sai do navegador.
                  ref
                      .read(telemetryProvider)
                      .track(
                        AppEvent.participationAttendanceMarked,
                        props: {EventProps.count: _participants.length},
                      );
                },
                onMarkAll: () => setState(() {
                  _participants = {for (final member in widget.members) member.id};
                }),
                onUnmarkAll: () => setState(() => _participants = {}),
              ),
            ],
          ),
        ),
      ),
      bottomBar: SubmitBar(
        key: ActivityFormKeys.saveButton,
        label: S.saveActivity,
        state: _submitting,
        blockedBy: blocked,
        onSubmit: _submit,
        onFieldError: _showFieldError,
        onSuccess: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// Read-only date field that opens a picker; the text change is animated, so the
/// end date following the start date is visible. A disabled field shows a lock and opens nothing.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.tapKey,
    required this.label,
    required this.value,
    required this.onTap,
    this.errorText,
    this.enabled = true,
    this.icon = Icons.calendar_today_outlined,
  });

  static const double _iconSize = 20;
  static const int _errorMaxLines = 3;

  final Key tapKey;
  final String label;
  final String value;
  final String? errorText;
  final VoidCallback onTap;
  final bool enabled;

  /// Icon of the enabled field.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final shownIcon = enabled ? icon : Icons.lock_outline;

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        errorMaxLines: _errorMaxLines,
        enabled: enabled,
      ),
      child: InkWell(
        key: tapKey,
        // REQ-075
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
          child: Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: context.duration((motion) => motion.medium),
                  switchInCurve: context.motion.enter,
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                  child: Text(value, key: ValueKey(value)),
                ),
              ),
              AnimatedSwitcher(
                duration: context.duration((motion) => motion.medium),
                switchInCurve: context.motion.enter,
                child: Icon(shownIcon, key: ValueKey(shownIcon), size: _iconSize),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Date and time of the poll deadline.
// REQ-058
class _PollDeadlineFields extends StatelessWidget {
  const _PollDeadlineFields({
    required this.deadlineDate,
    required this.deadlineTime,
    required this.errorText,
    required this.onPickDate,
    required this.onPickTime,
  });

  final DateTime? deadlineDate;
  final TimeOfDay? deadlineTime;

  /// Shown on the date while it is missing, otherwise on the time.
  final String? errorText;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final date = deadlineDate;
    final time = deadlineTime;

    return Padding(
      // Room for the floating label, which `AnimatedSize` would clip.
      padding: const EdgeInsets.only(top: AppTheme.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.space16,
        children: [
          _DateField(
            tapKey: ActivityFormKeys.pollDeadlineDateField,
            label: S.pollDeadlineDate,
            value: date == null ? S.pollDeadlineChoose : Fmt.date(date),
            errorText: date == null ? errorText : null,
            onTap: onPickDate,
          ),
          _DateField(
            tapKey: ActivityFormKeys.pollDeadlineTimeField,
            label: S.pollDeadlineTime,
            icon: Icons.schedule,
            // Only the clock numbers matter: the date part is a placeholder.
            value: time == null ? S.pollDeadlineChoose : Fmt.time(DateTime(0, 1, 1, time.hour, time.minute)),
            errorText: date == null ? null : errorText,
            onTap: onPickTime,
          ),
        ],
      ),
    );
  }
}

/// Grows and shrinks with [child], so that the fields below it are seen moving.
class _Resizing extends StatelessWidget {
  const _Resizing({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // `AnimatedSize` does not accept a zero duration, so reduced motion skips it.
    if (context.reduceMotion) return child;
    return AnimatedSize(
      duration: context.duration((motion) => motion.medium),
      curve: context.motion.enter,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

/// Poll choice of a new activity; the deadline fields only exist while the poll is on.
// REQ-058
class _PollSection extends StatelessWidget {
  const _PollSection({
    required this.hasPoll,
    required this.deadlineDate,
    required this.deadlineTime,
    required this.errorText,
    required this.onChanged,
    required this.onPickDate,
    required this.onPickTime,
  });

  final bool hasPoll;
  final DateTime? deadlineDate;
  final TimeOfDay? deadlineTime;
  final String? errorText;
  final ValueChanged<bool> onChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: ActivityFormKeys.pollSwitch,
          title: const Text(S.activityHasPoll),
          subtitle: const Text(S.activityHasPollHint),
          contentPadding: EdgeInsets.zero,
          value: hasPoll,
          onChanged: onChanged,
        ),
        _Resizing(
          child: !hasPoll
              ? const SizedBox(width: double.infinity)
              : _PollDeadlineFields(
                  deadlineDate: deadlineDate,
                  deadlineTime: deadlineTime,
                  errorText: errorText,
                  onPickDate: onPickDate,
                  onPickTime: onPickTime,
                ),
        ),
      ],
    );
  }
}

/// New deadline of a poll that starts over because the dates changed.
// REQ-059
class _PollRestartSection extends StatelessWidget {
  const _PollRestartSection({
    required this.deadlineDate,
    required this.deadlineTime,
    required this.errorText,
    required this.onPickDate,
    required this.onPickTime,
  }) : super(key: ActivityFormKeys.pollRestartSection);

  static const double _iconSize = 20;

  final DateTime? deadlineDate;
  final TimeOfDay? deadlineTime;
  final String? errorText;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(top: AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTheme.space8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.restart_alt, size: _iconSize, color: color),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: Text(S.pollRestartHint, style: theme.textTheme.bodySmall?.copyWith(color: color)),
              ),
            ],
          ),
          _PollDeadlineFields(
            deadlineDate: deadlineDate,
            deadlineTime: deadlineTime,
            errorText: errorText,
            onPickDate: onPickDate,
            onPickTime: onPickTime,
          ),
        ],
      ),
    );
  }
}

/// Explains why the date fields are locked.
// REQ-075
class _DatesLockedNotice extends StatelessWidget {
  const _DatesLockedNotice() : super(key: ActivityFormKeys.datesLockedNotice);

  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, size: _iconSize, color: color),
            const SizedBox(width: AppTheme.space8),
            Expanded(
              child: Text(S.activityDatesLocked, style: theme.textTheme.bodySmall?.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

/// A seção de participantes: contador, marcar/desmarcar todos e a lista.
class _Participants extends StatelessWidget {
  const _Participants({
    required this.members,
    required this.marked,
    required this.onToggle,
    required this.onMarkAll,
    required this.onUnmarkAll,
  });

  final List<Member> members;
  final Set<String> marked;
  final void Function(String memberId) onToggle;
  final VoidCallback onMarkAll;
  final VoidCallback onUnmarkAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.participants, style: theme.sectionLabel),
        const SizedBox(height: AppTheme.space8),
        // Clube sem associado nenhum: o caso do primeiro dia. As três telas
        // antigas resolviam cada uma do seu jeito; aqui há uma resposta só, e o
        // envio **continua habilitado** — lançar a participação sem ninguém
        // marcado é o fluxo de duas etapas que o clube já usa.
        if (members.isEmpty)
          Text(S.noMembersToMark, style: theme.textTheme.bodyMedium)
        else ...[
          Text(
            S.participantsCounter(marked.length, members.length),
            key: ActivityFormKeys.participantsCounter,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTheme.space8),
          // `Expanded` nos dois: o tema dá aos botões largura cheia
          // (`minimumSize` infinito, para o alvo de toque não ficar pequeno), e
          // dois deles soltos num `Row` estouram a linha. Divididos ao meio, cada
          // um continua com alvo confortável em 360 px.
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: ActivityFormKeys.markAllButton,
                  onPressed: onMarkAll,
                  child: const Text(S.markAll),
                ),
              ),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: OutlinedButton(
                  key: ActivityFormKeys.unmarkAllButton,
                  onPressed: onUnmarkAll,
                  child: const Text(S.unmarkAll),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space8),
          // `Column`, e não `ListView`: a rolagem é da tela inteira. Cinquenta
          // linhas de `CheckboxListTile` não justificam a lista virtualizada, e
          // virtualizar aqui exigiria altura fixa — que é justamente o que
          // empurraria o botão de salvar para fora da tela.
          Column(
            key: ActivityFormKeys.participantsList,
            children: [
              for (final member in members)
                CheckboxListTile(
                  key: ActivityFormKeys.participantTile(member.id),
                  value: marked.contains(member.id),
                  onChanged: (_) => onToggle(member.id),
                  title: Text(member.fullName),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
