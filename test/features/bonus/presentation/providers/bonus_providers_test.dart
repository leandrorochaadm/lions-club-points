import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/bonus/data/bonus_data.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/bonus/domain/usecases/create_bonus_entries.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _reason = BonusReason(
  id: 'r1',
  clubId: 'c1',
  name: 'Trazer associado novo',
  defaultPoints: 20,
);

final _entry = BonusEntry(
  id: 'e1',
  clubId: 'c1',
  bonusReasonId: 'r1',
  reasonName: 'Trazer associado novo',
  memberId: 'm1',
  memberName: 'Ana Costa',
  date: DateTime(2026, 9, 10),
  points: 20,
  note: 'trouxe o João',
);

class _FakeBonusReasonRepository implements BonusReasonRepository {
  @override
  Future<Result<List<BonusReason>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => const Result.success([_reason]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeBonusEntryRepository implements BonusEntryRepository {
  @override
  Future<Result<List<BonusEntry>>> listByYear(
    String clubId,
    LionsYear year,
  ) async => Result.success([_entry]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Cliente do Supabase que nunca chega à rede de verdade — o suficiente para
/// os providers de injeção poderem ser construídos e observados.
SupabaseClient _fakeClient() => SupabaseClient(
  'https://exemplo.supabase.co',
  'chave-de-teste',
  httpClient: MockClient((request) async => http.Response('[]', 200)),
);

void main() {
  group('injeção', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_fakeClient())],
      );
    });

    tearDown(() => container.dispose());

    test('bonusRemoteDataSource monta a partir do cliente do Supabase', () {
      expect(
        container.read(bonusRemoteDataSourceProvider),
        isA<BonusRemoteDataSource>(),
      );
    });

    test('bonusReasonRepository monta a implementação concreta', () {
      expect(
        container.read(bonusReasonRepositoryProvider),
        isA<BonusReasonRepositoryImpl>(),
      );
    });

    test('bonusEntryRepository monta a implementação concreta', () {
      expect(
        container.read(bonusEntryRepositoryProvider),
        isA<BonusEntryRepositoryImpl>(),
      );
    });

    test('createBonusEntries compõe o repositório do domínio', () {
      expect(
        container.read(createBonusEntriesProvider),
        isA<CreateBonusEntries>(),
      );
    });
  });

  group('leituras', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          bonusReasonRepositoryProvider.overrideWithValue(
            _FakeBonusReasonRepository(),
          ),
          bonusEntryRepositoryProvider.overrideWithValue(
            _FakeBonusEntryRepository(),
          ),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('offeredBonusReasons repassa os motivos oferecidos', () async {
      final reasons = await container.read(
        offeredBonusReasonsProvider('c1').future,
      );
      expect(reasons, [_reason]);
    });

    test(
      'allBonusReasons repassa todos os motivos, mesmo arquivados',
      () async {
        final reasons = await container.read(
          allBonusReasonsProvider('c1').future,
        );
        expect(reasons, [_reason]);
      },
    );

    test('clubBonusEntries repassa os lançamentos do ano', () async {
      final entries = await container.read(
        clubBonusEntriesProvider('c1', const LionsYear(2026)).future,
      );
      expect(entries, [_entry]);
    });
  });
}
