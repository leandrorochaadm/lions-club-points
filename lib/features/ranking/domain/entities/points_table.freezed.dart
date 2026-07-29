// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'points_table.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PointsTableRow {

 String get name; int get points;
/// Create a copy of PointsTableRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PointsTableRowCopyWith<PointsTableRow> get copyWith => _$PointsTableRowCopyWithImpl<PointsTableRow>(this as PointsTableRow, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PointsTableRow&&(identical(other.name, name) || other.name == name)&&(identical(other.points, points) || other.points == points));
}


@override
int get hashCode => Object.hash(runtimeType,name,points);

@override
String toString() {
  return 'PointsTableRow(name: $name, points: $points)';
}


}

/// @nodoc
abstract mixin class $PointsTableRowCopyWith<$Res>  {
  factory $PointsTableRowCopyWith(PointsTableRow value, $Res Function(PointsTableRow) _then) = _$PointsTableRowCopyWithImpl;
@useResult
$Res call({
 String name, int points
});




}
/// @nodoc
class _$PointsTableRowCopyWithImpl<$Res>
    implements $PointsTableRowCopyWith<$Res> {
  _$PointsTableRowCopyWithImpl(this._self, this._then);

  final PointsTableRow _self;
  final $Res Function(PointsTableRow) _then;

/// Create a copy of PointsTableRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? points = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PointsTableRow].
extension PointsTableRowPatterns on PointsTableRow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PointsTableRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PointsTableRow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PointsTableRow value)  $default,){
final _that = this;
switch (_that) {
case _PointsTableRow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PointsTableRow value)?  $default,){
final _that = this;
switch (_that) {
case _PointsTableRow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int points)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PointsTableRow() when $default != null:
return $default(_that.name,_that.points);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int points)  $default,) {final _that = this;
switch (_that) {
case _PointsTableRow():
return $default(_that.name,_that.points);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int points)?  $default,) {final _that = this;
switch (_that) {
case _PointsTableRow() when $default != null:
return $default(_that.name,_that.points);case _:
  return null;

}
}

}

/// @nodoc


class _PointsTableRow extends PointsTableRow {
  const _PointsTableRow({required this.name, required this.points}): super._();
  

@override final  String name;
@override final  int points;

/// Create a copy of PointsTableRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PointsTableRowCopyWith<_PointsTableRow> get copyWith => __$PointsTableRowCopyWithImpl<_PointsTableRow>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PointsTableRow&&(identical(other.name, name) || other.name == name)&&(identical(other.points, points) || other.points == points));
}


@override
int get hashCode => Object.hash(runtimeType,name,points);

@override
String toString() {
  return 'PointsTableRow(name: $name, points: $points)';
}


}

/// @nodoc
abstract mixin class _$PointsTableRowCopyWith<$Res> implements $PointsTableRowCopyWith<$Res> {
  factory _$PointsTableRowCopyWith(_PointsTableRow value, $Res Function(_PointsTableRow) _then) = __$PointsTableRowCopyWithImpl;
@override @useResult
$Res call({
 String name, int points
});




}
/// @nodoc
class __$PointsTableRowCopyWithImpl<$Res>
    implements _$PointsTableRowCopyWith<$Res> {
  __$PointsTableRowCopyWithImpl(this._self, this._then);

  final _PointsTableRow _self;
  final $Res Function(_PointsTableRow) _then;

/// Create a copy of PointsTableRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? points = null,}) {
  return _then(_PointsTableRow(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$PointsTable {

 List<PointsTableRow> get activityTypes; List<PointsTableRow> get bonusReasons;
/// Create a copy of PointsTable
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PointsTableCopyWith<PointsTable> get copyWith => _$PointsTableCopyWithImpl<PointsTable>(this as PointsTable, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PointsTable&&const DeepCollectionEquality().equals(other.activityTypes, activityTypes)&&const DeepCollectionEquality().equals(other.bonusReasons, bonusReasons));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(activityTypes),const DeepCollectionEquality().hash(bonusReasons));

@override
String toString() {
  return 'PointsTable(activityTypes: $activityTypes, bonusReasons: $bonusReasons)';
}


}

/// @nodoc
abstract mixin class $PointsTableCopyWith<$Res>  {
  factory $PointsTableCopyWith(PointsTable value, $Res Function(PointsTable) _then) = _$PointsTableCopyWithImpl;
@useResult
$Res call({
 List<PointsTableRow> activityTypes, List<PointsTableRow> bonusReasons
});




}
/// @nodoc
class _$PointsTableCopyWithImpl<$Res>
    implements $PointsTableCopyWith<$Res> {
  _$PointsTableCopyWithImpl(this._self, this._then);

  final PointsTable _self;
  final $Res Function(PointsTable) _then;

/// Create a copy of PointsTable
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activityTypes = null,Object? bonusReasons = null,}) {
  return _then(_self.copyWith(
activityTypes: null == activityTypes ? _self.activityTypes : activityTypes // ignore: cast_nullable_to_non_nullable
as List<PointsTableRow>,bonusReasons: null == bonusReasons ? _self.bonusReasons : bonusReasons // ignore: cast_nullable_to_non_nullable
as List<PointsTableRow>,
  ));
}

}


/// Adds pattern-matching-related methods to [PointsTable].
extension PointsTablePatterns on PointsTable {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PointsTable value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PointsTable() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PointsTable value)  $default,){
final _that = this;
switch (_that) {
case _PointsTable():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PointsTable value)?  $default,){
final _that = this;
switch (_that) {
case _PointsTable() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<PointsTableRow> activityTypes,  List<PointsTableRow> bonusReasons)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PointsTable() when $default != null:
return $default(_that.activityTypes,_that.bonusReasons);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<PointsTableRow> activityTypes,  List<PointsTableRow> bonusReasons)  $default,) {final _that = this;
switch (_that) {
case _PointsTable():
return $default(_that.activityTypes,_that.bonusReasons);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<PointsTableRow> activityTypes,  List<PointsTableRow> bonusReasons)?  $default,) {final _that = this;
switch (_that) {
case _PointsTable() when $default != null:
return $default(_that.activityTypes,_that.bonusReasons);case _:
  return null;

}
}

}

/// @nodoc


class _PointsTable extends PointsTable {
  const _PointsTable({required final  List<PointsTableRow> activityTypes, required final  List<PointsTableRow> bonusReasons}): _activityTypes = activityTypes,_bonusReasons = bonusReasons,super._();
  

 final  List<PointsTableRow> _activityTypes;
@override List<PointsTableRow> get activityTypes {
  if (_activityTypes is EqualUnmodifiableListView) return _activityTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_activityTypes);
}

 final  List<PointsTableRow> _bonusReasons;
@override List<PointsTableRow> get bonusReasons {
  if (_bonusReasons is EqualUnmodifiableListView) return _bonusReasons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bonusReasons);
}


/// Create a copy of PointsTable
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PointsTableCopyWith<_PointsTable> get copyWith => __$PointsTableCopyWithImpl<_PointsTable>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PointsTable&&const DeepCollectionEquality().equals(other._activityTypes, _activityTypes)&&const DeepCollectionEquality().equals(other._bonusReasons, _bonusReasons));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_activityTypes),const DeepCollectionEquality().hash(_bonusReasons));

@override
String toString() {
  return 'PointsTable(activityTypes: $activityTypes, bonusReasons: $bonusReasons)';
}


}

/// @nodoc
abstract mixin class _$PointsTableCopyWith<$Res> implements $PointsTableCopyWith<$Res> {
  factory _$PointsTableCopyWith(_PointsTable value, $Res Function(_PointsTable) _then) = __$PointsTableCopyWithImpl;
@override @useResult
$Res call({
 List<PointsTableRow> activityTypes, List<PointsTableRow> bonusReasons
});




}
/// @nodoc
class __$PointsTableCopyWithImpl<$Res>
    implements _$PointsTableCopyWith<$Res> {
  __$PointsTableCopyWithImpl(this._self, this._then);

  final _PointsTable _self;
  final $Res Function(_PointsTable) _then;

/// Create a copy of PointsTable
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activityTypes = null,Object? bonusReasons = null,}) {
  return _then(_PointsTable(
activityTypes: null == activityTypes ? _self._activityTypes : activityTypes // ignore: cast_nullable_to_non_nullable
as List<PointsTableRow>,bonusReasons: null == bonusReasons ? _self._bonusReasons : bonusReasons // ignore: cast_nullable_to_non_nullable
as List<PointsTableRow>,
  ));
}


}

// dart format on
