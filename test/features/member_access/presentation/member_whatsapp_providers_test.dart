import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_whatsapp_repository_impl.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/member_whatsapp_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

ProviderContainer _containerWith(FakeMemberWhatsAppRepository repository) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [memberWhatsAppRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('member WhatsApp providers', () {
    // REQ-041: the WhatsApp read is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(memberWhatsAppRepositoryProvider), isA<MemberWhatsAppRepositoryImpl>());
    });

    // REQ-041: the board of the Club of João asks for his WhatsApp through the repository of the graph
    test('should read the WhatsApp of the member from the repository', () async {
      final repository = FakeMemberWhatsAppRepository()..result = const Result.success('69999990001');
      final container = _containerWith(repository);
      container.listen(memberWhatsAppProvider('m1'), (_, _) {});

      expect(await container.read(memberWhatsAppProvider('m1').future), '69999990001');
      expect(repository.calls, ['m1']);
    });

    // REQ-041: a failed read reaches the screen as a typed failure
    test('should expose the failure of the repository', () async {
      final repository = FakeMemberWhatsAppRepository()..result = const Result.failure(NetworkFailure());
      final container = _containerWith(repository);
      container.listen(memberWhatsAppProvider('m1'), (_, _) {});

      await expectLater(container.read(memberWhatsAppProvider('m1').future), throwsA(isA<NetworkFailure>()));
      expect(container.read(memberWhatsAppProvider('m1')).value, isNull);
    });
  });
}
