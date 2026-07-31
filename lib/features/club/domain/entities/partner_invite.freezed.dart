// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'partner_invite.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PartnerInvite {

 String get code; ClubRole get role; DateTime? get expiresAt; DateTime? get claimedAt;
/// Create a copy of PartnerInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartnerInviteCopyWith<PartnerInvite> get copyWith => _$PartnerInviteCopyWithImpl<PartnerInvite>(this as PartnerInvite, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartnerInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.role, role) || other.role == role)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt));
}


@override
int get hashCode => Object.hash(runtimeType,code,role,expiresAt,claimedAt);

@override
String toString() {
  return 'PartnerInvite(code: $code, role: $role, expiresAt: $expiresAt, claimedAt: $claimedAt)';
}


}

/// @nodoc
abstract mixin class $PartnerInviteCopyWith<$Res>  {
  factory $PartnerInviteCopyWith(PartnerInvite value, $Res Function(PartnerInvite) _then) = _$PartnerInviteCopyWithImpl;
@useResult
$Res call({
 String code, ClubRole role, DateTime? expiresAt, DateTime? claimedAt
});




}
/// @nodoc
class _$PartnerInviteCopyWithImpl<$Res>
    implements $PartnerInviteCopyWith<$Res> {
  _$PartnerInviteCopyWithImpl(this._self, this._then);

  final PartnerInvite _self;
  final $Res Function(PartnerInvite) _then;

/// Create a copy of PartnerInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? role = null,Object? expiresAt = freezed,Object? claimedAt = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PartnerInvite].
extension PartnerInvitePatterns on PartnerInvite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PartnerInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PartnerInvite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PartnerInvite value)  $default,){
final _that = this;
switch (_that) {
case _PartnerInvite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PartnerInvite value)?  $default,){
final _that = this;
switch (_that) {
case _PartnerInvite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  ClubRole role,  DateTime? expiresAt,  DateTime? claimedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PartnerInvite() when $default != null:
return $default(_that.code,_that.role,_that.expiresAt,_that.claimedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  ClubRole role,  DateTime? expiresAt,  DateTime? claimedAt)  $default,) {final _that = this;
switch (_that) {
case _PartnerInvite():
return $default(_that.code,_that.role,_that.expiresAt,_that.claimedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  ClubRole role,  DateTime? expiresAt,  DateTime? claimedAt)?  $default,) {final _that = this;
switch (_that) {
case _PartnerInvite() when $default != null:
return $default(_that.code,_that.role,_that.expiresAt,_that.claimedAt);case _:
  return null;

}
}

}

/// @nodoc


class _PartnerInvite extends PartnerInvite {
  const _PartnerInvite({required this.code, required this.role, this.expiresAt, this.claimedAt}): super._();
  

@override final  String code;
@override final  ClubRole role;
@override final  DateTime? expiresAt;
@override final  DateTime? claimedAt;

/// Create a copy of PartnerInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PartnerInviteCopyWith<_PartnerInvite> get copyWith => __$PartnerInviteCopyWithImpl<_PartnerInvite>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PartnerInvite&&(identical(other.code, code) || other.code == code)&&(identical(other.role, role) || other.role == role)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt));
}


@override
int get hashCode => Object.hash(runtimeType,code,role,expiresAt,claimedAt);

@override
String toString() {
  return 'PartnerInvite(code: $code, role: $role, expiresAt: $expiresAt, claimedAt: $claimedAt)';
}


}

/// @nodoc
abstract mixin class _$PartnerInviteCopyWith<$Res> implements $PartnerInviteCopyWith<$Res> {
  factory _$PartnerInviteCopyWith(_PartnerInvite value, $Res Function(_PartnerInvite) _then) = __$PartnerInviteCopyWithImpl;
@override @useResult
$Res call({
 String code, ClubRole role, DateTime? expiresAt, DateTime? claimedAt
});




}
/// @nodoc
class __$PartnerInviteCopyWithImpl<$Res>
    implements _$PartnerInviteCopyWith<$Res> {
  __$PartnerInviteCopyWithImpl(this._self, this._then);

  final _PartnerInvite _self;
  final $Res Function(_PartnerInvite) _then;

/// Create a copy of PartnerInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? role = null,Object? expiresAt = freezed,Object? claimedAt = freezed,}) {
  return _then(_PartnerInvite(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,claimedAt: freezed == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
