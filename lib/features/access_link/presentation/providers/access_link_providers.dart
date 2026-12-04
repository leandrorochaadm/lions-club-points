import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_history_repository_impl.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_preview_repository_impl.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_redemption_repository_impl.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_repository_impl.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_revocation_repository_impl.dart';
import 'package:lions_club_points/features/access_link/data/repositories/admin_access_link_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_history_repository.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_preview_repository.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_redemption_repository.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_repository.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_revocation_repository.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/admin_access_link_repository.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/admin_issue_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/issue_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/preview_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/remove_member_access.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/revoke_access_link.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'access_link_providers.g.dart';

@Riverpod(keepAlive: true)
AccessLinkRemoteDataSource accessLinkRemoteDataSource(Ref ref) =>
    AccessLinkRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
AccessLinkRepository accessLinkRepository(Ref ref) =>
    AccessLinkRepositoryImpl(ref.watch(accessLinkRemoteDataSourceProvider));

@riverpod
IssueAccessLink issueAccessLink(Ref ref) => IssueAccessLink(ref.watch(accessLinkRepositoryProvider));

@Riverpod(keepAlive: true)
AdminAccessLinkRepository adminAccessLinkRepository(Ref ref) =>
    AdminAccessLinkRepositoryImpl(ref.watch(accessLinkRemoteDataSourceProvider));

@riverpod
AdminIssueAccessLink adminIssueAccessLink(Ref ref) =>
    AdminIssueAccessLink(ref.watch(adminAccessLinkRepositoryProvider));

@Riverpod(keepAlive: true)
AccessLinkRedemptionRepository accessLinkRedemptionRepository(Ref ref) =>
    AccessLinkRedemptionRepositoryImpl(ref.watch(accessLinkRemoteDataSourceProvider));

@riverpod
RedeemAccessLink redeemAccessLink(Ref ref) => RedeemAccessLink(ref.watch(accessLinkRedemptionRepositoryProvider));

@Riverpod(keepAlive: true)
AccessLinkRevocationRepository accessLinkRevocationRepository(Ref ref) =>
    AccessLinkRevocationRepositoryImpl(ref.watch(accessLinkRemoteDataSourceProvider));

@riverpod
RevokeAccessLink revokeAccessLink(Ref ref) => RevokeAccessLink(ref.watch(accessLinkRevocationRepositoryProvider));

@Riverpod(keepAlive: true)
AccessLinkPreviewRepository accessLinkPreviewRepository(Ref ref) =>
    AccessLinkPreviewRepositoryImpl(ref.watch(accessLinkRemoteDataSourceProvider));

@riverpod
PreviewAccessLink previewAccessLink(Ref ref) => PreviewAccessLink(ref.watch(accessLinkPreviewRepositoryProvider));

@Riverpod(keepAlive: true)
AccessLinkHistoryRepository accessLinkHistoryRepository(Ref ref) =>
    AccessLinkHistoryRepositoryImpl(ref.watch(accessLinkRemoteDataSourceProvider));

@riverpod
Future<List<AccessLinkHistoryEntry>> accessLinkHistory(Ref ref, String memberId) async {
  // Watched inside the async body: a failure to build the repository becomes the error of this provider.
  return ref.watch(accessLinkHistoryRepositoryProvider).ofMember(memberId).unwrap();
}

@riverpod
RemoveMemberAccess removeMemberAccess(Ref ref) => RemoveMemberAccess(ref.watch(accessLinkHistoryRepositoryProvider));
