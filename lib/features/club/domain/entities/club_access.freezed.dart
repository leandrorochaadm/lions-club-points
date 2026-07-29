// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_access.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClubAccess {

 String get id; String get clubId; ClubRole get role; String get memberId; String get memberName; String get authUserId;/// Como a pessoa entra: e-mail do Google ou nome de usuário. Exibido na
/// tela de acessos para o clube saber de quem é a conta.
 String? get identity;
/// Create a copy of ClubAccess
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClubAccessCopyWith<ClubAccess> get copyWith => _$ClubAccessCopyWithImpl<ClubAccess>(this as ClubAccess, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClubAccess&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.role, role) || other.role == role)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.authUserId, authUserId) || other.authUserId == authUserId)&&(identical(other.identity, identity) || other.identity == identity));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,role,memberId,memberName,authUserId,identity);

@override
String toString() {
  return 'ClubAccess(id: $id, clubId: $clubId, role: $role, memberId: $memberId, memberName: $memberName, authUserId: $authUserId, identity: $identity)';
}


}

/// @nodoc
abstract mixin class $ClubAccessCopyWith<$Res>  {
  factory $ClubAccessCopyWith(ClubAccess value, $Res Function(ClubAccess) _then) = _$ClubAccessCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, ClubRole role, String memberId, String memberName, String authUserId, String? identity
});




}
/// @nodoc
class _$ClubAccessCopyWithImpl<$Res>
    implements $ClubAccessCopyWith<$Res> {
  _$ClubAccessCopyWithImpl(this._self, this._then);

  final ClubAccess _self;
  final $Res Function(ClubAccess) _then;

/// Create a copy of ClubAccess
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? role = null,Object? memberId = null,Object? memberName = null,Object? authUserId = null,Object? identity = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,authUserId: null == authUserId ? _self.authUserId : authUserId // ignore: cast_nullable_to_non_nullable
as String,identity: freezed == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClubAccess].
extension ClubAccessPatterns on ClubAccess {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClubAccess value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClubAccess() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClubAccess value)  $default,){
final _that = this;
switch (_that) {
case _ClubAccess():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClubAccess value)?  $default,){
final _that = this;
switch (_that) {
case _ClubAccess() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  ClubRole role,  String memberId,  String memberName,  String authUserId,  String? identity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClubAccess() when $default != null:
return $default(_that.id,_that.clubId,_that.role,_that.memberId,_that.memberName,_that.authUserId,_that.identity);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  ClubRole role,  String memberId,  String memberName,  String authUserId,  String? identity)  $default,) {final _that = this;
switch (_that) {
case _ClubAccess():
return $default(_that.id,_that.clubId,_that.role,_that.memberId,_that.memberName,_that.authUserId,_that.identity);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  ClubRole role,  String memberId,  String memberName,  String authUserId,  String? identity)?  $default,) {final _that = this;
switch (_that) {
case _ClubAccess() when $default != null:
return $default(_that.id,_that.clubId,_that.role,_that.memberId,_that.memberName,_that.authUserId,_that.identity);case _:
  return null;

}
}

}

/// @nodoc


class _ClubAccess extends ClubAccess {
  const _ClubAccess({required this.id, required this.clubId, required this.role, required this.memberId, required this.memberName, required this.authUserId, this.identity}): super._();
  

@override final  String id;
@override final  String clubId;
@override final  ClubRole role;
@override final  String memberId;
@override final  String memberName;
@override final  String authUserId;
/// Como a pessoa entra: e-mail do Google ou nome de usuário. Exibido na
/// tela de acessos para o clube saber de quem é a conta.
@override final  String? identity;

/// Create a copy of ClubAccess
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClubAccessCopyWith<_ClubAccess> get copyWith => __$ClubAccessCopyWithImpl<_ClubAccess>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClubAccess&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.role, role) || other.role == role)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.authUserId, authUserId) || other.authUserId == authUserId)&&(identical(other.identity, identity) || other.identity == identity));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,role,memberId,memberName,authUserId,identity);

@override
String toString() {
  return 'ClubAccess(id: $id, clubId: $clubId, role: $role, memberId: $memberId, memberName: $memberName, authUserId: $authUserId, identity: $identity)';
}


}

/// @nodoc
abstract mixin class _$ClubAccessCopyWith<$Res> implements $ClubAccessCopyWith<$Res> {
  factory _$ClubAccessCopyWith(_ClubAccess value, $Res Function(_ClubAccess) _then) = __$ClubAccessCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, ClubRole role, String memberId, String memberName, String authUserId, String? identity
});




}
/// @nodoc
class __$ClubAccessCopyWithImpl<$Res>
    implements _$ClubAccessCopyWith<$Res> {
  __$ClubAccessCopyWithImpl(this._self, this._then);

  final _ClubAccess _self;
  final $Res Function(_ClubAccess) _then;

/// Create a copy of ClubAccess
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? role = null,Object? memberId = null,Object? memberName = null,Object? authUserId = null,Object? identity = freezed,}) {
  return _then(_ClubAccess(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,authUserId: null == authUserId ? _self.authUserId : authUserId // ignore: cast_nullable_to_non_nullable
as String,identity: freezed == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
