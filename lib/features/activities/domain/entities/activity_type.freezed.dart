// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity_type.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ActivityType {

 String get id; String get clubId; String get name; int get defaultPoints;/// Frase curta que explica o tipo a quem não o cadastrou.
///
/// Aparece na tabela de pontos **pública** e abaixo do dropdown no
/// formulário: é texto para o associado, não nota interna do secretário.
 String? get description;/// Preenchido quando o tipo deixa de ser oferecido.
///
/// Não existe exclusão: as participações passadas mantêm o tipo que tinham,
/// e o tipo apenas some dos lançamentos novos.
 DateTime? get archivedAt;/// Conta na sequência: a participação deste tipo entra na Sequência de
/// reuniões. Só a Diretoria do Clube troca a marca.
 bool get countsForStreak;
/// Create a copy of ActivityType
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityTypeCopyWith<ActivityType> get copyWith => _$ActivityTypeCopyWithImpl<ActivityType>(this as ActivityType, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityType&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.name, name) || other.name == name)&&(identical(other.defaultPoints, defaultPoints) || other.defaultPoints == defaultPoints)&&(identical(other.description, description) || other.description == description)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt)&&(identical(other.countsForStreak, countsForStreak) || other.countsForStreak == countsForStreak));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,name,defaultPoints,description,archivedAt,countsForStreak);

@override
String toString() {
  return 'ActivityType(id: $id, clubId: $clubId, name: $name, defaultPoints: $defaultPoints, description: $description, archivedAt: $archivedAt, countsForStreak: $countsForStreak)';
}


}

/// @nodoc
abstract mixin class $ActivityTypeCopyWith<$Res>  {
  factory $ActivityTypeCopyWith(ActivityType value, $Res Function(ActivityType) _then) = _$ActivityTypeCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String name, int defaultPoints, String? description, DateTime? archivedAt, bool countsForStreak
});




}
/// @nodoc
class _$ActivityTypeCopyWithImpl<$Res>
    implements $ActivityTypeCopyWith<$Res> {
  _$ActivityTypeCopyWithImpl(this._self, this._then);

  final ActivityType _self;
  final $Res Function(ActivityType) _then;

/// Create a copy of ActivityType
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? name = null,Object? defaultPoints = null,Object? description = freezed,Object? archivedAt = freezed,Object? countsForStreak = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,defaultPoints: null == defaultPoints ? _self.defaultPoints : defaultPoints // ignore: cast_nullable_to_non_nullable
as int,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,countsForStreak: null == countsForStreak ? _self.countsForStreak : countsForStreak // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityType].
extension ActivityTypePatterns on ActivityType {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivityType value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivityType() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivityType value)  $default,){
final _that = this;
switch (_that) {
case _ActivityType():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivityType value)?  $default,){
final _that = this;
switch (_that) {
case _ActivityType() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String name,  int defaultPoints,  String? description,  DateTime? archivedAt,  bool countsForStreak)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivityType() when $default != null:
return $default(_that.id,_that.clubId,_that.name,_that.defaultPoints,_that.description,_that.archivedAt,_that.countsForStreak);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String name,  int defaultPoints,  String? description,  DateTime? archivedAt,  bool countsForStreak)  $default,) {final _that = this;
switch (_that) {
case _ActivityType():
return $default(_that.id,_that.clubId,_that.name,_that.defaultPoints,_that.description,_that.archivedAt,_that.countsForStreak);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String name,  int defaultPoints,  String? description,  DateTime? archivedAt,  bool countsForStreak)?  $default,) {final _that = this;
switch (_that) {
case _ActivityType() when $default != null:
return $default(_that.id,_that.clubId,_that.name,_that.defaultPoints,_that.description,_that.archivedAt,_that.countsForStreak);case _:
  return null;

}
}

}

/// @nodoc


class _ActivityType extends ActivityType {
  const _ActivityType({required this.id, required this.clubId, required this.name, required this.defaultPoints, this.description, this.archivedAt, this.countsForStreak = false}): super._();
  

@override final  String id;
@override final  String clubId;
@override final  String name;
@override final  int defaultPoints;
/// Frase curta que explica o tipo a quem não o cadastrou.
///
/// Aparece na tabela de pontos **pública** e abaixo do dropdown no
/// formulário: é texto para o associado, não nota interna do secretário.
@override final  String? description;
/// Preenchido quando o tipo deixa de ser oferecido.
///
/// Não existe exclusão: as participações passadas mantêm o tipo que tinham,
/// e o tipo apenas some dos lançamentos novos.
@override final  DateTime? archivedAt;
/// Conta na sequência: a participação deste tipo entra na Sequência de
/// reuniões. Só a Diretoria do Clube troca a marca.
@override@JsonKey() final  bool countsForStreak;

/// Create a copy of ActivityType
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityTypeCopyWith<_ActivityType> get copyWith => __$ActivityTypeCopyWithImpl<_ActivityType>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivityType&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.name, name) || other.name == name)&&(identical(other.defaultPoints, defaultPoints) || other.defaultPoints == defaultPoints)&&(identical(other.description, description) || other.description == description)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt)&&(identical(other.countsForStreak, countsForStreak) || other.countsForStreak == countsForStreak));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,name,defaultPoints,description,archivedAt,countsForStreak);

@override
String toString() {
  return 'ActivityType(id: $id, clubId: $clubId, name: $name, defaultPoints: $defaultPoints, description: $description, archivedAt: $archivedAt, countsForStreak: $countsForStreak)';
}


}

/// @nodoc
abstract mixin class _$ActivityTypeCopyWith<$Res> implements $ActivityTypeCopyWith<$Res> {
  factory _$ActivityTypeCopyWith(_ActivityType value, $Res Function(_ActivityType) _then) = __$ActivityTypeCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String name, int defaultPoints, String? description, DateTime? archivedAt, bool countsForStreak
});




}
/// @nodoc
class __$ActivityTypeCopyWithImpl<$Res>
    implements _$ActivityTypeCopyWith<$Res> {
  __$ActivityTypeCopyWithImpl(this._self, this._then);

  final _ActivityType _self;
  final $Res Function(_ActivityType) _then;

/// Create a copy of ActivityType
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? name = null,Object? defaultPoints = null,Object? description = freezed,Object? archivedAt = freezed,Object? countsForStreak = null,}) {
  return _then(_ActivityType(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,defaultPoints: null == defaultPoints ? _self.defaultPoints : defaultPoints // ignore: cast_nullable_to_non_nullable
as int,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,countsForStreak: null == countsForStreak ? _self.countsForStreak : countsForStreak // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
