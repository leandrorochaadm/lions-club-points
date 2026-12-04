import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'modelo-7k2m',
  timeZone: ClubTimeZone.portoVelho,
);

const _networkMessage = 'Não foi possível conectar. Verifique sua internet e tente de novo.';
const _doneMessage = 'Reunião de hoje cadastrada';

const _types = [
  ActivityType(id: 't-ca', clubId: 'c1', name: 'Campanha', defaultPoints: 15),
  ActivityType(id: 't-ro', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10),
];

class _FakeAuth implements AuthRepository {
  @override
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _SpyActivityTypeRepository implements ActivityTypeRepository {
  _SpyActivityTypeRepository(this.types);

  final List<ActivityType> types;

  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async => Result.success(types);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _SpyActivityRepository implements ActivityRepository {
  final calls = <({String typeId, String name, DateTime date, int points})>[];

  /// While set, `create` only answers after it completes.
  Completer<void>? held;

  Failure? failure;

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    calls.add((typeId: activityTypeId, name: name, date: date, points: points));
    await held?.future;
    final failure = this.failure;
    if (failure != null) return Result.failure(failure);
    return Result.success(
      Activity(
        id: 'a1',
        clubId: clubId,
        activityTypeId: activityTypeId,
        typeName: name,
        name: name,
        startDate: date,
        points: points,
      ),
    );
  }

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async => const Result.success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _clubContainer({
  required _SpyActivityRepository activities,
  List<ActivityType> types = _types,
  DateTime? now,
  YearStatus? status,
}) => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    // UTC, so the club day does not depend on the time zone of the machine.
    nowProvider.overrideWithValue(now ?? DateTime.utc(2026, 8, 5, 15)),
    currentClubProvider.overrideWith((ref) async => _club),
    clubYearsProvider(_club.id).overrideWith((ref) async => const [_year]),
    clubRankingProvider(_club.id, _year).overrideWith(
      (ref) async => Ranking.from(
        year: _year,
        scores: const [MemberScore(memberId: 'm1', fullName: 'Maria Silva', points: 120, participations: 12)],
        status: status ?? YearStatus.open(_year),
        hasActivity: true,
      ),
    ),
    activityTypeRepositoryProvider.overrideWithValue(_SpyActivityTypeRepository(types)),
    activityRepositoryProvider.overrideWithValue(activities),
  ],
);

final _button = find.byKey(RankingKeys.newMeetingButton);
final _sheet = find.byKey(RankingKeys.meetingTypeSheet);
final _ordinaryMeetingOption = find.byKey(RankingKeys.meetingTypeOption('t-ro'));
final _buttonProgress = find.descendant(of: _button, matching: find.byType(CircularProgressIndicator));

bool _isButtonEnabled(WidgetTester tester) => tester.widget<ButtonStyleButton>(_button).enabled;

Future<void> _openScreen(WidgetTester tester, ProviderContainer container) async {
  await pumpApp(tester, const ClubRankingPage(), container: container);
  await tester.pumpAndSettle();
}

/// The progress indicator of the locked button never settles, so `pumpAndSettle`
/// cannot be used while the meeting is being created.
Future<void> _pumpWhileCreating(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _chooseOrdinaryMeeting(WidgetTester tester) async {
  await tester.tap(_button);
  await _pumpWhileCreating(tester);
  await tester.tap(_ordinaryMeetingOption);
}

void main() {
  late _SpyActivityRepository activities;

  setUp(() => activities = _SpyActivityRepository());

  // REQ-060: the board taps "Nova reunião" on 05/08 and picks "Reunião ordinária": 1 activity on 05/08
  testWidgets("should create today's meeting and show the done message", (tester) async {
    await _openScreen(tester, _clubContainer(activities: activities));

    await tester.tap(_button);
    await _pumpWhileCreating(tester);

    expect(_sheet, findsOneWidget);
    expect(find.text('Escolha o tipo de evento'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(RankingKeys.meetingTypeOption('t-ca'))).dy,
      lessThan(tester.getTopLeft(_ordinaryMeetingOption).dy),
    );
    expect(activities.calls, isEmpty);

    await tester.tap(_ordinaryMeetingOption);
    await tester.pumpAndSettle();

    expect(activities.calls, [(typeId: 't-ro', name: 'Reunião ordinária', date: DateTime(2026, 8, 5), points: 10)]);
    expect(find.text(_doneMessage), findsOneWidget);
    expect(_sheet, findsNothing);
    expect(_isButtonEnabled(tester), isTrue);
  });

  // REQ-060: the board stays on the home screen, without opening the attendance list
  testWidgets('should stay on the home screen after creating', (tester) async {
    await pumpAppWithRouter(
      tester,
      const ClubRankingPage(),
      container: _clubContainer(activities: activities),
      destinations: const [Routes.newActivity, Routes.editActivity],
    );
    await tester.pumpAndSettle();

    await _chooseOrdinaryMeeting(tester);
    await tester.pumpAndSettle();

    expect(activities.calls, hasLength(1));
    expect(find.byType(ClubRankingPage), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsNothing);
    expect(find.textContaining('destino:'), findsNothing);
  });

  // REQ-073: at 0h30 of 06/08 in Brasília, the screen registers the meeting on 05/08 for a club in Rondônia
  testWidgets("should create the meeting on the date of the club's time zone", (tester) async {
    await _openScreen(tester, _clubContainer(activities: activities, now: DateTime.utc(2026, 8, 6, 3, 30)));

    await _chooseOrdinaryMeeting(tester);
    await tester.pumpAndSettle();

    expect(activities.calls.single.date, DateTime(2026, 8, 5));
  });

  // REQ-060: double tap on the button while creating: 1 activity created
  testWidgets('should create one activity when the button is tapped twice', (tester) async {
    final held = Completer<void>();
    activities.held = held;
    await _openScreen(tester, _clubContainer(activities: activities));

    await tester.tap(_button);
    await tester.tap(_button, warnIfMissed: false);
    await _pumpWhileCreating(tester);

    expect(_sheet, findsOneWidget);

    await tester.tap(_ordinaryMeetingOption);
    await _pumpWhileCreating(tester);
    await tester.tap(_button, warnIfMissed: false);
    await _pumpWhileCreating(tester);

    expect(_sheet, findsNothing);
    expect(_isButtonEnabled(tester), isFalse);
    expect(_buttonProgress, findsOneWidget);
    expect(activities.calls, hasLength(1));
    expect(find.text(_doneMessage), findsNothing);

    held.complete();
    await tester.pumpAndSettle();

    expect(activities.calls, hasLength(1));
    expect(find.text(_doneMessage), findsOneWidget);
    expect(_isButtonEnabled(tester), isTrue);
    expect(_buttonProgress, findsNothing);
  });

  testWidgets('should create nothing when the choice is dismissed', (tester) async {
    await _openScreen(tester, _clubContainer(activities: activities));

    await tester.tap(_button);
    await _pumpWhileCreating(tester);
    expect(_sheet, findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(_sheet, findsNothing);
    expect(activities.calls, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
    expect(_isButtonEnabled(tester), isTrue);
  });

  testWidgets('should show the failure and unlock the button when saving fails', (tester) async {
    activities.failure = const NetworkFailure();
    await _openScreen(tester, _clubContainer(activities: activities));

    await _chooseOrdinaryMeeting(tester);
    await tester.pumpAndSettle();

    expect(activities.calls, hasLength(1));
    expect(find.text(_networkMessage), findsOneWidget);
    expect(find.text(_doneMessage), findsNothing);
    expect(_isButtonEnabled(tester), isTrue);
  });

  testWidgets('should show the no-type message when the club offers no type', (tester) async {
    await _openScreen(tester, _clubContainer(activities: activities, types: const []));

    await tester.tap(_button);
    await tester.pumpAndSettle();

    expect(_sheet, findsNothing);
    expect(find.text('Cadastre um tipo de participação antes de criar a reunião.'), findsOneWidget);
    expect(activities.calls, isEmpty);
    expect(_isButtonEnabled(tester), isTrue);
  });

  testWidgets('should keep the button disabled when the year is closed', (tester) async {
    await _openScreen(
      tester,
      _clubContainer(
        activities: activities,
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
      ),
    );

    expect(_isButtonEnabled(tester), isFalse);
    expect(find.descendant(of: _button, matching: find.text(S.yearClosedShort)), findsOneWidget);
  });

  testWidgets('should label the button "Nova reunião"', (tester) async {
    await _openScreen(tester, _clubContainer(activities: activities));

    expect(find.descendant(of: _button, matching: find.text('Nova reunião')), findsOneWidget);
  });

  testWidgets('should open the choice and swap the button content with animations disabled', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final held = Completer<void>();
    activities.held = held;
    await _openScreen(tester, _clubContainer(activities: activities));

    await tester.tap(_button);
    await _pumpWhileCreating(tester);
    expect(_sheet, findsOneWidget);

    await tester.tap(_ordinaryMeetingOption);
    await _pumpWhileCreating(tester);
    expect(_buttonProgress, findsOneWidget);

    held.complete();
    await tester.pumpAndSettle();

    expect(find.descendant(of: _button, matching: find.text('Nova reunião')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
