import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockClubRepository extends Mock implements ClubRepository {}

/// In-memory [InviteRepository] that records what the use cases send.
class FakeInviteRepository implements InviteRepository {
  Result<ClubInvite?> invite = const Result.success(null);
  Result<List<ClubInvite>> claimedInvites = const Result.success([]);
  Result<bool> access = const Result.success(false);
  Result<void> claim = const Result.success(null);
  Result<void> termResult = const Result.success(null);

  final List<String> calls = [];
  InviteAcceptancePlan? plan;
  Term? term;

  @override
  Future<Result<ClubInvite?>> inviteByCode(String code) async {
    calls.add('inviteByCode');
    return invite;
  }

  @override
  Future<Result<List<ClubInvite>>> myClaimedInvites() async {
    calls.add('myClaimedInvites');
    return claimedInvites;
  }

  @override
  Future<Result<bool>> hasAccess() async {
    calls.add('hasAccess');
    return access;
  }

  @override
  Future<Result<void>> claimInvite(InviteAcceptancePlan plan) async {
    calls.add('claimInvite');
    this.plan = plan;
    return claim;
  }

  @override
  Future<Result<void>> upsertTerm(Term term) async {
    calls.add('upsertTerm');
    this.term = term;
    return termResult;
  }

  @override
  Future<Result<ClubInvite>> withContact(ClubInvite invite) async {
    calls.add('withContact');
    return Result.success(invite);
  }

  @override
  Future<Result<ClubRegistration>> registerClub(ClubRegistrationPlan plan) async {
    calls.add('registerClub');
    return const Result.failure(UnexpectedFailure());
  }
}

const networkFailure = NetworkFailure();
