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
import 'package:lions_club_points/core/ui/keys/activity_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Cadastro e edição de atividade.
///
/// A data é livre, inclusive retroativa: é assim que as reuniões que já
/// aconteceram entram no sistema, a partir das atas. O ano leonístico não é
/// escolhido — sai da data.
class ActivityFormPage extends ConsumerWidget {
  const ActivityFormPage({this.activityId, super.key});

  /// Nulo no cadastro; preenchido na edição.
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
            if (activityId == null) {
              return _ActivityForm(clubId: club.id, types: types);
            }
            // O valor carregado **semeia** o formulário e sai de cena.
            return AsyncView(
              key: ActivityFormKeys.activityAsyncView,
              value: ref.watch(activityByIdProvider(activityId!)),
              onRetry: () => ref.invalidate(activityByIdProvider(activityId!)),
              data: (activity) => _ActivityForm(
                clubId: club.id,
                types: types,
                initial: activity,
              ),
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
    this.initial,
  });

  final String clubId;
  final List<ActivityType> types;
  final Activity? initial;

  @override
  ConsumerState<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends ConsumerState<_ActivityForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _points;

  late String? _typeId;
  late DateTime _date;

  AsyncValue<void> _submitting = const AsyncData(null);

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    // Copia a semente uma vez. Daqui em diante o formulário é dono do estado e
    // não volta a ler o provider.
    final initial = widget.initial;
    _name = TextEditingController(text: initial?.name ?? '');
    _points = TextEditingController(text: initial?.points.toString() ?? '');
    _typeId =
        initial?.activityTypeId ??
        (widget.types.isEmpty ? null : widget.types.first.id);
    _date = initial?.date ?? ref.read(nowProvider);

    if (initial == null) _applyTypeDefault();
  }

  @override
  void dispose() {
    _name.dispose();
    _points.dispose();
    super.dispose();
  }

  /// O valor parte do padrão do tipo — e continua editável na atividade.
  void _applyTypeDefault() {
    final type = widget.types.where((type) => type.id == _typeId).firstOrNull;
    if (type == null) return;
    _points.text = type.defaultPoints.toString();
    if (_name.text.isEmpty) _name.text = type.name;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // Data retroativa é o caso normal aqui; o futuro distante não.
      firstDate: DateTime(_date.year - 5),
      lastDate: DateTime(_date.year + 1, 12, 31),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<bool> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    setState(() => _submitting = const AsyncLoading());

    final repository = ref.read(activityRepositoryProvider);
    final points = int.parse(_points.text);

    final state = await AsyncValue.guard(() async {
      if (_isEditing) {
        await repository
            .update(
              id: widget.initial!.id,
              activityTypeId: _typeId!,
              name: _name.text.trim(),
              date: _date,
              points: points,
            )
            .unwrap();
      } else {
        await repository
            .create(
              clubId: widget.clubId,
              activityTypeId: _typeId!,
              name: _name.text.trim(),
              date: _date,
              points: points,
            )
            .unwrap();
      }
      ref.invalidate(clubActivitiesProvider);
      ref.invalidate(clubRankingProvider);
    });

    if (mounted) setState(() => _submitting = state);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // O ano encerrado que bloqueia é o **da data escolhida**, não o de hoje:
    // lançar em julho uma atividade de junho esbarra no ano anterior.
    final year = LionsYear.fromDate(_date);
    final status = ref.watch(yearStatusProvider(widget.clubId, year)).value;
    final blocked = (status?.isClosed ?? false) ? YearClosed(year.label) : null;

    return AppScaffold(
      title: _isEditing ? S.edit : S.newActivity,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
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
              onChanged: (value) => setState(() {
                _typeId = value;
                _applyTypeDefault();
              }),
              validator: (value) => value == null ? S.requiredField : null,
            ),
            const SizedBox(height: AppTheme.space16),
            TextFormField(
              key: ActivityFormKeys.nameField,
              controller: _name,
              decoration: const InputDecoration(labelText: S.activityName),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? S.requiredField : null,
            ),
            const SizedBox(height: AppTheme.space16),
            InputDecorator(
              decoration: const InputDecoration(labelText: S.date),
              child: InkWell(
                key: ActivityFormKeys.dateField,
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppTheme.space8,
                  ),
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
            TextFormField(
              key: ActivityFormKeys.pointsField,
              controller: _points,
              decoration: const InputDecoration(labelText: S.activityPoints),
              // Teclado numérico: o campo só recebe número.
              keyboardType: TextInputType.number,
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
      bottomBar: SubmitBar(
        key: ActivityFormKeys.saveButton,
        label: S.save,
        state: _submitting,
        blockedBy: blocked,
        onSubmit: _submit,
        onSuccess: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
