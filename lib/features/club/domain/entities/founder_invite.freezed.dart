// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'founder_invite.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FounderInvite {

/// `false` quando a conta não reivindicou convite de fundador nenhum, e
/// também quando o que ela reivindicou já fundou o seu clube.
 bool get pending;
/// Create a copy of FounderInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FounderInviteCopyWith<FounderInvite> get copyWith => _$FounderInviteCopyWithImpl<FounderInvite>(this as FounderInvite, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FounderInvite&&(identical(other.pending, pending) || other.pending == pending));
}


@override
int get hashCode => Object.hash(runtimeType,pending);

@override
String toString() {
  return 'FounderInvite(pending: $pending)';
}


}

/// @nodoc
abstract mixin class $FounderInviteCopyWith<$Res>  {
  factory $FounderInviteCopyWith(FounderInvite value, $Res Function(FounderInvite) _then) = _$FounderInviteCopyWithImpl;
@useResult
$Res call({
 bool pending
});




}
/// @nodoc
class _$FounderInviteCopyWithImpl<$Res>
    implements $FounderInviteCopyWith<$Res> {
  _$FounderInviteCopyWithImpl(this._self, this._then);

  final FounderInvite _self;
  final $Res Function(FounderInvite) _then;

/// Create a copy of FounderInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pending = null,}) {
  return _then(_self.copyWith(
pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [FounderInvite].
extension FounderInvitePatterns on FounderInvite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FounderInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FounderInvite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FounderInvite value)  $default,){
final _that = this;
switch (_that) {
case _FounderInvite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FounderInvite value)?  $default,){
final _that = this;
switch (_that) {
case _FounderInvite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool pending)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FounderInvite() when $default != null:
return $default(_that.pending);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool pending)  $default,) {final _that = this;
switch (_that) {
case _FounderInvite():
return $default(_that.pending);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool pending)?  $default,) {final _that = this;
switch (_that) {
case _FounderInvite() when $default != null:
return $default(_that.pending);case _:
  return null;

}
}

}

/// @nodoc


class _FounderInvite extends FounderInvite {
  const _FounderInvite({required this.pending}): super._();
  

/// `false` quando a conta não reivindicou convite de fundador nenhum, e
/// também quando o que ela reivindicou já fundou o seu clube.
@override final  bool pending;

/// Create a copy of FounderInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FounderInviteCopyWith<_FounderInvite> get copyWith => __$FounderInviteCopyWithImpl<_FounderInvite>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FounderInvite&&(identical(other.pending, pending) || other.pending == pending));
}


@override
int get hashCode => Object.hash(runtimeType,pending);

@override
String toString() {
  return 'FounderInvite(pending: $pending)';
}


}

/// @nodoc
abstract mixin class _$FounderInviteCopyWith<$Res> implements $FounderInviteCopyWith<$Res> {
  factory _$FounderInviteCopyWith(_FounderInvite value, $Res Function(_FounderInvite) _then) = __$FounderInviteCopyWithImpl;
@override @useResult
$Res call({
 bool pending
});




}
/// @nodoc
class __$FounderInviteCopyWithImpl<$Res>
    implements _$FounderInviteCopyWith<$Res> {
  __$FounderInviteCopyWithImpl(this._self, this._then);

  final _FounderInvite _self;
  final $Res Function(_FounderInvite) _then;

/// Create a copy of FounderInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pending = null,}) {
  return _then(_FounderInvite(
pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
