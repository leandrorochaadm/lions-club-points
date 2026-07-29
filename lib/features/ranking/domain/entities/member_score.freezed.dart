// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'member_score.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemberScore {

 String get memberId; String get fullName;/// Soma das presenças em atividades não canceladas e dos lançamentos
/// avulsos. Zero é um valor legítimo: quem não pontuou aparece no ranking.
 int get points;/// Cada presença **ou** lançamento avulso conta uma participação. É o
/// primeiro critério de desempate.
 int get participations;
/// Create a copy of MemberScore
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemberScoreCopyWith<MemberScore> get copyWith => _$MemberScoreCopyWithImpl<MemberScore>(this as MemberScore, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemberScore&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.points, points) || other.points == points)&&(identical(other.participations, participations) || other.participations == participations));
}


@override
int get hashCode => Object.hash(runtimeType,memberId,fullName,points,participations);

@override
String toString() {
  return 'MemberScore(memberId: $memberId, fullName: $fullName, points: $points, participations: $participations)';
}


}

/// @nodoc
abstract mixin class $MemberScoreCopyWith<$Res>  {
  factory $MemberScoreCopyWith(MemberScore value, $Res Function(MemberScore) _then) = _$MemberScoreCopyWithImpl;
@useResult
$Res call({
 String memberId, String fullName, int points, int participations
});




}
/// @nodoc
class _$MemberScoreCopyWithImpl<$Res>
    implements $MemberScoreCopyWith<$Res> {
  _$MemberScoreCopyWithImpl(this._self, this._then);

  final MemberScore _self;
  final $Res Function(MemberScore) _then;

/// Create a copy of MemberScore
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? fullName = null,Object? points = null,Object? participations = null,}) {
  return _then(_self.copyWith(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,participations: null == participations ? _self.participations : participations // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [MemberScore].
extension MemberScorePatterns on MemberScore {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MemberScore value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MemberScore() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MemberScore value)  $default,){
final _that = this;
switch (_that) {
case _MemberScore():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MemberScore value)?  $default,){
final _that = this;
switch (_that) {
case _MemberScore() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String memberId,  String fullName,  int points,  int participations)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MemberScore() when $default != null:
return $default(_that.memberId,_that.fullName,_that.points,_that.participations);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String memberId,  String fullName,  int points,  int participations)  $default,) {final _that = this;
switch (_that) {
case _MemberScore():
return $default(_that.memberId,_that.fullName,_that.points,_that.participations);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String memberId,  String fullName,  int points,  int participations)?  $default,) {final _that = this;
switch (_that) {
case _MemberScore() when $default != null:
return $default(_that.memberId,_that.fullName,_that.points,_that.participations);case _:
  return null;

}
}

}

/// @nodoc


class _MemberScore extends MemberScore {
  const _MemberScore({required this.memberId, required this.fullName, required this.points, required this.participations}): super._();
  

@override final  String memberId;
@override final  String fullName;
/// Soma das presenças em atividades não canceladas e dos lançamentos
/// avulsos. Zero é um valor legítimo: quem não pontuou aparece no ranking.
@override final  int points;
/// Cada presença **ou** lançamento avulso conta uma participação. É o
/// primeiro critério de desempate.
@override final  int participations;

/// Create a copy of MemberScore
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MemberScoreCopyWith<_MemberScore> get copyWith => __$MemberScoreCopyWithImpl<_MemberScore>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MemberScore&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.points, points) || other.points == points)&&(identical(other.participations, participations) || other.participations == participations));
}


@override
int get hashCode => Object.hash(runtimeType,memberId,fullName,points,participations);

@override
String toString() {
  return 'MemberScore(memberId: $memberId, fullName: $fullName, points: $points, participations: $participations)';
}


}

/// @nodoc
abstract mixin class _$MemberScoreCopyWith<$Res> implements $MemberScoreCopyWith<$Res> {
  factory _$MemberScoreCopyWith(_MemberScore value, $Res Function(_MemberScore) _then) = __$MemberScoreCopyWithImpl;
@override @useResult
$Res call({
 String memberId, String fullName, int points, int participations
});




}
/// @nodoc
class __$MemberScoreCopyWithImpl<$Res>
    implements _$MemberScoreCopyWith<$Res> {
  __$MemberScoreCopyWithImpl(this._self, this._then);

  final _MemberScore _self;
  final $Res Function(_MemberScore) _then;

/// Create a copy of MemberScore
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? fullName = null,Object? points = null,Object? participations = null,}) {
  return _then(_MemberScore(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,participations: null == participations ? _self.participations : participations // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
