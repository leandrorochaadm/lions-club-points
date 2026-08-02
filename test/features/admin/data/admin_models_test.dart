import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/admin/data/models/admin_models.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

/// A conversão do que o banco devolve.
///
/// **É o teste que a `0017` precisa do lado do Dart.** As funções devolvem
/// `jsonb`, e um campo faltando ali não vira erro do Postgres: vira erro de
/// tipo no `fromJson`, que escapa da tradução do `error_mapper` e chega à tela
/// como "erro inesperado". Estes casos fixam o formato acordado.
void main() {
  group('AdminClubModel', () {
    test('achata a contagem de associados e deriva o bloqueio da data', () {
      final model = AdminClubModel.fromJson({
        'id': 'c1',
        'name': 'Lions Clube Modelo',
        'state': 'RO',
        // O desembrulho de `member(count)` acontece no datasource; aqui já
        // chega como número.
        'member_count': 42,
        'blocked_at': '2026-07-01T12:00:00Z',
      });

      final entity = model.toEntity();

      expect(entity.memberCount, 42);
      // A entidade fala em "está bloqueado", não em "data de bloqueio": é a
      // pergunta que a tela faz.
      expect(entity.isBlocked, isTrue);
    });

    test('sem data de bloqueio, o clube está ativo', () {
      final model = AdminClubModel.fromJson({
        'id': 'c1',
        'name': 'Lions Clube Modelo',
        'state': 'RO',
        'member_count': 0,
        'blocked_at': null,
      });

      expect(model.toEntity().isBlocked, isFalse);
    });
  });

  group('AdminInviteModel', () {
    Map<String, dynamic> linha({
      String? firstName,
      String? lastName,
      String? clubId,
      String? claimedAt,
    }) => {
      'code': 'LIONS-ABC234',
      'note': 'Lions Ji-Paraná',
      'created_at': '2026-08-01T10:00:00Z',
      'expires_at': '2026-08-31T10:00:00Z',
      'revoked_at': null,
      'claimed_at': claimedAt,
      'club_id': clubId,
      'club_name': clubId == null ? null : 'Lions Clube de Vilhena',
      'first_name': firstName,
      'last_name': lastName,
    };

    test('junta nome e sobrenome de quem aceitou', () {
      final entity = AdminInviteModel.fromJson(
        linha(firstName: 'Rita', lastName: 'Prado', claimedAt: '2026-08-02T10:00:00Z'),
      ).toEntity();

      expect(entity.personName, 'Rita Prado');
    });

    test('sem ninguém que aceitou, o nome é nulo — não string vazia', () {
      // As duas colunas nascem nulas juntas, no mesmo `update` de
      // `accept_invite`. Uma string vazia apareceria como linha em branco na
      // tela.
      expect(AdminInviteModel.fromJson(linha()).toEntity().personName, isNull);
    });

    test('o estado é decidido no domínio, a partir dos campos crus', () {
      // O banco não devolve estado pronto: se devolvesse, a mesma regra
      // existiria em duas linguagens.
      final pendente = AdminInviteModel.fromJson(linha()).toEntity();
      final fundou = AdminInviteModel.fromJson(
        linha(clubId: 'c9', claimedAt: '2026-08-02T10:00:00Z'),
      ).toEntity();

      final antesDoVencimento = DateTime.utc(2026, 8, 10);
      expect(pendente.statusAt(antesDoVencimento), AdminInviteStatus.pending);
      expect(fundou.statusAt(antesDoVencimento), AdminInviteStatus.founded);
      expect(fundou.clubName, 'Lions Clube de Vilhena');
    });
  });

  group('AdminClubDetailModel', () {
    test('lê a linha inteira do clube e dos associados', () {
      // **É o formato que a `0017` promete com `to_jsonb`.** Faltando uma
      // coluna, o `fromJson` lança e o erro não chega tipado à tela.
      final model = AdminClubDetailModel.fromJson({
        'club': {
          'id': 'c1',
          'name': 'Lions Clube Modelo',
          'city': 'Ji-Paraná',
          'state': 'RO',
          'division': 'C',
          'district': 'LD-6',
          'cnpj': '12345678000199',
          'address': 'Av. Marechal Rondon, 1000',
          'president_name': 'Maria Silva',
          'president_whatsapp': '69999990001',
          'secretary_name': '',
          'secretary_whatsapp': '',
          'slug': 'lions-clube-modelo-7k2m',
          'blocked_at': null,
        },
        'accesses': [
          {
            'role': 'president',
            'member_id': 'm9',
            'member_name': 'Maria Silva',
            'auth_user_id': 'u9',
            'identity': '69999990001',
          },
        ],
        'members': [
          {
            'id': 'm1',
            'club_id': 'c1',
            'first_name': 'Ana',
            'last_name': 'Souza',
            'active': true,
          },
        ],
        'closed_years': [2025, 2024],
        'pending_partner_invite': null,
      });

      final entity = model.toEntity();

      expect(entity.club.slug, 'lions-clube-modelo-7k2m');
      expect(entity.members.single.fullName, 'Ana Souza');
      // Os anos vêm como número de início e viram `LionsYear` — `2025` é
      // `2025-2026`.
      expect(entity.closedYears, const [LionsYear(2025), LionsYear(2024)]);
      expect(entity.pendingPartnerInvite, isNull);
    });

    test('o acesso do cargo é achado pela entidade, não pela tela', () {
      final model = AdminClubDetailModel.fromJson({
        'club': {
          'id': 'c1',
          'name': 'Lions Clube Modelo',
          'city': 'Ji-Paraná',
          'state': 'RO',
          'division': 'C',
          'district': 'LD-6',
          'cnpj': '12345678000199',
          'address': 'Av. Marechal Rondon, 1000',
          'president_name': 'Maria Silva',
          'president_whatsapp': '69999990001',
          'secretary_name': '',
          'secretary_whatsapp': '',
          'slug': 'lions-clube-modelo-7k2m',
          'blocked_at': null,
        },
        'accesses': [
          {
            'role': 'president',
            'member_id': 'm9',
            'member_name': 'Maria Silva',
            'auth_user_id': 'u9',
            'identity': '69999990001',
          },
        ],
        'members': <Map<String, dynamic>>[],
        'closed_years': <int>[],
        'pending_partner_invite': {
          'code': 'LIONS-PARC01',
          'role': 'secretary',
          'expires_at': '2026-08-09T10:00:00Z',
          'claimed_at': null,
        },
      });

      final entity = model.toEntity();

      expect(entity.accessFor(ClubRole.president)?.memberName, 'Maria Silva');
      // Cargo vago responde nulo — é o que a tela usa para oferecer o convite
      // em vez do menu de ações.
      expect(entity.accessFor(ClubRole.secretary), isNull);
      expect(entity.pendingPartnerInvite?.role, ClubRole.secretary);
    });
  });
}
