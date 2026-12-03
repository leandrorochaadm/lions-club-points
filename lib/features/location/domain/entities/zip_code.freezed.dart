// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'zip_code.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ZipCode {

 String get digits;
/// Create a copy of ZipCode
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ZipCodeCopyWith<ZipCode> get copyWith => _$ZipCodeCopyWithImpl<ZipCode>(this as ZipCode, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ZipCode&&(identical(other.digits, digits) || other.digits == digits));
}


@override
int get hashCode => Object.hash(runtimeType,digits);

@override
String toString() {
  return 'ZipCode(digits: $digits)';
}


}

/// @nodoc
abstract mixin class $ZipCodeCopyWith<$Res>  {
  factory $ZipCodeCopyWith(ZipCode value, $Res Function(ZipCode) _then) = _$ZipCodeCopyWithImpl;
@useResult
$Res call({
 String digits
});




}
/// @nodoc
class _$ZipCodeCopyWithImpl<$Res>
    implements $ZipCodeCopyWith<$Res> {
  _$ZipCodeCopyWithImpl(this._self, this._then);

  final ZipCode _self;
  final $Res Function(ZipCode) _then;

/// Create a copy of ZipCode
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? digits = null,}) {
  return _then(_self.copyWith(
digits: null == digits ? _self.digits : digits // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ZipCode].
extension ZipCodePatterns on ZipCode {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ZipCode value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ZipCode() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ZipCode value)  $default,){
final _that = this;
switch (_that) {
case _ZipCode():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ZipCode value)?  $default,){
final _that = this;
switch (_that) {
case _ZipCode() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String digits)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ZipCode() when $default != null:
return $default(_that.digits);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String digits)  $default,) {final _that = this;
switch (_that) {
case _ZipCode():
return $default(_that.digits);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String digits)?  $default,) {final _that = this;
switch (_that) {
case _ZipCode() when $default != null:
return $default(_that.digits);case _:
  return null;

}
}

}

/// @nodoc


class _ZipCode implements ZipCode {
  const _ZipCode({required this.digits});
  

@override final  String digits;

/// Create a copy of ZipCode
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ZipCodeCopyWith<_ZipCode> get copyWith => __$ZipCodeCopyWithImpl<_ZipCode>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ZipCode&&(identical(other.digits, digits) || other.digits == digits));
}


@override
int get hashCode => Object.hash(runtimeType,digits);

@override
String toString() {
  return 'ZipCode(digits: $digits)';
}


}

/// @nodoc
abstract mixin class _$ZipCodeCopyWith<$Res> implements $ZipCodeCopyWith<$Res> {
  factory _$ZipCodeCopyWith(_ZipCode value, $Res Function(_ZipCode) _then) = __$ZipCodeCopyWithImpl;
@override @useResult
$Res call({
 String digits
});




}
/// @nodoc
class __$ZipCodeCopyWithImpl<$Res>
    implements _$ZipCodeCopyWith<$Res> {
  __$ZipCodeCopyWithImpl(this._self, this._then);

  final _ZipCode _self;
  final $Res Function(_ZipCode) _then;

/// Create a copy of ZipCode
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? digits = null,}) {
  return _then(_ZipCode(
digits: null == digits ? _self.digits : digits // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
