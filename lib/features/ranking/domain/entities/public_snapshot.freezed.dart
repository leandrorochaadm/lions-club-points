// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PublicClubSnapshot {

 String get clubId; String get name; PointsTable get pointsTable; List<LionsYear> get years;
/// Create a copy of PublicClubSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicClubSnapshotCopyWith<PublicClubSnapshot> get copyWith => _$PublicClubSnapshotCopyWithImpl<PublicClubSnapshot>(this as PublicClubSnapshot, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicClubSnapshot&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.name, name) || other.name == name)&&(identical(other.pointsTable, pointsTable) || other.pointsTable == pointsTable)&&const DeepCollectionEquality().equals(other.years, years));
}


@override
int get hashCode => Object.hash(runtimeType,clubId,name,pointsTable,const DeepCollectionEquality().hash(years));

@override
String toString() {
  return 'PublicClubSnapshot(clubId: $clubId, name: $name, pointsTable: $pointsTable, years: $years)';
}


}

/// @nodoc
abstract mixin class $PublicClubSnapshotCopyWith<$Res>  {
  factory $PublicClubSnapshotCopyWith(PublicClubSnapshot value, $Res Function(PublicClubSnapshot) _then) = _$PublicClubSnapshotCopyWithImpl;
@useResult
$Res call({
 String clubId, String name, PointsTable pointsTable, List<LionsYear> years
});


$PointsTableCopyWith<$Res> get pointsTable;

}
/// @nodoc
class _$PublicClubSnapshotCopyWithImpl<$Res>
    implements $PublicClubSnapshotCopyWith<$Res> {
  _$PublicClubSnapshotCopyWithImpl(this._self, this._then);

  final PublicClubSnapshot _self;
  final $Res Function(PublicClubSnapshot) _then;

/// Create a copy of PublicClubSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clubId = null,Object? name = null,Object? pointsTable = null,Object? years = null,}) {
  return _then(_self.copyWith(
clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,pointsTable: null == pointsTable ? _self.pointsTable : pointsTable // ignore: cast_nullable_to_non_nullable
as PointsTable,years: null == years ? _self.years : years // ignore: cast_nullable_to_non_nullable
as List<LionsYear>,
  ));
}
/// Create a copy of PublicClubSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PointsTableCopyWith<$Res> get pointsTable {
  
  return $PointsTableCopyWith<$Res>(_self.pointsTable, (value) {
    return _then(_self.copyWith(pointsTable: value));
  });
}
}


/// Adds pattern-matching-related methods to [PublicClubSnapshot].
extension PublicClubSnapshotPatterns on PublicClubSnapshot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PublicClubSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PublicClubSnapshot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PublicClubSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _PublicClubSnapshot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PublicClubSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _PublicClubSnapshot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String clubId,  String name,  PointsTable pointsTable,  List<LionsYear> years)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PublicClubSnapshot() when $default != null:
return $default(_that.clubId,_that.name,_that.pointsTable,_that.years);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String clubId,  String name,  PointsTable pointsTable,  List<LionsYear> years)  $default,) {final _that = this;
switch (_that) {
case _PublicClubSnapshot():
return $default(_that.clubId,_that.name,_that.pointsTable,_that.years);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String clubId,  String name,  PointsTable pointsTable,  List<LionsYear> years)?  $default,) {final _that = this;
switch (_that) {
case _PublicClubSnapshot() when $default != null:
return $default(_that.clubId,_that.name,_that.pointsTable,_that.years);case _:
  return null;

}
}

}

/// @nodoc


class _PublicClubSnapshot implements PublicClubSnapshot {
  const _PublicClubSnapshot({required this.clubId, required this.name, required this.pointsTable, required final  List<LionsYear> years}): _years = years;
  

@override final  String clubId;
@override final  String name;
@override final  PointsTable pointsTable;
 final  List<LionsYear> _years;
@override List<LionsYear> get years {
  if (_years is EqualUnmodifiableListView) return _years;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_years);
}


/// Create a copy of PublicClubSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PublicClubSnapshotCopyWith<_PublicClubSnapshot> get copyWith => __$PublicClubSnapshotCopyWithImpl<_PublicClubSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PublicClubSnapshot&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.name, name) || other.name == name)&&(identical(other.pointsTable, pointsTable) || other.pointsTable == pointsTable)&&const DeepCollectionEquality().equals(other._years, _years));
}


@override
int get hashCode => Object.hash(runtimeType,clubId,name,pointsTable,const DeepCollectionEquality().hash(_years));

@override
String toString() {
  return 'PublicClubSnapshot(clubId: $clubId, name: $name, pointsTable: $pointsTable, years: $years)';
}


}

/// @nodoc
abstract mixin class _$PublicClubSnapshotCopyWith<$Res> implements $PublicClubSnapshotCopyWith<$Res> {
  factory _$PublicClubSnapshotCopyWith(_PublicClubSnapshot value, $Res Function(_PublicClubSnapshot) _then) = __$PublicClubSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String clubId, String name, PointsTable pointsTable, List<LionsYear> years
});


@override $PointsTableCopyWith<$Res> get pointsTable;

}
/// @nodoc
class __$PublicClubSnapshotCopyWithImpl<$Res>
    implements _$PublicClubSnapshotCopyWith<$Res> {
  __$PublicClubSnapshotCopyWithImpl(this._self, this._then);

  final _PublicClubSnapshot _self;
  final $Res Function(_PublicClubSnapshot) _then;

/// Create a copy of PublicClubSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? clubId = null,Object? name = null,Object? pointsTable = null,Object? years = null,}) {
  return _then(_PublicClubSnapshot(
clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,pointsTable: null == pointsTable ? _self.pointsTable : pointsTable // ignore: cast_nullable_to_non_nullable
as PointsTable,years: null == years ? _self._years : years // ignore: cast_nullable_to_non_nullable
as List<LionsYear>,
  ));
}

/// Create a copy of PublicClubSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PointsTableCopyWith<$Res> get pointsTable {
  
  return $PointsTableCopyWith<$Res>(_self.pointsTable, (value) {
    return _then(_self.copyWith(pointsTable: value));
  });
}
}

/// @nodoc
mixin _$PublicYearSnapshot {

 String get clubId; LionsYear get year; YearStatus get status; List<MemberScore> get scores;/// Mapa `memberId → Statement`; o conteúdo (só quem está em [scores]) é
/// decidido pelo `PublishPublicSnapshot`.
 Map<String, Statement> get statements;
/// Create a copy of PublicYearSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicYearSnapshotCopyWith<PublicYearSnapshot> get copyWith => _$PublicYearSnapshotCopyWithImpl<PublicYearSnapshot>(this as PublicYearSnapshot, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicYearSnapshot&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.year, year) || other.year == year)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.scores, scores)&&const DeepCollectionEquality().equals(other.statements, statements));
}


@override
int get hashCode => Object.hash(runtimeType,clubId,year,status,const DeepCollectionEquality().hash(scores),const DeepCollectionEquality().hash(statements));

@override
String toString() {
  return 'PublicYearSnapshot(clubId: $clubId, year: $year, status: $status, scores: $scores, statements: $statements)';
}


}

/// @nodoc
abstract mixin class $PublicYearSnapshotCopyWith<$Res>  {
  factory $PublicYearSnapshotCopyWith(PublicYearSnapshot value, $Res Function(PublicYearSnapshot) _then) = _$PublicYearSnapshotCopyWithImpl;
@useResult
$Res call({
 String clubId, LionsYear year, YearStatus status, List<MemberScore> scores, Map<String, Statement> statements
});


$YearStatusCopyWith<$Res> get status;

}
/// @nodoc
class _$PublicYearSnapshotCopyWithImpl<$Res>
    implements $PublicYearSnapshotCopyWith<$Res> {
  _$PublicYearSnapshotCopyWithImpl(this._self, this._then);

  final PublicYearSnapshot _self;
  final $Res Function(PublicYearSnapshot) _then;

/// Create a copy of PublicYearSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clubId = null,Object? year = null,Object? status = null,Object? scores = null,Object? statements = null,}) {
  return _then(_self.copyWith(
clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as YearStatus,scores: null == scores ? _self.scores : scores // ignore: cast_nullable_to_non_nullable
as List<MemberScore>,statements: null == statements ? _self.statements : statements // ignore: cast_nullable_to_non_nullable
as Map<String, Statement>,
  ));
}
/// Create a copy of PublicYearSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YearStatusCopyWith<$Res> get status {
  
  return $YearStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}
}


/// Adds pattern-matching-related methods to [PublicYearSnapshot].
extension PublicYearSnapshotPatterns on PublicYearSnapshot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PublicYearSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PublicYearSnapshot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PublicYearSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _PublicYearSnapshot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PublicYearSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _PublicYearSnapshot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String clubId,  LionsYear year,  YearStatus status,  List<MemberScore> scores,  Map<String, Statement> statements)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PublicYearSnapshot() when $default != null:
return $default(_that.clubId,_that.year,_that.status,_that.scores,_that.statements);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String clubId,  LionsYear year,  YearStatus status,  List<MemberScore> scores,  Map<String, Statement> statements)  $default,) {final _that = this;
switch (_that) {
case _PublicYearSnapshot():
return $default(_that.clubId,_that.year,_that.status,_that.scores,_that.statements);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String clubId,  LionsYear year,  YearStatus status,  List<MemberScore> scores,  Map<String, Statement> statements)?  $default,) {final _that = this;
switch (_that) {
case _PublicYearSnapshot() when $default != null:
return $default(_that.clubId,_that.year,_that.status,_that.scores,_that.statements);case _:
  return null;

}
}

}

/// @nodoc


class _PublicYearSnapshot implements PublicYearSnapshot {
  const _PublicYearSnapshot({required this.clubId, required this.year, required this.status, required final  List<MemberScore> scores, required final  Map<String, Statement> statements}): _scores = scores,_statements = statements;
  

@override final  String clubId;
@override final  LionsYear year;
@override final  YearStatus status;
 final  List<MemberScore> _scores;
@override List<MemberScore> get scores {
  if (_scores is EqualUnmodifiableListView) return _scores;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_scores);
}

/// Mapa `memberId → Statement`; o conteúdo (só quem está em [scores]) é
/// decidido pelo `PublishPublicSnapshot`.
 final  Map<String, Statement> _statements;
/// Mapa `memberId → Statement`; o conteúdo (só quem está em [scores]) é
/// decidido pelo `PublishPublicSnapshot`.
@override Map<String, Statement> get statements {
  if (_statements is EqualUnmodifiableMapView) return _statements;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_statements);
}


/// Create a copy of PublicYearSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PublicYearSnapshotCopyWith<_PublicYearSnapshot> get copyWith => __$PublicYearSnapshotCopyWithImpl<_PublicYearSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PublicYearSnapshot&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.year, year) || other.year == year)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._scores, _scores)&&const DeepCollectionEquality().equals(other._statements, _statements));
}


@override
int get hashCode => Object.hash(runtimeType,clubId,year,status,const DeepCollectionEquality().hash(_scores),const DeepCollectionEquality().hash(_statements));

@override
String toString() {
  return 'PublicYearSnapshot(clubId: $clubId, year: $year, status: $status, scores: $scores, statements: $statements)';
}


}

/// @nodoc
abstract mixin class _$PublicYearSnapshotCopyWith<$Res> implements $PublicYearSnapshotCopyWith<$Res> {
  factory _$PublicYearSnapshotCopyWith(_PublicYearSnapshot value, $Res Function(_PublicYearSnapshot) _then) = __$PublicYearSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String clubId, LionsYear year, YearStatus status, List<MemberScore> scores, Map<String, Statement> statements
});


@override $YearStatusCopyWith<$Res> get status;

}
/// @nodoc
class __$PublicYearSnapshotCopyWithImpl<$Res>
    implements _$PublicYearSnapshotCopyWith<$Res> {
  __$PublicYearSnapshotCopyWithImpl(this._self, this._then);

  final _PublicYearSnapshot _self;
  final $Res Function(_PublicYearSnapshot) _then;

/// Create a copy of PublicYearSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? clubId = null,Object? year = null,Object? status = null,Object? scores = null,Object? statements = null,}) {
  return _then(_PublicYearSnapshot(
clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as YearStatus,scores: null == scores ? _self._scores : scores // ignore: cast_nullable_to_non_nullable
as List<MemberScore>,statements: null == statements ? _self._statements : statements // ignore: cast_nullable_to_non_nullable
as Map<String, Statement>,
  ));
}

/// Create a copy of PublicYearSnapshot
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
