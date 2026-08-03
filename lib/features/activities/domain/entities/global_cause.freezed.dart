// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'global_cause.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GlobalCause {

 String get id; String get name;/// Preenchido se o Lions deixar de usar a causa. Nenhuma está arquivada
/// hoje; o campo existe porque a lista é da organização e pode mudar, e
/// apagar apagaria a causa de participações já lançadas.
 DateTime? get archivedAt;
/// Create a copy of GlobalCause
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GlobalCauseCopyWith<GlobalCause> get copyWith => _$GlobalCauseCopyWithImpl<GlobalCause>(this as GlobalCause, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GlobalCause&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,archivedAt);

@override
String toString() {
  return 'GlobalCause(id: $id, name: $name, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class $GlobalCauseCopyWith<$Res>  {
  factory $GlobalCauseCopyWith(GlobalCause value, $Res Function(GlobalCause) _then) = _$GlobalCauseCopyWithImpl;
@useResult
$Res call({
 String id, String name, DateTime? archivedAt
});




}
/// @nodoc
class _$GlobalCauseCopyWithImpl<$Res>
    implements $GlobalCauseCopyWith<$Res> {
  _$GlobalCauseCopyWithImpl(this._self, this._then);

  final GlobalCause _self;
  final $Res Function(GlobalCause) _then;

/// Create a copy of GlobalCause
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? archivedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [GlobalCause].
extension GlobalCausePatterns on GlobalCause {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GlobalCause value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GlobalCause() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GlobalCause value)  $default,){
final _that = this;
switch (_that) {
case _GlobalCause():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GlobalCause value)?  $default,){
final _that = this;
switch (_that) {
case _GlobalCause() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  DateTime? archivedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GlobalCause() when $default != null:
return $default(_that.id,_that.name,_that.archivedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  DateTime? archivedAt)  $default,) {final _that = this;
switch (_that) {
case _GlobalCause():
return $default(_that.id,_that.name,_that.archivedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  DateTime? archivedAt)?  $default,) {final _that = this;
switch (_that) {
case _GlobalCause() when $default != null:
return $default(_that.id,_that.name,_that.archivedAt);case _:
  return null;

}
}

}

/// @nodoc


class _GlobalCause extends GlobalCause {
  const _GlobalCause({required this.id, required this.name, this.archivedAt}): super._();
  

@override final  String id;
@override final  String name;
/// Preenchido se o Lions deixar de usar a causa. Nenhuma está arquivada
/// hoje; o campo existe porque a lista é da organização e pode mudar, e
/// apagar apagaria a causa de participações já lançadas.
@override final  DateTime? archivedAt;

/// Create a copy of GlobalCause
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GlobalCauseCopyWith<_GlobalCause> get copyWith => __$GlobalCauseCopyWithImpl<_GlobalCause>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GlobalCause&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,archivedAt);

@override
String toString() {
  return 'GlobalCause(id: $id, name: $name, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class _$GlobalCauseCopyWith<$Res> implements $GlobalCauseCopyWith<$Res> {
  factory _$GlobalCauseCopyWith(_GlobalCause value, $Res Function(_GlobalCause) _then) = __$GlobalCauseCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, DateTime? archivedAt
});




}
/// @nodoc
class __$GlobalCauseCopyWithImpl<$Res>
    implements _$GlobalCauseCopyWith<$Res> {
  __$GlobalCauseCopyWithImpl(this._self, this._then);

  final _GlobalCause _self;
  final $Res Function(_GlobalCause) _then;

/// Create a copy of GlobalCause
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? archivedAt = freezed,}) {
  return _then(_GlobalCause(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
