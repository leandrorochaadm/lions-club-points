// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Activity {

 String get id; String get clubId; String get activityTypeId; String get typeName; String get name;/// Data em que a participação aconteceu. Pode ser retroativa: as
/// participações são lançadas a partir das atas.
 DateTime get date;/// Valor da participação, copiado do tipo no lançamento — **não digitado**.
/// Quem define os pontos é o tipo de participação; ver [pointsFromType].
/// Alterar o valor padrão do tipo **não** reescreve o que já foi lançado.
 int get points; DateTime? get canceledAt;/// Observação: o que aconteceu, onde, com que impacto.
///
/// É o que transforma uma linha de pontos em prestação de contas no extrato.
/// Era campo obrigatório do lançamento avulso e opcional em nada; hoje é
/// opcional e vale para qualquer participação — **de todos** os presentes,
/// não de um, porque é a participação que é descrita, não a pessoa.
 String? get note;/// Causa global do Lions a que a participação se aplica, quando se aplica.
///
/// Nula na maioria: reunião ordinária não serve causa nenhuma.
 String? get globalCauseId;/// Nome da causa, já resolvido pela consulta.
///
/// Vem junto para o extrato e a lista não precisarem de uma segunda leitura
/// por linha. A tela **não** decide o rótulo a partir do id.
 String? get globalCauseName;/// Quantos associados tiveram presença marcada. Usado no aviso de
/// cancelamento e na lista de participações.
 int get attendanceCount;
/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityCopyWith<Activity> get copyWith => _$ActivityCopyWithImpl<Activity>(this as Activity, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Activity&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.activityTypeId, activityTypeId) || other.activityTypeId == activityTypeId)&&(identical(other.typeName, typeName) || other.typeName == typeName)&&(identical(other.name, name) || other.name == name)&&(identical(other.date, date) || other.date == date)&&(identical(other.points, points) || other.points == points)&&(identical(other.canceledAt, canceledAt) || other.canceledAt == canceledAt)&&(identical(other.note, note) || other.note == note)&&(identical(other.globalCauseId, globalCauseId) || other.globalCauseId == globalCauseId)&&(identical(other.globalCauseName, globalCauseName) || other.globalCauseName == globalCauseName)&&(identical(other.attendanceCount, attendanceCount) || other.attendanceCount == attendanceCount));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,activityTypeId,typeName,name,date,points,canceledAt,note,globalCauseId,globalCauseName,attendanceCount);

@override
String toString() {
  return 'Activity(id: $id, clubId: $clubId, activityTypeId: $activityTypeId, typeName: $typeName, name: $name, date: $date, points: $points, canceledAt: $canceledAt, note: $note, globalCauseId: $globalCauseId, globalCauseName: $globalCauseName, attendanceCount: $attendanceCount)';
}


}

/// @nodoc
abstract mixin class $ActivityCopyWith<$Res>  {
  factory $ActivityCopyWith(Activity value, $Res Function(Activity) _then) = _$ActivityCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String activityTypeId, String typeName, String name, DateTime date, int points, DateTime? canceledAt, String? note, String? globalCauseId, String? globalCauseName, int attendanceCount
});




}
/// @nodoc
class _$ActivityCopyWithImpl<$Res>
    implements $ActivityCopyWith<$Res> {
  _$ActivityCopyWithImpl(this._self, this._then);

  final Activity _self;
  final $Res Function(Activity) _then;

/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? activityTypeId = null,Object? typeName = null,Object? name = null,Object? date = null,Object? points = null,Object? canceledAt = freezed,Object? note = freezed,Object? globalCauseId = freezed,Object? globalCauseName = freezed,Object? attendanceCount = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,activityTypeId: null == activityTypeId ? _self.activityTypeId : activityTypeId // ignore: cast_nullable_to_non_nullable
as String,typeName: null == typeName ? _self.typeName : typeName // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,canceledAt: freezed == canceledAt ? _self.canceledAt : canceledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,globalCauseId: freezed == globalCauseId ? _self.globalCauseId : globalCauseId // ignore: cast_nullable_to_non_nullable
as String?,globalCauseName: freezed == globalCauseName ? _self.globalCauseName : globalCauseName // ignore: cast_nullable_to_non_nullable
as String?,attendanceCount: null == attendanceCount ? _self.attendanceCount : attendanceCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Activity].
extension ActivityPatterns on Activity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Activity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Activity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Activity value)  $default,){
final _that = this;
switch (_that) {
case _Activity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Activity value)?  $default,){
final _that = this;
switch (_that) {
case _Activity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String activityTypeId,  String typeName,  String name,  DateTime date,  int points,  DateTime? canceledAt,  String? note,  String? globalCauseId,  String? globalCauseName,  int attendanceCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Activity() when $default != null:
return $default(_that.id,_that.clubId,_that.activityTypeId,_that.typeName,_that.name,_that.date,_that.points,_that.canceledAt,_that.note,_that.globalCauseId,_that.globalCauseName,_that.attendanceCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String activityTypeId,  String typeName,  String name,  DateTime date,  int points,  DateTime? canceledAt,  String? note,  String? globalCauseId,  String? globalCauseName,  int attendanceCount)  $default,) {final _that = this;
switch (_that) {
case _Activity():
return $default(_that.id,_that.clubId,_that.activityTypeId,_that.typeName,_that.name,_that.date,_that.points,_that.canceledAt,_that.note,_that.globalCauseId,_that.globalCauseName,_that.attendanceCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String activityTypeId,  String typeName,  String name,  DateTime date,  int points,  DateTime? canceledAt,  String? note,  String? globalCauseId,  String? globalCauseName,  int attendanceCount)?  $default,) {final _that = this;
switch (_that) {
case _Activity() when $default != null:
return $default(_that.id,_that.clubId,_that.activityTypeId,_that.typeName,_that.name,_that.date,_that.points,_that.canceledAt,_that.note,_that.globalCauseId,_that.globalCauseName,_that.attendanceCount);case _:
  return null;

}
}

}

/// @nodoc


class _Activity extends Activity {
  const _Activity({required this.id, required this.clubId, required this.activityTypeId, required this.typeName, required this.name, required this.date, required this.points, this.canceledAt, this.note, this.globalCauseId, this.globalCauseName, this.attendanceCount = 0}): super._();
  

@override final  String id;
@override final  String clubId;
@override final  String activityTypeId;
@override final  String typeName;
@override final  String name;
/// Data em que a participação aconteceu. Pode ser retroativa: as
/// participações são lançadas a partir das atas.
@override final  DateTime date;
/// Valor da participação, copiado do tipo no lançamento — **não digitado**.
/// Quem define os pontos é o tipo de participação; ver [pointsFromType].
/// Alterar o valor padrão do tipo **não** reescreve o que já foi lançado.
@override final  int points;
@override final  DateTime? canceledAt;
/// Observação: o que aconteceu, onde, com que impacto.
///
/// É o que transforma uma linha de pontos em prestação de contas no extrato.
/// Era campo obrigatório do lançamento avulso e opcional em nada; hoje é
/// opcional e vale para qualquer participação — **de todos** os presentes,
/// não de um, porque é a participação que é descrita, não a pessoa.
@override final  String? note;
/// Causa global do Lions a que a participação se aplica, quando se aplica.
///
/// Nula na maioria: reunião ordinária não serve causa nenhuma.
@override final  String? globalCauseId;
/// Nome da causa, já resolvido pela consulta.
///
/// Vem junto para o extrato e a lista não precisarem de uma segunda leitura
/// por linha. A tela **não** decide o rótulo a partir do id.
@override final  String? globalCauseName;
/// Quantos associados tiveram presença marcada. Usado no aviso de
/// cancelamento e na lista de participações.
@override@JsonKey() final  int attendanceCount;

/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityCopyWith<_Activity> get copyWith => __$ActivityCopyWithImpl<_Activity>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Activity&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.activityTypeId, activityTypeId) || other.activityTypeId == activityTypeId)&&(identical(other.typeName, typeName) || other.typeName == typeName)&&(identical(other.name, name) || other.name == name)&&(identical(other.date, date) || other.date == date)&&(identical(other.points, points) || other.points == points)&&(identical(other.canceledAt, canceledAt) || other.canceledAt == canceledAt)&&(identical(other.note, note) || other.note == note)&&(identical(other.globalCauseId, globalCauseId) || other.globalCauseId == globalCauseId)&&(identical(other.globalCauseName, globalCauseName) || other.globalCauseName == globalCauseName)&&(identical(other.attendanceCount, attendanceCount) || other.attendanceCount == attendanceCount));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,activityTypeId,typeName,name,date,points,canceledAt,note,globalCauseId,globalCauseName,attendanceCount);

@override
String toString() {
  return 'Activity(id: $id, clubId: $clubId, activityTypeId: $activityTypeId, typeName: $typeName, name: $name, date: $date, points: $points, canceledAt: $canceledAt, note: $note, globalCauseId: $globalCauseId, globalCauseName: $globalCauseName, attendanceCount: $attendanceCount)';
}


}

/// @nodoc
abstract mixin class _$ActivityCopyWith<$Res> implements $ActivityCopyWith<$Res> {
  factory _$ActivityCopyWith(_Activity value, $Res Function(_Activity) _then) = __$ActivityCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String activityTypeId, String typeName, String name, DateTime date, int points, DateTime? canceledAt, String? note, String? globalCauseId, String? globalCauseName, int attendanceCount
});




}
/// @nodoc
class __$ActivityCopyWithImpl<$Res>
    implements _$ActivityCopyWith<$Res> {
  __$ActivityCopyWithImpl(this._self, this._then);

  final _Activity _self;
  final $Res Function(_Activity) _then;

/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? activityTypeId = null,Object? typeName = null,Object? name = null,Object? date = null,Object? points = null,Object? canceledAt = freezed,Object? note = freezed,Object? globalCauseId = freezed,Object? globalCauseName = freezed,Object? attendanceCount = null,}) {
  return _then(_Activity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,activityTypeId: null == activityTypeId ? _self.activityTypeId : activityTypeId // ignore: cast_nullable_to_non_nullable
as String,typeName: null == typeName ? _self.typeName : typeName // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,canceledAt: freezed == canceledAt ? _self.canceledAt : canceledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,globalCauseId: freezed == globalCauseId ? _self.globalCauseId : globalCauseId // ignore: cast_nullable_to_non_nullable
as String?,globalCauseName: freezed == globalCauseName ? _self.globalCauseName : globalCauseName // ignore: cast_nullable_to_non_nullable
as String?,attendanceCount: null == attendanceCount ? _self.attendanceCount : attendanceCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
