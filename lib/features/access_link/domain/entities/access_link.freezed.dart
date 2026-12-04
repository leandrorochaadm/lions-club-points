// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'access_link.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccessLink {

 String get id; String get clubId; String get memberId; DateTime get createdAt; DateTime? get usedAt; String? get usedWhatsApp; DateTime? get revokedAt;
/// Create a copy of AccessLink
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccessLinkCopyWith<AccessLink> get copyWith => _$AccessLinkCopyWithImpl<AccessLink>(this as AccessLink, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccessLink&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.usedAt, usedAt) || other.usedAt == usedAt)&&(identical(other.usedWhatsApp, usedWhatsApp) || other.usedWhatsApp == usedWhatsApp)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,memberId,createdAt,usedAt,usedWhatsApp,revokedAt);

@override
String toString() {
  return 'AccessLink(id: $id, clubId: $clubId, memberId: $memberId, createdAt: $createdAt, usedAt: $usedAt, usedWhatsApp: $usedWhatsApp, revokedAt: $revokedAt)';
}


}

/// @nodoc
abstract mixin class $AccessLinkCopyWith<$Res>  {
  factory $AccessLinkCopyWith(AccessLink value, $Res Function(AccessLink) _then) = _$AccessLinkCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String memberId, DateTime createdAt, DateTime? usedAt, String? usedWhatsApp, DateTime? revokedAt
});




}
/// @nodoc
class _$AccessLinkCopyWithImpl<$Res>
    implements $AccessLinkCopyWith<$Res> {
  _$AccessLinkCopyWithImpl(this._self, this._then);

  final AccessLink _self;
  final $Res Function(AccessLink) _then;

/// Create a copy of AccessLink
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? memberId = null,Object? createdAt = null,Object? usedAt = freezed,Object? usedWhatsApp = freezed,Object? revokedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,usedAt: freezed == usedAt ? _self.usedAt : usedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,usedWhatsApp: freezed == usedWhatsApp ? _self.usedWhatsApp : usedWhatsApp // ignore: cast_nullable_to_non_nullable
as String?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AccessLink].
extension AccessLinkPatterns on AccessLink {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccessLink value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccessLink() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccessLink value)  $default,){
final _that = this;
switch (_that) {
case _AccessLink():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccessLink value)?  $default,){
final _that = this;
switch (_that) {
case _AccessLink() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String memberId,  DateTime createdAt,  DateTime? usedAt,  String? usedWhatsApp,  DateTime? revokedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccessLink() when $default != null:
return $default(_that.id,_that.clubId,_that.memberId,_that.createdAt,_that.usedAt,_that.usedWhatsApp,_that.revokedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String memberId,  DateTime createdAt,  DateTime? usedAt,  String? usedWhatsApp,  DateTime? revokedAt)  $default,) {final _that = this;
switch (_that) {
case _AccessLink():
return $default(_that.id,_that.clubId,_that.memberId,_that.createdAt,_that.usedAt,_that.usedWhatsApp,_that.revokedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String memberId,  DateTime createdAt,  DateTime? usedAt,  String? usedWhatsApp,  DateTime? revokedAt)?  $default,) {final _that = this;
switch (_that) {
case _AccessLink() when $default != null:
return $default(_that.id,_that.clubId,_that.memberId,_that.createdAt,_that.usedAt,_that.usedWhatsApp,_that.revokedAt);case _:
  return null;

}
}

}

/// @nodoc


class _AccessLink extends AccessLink {
  const _AccessLink({required this.id, required this.clubId, required this.memberId, required this.createdAt, this.usedAt, this.usedWhatsApp, this.revokedAt}): super._();
  

@override final  String id;
@override final  String clubId;
@override final  String memberId;
@override final  DateTime createdAt;
@override final  DateTime? usedAt;
@override final  String? usedWhatsApp;
@override final  DateTime? revokedAt;

/// Create a copy of AccessLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccessLinkCopyWith<_AccessLink> get copyWith => __$AccessLinkCopyWithImpl<_AccessLink>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccessLink&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.usedAt, usedAt) || other.usedAt == usedAt)&&(identical(other.usedWhatsApp, usedWhatsApp) || other.usedWhatsApp == usedWhatsApp)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,memberId,createdAt,usedAt,usedWhatsApp,revokedAt);

@override
String toString() {
  return 'AccessLink(id: $id, clubId: $clubId, memberId: $memberId, createdAt: $createdAt, usedAt: $usedAt, usedWhatsApp: $usedWhatsApp, revokedAt: $revokedAt)';
}


}

/// @nodoc
abstract mixin class _$AccessLinkCopyWith<$Res> implements $AccessLinkCopyWith<$Res> {
  factory _$AccessLinkCopyWith(_AccessLink value, $Res Function(_AccessLink) _then) = __$AccessLinkCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String memberId, DateTime createdAt, DateTime? usedAt, String? usedWhatsApp, DateTime? revokedAt
});




}
/// @nodoc
class __$AccessLinkCopyWithImpl<$Res>
    implements _$AccessLinkCopyWith<$Res> {
  __$AccessLinkCopyWithImpl(this._self, this._then);

  final _AccessLink _self;
  final $Res Function(_AccessLink) _then;

/// Create a copy of AccessLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? memberId = null,Object? createdAt = null,Object? usedAt = freezed,Object? usedWhatsApp = freezed,Object? revokedAt = freezed,}) {
  return _then(_AccessLink(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,usedAt: freezed == usedAt ? _self.usedAt : usedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,usedWhatsApp: freezed == usedWhatsApp ? _self.usedWhatsApp : usedWhatsApp // ignore: cast_nullable_to_non_nullable
as String?,revokedAt: freezed == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
