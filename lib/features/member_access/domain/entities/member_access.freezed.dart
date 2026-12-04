// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_access.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberAccess {

 String get id; String get clubId; String get memberId; String get whatsApp; DateTime get createdAt; String? get clubName; String? get clubSlug; String? get memberName; ClubTimeZone get timeZone;
/// Create a copy of MemberAccess
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberAccessCopyWith<MemberAccess> get copyWith => _$MemberAccessCopyWithImpl<MemberAccess>(this as MemberAccess, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberAccess&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.clubName, clubName) || other.clubName == clubName)&&(identical(other.clubSlug, clubSlug) || other.clubSlug == clubSlug)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,memberId,whatsApp,createdAt,clubName,clubSlug,memberName,timeZone);

@override
String toString() {
  return 'MemberAccess(id: $id, clubId: $clubId, memberId: $memberId, whatsApp: $whatsApp, createdAt: $createdAt, clubName: $clubName, clubSlug: $clubSlug, memberName: $memberName, timeZone: $timeZone)';
}


}

/// @nodoc
abstract mixin class $MemberAccessCopyWith<$Res>  {
  factory $MemberAccessCopyWith(MemberAccess value, $Res Function(MemberAccess) _then) = _$MemberAccessCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String memberId, String whatsApp, DateTime createdAt, String? clubName, String? clubSlug, String? memberName, ClubTimeZone timeZone
});




}
/// @nodoc
class _$MemberAccessCopyWithImpl<$Res>
    implements $MemberAccessCopyWith<$Res> {
  _$MemberAccessCopyWithImpl(this._self, this._then);

  final MemberAccess _self;
  final $Res Function(MemberAccess) _then;

/// Create a copy of MemberAccess
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? memberId = null,Object? whatsApp = null,Object? createdAt = null,Object? clubName = freezed,Object? clubSlug = freezed,Object? memberName = freezed,Object? timeZone = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,whatsApp: null == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,clubSlug: freezed == clubSlug ? _self.clubSlug : clubSlug // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,timeZone: null == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as ClubTimeZone,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberAccess].
extension MemberAccessPatterns on MemberAccess {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberAccess value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberAccess() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberAccess value)  $default,){
final _that = this;
switch (_that) {
case _MemberAccess():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberAccess value)?  $default,){
final _that = this;
switch (_that) {
case _MemberAccess() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String memberId,  String whatsApp,  DateTime createdAt,  String? clubName,  String? clubSlug,  String? memberName,  ClubTimeZone timeZone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberAccess() when $default != null:
return $default(_that.id,_that.clubId,_that.memberId,_that.whatsApp,_that.createdAt,_that.clubName,_that.clubSlug,_that.memberName,_that.timeZone);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String memberId,  String whatsApp,  DateTime createdAt,  String? clubName,  String? clubSlug,  String? memberName,  ClubTimeZone timeZone)  $default,) {final _that = this;
switch (_that) {
case _MemberAccess():
return $default(_that.id,_that.clubId,_that.memberId,_that.whatsApp,_that.createdAt,_that.clubName,_that.clubSlug,_that.memberName,_that.timeZone);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String memberId,  String whatsApp,  DateTime createdAt,  String? clubName,  String? clubSlug,  String? memberName,  ClubTimeZone timeZone)?  $default,) {final _that = this;
switch (_that) {
case _MemberAccess() when $default != null:
return $default(_that.id,_that.clubId,_that.memberId,_that.whatsApp,_that.createdAt,_that.clubName,_that.clubSlug,_that.memberName,_that.timeZone);case _:
  return null;

}
}

}

/// @nodoc


class _MemberAccess implements MemberAccess {
  const _MemberAccess({required this.id, required this.clubId, required this.memberId, required this.whatsApp, required this.createdAt, this.clubName, this.clubSlug, this.memberName, this.timeZone = ClubTimeZone.saoPaulo});
  

@override final  String id;
@override final  String clubId;
@override final  String memberId;
@override final  String whatsApp;
@override final  DateTime createdAt;
@override final  String? clubName;
@override final  String? clubSlug;
@override final  String? memberName;
@override@JsonKey() final  ClubTimeZone timeZone;

/// Create a copy of MemberAccess
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberAccessCopyWith<_MemberAccess> get copyWith => __$MemberAccessCopyWithImpl<_MemberAccess>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberAccess&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.clubName, clubName) || other.clubName == clubName)&&(identical(other.clubSlug, clubSlug) || other.clubSlug == clubSlug)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,memberId,whatsApp,createdAt,clubName,clubSlug,memberName,timeZone);

@override
String toString() {
  return 'MemberAccess(id: $id, clubId: $clubId, memberId: $memberId, whatsApp: $whatsApp, createdAt: $createdAt, clubName: $clubName, clubSlug: $clubSlug, memberName: $memberName, timeZone: $timeZone)';
}


}

/// @nodoc
abstract mixin class _$MemberAccessCopyWith<$Res> implements $MemberAccessCopyWith<$Res> {
  factory _$MemberAccessCopyWith(_MemberAccess value, $Res Function(_MemberAccess) _then) = __$MemberAccessCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String memberId, String whatsApp, DateTime createdAt, String? clubName, String? clubSlug, String? memberName, ClubTimeZone timeZone
});




}
/// @nodoc
class __$MemberAccessCopyWithImpl<$Res>
    implements _$MemberAccessCopyWith<$Res> {
  __$MemberAccessCopyWithImpl(this._self, this._then);

  final _MemberAccess _self;
  final $Res Function(_MemberAccess) _then;

/// Create a copy of MemberAccess
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? memberId = null,Object? whatsApp = null,Object? createdAt = null,Object? clubName = freezed,Object? clubSlug = freezed,Object? memberName = freezed,Object? timeZone = null,}) {
  return _then(_MemberAccess(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,whatsApp: null == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,clubSlug: freezed == clubSlug ? _self.clubSlug : clubSlug // ignore: cast_nullable_to_non_nullable
as String?,memberName: freezed == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String?,timeZone: null == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as ClubTimeZone,
  ));
}


}

// dart format on
