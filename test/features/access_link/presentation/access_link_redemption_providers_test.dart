import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_redemption_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_error.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/access_link_redemption_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('access link redemption providers', () {
    // REQ-015: saving the access by the link is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(accessLinkRedemptionRepositoryProvider), isA<AccessLinkRedemptionRepositoryImpl>());
    });

    // REQ-015: the use case saves the access through the repository of the graph
    test('should use the overridden repository in the use case', () async {
      final repository = FakeAccessLinkRedemptionRepository();
      final container = ProviderContainer(
        overrides: [accessLinkRedemptionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final result = await container.read(redeemAccessLinkProvider)(
        token: 'tok-joao',
        whatsApp: '(69) 99999-0001',
        password: 'abcdefgh',
        passwordConfirmation: 'abcdefgh',
      );

      expect(result, const Success<AccessLinkRedeemError?>(null));
      expect(repository.calls.single.token, 'tok-joao');
    });
  });
}
