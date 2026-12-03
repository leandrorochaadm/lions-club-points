// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'membership_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MembershipRequest {

 String get id; String get clubId; String get fullName; String get whatsApp; MembershipRequestStatus get status; DateTime get createdAt; DateTime? get decidedAt;/// Filled by the board list; `null` on submission.
 String? get clubName;
/// Create a copy of MembershipRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MembershipRequestCopyWith<MembershipRequest> get copyWith => _$MembershipRequestCopyWithImpl<MembershipRequest>(this as MembershipRequest, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MembershipRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.decidedAt, decidedAt) || other.decidedAt == decidedAt)&&(identical(other.clubName, clubName) || other.clubName == clubName));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,fullName,whatsApp,status,createdAt,decidedAt,clubName);

@override
String toString() {
  return 'MembershipRequest(id: $id, clubId: $clubId, fullName: $fullName, whatsApp: $whatsApp, status: $status, createdAt: $createdAt, decidedAt: $decidedAt, clubName: $clubName)';
}


}

/// @nodoc
abstract mixin class $MembershipRequestCopyWith<$Res>  {
  factory $MembershipRequestCopyWith(MembershipRequest value, $Res Function(MembershipRequest) _then) = _$MembershipRequestCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String fullName, String whatsApp, MembershipRequestStatus status, DateTime createdAt, DateTime? decidedAt, String? clubName
});




}
/// @nodoc
class _$MembershipRequestCopyWithImpl<$Res>
    implements $MembershipRequestCopyWith<$Res> {
  _$MembershipRequestCopyWithImpl(this._self, this._then);

  final MembershipRequest _self;
  final $Res Function(MembershipRequest) _then;

/// Create a copy of MembershipRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? fullName = null,Object? whatsApp = null,Object? status = null,Object? createdAt = null,Object? decidedAt = freezed,Object? clubName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,whatsApp: null == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MembershipRequestStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MembershipRequest].
extension MembershipRequestPatterns on MembershipRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MembershipRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MembershipRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MembershipRequest value)  $default,){
final _that = this;
switch (_that) {
case _MembershipRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MembershipRequest value)?  $default,){
final _that = this;
switch (_that) {
case _MembershipRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String fullName,  String whatsApp,  MembershipRequestStatus status,  DateTime createdAt,  DateTime? decidedAt,  String? clubName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MembershipRequest() when $default != null:
return $default(_that.id,_that.clubId,_that.fullName,_that.whatsApp,_that.status,_that.createdAt,_that.decidedAt,_that.clubName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String fullName,  String whatsApp,  MembershipRequestStatus status,  DateTime createdAt,  DateTime? decidedAt,  String? clubName)  $default,) {final _that = this;
switch (_that) {
case _MembershipRequest():
return $default(_that.id,_that.clubId,_that.fullName,_that.whatsApp,_that.status,_that.createdAt,_that.decidedAt,_that.clubName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String fullName,  String whatsApp,  MembershipRequestStatus status,  DateTime createdAt,  DateTime? decidedAt,  String? clubName)?  $default,) {final _that = this;
switch (_that) {
case _MembershipRequest() when $default != null:
return $default(_that.id,_that.clubId,_that.fullName,_that.whatsApp,_that.status,_that.createdAt,_that.decidedAt,_that.clubName);case _:
  return null;

}
}

}

/// @nodoc


class _MembershipRequest implements MembershipRequest {
  const _MembershipRequest({required this.id, required this.clubId, required this.fullName, required this.whatsApp, required this.status, required this.createdAt, this.decidedAt, this.clubName});
  

@override final  String id;
@override final  String clubId;
@override final  String fullName;
@override final  String whatsApp;
@override final  MembershipRequestStatus status;
@override final  DateTime createdAt;
@override final  DateTime? decidedAt;
/// Filled by the board list; `null` on submission.
@override final  String? clubName;

/// Create a copy of MembershipRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MembershipRequestCopyWith<_MembershipRequest> get copyWith => __$MembershipRequestCopyWithImpl<_MembershipRequest>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MembershipRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.decidedAt, decidedAt) || other.decidedAt == decidedAt)&&(identical(other.clubName, clubName) || other.clubName == clubName));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,fullName,whatsApp,status,createdAt,decidedAt,clubName);

@override
String toString() {
  return 'MembershipRequest(id: $id, clubId: $clubId, fullName: $fullName, whatsApp: $whatsApp, status: $status, createdAt: $createdAt, decidedAt: $decidedAt, clubName: $clubName)';
}


}

/// @nodoc
abstract mixin class _$MembershipRequestCopyWith<$Res> implements $MembershipRequestCopyWith<$Res> {
  factory _$MembershipRequestCopyWith(_MembershipRequest value, $Res Function(_MembershipRequest) _then) = __$MembershipRequestCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String fullName, String whatsApp, MembershipRequestStatus status, DateTime createdAt, DateTime? decidedAt, String? clubName
});




}
/// @nodoc
class __$MembershipRequestCopyWithImpl<$Res>
    implements _$MembershipRequestCopyWith<$Res> {
  __$MembershipRequestCopyWithImpl(this._self, this._then);

  final _MembershipRequest _self;
  final $Res Function(_MembershipRequest) _then;

/// Create a copy of MembershipRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? fullName = null,Object? whatsApp = null,Object? status = null,Object? createdAt = null,Object? decidedAt = freezed,Object? clubName = freezed,}) {
  return _then(_MembershipRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,whatsApp: null == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MembershipRequestStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clubName: freezed == clubName ? _self.clubName : clubName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
