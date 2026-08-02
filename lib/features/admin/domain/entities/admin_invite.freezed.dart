// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_invite.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminInvite {

/// `LIONS-XXXXXX`.
 String get code;/// Para quem o convite foi emitido, em texto livre: "Lions Ji-Paraná —
/// falei com o Carlos". Nulo quando não se anotou nada.
///
/// É o que torna a lista utilizável: sem anotação, trinta convites são
/// trinta códigos anônimos.
 String? get note; DateTime? get createdAt; DateTime? get expiresAt; DateTime? get revokedAt; DateTime? get claimedAt;/// Preenchido quando o convite já fundou o seu clube — o carimbo que
/// `register_club` grava, e que impede o mesmo convite de fundar um
/// segundo.
 String? get clubId;/// Nome do clube fundado, para a lista dizer o que aconteceu com o convite
/// em vez de só "usado".
 String? get clubName;/// Nome de quem reivindicou o convite, quando alguém o fez.
 String? get personName;
/// Create a copy of AdminInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminInviteCopyWith<AdminInvite> get copyWith => _$AdminInviteCopyWithImpl<AdminInvite>(this as AdminInvite, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.clubName, clubName) || other.clubName == clubName)&&(identical(other.personName, personName) || other.personName == personName));
}


@override
int get hashCode => Object.hash(runtimeType,code,note,createdAt,expiresAt,revokedAt,claimedAt,clubId,clubName,personName);

@override
String toString() {
  return 'AdminInvite(code: $code, note: $note, createdAt: $createdAt, expiresAt: $expiresAt, revokedAt: $revokedAt, claimedAt: $claimedAt, clubId: $clubId, clubName: $clubName, personName: $personName)';
}


}

/// @nodoc
abstract mixin class $AdminInviteCopyWith<$Res>  {
  factory $AdminInviteCopyWith(AdminInvite value, $Res Function(AdminInvite) _then) = _$AdminInviteCopyWithImpl;
@useResult
$Res call({
 String code, String? note, DateTime? createdAt, DateTime? expiresAt, DateTime? revokedAt, DateTime? claimedAt, String? clubId, String? clubName, String? personName
});




}
/// @nodoc
class _$AdminInviteCopyWithImpl<$Res>
    implements $AdminInviteCopyWith<$Res> {
  _$AdminInviteCopyWithImpl(this._self, this._then);

  final AdminInvite _self;
  final $Res Function(AdminInvite) _then;

/// Create a copy of AdminInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? note = freezed,Object? createdAt = freezed,Object? expiresAt = freezed,Object? revokedAt = freezed,Object? claimedAt = freezed,Object? clubId = freezed,Object? clubName = freezed,Object? personName = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clubId: freezed == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String?,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,personName: freezed == personName ? _self.personName : personName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminInvite].
extension AdminInvitePatterns on AdminInvite {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AdminInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AdminInvite() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AdminInvite value)  $default,){
final _that = this;
switch (_that) {
case _AdminInvite():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AdminInvite value)?  $default,){
final _that = this;
switch (_that) {
case _AdminInvite() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String? note,  DateTime? createdAt,  DateTime? expiresAt,  DateTime? revokedAt,  DateTime? claimedAt,  String? clubId,  String? clubName,  String? personName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AdminInvite() when $default != null:
return $default(_that.code,_that.note,_that.createdAt,_that.expiresAt,_that.revokedAt,_that.claimedAt,_that.clubId,_that.clubName,_that.personName);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String? note,  DateTime? createdAt,  DateTime? expiresAt,  DateTime? revokedAt,  DateTime? claimedAt,  String? clubId,  String? clubName,  String? personName)  $default,) {final _that = this;
switch (_that) {
case _AdminInvite():
return $default(_that.code,_that.note,_that.createdAt,_that.expiresAt,_that.revokedAt,_that.claimedAt,_that.clubId,_that.clubName,_that.personName);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String? note,  DateTime? createdAt,  DateTime? expiresAt,  DateTime? revokedAt,  DateTime? claimedAt,  String? clubId,  String? clubName,  String? personName)?  $default,) {final _that = this;
switch (_that) {
case _AdminInvite() when $default != null:
return $default(_that.code,_that.note,_that.createdAt,_that.expiresAt,_that.revokedAt,_that.claimedAt,_that.clubId,_that.clubName,_that.personName);case _:
  return null;

}
}

}

/// @nodoc


class _AdminInvite extends AdminInvite {
  const _AdminInvite({required this.code, this.note, this.createdAt, this.expiresAt, this.revokedAt, this.claimedAt, this.clubId, this.clubName, this.personName}): super._();
  

/// `LIONS-XXXXXX`.
@override final  String code;
/// Para quem o convite foi emitido, em texto livre: "Lions Ji-Paraná —
/// falei com o Carlos". Nulo quando não se anotou nada.
///
/// É o que torna a lista utilizável: sem anotação, trinta convites são
/// trinta códigos anônimos.
@override final  String? note;
@override final  DateTime? createdAt;
@override final  DateTime? expiresAt;
@override final  DateTime? revokedAt;
@override final  DateTime? claimedAt;
/// Preenchido quando o convite já fundou o seu clube — o carimbo que
/// `register_club` grava, e que impede o mesmo convite de fundar um
/// segundo.
@override final  String? clubId;
/// Nome do clube fundado, para a lista dizer o que aconteceu com o convite
/// em vez de só "usado".
@override final  String? clubName;
/// Nome de quem reivindicou o convite, quando alguém o fez.
@override final  String? personName;

/// Create a copy of AdminInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AdminInviteCopyWith<_AdminInvite> get copyWith => __$AdminInviteCopyWithImpl<_AdminInvite>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AdminInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.clubName, clubName) || other.clubName == clubName)&&(identical(other.personName, personName) || other.personName == personName));
}


@override
int get hashCode => Object.hash(runtimeType,code,note,createdAt,expiresAt,revokedAt,claimedAt,clubId,clubName,personName);

@override
String toString() {
  return 'AdminInvite(code: $code, note: $note, createdAt: $createdAt, expiresAt: $expiresAt, revokedAt: $revokedAt, claimedAt: $claimedAt, clubId: $clubId, clubName: $clubName, personName: $personName)';
}


}

/// @nodoc
abstract mixin class _$AdminInviteCopyWith<$Res> implements $AdminInviteCopyWith<$Res> {
  factory _$AdminInviteCopyWith(_AdminInvite value, $Res Function(_AdminInvite) _then) = __$AdminInviteCopyWithImpl;
@override @useResult
$Res call({
 String code, String? note, DateTime? createdAt, DateTime? expiresAt, DateTime? revokedAt, DateTime? claimedAt, String? clubId, String? clubName, String? personName
});




}
/// @nodoc
class __$AdminInviteCopyWithImpl<$Res>
    implements _$AdminInviteCopyWith<$Res> {
  __$AdminInviteCopyWithImpl(this._self, this._then);

  final _AdminInvite _self;
  final $Res Function(_AdminInvite) _then;

/// Create a copy of AdminInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? note = freezed,Object? createdAt = freezed,Object? expiresAt = freezed,Object? revokedAt = freezed,Object? claimedAt = freezed,Object? clubId = freezed,Object? clubName = freezed,Object? personName = freezed,}) {
  return _then(_AdminInvite(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clubId: freezed == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String?,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,personName: freezed == personName ? _self.personName : personName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
