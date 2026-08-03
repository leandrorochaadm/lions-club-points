// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ranking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RankingEntry {

 String get memberId; String get fullName; int get points; int get participations;/// Posição exibida. **Não é o índice da linha**: empatados compartilham a
/// mesma posição e a seguinte pula (1º, 1º, 3º).
 int get position;
/// Create a copy of RankingEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RankingEntryCopyWith<RankingEntry> get copyWith => _$RankingEntryCopyWithImpl<RankingEntry>(this as RankingEntry, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RankingEntry&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.points, points) || other.points == points)&&(identical(other.participations, participations) || other.participations == participations)&&(identical(other.position, position) || other.position == position));
}


@override
int get hashCode => Object.hash(runtimeType,memberId,fullName,points,participations,position);

@override
String toString() {
  return 'RankingEntry(memberId: $memberId, fullName: $fullName, points: $points, participations: $participations, position: $position)';
}


}

/// @nodoc
abstract mixin class $RankingEntryCopyWith<$Res>  {
  factory $RankingEntryCopyWith(RankingEntry value, $Res Function(RankingEntry) _then) = _$RankingEntryCopyWithImpl;
@useResult
$Res call({
 String memberId, String fullName, int points, int participations, int position
});




}
/// @nodoc
class _$RankingEntryCopyWithImpl<$Res>
    implements $RankingEntryCopyWith<$Res> {
  _$RankingEntryCopyWithImpl(this._self, this._then);

  final RankingEntry _self;
  final $Res Function(RankingEntry) _then;

/// Create a copy of RankingEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? fullName = null,Object? points = null,Object? participations = null,Object? position = null,}) {
  return _then(_self.copyWith(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,participations: null == participations ? _self.participations : participations // ignore: cast_nullable_to_non_nullable
as int,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RankingEntry].
extension RankingEntryPatterns on RankingEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RankingEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RankingEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RankingEntry value)  $default,){
final _that = this;
switch (_that) {
case _RankingEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RankingEntry value)?  $default,){
final _that = this;
switch (_that) {
case _RankingEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String memberId,  String fullName,  int points,  int participations,  int position)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RankingEntry() when $default != null:
return $default(_that.memberId,_that.fullName,_that.points,_that.participations,_that.position);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String memberId,  String fullName,  int points,  int participations,  int position)  $default,) {final _that = this;
switch (_that) {
case _RankingEntry():
return $default(_that.memberId,_that.fullName,_that.points,_that.participations,_that.position);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String memberId,  String fullName,  int points,  int participations,  int position)?  $default,) {final _that = this;
switch (_that) {
case _RankingEntry() when $default != null:
return $default(_that.memberId,_that.fullName,_that.points,_that.participations,_that.position);case _:
  return null;

}
}

}

/// @nodoc


class _RankingEntry extends RankingEntry {
  const _RankingEntry({required this.memberId, required this.fullName, required this.points, required this.participations, required this.position}): super._();
  

@override final  String memberId;
@override final  String fullName;
@override final  int points;
@override final  int participations;
/// Posição exibida. **Não é o índice da linha**: empatados compartilham a
/// mesma posição e a seguinte pula (1º, 1º, 3º).
@override final  int position;

/// Create a copy of RankingEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RankingEntryCopyWith<_RankingEntry> get copyWith => __$RankingEntryCopyWithImpl<_RankingEntry>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RankingEntry&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.points, points) || other.points == points)&&(identical(other.participations, participations) || other.participations == participations)&&(identical(other.position, position) || other.position == position));
}


@override
int get hashCode => Object.hash(runtimeType,memberId,fullName,points,participations,position);

@override
String toString() {
  return 'RankingEntry(memberId: $memberId, fullName: $fullName, points: $points, participations: $participations, position: $position)';
}


}

/// @nodoc
abstract mixin class _$RankingEntryCopyWith<$Res> implements $RankingEntryCopyWith<$Res> {
  factory _$RankingEntryCopyWith(_RankingEntry value, $Res Function(_RankingEntry) _then) = __$RankingEntryCopyWithImpl;
@override @useResult
$Res call({
 String memberId, String fullName, int points, int participations, int position
});




}
/// @nodoc
class __$RankingEntryCopyWithImpl<$Res>
    implements _$RankingEntryCopyWith<$Res> {
  __$RankingEntryCopyWithImpl(this._self, this._then);

  final _RankingEntry _self;
  final $Res Function(_RankingEntry) _then;

/// Create a copy of RankingEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? fullName = null,Object? points = null,Object? participations = null,Object? position = null,}) {
  return _then(_RankingEntry(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,participations: null == participations ? _self.participations : participations // ignore: cast_nullable_to_non_nullable
as int,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$Ranking {

 LionsYear get year; List<RankingEntry> get entries; YearStatus get status;/// Houve alguma participação lançada neste ano leonístico.
///
/// **Não é o mesmo que [entries] vazio**, e confundir as duas coisas foi o
/// defeito que este campo corrige. Um clube com quarenta associados num
/// ano em que nada foi lançado tem quarenta linhas zeradas: [entries] está
/// cheio, e mesmo assim não há ranking nenhum para mostrar — há um aviso a
/// dar. Quem decide isso é o domínio, não a tela.
 bool get hasActivity;
/// Create a copy of Ranking
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RankingCopyWith<Ranking> get copyWith => _$RankingCopyWithImpl<Ranking>(this as Ranking, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Ranking&&(identical(other.year, year) || other.year == year)&&const DeepCollectionEquality().equals(other.entries, entries)&&(identical(other.status, status) || other.status == status)&&(identical(other.hasActivity, hasActivity) || other.hasActivity == hasActivity));
}


@override
int get hashCode => Object.hash(runtimeType,year,const DeepCollectionEquality().hash(entries),status,hasActivity);

@override
String toString() {
  return 'Ranking(year: $year, entries: $entries, status: $status, hasActivity: $hasActivity)';
}


}

/// @nodoc
abstract mixin class $RankingCopyWith<$Res>  {
  factory $RankingCopyWith(Ranking value, $Res Function(Ranking) _then) = _$RankingCopyWithImpl;
@useResult
$Res call({
 LionsYear year, List<RankingEntry> entries, YearStatus status, bool hasActivity
});


$YearStatusCopyWith<$Res> get status;

}
/// @nodoc
class _$RankingCopyWithImpl<$Res>
    implements $RankingCopyWith<$Res> {
  _$RankingCopyWithImpl(this._self, this._then);

  final Ranking _self;
  final $Res Function(Ranking) _then;

/// Create a copy of Ranking
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? year = null,Object? entries = null,Object? status = null,Object? hasActivity = null,}) {
  return _then(_self.copyWith(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<RankingEntry>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as YearStatus,hasActivity: null == hasActivity ? _self.hasActivity : hasActivity // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of Ranking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YearStatusCopyWith<$Res> get status {
  
  return $YearStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}
}


/// Adds pattern-matching-related methods to [Ranking].
extension RankingPatterns on Ranking {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Ranking value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Ranking() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Ranking value)  $default,){
final _that = this;
switch (_that) {
case _Ranking():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Ranking value)?  $default,){
final _that = this;
switch (_that) {
case _Ranking() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LionsYear year,  List<RankingEntry> entries,  YearStatus status,  bool hasActivity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Ranking() when $default != null:
return $default(_that.year,_that.entries,_that.status,_that.hasActivity);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LionsYear year,  List<RankingEntry> entries,  YearStatus status,  bool hasActivity)  $default,) {final _that = this;
switch (_that) {
case _Ranking():
return $default(_that.year,_that.entries,_that.status,_that.hasActivity);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LionsYear year,  List<RankingEntry> entries,  YearStatus status,  bool hasActivity)?  $default,) {final _that = this;
switch (_that) {
case _Ranking() when $default != null:
return $default(_that.year,_that.entries,_that.status,_that.hasActivity);case _:
  return null;

}
}

}

/// @nodoc


class _Ranking extends Ranking {
  const _Ranking({required this.year, required final  List<RankingEntry> entries, required this.status, required this.hasActivity}): _entries = entries,super._();
  

@override final  LionsYear year;
 final  List<RankingEntry> _entries;
@override List<RankingEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

@override final  YearStatus status;
/// Houve alguma participação lançada neste ano leonístico.
///
/// **Não é o mesmo que [entries] vazio**, e confundir as duas coisas foi o
/// defeito que este campo corrige. Um clube com quarenta associados num
/// ano em que nada foi lançado tem quarenta linhas zeradas: [entries] está
/// cheio, e mesmo assim não há ranking nenhum para mostrar — há um aviso a
/// dar. Quem decide isso é o domínio, não a tela.
@override final  bool hasActivity;

/// Create a copy of Ranking
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RankingCopyWith<_Ranking> get copyWith => __$RankingCopyWithImpl<_Ranking>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Ranking&&(identical(other.year, year) || other.year == year)&&const DeepCollectionEquality().equals(other._entries, _entries)&&(identical(other.status, status) || other.status == status)&&(identical(other.hasActivity, hasActivity) || other.hasActivity == hasActivity));
}


@override
int get hashCode => Object.hash(runtimeType,year,const DeepCollectionEquality().hash(_entries),status,hasActivity);

@override
String toString() {
  return 'Ranking(year: $year, entries: $entries, status: $status, hasActivity: $hasActivity)';
}


}

/// @nodoc
abstract mixin class _$RankingCopyWith<$Res> implements $RankingCopyWith<$Res> {
  factory _$RankingCopyWith(_Ranking value, $Res Function(_Ranking) _then) = __$RankingCopyWithImpl;
@override @useResult
$Res call({
 LionsYear year, List<RankingEntry> entries, YearStatus status, bool hasActivity
});


@override $YearStatusCopyWith<$Res> get status;

}
/// @nodoc
class __$RankingCopyWithImpl<$Res>
    implements _$RankingCopyWith<$Res> {
  __$RankingCopyWithImpl(this._self, this._then);

  final _Ranking _self;
  final $Res Function(_Ranking) _then;

/// Create a copy of Ranking
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? year = null,Object? entries = null,Object? status = null,Object? hasActivity = null,}) {
  return _then(_Ranking(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<RankingEntry>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as YearStatus,hasActivity: null == hasActivity ? _self.hasActivity : hasActivity // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of Ranking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YearStatusCopyWith<$Res> get status {
  
  return $YearStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}
}

// dart format on
