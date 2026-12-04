import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';

part 'issued_access_link.freezed.dart';

/// A newly issued access link. The token exists only in this answer.
@freezed
abstract class IssuedAccessLink with _$IssuedAccessLink {
  const factory IssuedAccessLink({required AccessLink link, required String token}) = _IssuedAccessLink;
}
