import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/board_contact_repository.dart';

class FakeBoardContactRepository implements BoardContactRepository {
  /// How many times [ofMyClub] was called.
  int calls = 0;

  /// The answer of [ofMyClub]; null means success with [contacts].
  Result<List<BoardContact>>? result;

  List<BoardContact> contacts = [];

  /// When set, [ofMyClub] only answers once it completes.
  Completer<Result<List<BoardContact>>>? held;

  @override
  Future<Result<List<BoardContact>>> ofMyClub() {
    calls++;
    return held?.future ?? Future.value(result ?? Result.success(contacts));
  }
}

/// The president of João's club, Pedro Lima.
const BoardContact presidentContact = BoardContact(
  memberId: 'pedro',
  fullName: 'Pedro Lima',
  role: ClubRole.president,
  whatsApp: '69955594001',
);

/// The secretary of João's club, Marta Costa.
const BoardContact secretaryContact = BoardContact(
  memberId: 'marta',
  fullName: 'Marta Costa',
  role: ClubRole.secretary,
  whatsApp: '69955594002',
);
