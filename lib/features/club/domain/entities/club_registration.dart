import 'package:lions_club_points/features/club/domain/entities/club.dart';

/// O que o banco devolve ao cadastrar um clube.
///
/// **Existe por causa de [secretaryHasAccess].** Antes, a tela concluía que o
/// secretário estava pronto porque a *conta* dele havia sido criada — e as
/// duas coisas não são a mesma. O vínculo é gravado dentro da transação do
/// banco, sob condições que o aplicativo não repete; quando alguma não se
/// cumpria, o cadastro terminava anunciando um acesso que não existia, e o
/// secretário descobria ao tentar entrar.
///
/// Quem sabe se o vínculo foi criado é quem o criou. A resposta vem de lá.
class ClubRegistration {
  const ClubRegistration({required this.club, required this.secretaryHasAccess});

  final Club club;

  /// `true` quando o secretário saiu do cadastro podendo entrar.
  final bool secretaryHasAccess;
}
