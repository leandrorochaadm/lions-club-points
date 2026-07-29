// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bonus_reason.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BonusReason {

 String get id; String get clubId; String get name; int get defaultPoints;/// Motivo arquivado deixa de ser oferecido, sem alterar os lançamentos
/// passados.
 DateTime? get archivedAt;
/// Create a copy of BonusReason
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BonusReasonCopyWith<BonusReason> get copyWith => _$BonusReasonCopyWithImpl<BonusReason>(this as BonusReason, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BonusReason&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.name, name) || other.name == name)&&(identical(other.defaultPoints, defaultPoints) || other.defaultPoints == defaultPoints)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,name,defaultPoints,archivedAt);

@override
String toString() {
  return 'BonusReason(id: $id, clubId: $clubId, name: $name, defaultPoints: $defaultPoints, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class $BonusReasonCopyWith<$Res>  {
  factory $BonusReasonCopyWith(BonusReason value, $Res Function(BonusReason) _then) = _$BonusReasonCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String name, int defaultPoints, DateTime? archivedAt
});




}
/// @nodoc
class _$BonusReasonCopyWithImpl<$Res>
    implements $BonusReasonCopyWith<$Res> {
  _$BonusReasonCopyWithImpl(this._self, this._then);

  final BonusReason _self;
  final $Res Function(BonusReason) _then;

/// Create a copy of BonusReason
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? name = null,Object? defaultPoints = null,Object? archivedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,defaultPoints: null == defaultPoints ? _self.defaultPoints : defaultPoints // ignore: cast_nullable_to_non_nullable
as int,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [BonusReason].
extension BonusReasonPatterns on BonusReason {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BonusReason value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BonusReason() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BonusReason value)  $default,){
final _that = this;
switch (_that) {
case _BonusReason():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BonusReason value)?  $default,){
final _that = this;
switch (_that) {
case _BonusReason() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String name,  int defaultPoints,  DateTime? archivedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BonusReason() when $default != null:
return $default(_that.id,_that.clubId,_that.name,_that.defaultPoints,_that.archivedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String name,  int defaultPoints,  DateTime? archivedAt)  $default,) {final _that = this;
switch (_that) {
case _BonusReason():
return $default(_that.id,_that.clubId,_that.name,_that.defaultPoints,_that.archivedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String name,  int defaultPoints,  DateTime? archivedAt)?  $default,) {final _that = this;
switch (_that) {
case _BonusReason() when $default != null:
return $default(_that.id,_that.clubId,_that.name,_that.defaultPoints,_that.archivedAt);case _:
  return null;

}
}

}

/// @nodoc


class _BonusReason extends BonusReason {
  const _BonusReason({required this.id, required this.clubId, required this.name, required this.defaultPoints, this.archivedAt}): super._();
  

@override final  String id;
@override final  String clubId;
@override final  String name;
@override final  int defaultPoints;
/// Motivo arquivado deixa de ser oferecido, sem alterar os lançamentos
/// passados.
@override final  DateTime? archivedAt;

/// Create a copy of BonusReason
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BonusReasonCopyWith<_BonusReason> get copyWith => __$BonusReasonCopyWithImpl<_BonusReason>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BonusReason&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.name, name) || other.name == name)&&(identical(other.defaultPoints, defaultPoints) || other.defaultPoints == defaultPoints)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,name,defaultPoints,archivedAt);

@override
String toString() {
  return 'BonusReason(id: $id, clubId: $clubId, name: $name, defaultPoints: $defaultPoints, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class _$BonusReasonCopyWith<$Res> implements $BonusReasonCopyWith<$Res> {
  factory _$BonusReasonCopyWith(_BonusReason value, $Res Function(_BonusReason) _then) = __$BonusReasonCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String name, int defaultPoints, DateTime? archivedAt
});




}
/// @nodoc
class __$BonusReasonCopyWithImpl<$Res>
    implements _$BonusReasonCopyWith<$Res> {
  __$BonusReasonCopyWithImpl(this._self, this._then);

  final _BonusReason _self;
  final $Res Function(_BonusReason) _then;

/// Create a copy of BonusReason
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? name = null,Object? defaultPoints = null,Object? archivedAt = freezed,}) {
  return _then(_BonusReason(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,defaultPoints: null == defaultPoints ? _self.defaultPoints : defaultPoints // ignore: cast_nullable_to_non_nullable
as int,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
