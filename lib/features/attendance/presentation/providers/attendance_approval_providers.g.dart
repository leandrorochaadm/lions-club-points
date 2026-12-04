// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attendance_approval_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(attendanceApprovalRemoteDataSource)
final attendanceApprovalRemoteDataSourceProvider = AttendanceApprovalRemoteDataSourceProvider._();

final class AttendanceApprovalRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          AttendanceApprovalRemoteDataSource,
          AttendanceApprovalRemoteDataSource,
          AttendanceApprovalRemoteDataSource
        >
    with $Provider<AttendanceApprovalRemoteDataSource> {
  AttendanceApprovalRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'attendanceApprovalRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$attendanceApprovalRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<AttendanceApprovalRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AttendanceApprovalRemoteDataSource create(Ref ref) {
    return attendanceApprovalRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AttendanceApprovalRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AttendanceApprovalRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$attendanceApprovalRemoteDataSourceHash() => r'2083429654c3c39f7790ca4e00d07959a7881e4b';

@ProviderFor(attendanceApprovalRepository)
final attendanceApprovalRepositoryProvider = AttendanceApprovalRepositoryProvider._();

final class AttendanceApprovalRepositoryProvider
    extends
        $FunctionalProvider<AttendanceApprovalRepository, AttendanceApprovalRepository, AttendanceApprovalRepository>
    with $Provider<AttendanceApprovalRepository> {
  AttendanceApprovalRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'attendanceApprovalRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$attendanceApprovalRepositoryHash();

  @$internal
  @override
  $ProviderElement<AttendanceApprovalRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AttendanceApprovalRepository create(Ref ref) {
    return attendanceApprovalRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AttendanceApprovalRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AttendanceApprovalRepository>(value),
    );
  }
}

String _$attendanceApprovalRepositoryHash() => r'c905bb6302254a5ecdec2afe152002f9be48a89d';

@ProviderFor(approveAttendance)
final approveAttendanceProvider = ApproveAttendanceProvider._();

final class ApproveAttendanceProvider
    extends $FunctionalProvider<ApproveAttendance, ApproveAttendance, ApproveAttendance>
    with $Provider<ApproveAttendance> {
  ApproveAttendanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'approveAttendanceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$approveAttendanceHash();

  @$internal
  @override
  $ProviderElement<ApproveAttendance> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ApproveAttendance create(Ref ref) {
    return approveAttendance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApproveAttendance value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ApproveAttendance>(value),
    );
  }
}

String _$approveAttendanceHash() => r'732b276b16a0239da8319fdd69eedacc717469ef';

@ProviderFor(approveActivityAttendances)
final approveActivityAttendancesProvider = ApproveActivityAttendancesProvider._();

final class ApproveActivityAttendancesProvider
    extends $FunctionalProvider<ApproveActivityAttendances, ApproveActivityAttendances, ApproveActivityAttendances>
    with $Provider<ApproveActivityAttendances> {
  ApproveActivityAttendancesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'approveActivityAttendancesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$approveActivityAttendancesHash();

  @$internal
  @override
  $ProviderElement<ApproveActivityAttendances> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ApproveActivityAttendances create(Ref ref) {
    return approveActivityAttendances(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApproveActivityAttendances value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ApproveActivityAttendances>(value),
    );
  }
}

String _$approveActivityAttendancesHash() => r'cfc42b231cd5b736598d51c4dd9e7968e2e41151';

@ProviderFor(rejectAttendance)
final rejectAttendanceProvider = RejectAttendanceProvider._();

final class RejectAttendanceProvider extends $FunctionalProvider<RejectAttendance, RejectAttendance, RejectAttendance>
    with $Provider<RejectAttendance> {
  RejectAttendanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rejectAttendanceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rejectAttendanceHash();

  @$internal
  @override
  $ProviderElement<RejectAttendance> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  RejectAttendance create(Ref ref) {
    return rejectAttendance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RejectAttendance value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RejectAttendance>(value),
    );
  }
}

String _$rejectAttendanceHash() => r'7c09b2388a5fd5c69b253e37c09340a261260daa';
