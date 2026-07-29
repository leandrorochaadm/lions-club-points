// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'statement.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StatementEntry {

 DateTime get date; ParticipationKind get kind;/// Nome da atividade, ou motivo do lançamento avulso.
 String get label; int get points;/// Observação — existe só no lançamento avulso, onde é obrigatória.
 String? get note;
/// Create a copy of StatementEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StatementEntryCopyWith<StatementEntry> get copyWith => _$StatementEntryCopyWithImpl<StatementEntry>(this as StatementEntry, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StatementEntry&&(identical(other.date, date) || other.date == date)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.label, label) || other.label == label)&&(identical(other.points, points) || other.points == points)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode => Object.hash(runtimeType,date,kind,label,points,note);

@override
String toString() {
  return 'StatementEntry(date: $date, kind: $kind, label: $label, points: $points, note: $note)';
}


}

/// @nodoc
abstract mixin class $StatementEntryCopyWith<$Res>  {
  factory $StatementEntryCopyWith(StatementEntry value, $Res Function(StatementEntry) _then) = _$StatementEntryCopyWithImpl;
@useResult
$Res call({
 DateTime date, ParticipationKind kind, String label, int points, String? note
});




}
/// @nodoc
class _$StatementEntryCopyWithImpl<$Res>
    implements $StatementEntryCopyWith<$Res> {
  _$StatementEntryCopyWithImpl(this._self, this._then);

  final StatementEntry _self;
  final $Res Function(StatementEntry) _then;

/// Create a copy of StatementEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? kind = null,Object? label = null,Object? points = null,Object? note = freezed,}) {
  return _then(_self.copyWith(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ParticipationKind,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StatementEntry].
extension StatementEntryPatterns on StatementEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StatementEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StatementEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StatementEntry value)  $default,){
final _that = this;
switch (_that) {
case _StatementEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StatementEntry value)?  $default,){
final _that = this;
switch (_that) {
case _StatementEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  ParticipationKind kind,  String label,  int points,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StatementEntry() when $default != null:
return $default(_that.date,_that.kind,_that.label,_that.points,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  ParticipationKind kind,  String label,  int points,  String? note)  $default,) {final _that = this;
switch (_that) {
case _StatementEntry():
return $default(_that.date,_that.kind,_that.label,_that.points,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  ParticipationKind kind,  String label,  int points,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _StatementEntry() when $default != null:
return $default(_that.date,_that.kind,_that.label,_that.points,_that.note);case _:
  return null;

}
}

}

/// @nodoc


class _StatementEntry extends StatementEntry {
  const _StatementEntry({required this.date, required this.kind, required this.label, required this.points, this.note}): super._();
  

@override final  DateTime date;
@override final  ParticipationKind kind;
/// Nome da atividade, ou motivo do lançamento avulso.
@override final  String label;
@override final  int points;
/// Observação — existe só no lançamento avulso, onde é obrigatória.
@override final  String? note;

/// Create a copy of StatementEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatementEntryCopyWith<_StatementEntry> get copyWith => __$StatementEntryCopyWithImpl<_StatementEntry>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StatementEntry&&(identical(other.date, date) || other.date == date)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.label, label) || other.label == label)&&(identical(other.points, points) || other.points == points)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode => Object.hash(runtimeType,date,kind,label,points,note);

@override
String toString() {
  return 'StatementEntry(date: $date, kind: $kind, label: $label, points: $points, note: $note)';
}


}

/// @nodoc
abstract mixin class _$StatementEntryCopyWith<$Res> implements $StatementEntryCopyWith<$Res> {
  factory _$StatementEntryCopyWith(_StatementEntry value, $Res Function(_StatementEntry) _then) = __$StatementEntryCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, ParticipationKind kind, String label, int points, String? note
});




}
/// @nodoc
class __$StatementEntryCopyWithImpl<$Res>
    implements _$StatementEntryCopyWith<$Res> {
  __$StatementEntryCopyWithImpl(this._self, this._then);

  final _StatementEntry _self;
  final $Res Function(_StatementEntry) _then;

/// Create a copy of StatementEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? kind = null,Object? label = null,Object? points = null,Object? note = freezed,}) {
  return _then(_StatementEntry(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ParticipationKind,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$Statement {

 String get memberId; String get memberName; LionsYear get year; List<StatementEntry> get entries;/// Posição no ranking do ano. `null` para quem não concorre — dirigente do
/// ano ou quem saiu do clube —, cujo extrato só é alcançável com login.
 int? get position;
/// Create a copy of Statement
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StatementCopyWith<Statement> get copyWith => _$StatementCopyWithImpl<Statement>(this as Statement, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Statement&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.year, year) || other.year == year)&&const DeepCollectionEquality().equals(other.entries, entries)&&(identical(other.position, position) || other.position == position));
}


@override
int get hashCode => Object.hash(runtimeType,memberId,memberName,year,const DeepCollectionEquality().hash(entries),position);

@override
String toString() {
  return 'Statement(memberId: $memberId, memberName: $memberName, year: $year, entries: $entries, position: $position)';
}


}

/// @nodoc
abstract mixin class $StatementCopyWith<$Res>  {
  factory $StatementCopyWith(Statement value, $Res Function(Statement) _then) = _$StatementCopyWithImpl;
@useResult
$Res call({
 String memberId, String memberName, LionsYear year, List<StatementEntry> entries, int? position
});




}
/// @nodoc
class _$StatementCopyWithImpl<$Res>
    implements $StatementCopyWith<$Res> {
  _$StatementCopyWithImpl(this._self, this._then);

  final Statement _self;
  final $Res Function(Statement) _then;

/// Create a copy of Statement
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? memberName = null,Object? year = null,Object? entries = null,Object? position = freezed,}) {
  return _then(_self.copyWith(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<StatementEntry>,position: freezed == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [Statement].
extension StatementPatterns on Statement {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Statement value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Statement() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Statement value)  $default,){
final _that = this;
switch (_that) {
case _Statement():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Statement value)?  $default,){
final _that = this;
switch (_that) {
case _Statement() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String memberId,  String memberName,  LionsYear year,  List<StatementEntry> entries,  int? position)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Statement() when $default != null:
return $default(_that.memberId,_that.memberName,_that.year,_that.entries,_that.position);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String memberId,  String memberName,  LionsYear year,  List<StatementEntry> entries,  int? position)  $default,) {final _that = this;
switch (_that) {
case _Statement():
return $default(_that.memberId,_that.memberName,_that.year,_that.entries,_that.position);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String memberId,  String memberName,  LionsYear year,  List<StatementEntry> entries,  int? position)?  $default,) {final _that = this;
switch (_that) {
case _Statement() when $default != null:
return $default(_that.memberId,_that.memberName,_that.year,_that.entries,_that.position);case _:
  return null;

}
}

}

/// @nodoc


class _Statement extends Statement {
  const _Statement({required this.memberId, required this.memberName, required this.year, required final  List<StatementEntry> entries, this.position}): _entries = entries,super._();
  

@override final  String memberId;
@override final  String memberName;
@override final  LionsYear year;
 final  List<StatementEntry> _entries;
@override List<StatementEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

/// Posição no ranking do ano. `null` para quem não concorre — dirigente do
/// ano ou quem saiu do clube —, cujo extrato só é alcançável com login.
@override final  int? position;

/// Create a copy of Statement
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StatementCopyWith<_Statement> get copyWith => __$StatementCopyWithImpl<_Statement>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Statement&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.year, year) || other.year == year)&&const DeepCollectionEquality().equals(other._entries, _entries)&&(identical(other.position, position) || other.position == position));
}


@override
int get hashCode => Object.hash(runtimeType,memberId,memberName,year,const DeepCollectionEquality().hash(_entries),position);

@override
String toString() {
  return 'Statement(memberId: $memberId, memberName: $memberName, year: $year, entries: $entries, position: $position)';
}


}

/// @nodoc
abstract mixin class _$StatementCopyWith<$Res> implements $StatementCopyWith<$Res> {
  factory _$StatementCopyWith(_Statement value, $Res Function(_Statement) _then) = __$StatementCopyWithImpl;
@override @useResult
$Res call({
 String memberId, String memberName, LionsYear year, List<StatementEntry> entries, int? position
});




}
/// @nodoc
class __$StatementCopyWithImpl<$Res>
    implements _$StatementCopyWith<$Res> {
  __$StatementCopyWithImpl(this._self, this._then);

  final _Statement _self;
  final $Res Function(_Statement) _then;

/// Create a copy of Statement
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? memberName = null,Object? year = null,Object? entries = null,Object? position = freezed,}) {
  return _then(_Statement(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as LionsYear,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<StatementEntry>,position: freezed == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
