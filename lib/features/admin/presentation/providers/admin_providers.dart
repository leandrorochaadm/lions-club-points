import 'dart:math';
import 'package:lions_club_points/core/data/legacy_unavailable.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/datasources/legacy_admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/admin/domain/usecases/admin_actions.dart';
import 'package:lions_club_points/features/admin/domain/usecases/build_founder_invite_message.dart';
import 'package:lions_club_points/features/admin/domain/usecases/list_founder_invites.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'admin_providers.g.dart';

/// Injeção da área do administrador.
///
/// Todas as leituras aqui são **repasse puro** — um método, sem decisão e sem
/// composição —, então o provider fala com o repositório direto e o `.unwrap()`
/// é a fronteira inteira. Um usecase que só chamasse `_repository.foo()`
/// acrescentaria arquivo, provider e mock sem habilitar teste que protegesse
/// alguma coisa.

@Riverpod(keepAlive: true)
AdminRemoteDataSource adminRemoteDataSource(Ref ref) => AdminRemoteDataSource(() => ref.read(pocketBaseProvider));

@Riverpod(keepAlive: true)
LegacyAdminRemoteDataSource legacyAdminRemoteDataSource(Ref ref) =>
    const LegacyAdminRemoteDataSource.lazy(legacyUnavailable);

@Riverpod(keepAlive: true)
AdminRepository adminRepository(Ref ref) => AdminRepositoryImpl(
  ref.watch(adminRemoteDataSourceProvider),
  ref.watch(legacyAdminRemoteDataSourceProvider),
);

/// O contrato novo de ações do admin, ou `null` se o repositório sobrescrito
/// não o conhece (o `AdminActions` cai no caminho legado). Legado da migração.
@Riverpod(keepAlive: true)
AdminManagementRepository? adminManagementRepository(Ref ref) {
  final repository = ref.watch(adminRepositoryProvider);
  return repository is AdminManagementRepository ? repository as AdminManagementRepository : null;
}

/// As ações passam pelo caso de uso, que decide cargo, prazo e alvo; o servidor
/// só autoriza. O código do convite é a chave da leitura anônima dele, por isso
/// `Random.secure()`.
@riverpod
AdminActions adminActions(Ref ref) {
  final now = ref.watch(nowProvider);
  return AdminActions(
    ref.watch(adminRepositoryProvider),
    () => now,
    Random.secure(),
    management: ref.watch(adminManagementRepositoryProvider),
    publisher: ref.watch(publicSnapshotPublisherProvider),
  );
}

@Riverpod(keepAlive: true)
BuildFounderInviteMessage buildFounderInviteMessage(Ref ref) => const BuildFounderInviteMessage();

/// Os clubes da plataforma.
@riverpod
Future<List<AdminClub>> adminClubs(Ref ref) => ref.watch(adminRepositoryProvider).listClubs().unwrap();

@riverpod
ListFounderInvites listFounderInvites(Ref ref) {
  final now = ref.watch(nowProvider);
  return ListFounderInvites(ref.watch(adminRepositoryProvider), () => now);
}

/// Os convites de fundação, pendentes primeiro — a ordem vem do
/// `ListFounderInvites`, e a tela não reordena nada.
@riverpod
Future<List<AdminInvite>> adminInvites(Ref ref) => ref.watch(listFounderInvitesProvider).call().unwrap();

/// Tudo o que a tela de detalhe de um clube mostra.
@riverpod
Future<AdminClubDetail> adminClubDetail(Ref ref, String clubId) =>
    ref.watch(adminRepositoryProvider).clubDetail(clubId).unwrap();
