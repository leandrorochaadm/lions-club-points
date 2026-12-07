// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'meeting_streak_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(meetingStreakRemoteDataSource)
final meetingStreakRemoteDataSourceProvider =
    MeetingStreakRemoteDataSourceProvider._();

final class MeetingStreakRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          MeetingStreakRemoteDataSource,
          MeetingStreakRemoteDataSource,
          MeetingStreakRemoteDataSource
        >
    with $Provider<MeetingStreakRemoteDataSource> {
  MeetingStreakRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meetingStreakRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meetingStreakRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<MeetingStreakRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MeetingStreakRemoteDataSource create(Ref ref) {
    return meetingStreakRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MeetingStreakRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MeetingStreakRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$meetingStreakRemoteDataSourceHash() =>
    r'91bcbcf966924aec4d5bb4ec2c0930bf68ae3fc8';

@ProviderFor(meetingStreakRepository)
final meetingStreakRepositoryProvider = MeetingStreakRepositoryProvider._();

final class MeetingStreakRepositoryProvider
    extends
        $FunctionalProvider<
          MeetingStreakRepository,
          MeetingStreakRepository,
          MeetingStreakRepository
        >
    with $Provider<MeetingStreakRepository> {
  MeetingStreakRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meetingStreakRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meetingStreakRepositoryHash();

  @$internal
  @override
  $ProviderElement<MeetingStreakRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MeetingStreakRepository create(Ref ref) {
    return meetingStreakRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MeetingStreakRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MeetingStreakRepository>(value),
    );
  }
}

String _$meetingStreakRepositoryHash() =>
    r'e3223bc60b9cb7f3681820325f804dd34cc22c27';

@ProviderFor(getMeetingStreak)
final getMeetingStreakProvider = GetMeetingStreakProvider._();

final class GetMeetingStreakProvider
    extends
        $FunctionalProvider<
          GetMeetingStreak,
          GetMeetingStreak,
          GetMeetingStreak
        >
    with $Provider<GetMeetingStreak> {
  GetMeetingStreakProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getMeetingStreakProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getMeetingStreakHash();

  @$internal
  @override
  $ProviderElement<GetMeetingStreak> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GetMeetingStreak create(Ref ref) {
    return getMeetingStreak(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetMeetingStreak value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetMeetingStreak>(value),
    );
  }
}

String _$getMeetingStreakHash() => r'2769e95b909dd475a894e9b361fd247986922319';

/// The meeting streak of the signed-in member, counted with today on the club clock.
// REQ-081

@ProviderFor(myMeetingStreak)
final myMeetingStreakProvider = MyMeetingStreakProvider._();

/// The meeting streak of the signed-in member, counted with today on the club clock.
// REQ-081

final class MyMeetingStreakProvider
    extends
        $FunctionalProvider<
          AsyncValue<MeetingStreak>,
          MeetingStreak,
          FutureOr<MeetingStreak>
        >
    with $FutureModifier<MeetingStreak>, $FutureProvider<MeetingStreak> {
  /// The meeting streak of the signed-in member, counted with today on the club clock.
  // REQ-081
  MyMeetingStreakProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myMeetingStreakProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myMeetingStreakHash();

  @$internal
  @override
  $FutureProviderElement<MeetingStreak> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MeetingStreak> create(Ref ref) {
    return myMeetingStreak(ref);
  }
}

String _$myMeetingStreakHash() => r'fe912eb89fed1f0fe4abba89ac6dcef3b2670aa9';
