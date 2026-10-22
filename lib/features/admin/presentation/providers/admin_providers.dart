import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/admin/domain/usecases/build_founder_invite_message.dart';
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
AdminRemoteDataSource adminRemoteDataSource(Ref ref) => AdminRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
AdminRepository adminRepository(Ref ref) => AdminRepositoryImpl(ref.watch(adminRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
BuildFounderInviteMessage buildFounderInviteMessage(Ref ref) => const BuildFounderInviteMessage();

/// Os clubes da plataforma.
@riverpod
Future<List<AdminClub>> adminClubs(Ref ref) => ref.watch(adminRepositoryProvider).listClubs().unwrap();

/// Os convites de fundação, pendentes primeiro — a ordem vem pronta do banco, e
/// a tela não reordena nada.
@riverpod
Future<List<AdminInvite>> adminInvites(Ref ref) => ref.watch(adminRepositoryProvider).listFounderInvites().unwrap();

/// Tudo o que a tela de detalhe de um clube mostra.
@riverpod
Future<AdminClubDetail> adminClubDetail(Ref ref, String clubId) =>
    ref.watch(adminRepositoryProvider).clubDetail(clubId).unwrap();
