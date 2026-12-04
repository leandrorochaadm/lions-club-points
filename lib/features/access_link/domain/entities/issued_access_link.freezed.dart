// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'issued_access_link.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$IssuedAccessLink {

 AccessLink get link; String get token;
/// Create a copy of IssuedAccessLink
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IssuedAccessLinkCopyWith<IssuedAccessLink> get copyWith => _$IssuedAccessLinkCopyWithImpl<IssuedAccessLink>(this as IssuedAccessLink, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IssuedAccessLink&&(identical(other.link, link) || other.link == link)&&(identical(other.token, token) || other.token == token));
}


@override
int get hashCode => Object.hash(runtimeType,link,token);

@override
String toString() {
  return 'IssuedAccessLink(link: $link, token: $token)';
}


}

/// @nodoc
abstract mixin class $IssuedAccessLinkCopyWith<$Res>  {
  factory $IssuedAccessLinkCopyWith(IssuedAccessLink value, $Res Function(IssuedAccessLink) _then) = _$IssuedAccessLinkCopyWithImpl;
@useResult
$Res call({
 AccessLink link, String token
});


$AccessLinkCopyWith<$Res> get link;

}
/// @nodoc
class _$IssuedAccessLinkCopyWithImpl<$Res>
    implements $IssuedAccessLinkCopyWith<$Res> {
  _$IssuedAccessLinkCopyWithImpl(this._self, this._then);

  final IssuedAccessLink _self;
  final $Res Function(IssuedAccessLink) _then;

/// Create a copy of IssuedAccessLink
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? link = null,Object? token = null,}) {
  return _then(_self.copyWith(
link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as AccessLink,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of IssuedAccessLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccessLinkCopyWith<$Res> get link {
  
  return $AccessLinkCopyWith<$Res>(_self.link, (value) {
    return _then(_self.copyWith(link: value));
  });
}
}


/// Adds pattern-matching-related methods to [IssuedAccessLink].
extension IssuedAccessLinkPatterns on IssuedAccessLink {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IssuedAccessLink value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IssuedAccessLink() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IssuedAccessLink value)  $default,){
final _that = this;
switch (_that) {
case _IssuedAccessLink():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IssuedAccessLink value)?  $default,){
final _that = this;
switch (_that) {
case _IssuedAccessLink() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AccessLink link,  String token)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IssuedAccessLink() when $default != null:
return $default(_that.link,_that.token);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AccessLink link,  String token)  $default,) {final _that = this;
switch (_that) {
case _IssuedAccessLink():
return $default(_that.link,_that.token);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AccessLink link,  String token)?  $default,) {final _that = this;
switch (_that) {
case _IssuedAccessLink() when $default != null:
return $default(_that.link,_that.token);case _:
  return null;

}
}

}

/// @nodoc


class _IssuedAccessLink implements IssuedAccessLink {
  const _IssuedAccessLink({required this.link, required this.token});
  

@override final  AccessLink link;
@override final  String token;

/// Create a copy of IssuedAccessLink
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IssuedAccessLinkCopyWith<_IssuedAccessLink> get copyWith => __$IssuedAccessLinkCopyWithImpl<_IssuedAccessLink>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IssuedAccessLink&&(identical(other.link, link) || other.link == link)&&(identical(other.token, token) || other.token == token));
}


@override
int get hashCode => Object.hash(runtimeType,link,token);

@override
String toString() {
  return 'IssuedAccessLink(link: $link, token: $token)';
}


}

/// @nodoc
abstract mixin class _$IssuedAccessLinkCopyWith<$Res> implements $IssuedAccessLinkCopyWith<$Res> {
  factory _$IssuedAccessLinkCopyWith(_IssuedAccessLink value, $Res Function(_IssuedAccessLink) _then) = __$IssuedAccessLinkCopyWithImpl;
@override @useResult
$Res call({
 AccessLink link, String token
});


@override $AccessLinkCopyWith<$Res> get link;

}
/// @nodoc
class __$IssuedAccessLinkCopyWithImpl<$Res>
    implements _$IssuedAccessLinkCopyWith<$Res> {
  __$IssuedAccessLinkCopyWithImpl(this._self, this._then);

  final _IssuedAccessLink _self;
  final $Res Function(_IssuedAccessLink) _then;

/// Create a copy of IssuedAccessLink
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? link = null,Object? token = null,}) {
  return _then(_IssuedAccessLink(
link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as AccessLink,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of IssuedAccessLink
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccessLinkCopyWith<$Res> get link {
  
  return $AccessLinkCopyWith<$Res>(_self.link, (value) {
    return _then(_self.copyWith(link: value));
  });
}
}

// dart format on
