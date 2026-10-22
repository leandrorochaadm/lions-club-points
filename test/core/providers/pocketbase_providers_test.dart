import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:pocketbase/pocketbase.dart' show PocketBase;

void main() {
  test('sem override, ler o cliente lança erro', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(() => container.read(pocketBaseProvider), throwsA(anything));
  });

  test('com override, devolve a mesma instância', () {
    final pb = PocketBase('http://127.0.0.1:8090');
    final container = ProviderContainer(
      overrides: [pocketBaseProvider.overrideWithValue(pb)],
    );
    addTearDown(container.dispose);

    expect(container.read(pocketBaseProvider), same(pb));
  });
}
