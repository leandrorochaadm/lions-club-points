// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_page.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(adminRepository)
final adminRepositoryProvider = AdminRepositoryProvider._();

final class AdminRepositoryProvider
    extends
        $FunctionalProvider<AdminRepository, AdminRepository, AdminRepository>
    with $Provider<AdminRepository> {
  AdminRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminRepositoryHash();

  @$internal
  @override
  $ProviderElement<AdminRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AdminRepository create(Ref ref) {
    return adminRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminRepository>(value),
    );
  }
}

String _$adminRepositoryHash() => r'aef23abc782f1d461c231511b12f578cf7327440';

@ProviderFor(adminClubs)
final adminClubsProvider = AdminClubsProvider._();

final class AdminClubsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AdminClub>>,
          List<AdminClub>,
          FutureOr<List<AdminClub>>
        >
    with $FutureModifier<List<AdminClub>>, $FutureProvider<List<AdminClub>> {
  AdminClubsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminClubsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminClubsHash();

  @$internal
  @override
  $FutureProviderElement<List<AdminClub>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<AdminClub>> create(Ref ref) {
    return adminClubs(ref);
  }
}

String _$adminClubsHash() => r'bc0212118b0f4f6eb85814f38c0a351edf706e8e';
