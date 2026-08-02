// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_club.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminClub {

 String get id; String get name;/// A UF. Distingue clubes de mesmo nome em estados diferentes, que é o caso
/// que acontece de verdade.
 String get state; int get memberCount; bool get isBlocked;
/// Create a copy of AdminClub
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminClubCopyWith<AdminClub> get copyWith => _$AdminClubCopyWithImpl<AdminClub>(this as AdminClub, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminClub&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.state, state) || other.state == state)&&(identical(other.memberCount, memberCount) || other.memberCount == memberCount)&&(identical(other.isBlocked, isBlocked) || other.isBlocked == isBlocked));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,state,memberCount,isBlocked);

@override
String toString() {
  return 'AdminClub(id: $id, name: $name, state: $state, memberCount: $memberCount, isBlocked: $isBlocked)';
}


}

/// @nodoc
abstract mixin class $AdminClubCopyWith<$Res>  {
  factory $AdminClubCopyWith(AdminClub value, $Res Function(AdminClub) _then) = _$AdminClubCopyWithImpl;
@useResult
$Res call({
 String id, String name, String state, int memberCount, bool isBlocked
});




}
/// @nodoc
class _$AdminClubCopyWithImpl<$Res>
    implements $AdminClubCopyWith<$Res> {
  _$AdminClubCopyWithImpl(this._self, this._then);

  final AdminClub _self;
  final $Res Function(AdminClub) _then;

/// Create a copy of AdminClub
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? state = null,Object? memberCount = null,Object? isBlocked = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,memberCount: null == memberCount ? _self.memberCount : memberCount // ignore: cast_nullable_to_non_nullable
as int,isBlocked: null == isBlocked ? _self.isBlocked : isBlocked // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminClub].
extension AdminClubPatterns on AdminClub {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AdminClub value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AdminClub() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AdminClub value)  $default,){
final _that = this;
switch (_that) {
case _AdminClub():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AdminClub value)?  $default,){
final _that = this;
switch (_that) {
case _AdminClub() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String state,  int memberCount,  bool isBlocked)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AdminClub() when $default != null:
return $default(_that.id,_that.name,_that.state,_that.memberCount,_that.isBlocked);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String state,  int memberCount,  bool isBlocked)  $default,) {final _that = this;
switch (_that) {
case _AdminClub():
return $default(_that.id,_that.name,_that.state,_that.memberCount,_that.isBlocked);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String state,  int memberCount,  bool isBlocked)?  $default,) {final _that = this;
switch (_that) {
case _AdminClub() when $default != null:
return $default(_that.id,_that.name,_that.state,_that.memberCount,_that.isBlocked);case _:
  return null;

}
}

}

/// @nodoc


class _AdminClub extends AdminClub {
  const _AdminClub({required this.id, required this.name, required this.state, required this.memberCount, required this.isBlocked}): super._();
  

@override final  String id;
@override final  String name;
/// A UF. Distingue clubes de mesmo nome em estados diferentes, que é o caso
/// que acontece de verdade.
@override final  String state;
@override final  int memberCount;
@override final  bool isBlocked;

/// Create a copy of AdminClub
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AdminClubCopyWith<_AdminClub> get copyWith => __$AdminClubCopyWithImpl<_AdminClub>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AdminClub&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.state, state) || other.state == state)&&(identical(other.memberCount, memberCount) || other.memberCount == memberCount)&&(identical(other.isBlocked, isBlocked) || other.isBlocked == isBlocked));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,state,memberCount,isBlocked);

@override
String toString() {
  return 'AdminClub(id: $id, name: $name, state: $state, memberCount: $memberCount, isBlocked: $isBlocked)';
}


}

/// @nodoc
abstract mixin class _$AdminClubCopyWith<$Res> implements $AdminClubCopyWith<$Res> {
  factory _$AdminClubCopyWith(_AdminClub value, $Res Function(_AdminClub) _then) = __$AdminClubCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String state, int memberCount, bool isBlocked
});




}
/// @nodoc
class __$AdminClubCopyWithImpl<$Res>
    implements _$AdminClubCopyWith<$Res> {
  __$AdminClubCopyWithImpl(this._self, this._then);

  final _AdminClub _self;
  final $Res Function(_AdminClub) _then;

/// Create a copy of AdminClub
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? state = null,Object? memberCount = null,Object? isBlocked = null,}) {
  return _then(_AdminClub(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,memberCount: null == memberCount ? _self.memberCount : memberCount // ignore: cast_nullable_to_non_nullable
as int,isBlocked: null == isBlocked ? _self.isBlocked : isBlocked // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
