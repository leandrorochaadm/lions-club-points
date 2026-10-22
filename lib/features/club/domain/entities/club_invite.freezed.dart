// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_invite.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClubInvite {

/// Sempre no formato `LIONS-XXXXXX`; o id do registro é [recordId].
 String get code; InviteKind get kind; ClubRole? get role;/// No convite parceiro, o clube de destino; no de fundador, o clube
/// **fundado com ele** (id e nome). A camada de dados preenche os dois pela
/// relação `club.founder_invite`. Nulos enquanto o fundador não cadastrou
/// o clube.
 String? get clubId; String? get clubName; DateTime? get expiresAt; DateTime? get revokedAt; DateTime? get claimedAt; String? get claimedBy;/// Vêm de `club_invite_contact` e só chegam a quem pode lê-la; nulos no
/// preview anônimo.
 String? get firstName; String? get lastName; String? get whatsApp; String? get note; DateTime get createdAt;
/// Create a copy of ClubInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<ClubInvite> get copyWith => _$ClubInviteCopyWithImpl<ClubInvite>(this as ClubInvite, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClubInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.role, role) || other.role == role)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.clubName, clubName) || other.clubName == clubName)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt)&&(identical(other.claimedBy, claimedBy) || other.claimedBy == claimedBy)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,code,kind,role,clubId,clubName,expiresAt,revokedAt,claimedAt,claimedBy,firstName,lastName,whatsApp,note,createdAt);

@override
String toString() {
  return 'ClubInvite(code: $code, kind: $kind, role: $role, clubId: $clubId, clubName: $clubName, expiresAt: $expiresAt, revokedAt: $revokedAt, claimedAt: $claimedAt, claimedBy: $claimedBy, firstName: $firstName, lastName: $lastName, whatsApp: $whatsApp, note: $note, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $ClubInviteCopyWith<$Res>  {
  factory $ClubInviteCopyWith(ClubInvite value, $Res Function(ClubInvite) _then) = _$ClubInviteCopyWithImpl;
@useResult
$Res call({
 String code, InviteKind kind, ClubRole? role, String? clubId, String? clubName, DateTime? expiresAt, DateTime? revokedAt, DateTime? claimedAt, String? claimedBy, String? firstName, String? lastName, String? whatsApp, String? note, DateTime createdAt
});




}
/// @nodoc
class _$ClubInviteCopyWithImpl<$Res>
    implements $ClubInviteCopyWith<$Res> {
  _$ClubInviteCopyWithImpl(this._self, this._then);

  final ClubInvite _self;
  final $Res Function(ClubInvite) _then;

/// Create a copy of ClubInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? kind = null,Object? role = freezed,Object? clubId = freezed,Object? clubName = freezed,Object? expiresAt = freezed,Object? revokedAt = freezed,Object? claimedAt = freezed,Object? claimedBy = freezed,Object? firstName = freezed,Object? lastName = freezed,Object? whatsApp = freezed,Object? note = freezed,Object? createdAt = null,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InviteKind,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole?,clubId: freezed == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String?,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedBy: freezed == claimedBy ? _self.claimedBy : claimedBy // ignore: cast_nullable_to_non_nullable
as String?,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,whatsApp: freezed == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ClubInvite].
extension ClubInvitePatterns on ClubInvite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClubInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClubInvite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClubInvite value)  $default,){
final _that = this;
switch (_that) {
case _ClubInvite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClubInvite value)?  $default,){
final _that = this;
switch (_that) {
case _ClubInvite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  InviteKind kind,  ClubRole? role,  String? clubId,  String? clubName,  DateTime? expiresAt,  DateTime? revokedAt,  DateTime? claimedAt,  String? claimedBy,  String? firstName,  String? lastName,  String? whatsApp,  String? note,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClubInvite() when $default != null:
return $default(_that.code,_that.kind,_that.role,_that.clubId,_that.clubName,_that.expiresAt,_that.revokedAt,_that.claimedAt,_that.claimedBy,_that.firstName,_that.lastName,_that.whatsApp,_that.note,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  InviteKind kind,  ClubRole? role,  String? clubId,  String? clubName,  DateTime? expiresAt,  DateTime? revokedAt,  DateTime? claimedAt,  String? claimedBy,  String? firstName,  String? lastName,  String? whatsApp,  String? note,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _ClubInvite():
return $default(_that.code,_that.kind,_that.role,_that.clubId,_that.clubName,_that.expiresAt,_that.revokedAt,_that.claimedAt,_that.claimedBy,_that.firstName,_that.lastName,_that.whatsApp,_that.note,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  InviteKind kind,  ClubRole? role,  String? clubId,  String? clubName,  DateTime? expiresAt,  DateTime? revokedAt,  DateTime? claimedAt,  String? claimedBy,  String? firstName,  String? lastName,  String? whatsApp,  String? note,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _ClubInvite() when $default != null:
return $default(_that.code,_that.kind,_that.role,_that.clubId,_that.clubName,_that.expiresAt,_that.revokedAt,_that.claimedAt,_that.claimedBy,_that.firstName,_that.lastName,_that.whatsApp,_that.note,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc


class _ClubInvite extends ClubInvite {
  const _ClubInvite({required this.code, required this.kind, this.role, this.clubId, this.clubName, this.expiresAt, this.revokedAt, this.claimedAt, this.claimedBy, this.firstName, this.lastName, this.whatsApp, this.note, required this.createdAt}): super._();
  

/// Sempre no formato `LIONS-XXXXXX`; o id do registro é [recordId].
@override final  String code;
@override final  InviteKind kind;
@override final  ClubRole? role;
/// No convite parceiro, o clube de destino; no de fundador, o clube
/// **fundado com ele** (id e nome). A camada de dados preenche os dois pela
/// relação `club.founder_invite`. Nulos enquanto o fundador não cadastrou
/// o clube.
@override final  String? clubId;
@override final  String? clubName;
@override final  DateTime? expiresAt;
@override final  DateTime? revokedAt;
@override final  DateTime? claimedAt;
@override final  String? claimedBy;
/// Vêm de `club_invite_contact` e só chegam a quem pode lê-la; nulos no
/// preview anônimo.
@override final  String? firstName;
@override final  String? lastName;
@override final  String? whatsApp;
@override final  String? note;
@override final  DateTime createdAt;

/// Create a copy of ClubInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClubInviteCopyWith<_ClubInvite> get copyWith => __$ClubInviteCopyWithImpl<_ClubInvite>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClubInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.role, role) || other.role == role)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.clubName, clubName) || other.clubName == clubName)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt)&&(identical(other.claimedBy, claimedBy) || other.claimedBy == claimedBy)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,code,kind,role,clubId,clubName,expiresAt,revokedAt,claimedAt,claimedBy,firstName,lastName,whatsApp,note,createdAt);

@override
String toString() {
  return 'ClubInvite(code: $code, kind: $kind, role: $role, clubId: $clubId, clubName: $clubName, expiresAt: $expiresAt, revokedAt: $revokedAt, claimedAt: $claimedAt, claimedBy: $claimedBy, firstName: $firstName, lastName: $lastName, whatsApp: $whatsApp, note: $note, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$ClubInviteCopyWith<$Res> implements $ClubInviteCopyWith<$Res> {
  factory _$ClubInviteCopyWith(_ClubInvite value, $Res Function(_ClubInvite) _then) = __$ClubInviteCopyWithImpl;
@override @useResult
$Res call({
 String code, InviteKind kind, ClubRole? role, String? clubId, String? clubName, DateTime? expiresAt, DateTime? revokedAt, DateTime? claimedAt, String? claimedBy, String? firstName, String? lastName, String? whatsApp, String? note, DateTime createdAt
});




}
/// @nodoc
class __$ClubInviteCopyWithImpl<$Res>
    implements _$ClubInviteCopyWith<$Res> {
  __$ClubInviteCopyWithImpl(this._self, this._then);

  final _ClubInvite _self;
  final $Res Function(_ClubInvite) _then;

/// Create a copy of ClubInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? kind = null,Object? role = freezed,Object? clubId = freezed,Object? clubName = freezed,Object? expiresAt = freezed,Object? revokedAt = freezed,Object? claimedAt = freezed,Object? claimedBy = freezed,Object? firstName = freezed,Object? lastName = freezed,Object? whatsApp = freezed,Object? note = freezed,Object? createdAt = null,}) {
  return _then(_ClubInvite(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InviteKind,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole?,clubId: freezed == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String?,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedBy: freezed == claimedBy ? _self.claimedBy : claimedBy // ignore: cast_nullable_to_non_nullable
as String?,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,whatsApp: freezed == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
