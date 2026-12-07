// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'member_attendance_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(memberAttendanceRemoteDataSource)
final memberAttendanceRemoteDataSourceProvider =
    MemberAttendanceRemoteDataSourceProvider._();

final class MemberAttendanceRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          MemberAttendanceRemoteDataSource,
          MemberAttendanceRemoteDataSource,
          MemberAttendanceRemoteDataSource
        >
    with $Provider<MemberAttendanceRemoteDataSource> {
  MemberAttendanceRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberAttendanceRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberAttendanceRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<MemberAttendanceRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberAttendanceRemoteDataSource create(Ref ref) {
    return memberAttendanceRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberAttendanceRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberAttendanceRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$memberAttendanceRemoteDataSourceHash() =>
    r'97d9572c6b8060c2ae87f8d3eaa02689dfa4e347';

@ProviderFor(memberAttendanceRepository)
final memberAttendanceRepositoryProvider =
    MemberAttendanceRepositoryProvider._();

final class MemberAttendanceRepositoryProvider
    extends
        $FunctionalProvider<
          MemberAttendanceRepository,
          MemberAttendanceRepository,
          MemberAttendanceRepository
        >
    with $Provider<MemberAttendanceRepository> {
  MemberAttendanceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberAttendanceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberAttendanceRepositoryHash();

  @$internal
  @override
  $ProviderElement<MemberAttendanceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberAttendanceRepository create(Ref ref) {
    return memberAttendanceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberAttendanceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberAttendanceRepository>(value),
    );
  }
}

String _$memberAttendanceRepositoryHash() =>
    r'1f5ba72eaad0d6ca4c39797b052ff91e5fe0d14f';

@ProviderFor(markAttendance)
final markAttendanceProvider = MarkAttendanceProvider._();

final class MarkAttendanceProvider
    extends $FunctionalProvider<MarkAttendance, MarkAttendance, MarkAttendance>
    with $Provider<MarkAttendance> {
  MarkAttendanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'markAttendanceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$markAttendanceHash();

  @$internal
  @override
  $ProviderElement<MarkAttendance> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MarkAttendance create(Ref ref) {
    return markAttendance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MarkAttendance value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MarkAttendance>(value),
    );
  }
}

String _$markAttendanceHash() => r'171dd29721fd3c067c895d55c6cfee70ccc5c804';

@ProviderFor(undoAttendance)
final undoAttendanceProvider = UndoAttendanceProvider._();

final class UndoAttendanceProvider
    extends $FunctionalProvider<UndoAttendance, UndoAttendance, UndoAttendance>
    with $Provider<UndoAttendance> {
  UndoAttendanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'undoAttendanceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$undoAttendanceHash();

  @$internal
  @override
  $ProviderElement<UndoAttendance> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UndoAttendance create(Ref ref) {
    return undoAttendance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UndoAttendance value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UndoAttendance>(value),
    );
  }
}

String _$undoAttendanceHash() => r'b1cd527588c0bac556f2d88bc628f34d917c33e7';

@ProviderFor(listMyAttendances)
final listMyAttendancesProvider = ListMyAttendancesProvider._();

final class ListMyAttendancesProvider
    extends
        $FunctionalProvider<
          ListMyAttendances,
          ListMyAttendances,
          ListMyAttendances
        >
    with $Provider<ListMyAttendances> {
  ListMyAttendancesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'listMyAttendancesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listMyAttendancesHash();

  @$internal
  @override
  $ProviderElement<ListMyAttendances> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ListMyAttendances create(Ref ref) {
    return listMyAttendances(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ListMyAttendances value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ListMyAttendances>(value),
    );
  }
}

String _$listMyAttendancesHash() => r'7b9bb6144b6b33d732a393b80b2d1256b4ba724a';

/// First page of the attendances of the signed-in member; a null [status] means every status.
// REQ-027
// REQ-028

@ProviderFor(myAttendances)
final myAttendancesProvider = MyAttendancesFamily._();

/// First page of the attendances of the signed-in member; a null [status] means every status.
// REQ-027
// REQ-028

final class MyAttendancesProvider
    extends
        $FunctionalProvider<
          AsyncValue<AttendancePage>,
          AttendancePage,
          FutureOr<AttendancePage>
        >
    with $FutureModifier<AttendancePage>, $FutureProvider<AttendancePage> {
  /// First page of the attendances of the signed-in member; a null [status] means every status.
  // REQ-027
  // REQ-028
  MyAttendancesProvider._({
    required MyAttendancesFamily super.from,
    required AttendanceStatus? super.argument,
  }) : super(
         retry: null,
         name: r'myAttendancesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$myAttendancesHash();

  @override
  String toString() {
    return r'myAttendancesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AttendancePage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AttendancePage> create(Ref ref) {
    final argument = this.argument as AttendanceStatus?;
    return myAttendances(ref, status: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MyAttendancesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$myAttendancesHash() => r'1006836c4cb0ae56a4ce748f9f76d43f2fd95e9c';

/// First page of the attendances of the signed-in member; a null [status] means every status.
// REQ-027
// REQ-028

final class MyAttendancesFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<AttendancePage>, AttendanceStatus?> {
  MyAttendancesFamily._()
    : super(
        retry: null,
        name: r'myAttendancesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// First page of the attendances of the signed-in member; a null [status] means every status.
  // REQ-027
  // REQ-028

  MyAttendancesProvider call({AttendanceStatus? status}) =>
      MyAttendancesProvider._(argument: status, from: this);

  @override
  String toString() => r'myAttendancesProvider';
}

/// Today on the clock of the member's club.
// REQ-019

@ProviderFor(memberToday)
final memberTodayProvider = MemberTodayProvider._();

/// Today on the clock of the member's club.
// REQ-019

final class MemberTodayProvider
    extends
        $FunctionalProvider<AsyncValue<DateTime>, DateTime, FutureOr<DateTime>>
    with $FutureModifier<DateTime>, $FutureProvider<DateTime> {
  /// Today on the clock of the member's club.
  // REQ-019
  MemberTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberTodayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberTodayHash();

  @$internal
  @override
  $FutureProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DateTime> create(Ref ref) {
    return memberToday(ref);
  }
}

String _$memberTodayHash() => r'a0c0387c14af690cf1f946cb548ebbff89d8c0e2';

/// Clock of the member's club, used to show deadlines.
// REQ-052

@ProviderFor(memberTimeZone)
final memberTimeZoneProvider = MemberTimeZoneProvider._();

/// Clock of the member's club, used to show deadlines.
// REQ-052

final class MemberTimeZoneProvider
    extends
        $FunctionalProvider<
          AsyncValue<ClubTimeZone>,
          ClubTimeZone,
          FutureOr<ClubTimeZone>
        >
    with $FutureModifier<ClubTimeZone>, $FutureProvider<ClubTimeZone> {
  /// Clock of the member's club, used to show deadlines.
  // REQ-052
  MemberTimeZoneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberTimeZoneProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberTimeZoneHash();

  @$internal
  @override
  $FutureProviderElement<ClubTimeZone> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ClubTimeZone> create(Ref ref) {
    return memberTimeZone(ref);
  }
}

String _$memberTimeZoneHash() => r'd37f0cbed2ef4785708248f48cbc26396919e78b';
