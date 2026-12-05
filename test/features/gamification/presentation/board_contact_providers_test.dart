import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/gamification/data/datasources/board_contact_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/repositories/board_contact_repository_impl.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/board_contact_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/board_contact_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('board contact providers', () {
    ProviderContainer containerWith(FakeBoardContactRepository repository) {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [boardContactRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(boardContactsProvider, (_, _) {});
      return container;
    }

    // REQ-087: the board contacts are wired from the Supabase client up to the repository
    test('should wire the data source and the repository to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(boardContactRemoteDataSourceProvider), isA<BoardContactRemoteDataSource>());
      expect(container.read(boardContactRepositoryProvider), isA<BoardContactRepositoryImpl>());
    });

    // REQ-087: João, of the same club, taps "Falar com a Diretoria": 2 WhatsApp, of the president and of the secretary
    test('should expose the president and the secretary of the club', () async {
      final repository = FakeBoardContactRepository()..contacts = [presidentContact, secretaryContact];

      final contacts = await containerWith(repository).read(boardContactsProvider.future);

      expect(contacts, [presidentContact, secretaryContact]);
      expect(contacts.map((contact) => contact.whatsApp), ['69955594001', '69955594002']);
      expect(repository.calls, 1);
    });

    // REQ-087: a member of another club: 0 WhatsApp of the board of João's club
    test('should expose an empty list when the server gives no contact', () async {
      final contacts = await containerWith(FakeBoardContactRepository()).read(boardContactsProvider.future);

      expect(contacts, isEmpty);
    });

    // REQ-087: when the contacts cannot be read the provider is in error, never an empty board
    test('should surface the failure', () async {
      final repository = FakeBoardContactRepository()..result = const Result.failure(NetworkFailure());
      final container = containerWith(repository);

      await expectLater(container.read(boardContactsProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(boardContactsProvider), isA<AsyncError<List<BoardContact>>>());
      expect(container.read(boardContactsProvider).error, isA<NetworkFailure>());
    });
  });
}
