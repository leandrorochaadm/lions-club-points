// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(memberRemoteDataSource)
final memberRemoteDataSourceProvider = MemberRemoteDataSourceProvider._();

final class MemberRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          MemberRemoteDataSource,
          MemberRemoteDataSource,
          MemberRemoteDataSource
        >
    with $Provider<MemberRemoteDataSource> {
  MemberRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<MemberRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberRemoteDataSource create(Ref ref) {
    return memberRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberRemoteDataSource>(value),
    );
  }
}

String _$memberRemoteDataSourceHash() =>
    r'719b4a15edf84ae2e7bd738ac73fad12afce71c3';

@ProviderFor(memberRepository)
final memberRepositoryProvider = MemberRepositoryProvider._();

final class MemberRepositoryProvider
    extends
        $FunctionalProvider<
          MemberRepository,
          MemberRepository,
          MemberRepository
        >
    with $Provider<MemberRepository> {
  MemberRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberRepositoryHash();

  @$internal
  @override
  $ProviderElement<MemberRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MemberRepository create(Ref ref) {
    return memberRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberRepository>(value),
    );
  }
}

String _$memberRepositoryHash() => r'f2f750cdc07fcdc7ba07b8cafedc15422419b75f';

@ProviderFor(manageMembers)
final manageMembersProvider = ManageMembersProvider._();

final class ManageMembersProvider
    extends $FunctionalProvider<ManageMembers, ManageMembers, ManageMembers>
    with $Provider<ManageMembers> {
  ManageMembersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'manageMembersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$manageMembersHash();

  @$internal
  @override
  $ProviderElement<ManageMembers> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ManageMembers create(Ref ref) {
    return manageMembers(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ManageMembers value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ManageMembers>(value),
    );
  }
}

String _$manageMembersHash() => r'7320252edfbcbbb8c1e424798152daac944b8a86';

@ProviderFor(parseMemberList)
final parseMemberListProvider = ParseMemberListProvider._();

final class ParseMemberListProvider
    extends
        $FunctionalProvider<ParseMemberList, ParseMemberList, ParseMemberList>
    with $Provider<ParseMemberList> {
  ParseMemberListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'parseMemberListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$parseMemberListHash();

  @$internal
  @override
  $ProviderElement<ParseMemberList> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ParseMemberList create(Ref ref) {
    return parseMemberList(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ParseMemberList value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ParseMemberList>(value),
    );
  }
}

String _$parseMemberListHash() => r'53c9847c2c0a3af76e4c94c203c70320c70ecbde';

/// Todos os associados do clube, ativos e fora da disputa.

@ProviderFor(clubMembers)
final clubMembersProvider = ClubMembersFamily._();

/// Todos os associados do clube, ativos e fora da disputa.

final class ClubMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Member>>,
          List<Member>,
          FutureOr<List<Member>>
        >
    with $FutureModifier<List<Member>>, $FutureProvider<List<Member>> {
  /// Todos os associados do clube, ativos e fora da disputa.
  ClubMembersProvider._({
    required ClubMembersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'clubMembersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$clubMembersHash();

  @override
  String toString() {
    return r'clubMembersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Member>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Member>> create(Ref ref) {
    final argument = this.argument as String;
    return clubMembers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ClubMembersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$clubMembersHash() => r'831863c91e136583d592eaea801c1d1516673ef3';

/// Todos os associados do clube, ativos e fora da disputa.

final class ClubMembersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Member>>, String> {
  ClubMembersFamily._()
    : super(
        retry: null,
        name: r'clubMembersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Todos os associados do clube, ativos e fora da disputa.

  ClubMembersProvider call(String clubId) =>
      ClubMembersProvider._(argument: clubId, from: this);

  @override
  String toString() => r'clubMembersProvider';
}

/// Só quem está na disputa — a lista usada para marcar presença e para lançar
/// participação.

@ProviderFor(activeMembers)
final activeMembersProvider = ActiveMembersFamily._();

/// Só quem está na disputa — a lista usada para marcar presença e para lançar
/// participação.

final class ActiveMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Member>>,
          List<Member>,
          FutureOr<List<Member>>
        >
    with $FutureModifier<List<Member>>, $FutureProvider<List<Member>> {
  /// Só quem está na disputa — a lista usada para marcar presença e para lançar
  /// participação.
  ActiveMembersProvider._({
    required ActiveMembersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'activeMembersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activeMembersHash();

  @override
  String toString() {
    return r'activeMembersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Member>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Member>> create(Ref ref) {
    final argument = this.argument as String;
    return activeMembers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ActiveMembersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activeMembersHash() => r'513bbfbce1c01d21372b0a7d7397218870dad869';

/// Só quem está na disputa — a lista usada para marcar presença e para lançar
/// participação.

final class ActiveMembersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Member>>, String> {
  ActiveMembersFamily._()
    : super(
        retry: null,
        name: r'activeMembersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Só quem está na disputa — a lista usada para marcar presença e para lançar
  /// participação.

  ActiveMembersProvider call(String clubId) =>
      ActiveMembersProvider._(argument: clubId, from: this);

  @override
  String toString() => r'activeMembersProvider';
}
