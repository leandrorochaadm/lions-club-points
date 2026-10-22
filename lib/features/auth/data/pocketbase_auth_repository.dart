import 'dart:async';

import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:pocketbase/pocketbase.dart';

/// Entrada no sistema sobre o PocketBase.
///
/// Só existem contas para as duas pessoas do clube (`users`) e para o
/// administrador da plataforma (superusuário do PocketBase, `_superusers`). O
/// associado **não** é usuário: não se cadastra, não tem senha e nunca
/// autentica. O sistema não envia e-mails: a redefinição de senha passa pela
/// outra pessoa do clube.
class PocketBaseAuthRepository implements AuthRepository {
  PocketBaseAuthRepository(this._client);

  /// Resolvido no primeiro uso, para montar o grafo sem exigir o servidor.
  final PocketBase Function() _client;

  Stream<void>? _changes;

  /// `true` para login com `@` fora do domínio técnico: é o administrador.
  static bool isSuperuserLogin(String login) {
    final trimmed = login.trim().toLowerCase();
    return trimmed.contains('@') && !trimmed.endsWith('@${AuthRepository.usernameDomain}');
  }

  AuthStore get _store => _client().authStore;

  RecordModel? get _record => _store.isValid ? _store.record : null;

  @override
  Object? get currentSession => _store.isValid ? _store.token : null;

  @override
  String? get currentUserId => _record?.id;

  @override
  String? get currentLogin {
    final email = _record?.getStringValue(PbFields.email);
    if (email == null || email.isEmpty) return null;
    return email.split('@').first;
  }

  @override
  bool get isAdmin => _record?.collectionName == PbCollections.superusers;

  @override
  bool get mustChangePassword {
    final record = _record;
    if (record == null || record.collectionName == PbCollections.superusers) return false;
    return record.getBoolValue(PbFields.mustChangePassword);
  }

  @override
  bool get sawOfficerNotice => _record?.getBoolValue(PbFields.sawOfficerNotice) ?? false;

  @override
  Stream<void> get changes => _changes ??= _store.onChange.asBroadcastStream();

  @override
  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      final pb = _client();
      if (isSuperuserLogin(username)) {
        await pb.collection(PbCollections.superusers).authWithPassword(username.trim(), password);
      } else {
        await pb.collection(PbCollections.users).authWithPassword(AuthRepository.emailFor(username), password);
      }
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  });

  @override
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      final pb = _client();
      final email = AuthRepository.emailFor(username);
      await pb
          .collection(PbCollections.users)
          .create(
            body: {
              PbFields.email: email,
              PbFields.emailVisibility: true,
              PbFields.password: password,
              PbFields.passwordConfirm: password,
              PbFields.mustChangePassword: false,
              PbFields.sawOfficerNotice: false,
            },
          );
      await pb.collection(PbCollections.users).authWithPassword(email, password);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  });

  @override
  Future<Result<void>> changeOwnPassword(String password) => guard(() async {
    try {
      final pb = _client();
      final record = _record;
      if (record == null || record.collectionName == PbCollections.superusers) {
        throw const AuthenticationException();
      }
      final email = record.getStringValue(PbFields.email);
      // A senha atual é o próprio login: a marcação só nasce na redefinição
      // pelo colega e na migração, e as duas põem a senha igual ao login.
      await pb
          .collection(PbCollections.users)
          .update(
            record.id,
            body: {
              PbFields.password: password,
              PbFields.passwordConfirm: password,
              PbFields.oldPassword: currentLogin,
              PbFields.mustChangePassword: false,
            },
          );
      // Trocar a senha invalida os tokens emitidos: entra de novo com a nova.
      try {
        await pb.collection(PbCollections.users).authWithPassword(email, password);
      } catch (_) {
        pb.authStore.clear();
        rethrow;
      }
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  });

  @override
  Future<Result<void>> markOfficerNoticeSeen() => guard(() async {
    try {
      final pb = _client();
      final record = _record;
      if (record == null) throw const AuthenticationException();
      if (record.collectionName == PbCollections.superusers) return;
      final updated = await pb
          .collection(PbCollections.users)
          .update(record.id, body: {PbFields.sawOfficerNotice: true});
      pb.authStore.save(pb.authStore.token, updated);
    } catch (error) {
      throw mapPocketBaseError(error);
    }
  });

  /// Nunca falha: sem cliente resolvível não há sessão a encerrar.
  @override
  Future<Result<void>> signOut() async {
    try {
      _client().authStore.clear();
    } catch (_) {
      // Sem cliente, sem sessão.
    }
    return const Result<void>.success(null);
  }
}
