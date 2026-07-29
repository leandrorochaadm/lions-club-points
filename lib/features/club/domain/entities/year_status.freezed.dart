// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'year_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$YearStatus {

 LionsYear get year; DateTime? get closedAt; DateTime? get reopenedAt;
/// Create a copy of YearStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YearStatusCopyWith<YearStatus> get copyWith => _$YearStatusCopyWithImpl<YearStatus>(this as YearStatus, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YearStatus&&(identical(other.year, year) || other.year == year)&&(identical(other.closedAt, closedAt) || other.closedAt == closedAt)&&(identical(other.reopenedAt, reopenedAt) || other.reopenedAt == reopenedAt));
}


@override
int get hashCode => Object.hash(runtimeType,year,closedAt,reopenedAt);

@override
String toString() {
  return 'YearStatus(year: $year, closedAt: $closedAt, reopenedAt: $reopenedAt)';
}


}

/// @nodoc
abstract mixin class $YearStatusCopyWith<$Res>  {
  factory $YearStatusCopyWith(YearStatus value, $Res Function(YearStatus) _then) = _$YearStatusCopyWithImpl;
@useResult
$Res call({
 LionsYear year, DateTime? closedAt, DateTime? reopenedAt
});




}
/// @nodoc
class _$YearStatusCopyWithImpl<$Res>
    implements $YearStatusCopyWith<$Res> {
  _$YearStatusCopyWithImpl(this._self, this._then);

  final YearStatus _self;
  final $Res Function(YearStatus) _then;

/// Create a copy of YearStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? year = null,Object? closedAt = freezed,Object? reopenedAt = freezed,}) {
  return _then(_self.copyWith(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reopenedAt: freezed == reopenedAt ? _self.reopenedAt : reopenedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [YearStatus].
extension YearStatusPatterns on YearStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YearStatus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YearStatus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YearStatus value)  $default,){
final _that = this;
switch (_that) {
case _YearStatus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YearStatus value)?  $default,){
final _that = this;
switch (_that) {
case _YearStatus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LionsYear year,  DateTime? closedAt,  DateTime? reopenedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YearStatus() when $default != null:
return $default(_that.year,_that.closedAt,_that.reopenedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LionsYear year,  DateTime? closedAt,  DateTime? reopenedAt)  $default,) {final _that = this;
switch (_that) {
case _YearStatus():
return $default(_that.year,_that.closedAt,_that.reopenedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LionsYear year,  DateTime? closedAt,  DateTime? reopenedAt)?  $default,) {final _that = this;
switch (_that) {
case _YearStatus() when $default != null:
return $default(_that.year,_that.closedAt,_that.reopenedAt);case _:
  return null;

}
}

}

/// @nodoc


class _YearStatus extends YearStatus {
  const _YearStatus({required this.year, this.closedAt, this.reopenedAt}): super._();
  

@override final  LionsYear year;
@override final  DateTime? closedAt;
@override final  DateTime? reopenedAt;

/// Create a copy of YearStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YearStatusCopyWith<_YearStatus> get copyWith => __$YearStatusCopyWithImpl<_YearStatus>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YearStatus&&(identical(other.year, year) || other.year == year)&&(identical(other.closedAt, closedAt) || other.closedAt == closedAt)&&(identical(other.reopenedAt, reopenedAt) || other.reopenedAt == reopenedAt));
}


@override
int get hashCode => Object.hash(runtimeType,year,closedAt,reopenedAt);

@override
String toString() {
  return 'YearStatus(year: $year, closedAt: $closedAt, reopenedAt: $reopenedAt)';
}


}

/// @nodoc
abstract mixin class _$YearStatusCopyWith<$Res> implements $YearStatusCopyWith<$Res> {
  factory _$YearStatusCopyWith(_YearStatus value, $Res Function(_YearStatus) _then) = __$YearStatusCopyWithImpl;
@override @useResult
$Res call({
 LionsYear year, DateTime? closedAt, DateTime? reopenedAt
});




}
/// @nodoc
class __$YearStatusCopyWithImpl<$Res>
    implements _$YearStatusCopyWith<$Res> {
  __$YearStatusCopyWithImpl(this._self, this._then);

  final _YearStatus _self;
  final $Res Function(_YearStatus) _then;

/// Create a copy of YearStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? year = null,Object? closedAt = freezed,Object? reopenedAt = freezed,}) {
  return _then(_YearStatus(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reopenedAt: freezed == reopenedAt ? _self.reopenedAt : reopenedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
