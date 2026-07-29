// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bonus_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BonusEntry {

 String get id; String get clubId; String get bonusReasonId; String get reasonName; String get memberId; String get memberName; DateTime get date;/// Copiado do motivo no momento do lançamento e **não editável na tela**:
/// alterar o valor padrão depois não reescreve o que já foi lançado.
 int get points;/// Observação obrigatória — é o que explica o lançamento no extrato e
/// responde a contestação depois.
 String get note; String? get createdByName; DateTime? get createdAt;
/// Create a copy of BonusEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BonusEntryCopyWith<BonusEntry> get copyWith => _$BonusEntryCopyWithImpl<BonusEntry>(this as BonusEntry, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BonusEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.bonusReasonId, bonusReasonId) || other.bonusReasonId == bonusReasonId)&&(identical(other.reasonName, reasonName) || other.reasonName == reasonName)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.date, date) || other.date == date)&&(identical(other.points, points) || other.points == points)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdByName, createdByName) || other.createdByName == createdByName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,bonusReasonId,reasonName,memberId,memberName,date,points,note,createdByName,createdAt);

@override
String toString() {
  return 'BonusEntry(id: $id, clubId: $clubId, bonusReasonId: $bonusReasonId, reasonName: $reasonName, memberId: $memberId, memberName: $memberName, date: $date, points: $points, note: $note, createdByName: $createdByName, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $BonusEntryCopyWith<$Res>  {
  factory $BonusEntryCopyWith(BonusEntry value, $Res Function(BonusEntry) _then) = _$BonusEntryCopyWithImpl;
@useResult
$Res call({
 String id, String clubId, String bonusReasonId, String reasonName, String memberId, String memberName, DateTime date, int points, String note, String? createdByName, DateTime? createdAt
});




}
/// @nodoc
class _$BonusEntryCopyWithImpl<$Res>
    implements $BonusEntryCopyWith<$Res> {
  _$BonusEntryCopyWithImpl(this._self, this._then);

  final BonusEntry _self;
  final $Res Function(BonusEntry) _then;

/// Create a copy of BonusEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? clubId = null,Object? bonusReasonId = null,Object? reasonName = null,Object? memberId = null,Object? memberName = null,Object? date = null,Object? points = null,Object? note = null,Object? createdByName = freezed,Object? createdAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,bonusReasonId: null == bonusReasonId ? _self.bonusReasonId : bonusReasonId // ignore: cast_nullable_to_non_nullable
as String,reasonName: null == reasonName ? _self.reasonName : reasonName // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,createdByName: freezed == createdByName ? _self.createdByName : createdByName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [BonusEntry].
extension BonusEntryPatterns on BonusEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BonusEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BonusEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BonusEntry value)  $default,){
final _that = this;
switch (_that) {
case _BonusEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BonusEntry value)?  $default,){
final _that = this;
switch (_that) {
case _BonusEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String clubId,  String bonusReasonId,  String reasonName,  String memberId,  String memberName,  DateTime date,  int points,  String note,  String? createdByName,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BonusEntry() when $default != null:
return $default(_that.id,_that.clubId,_that.bonusReasonId,_that.reasonName,_that.memberId,_that.memberName,_that.date,_that.points,_that.note,_that.createdByName,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String clubId,  String bonusReasonId,  String reasonName,  String memberId,  String memberName,  DateTime date,  int points,  String note,  String? createdByName,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _BonusEntry():
return $default(_that.id,_that.clubId,_that.bonusReasonId,_that.reasonName,_that.memberId,_that.memberName,_that.date,_that.points,_that.note,_that.createdByName,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String clubId,  String bonusReasonId,  String reasonName,  String memberId,  String memberName,  DateTime date,  int points,  String note,  String? createdByName,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _BonusEntry() when $default != null:
return $default(_that.id,_that.clubId,_that.bonusReasonId,_that.reasonName,_that.memberId,_that.memberName,_that.date,_that.points,_that.note,_that.createdByName,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc


class _BonusEntry extends BonusEntry {
  const _BonusEntry({required this.id, required this.clubId, required this.bonusReasonId, required this.reasonName, required this.memberId, required this.memberName, required this.date, required this.points, required this.note, this.createdByName, this.createdAt}): super._();
  

@override final  String id;
@override final  String clubId;
@override final  String bonusReasonId;
@override final  String reasonName;
@override final  String memberId;
@override final  String memberName;
@override final  DateTime date;
/// Copiado do motivo no momento do lançamento e **não editável na tela**:
/// alterar o valor padrão depois não reescreve o que já foi lançado.
@override final  int points;
/// Observação obrigatória — é o que explica o lançamento no extrato e
/// responde a contestação depois.
@override final  String note;
@override final  String? createdByName;
@override final  DateTime? createdAt;

/// Create a copy of BonusEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BonusEntryCopyWith<_BonusEntry> get copyWith => __$BonusEntryCopyWithImpl<_BonusEntry>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BonusEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.bonusReasonId, bonusReasonId) || other.bonusReasonId == bonusReasonId)&&(identical(other.reasonName, reasonName) || other.reasonName == reasonName)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.date, date) || other.date == date)&&(identical(other.points, points) || other.points == points)&&(identical(other.note, note) || other.note == note)&&(identical(other.createdByName, createdByName) || other.createdByName == createdByName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,clubId,bonusReasonId,reasonName,memberId,memberName,date,points,note,createdByName,createdAt);

@override
String toString() {
  return 'BonusEntry(id: $id, clubId: $clubId, bonusReasonId: $bonusReasonId, reasonName: $reasonName, memberId: $memberId, memberName: $memberName, date: $date, points: $points, note: $note, createdByName: $createdByName, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$BonusEntryCopyWith<$Res> implements $BonusEntryCopyWith<$Res> {
  factory _$BonusEntryCopyWith(_BonusEntry value, $Res Function(_BonusEntry) _then) = __$BonusEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, String clubId, String bonusReasonId, String reasonName, String memberId, String memberName, DateTime date, int points, String note, String? createdByName, DateTime? createdAt
});




}
/// @nodoc
class __$BonusEntryCopyWithImpl<$Res>
    implements _$BonusEntryCopyWith<$Res> {
  __$BonusEntryCopyWithImpl(this._self, this._then);

  final _BonusEntry _self;
  final $Res Function(_BonusEntry) _then;

/// Create a copy of BonusEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? clubId = null,Object? bonusReasonId = null,Object? reasonName = null,Object? memberId = null,Object? memberName = null,Object? date = null,Object? points = null,Object? note = null,Object? createdByName = freezed,Object? createdAt = freezed,}) {
  return _then(_BonusEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,bonusReasonId: null == bonusReasonId ? _self.bonusReasonId : bonusReasonId // ignore: cast_nullable_to_non_nullable
as String,reasonName: null == reasonName ? _self.reasonName : reasonName // ignore: cast_nullable_to_non_nullable
as String,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,createdByName: freezed == createdByName ? _self.createdByName : createdByName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc
mixin _$BonusEntryDraft {

 String get clubId; String get bonusReasonId; DateTime get date; String get note;/// Vários de uma vez: uma comissão de cinco pessoas vira cinco
/// lançamentos, com a mesma observação.
 List<String> get memberIds;
/// Create a copy of BonusEntryDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BonusEntryDraftCopyWith<BonusEntryDraft> get copyWith => _$BonusEntryDraftCopyWithImpl<BonusEntryDraft>(this as BonusEntryDraft, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BonusEntryDraft&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.bonusReasonId, bonusReasonId) || other.bonusReasonId == bonusReasonId)&&(identical(other.date, date) || other.date == date)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.memberIds, memberIds));
}


@override
int get hashCode => Object.hash(runtimeType,clubId,bonusReasonId,date,note,const DeepCollectionEquality().hash(memberIds));

@override
String toString() {
  return 'BonusEntryDraft(clubId: $clubId, bonusReasonId: $bonusReasonId, date: $date, note: $note, memberIds: $memberIds)';
}


}

/// @nodoc
abstract mixin class $BonusEntryDraftCopyWith<$Res>  {
  factory $BonusEntryDraftCopyWith(BonusEntryDraft value, $Res Function(BonusEntryDraft) _then) = _$BonusEntryDraftCopyWithImpl;
@useResult
$Res call({
 String clubId, String bonusReasonId, DateTime date, String note, List<String> memberIds
});




}
/// @nodoc
class _$BonusEntryDraftCopyWithImpl<$Res>
    implements $BonusEntryDraftCopyWith<$Res> {
  _$BonusEntryDraftCopyWithImpl(this._self, this._then);

  final BonusEntryDraft _self;
  final $Res Function(BonusEntryDraft) _then;

/// Create a copy of BonusEntryDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clubId = null,Object? bonusReasonId = null,Object? date = null,Object? note = null,Object? memberIds = null,}) {
  return _then(_self.copyWith(
clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,bonusReasonId: null == bonusReasonId ? _self.bonusReasonId : bonusReasonId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,memberIds: null == memberIds ? _self.memberIds : memberIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [BonusEntryDraft].
extension BonusEntryDraftPatterns on BonusEntryDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BonusEntryDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BonusEntryDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BonusEntryDraft value)  $default,){
final _that = this;
switch (_that) {
case _BonusEntryDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BonusEntryDraft value)?  $default,){
final _that = this;
switch (_that) {
case _BonusEntryDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String clubId,  String bonusReasonId,  DateTime date,  String note,  List<String> memberIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BonusEntryDraft() when $default != null:
return $default(_that.clubId,_that.bonusReasonId,_that.date,_that.note,_that.memberIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String clubId,  String bonusReasonId,  DateTime date,  String note,  List<String> memberIds)  $default,) {final _that = this;
switch (_that) {
case _BonusEntryDraft():
return $default(_that.clubId,_that.bonusReasonId,_that.date,_that.note,_that.memberIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String clubId,  String bonusReasonId,  DateTime date,  String note,  List<String> memberIds)?  $default,) {final _that = this;
switch (_that) {
case _BonusEntryDraft() when $default != null:
return $default(_that.clubId,_that.bonusReasonId,_that.date,_that.note,_that.memberIds);case _:
  return null;

}
}

}

/// @nodoc


class _BonusEntryDraft extends BonusEntryDraft {
  const _BonusEntryDraft({required this.clubId, required this.bonusReasonId, required this.date, required this.note, required final  List<String> memberIds}): _memberIds = memberIds,super._();
  

@override final  String clubId;
@override final  String bonusReasonId;
@override final  DateTime date;
@override final  String note;
/// Vários de uma vez: uma comissão de cinco pessoas vira cinco
/// lançamentos, com a mesma observação.
 final  List<String> _memberIds;
/// Vários de uma vez: uma comissão de cinco pessoas vira cinco
/// lançamentos, com a mesma observação.
@override List<String> get memberIds {
  if (_memberIds is EqualUnmodifiableListView) return _memberIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_memberIds);
}


/// Create a copy of BonusEntryDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BonusEntryDraftCopyWith<_BonusEntryDraft> get copyWith => __$BonusEntryDraftCopyWithImpl<_BonusEntryDraft>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BonusEntryDraft&&(identical(other.clubId, clubId) || other.clubId == clubId)&&(identical(other.bonusReasonId, bonusReasonId) || other.bonusReasonId == bonusReasonId)&&(identical(other.date, date) || other.date == date)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other._memberIds, _memberIds));
}


@override
int get hashCode => Object.hash(runtimeType,clubId,bonusReasonId,date,note,const DeepCollectionEquality().hash(_memberIds));

@override
String toString() {
  return 'BonusEntryDraft(clubId: $clubId, bonusReasonId: $bonusReasonId, date: $date, note: $note, memberIds: $memberIds)';
}


}

/// @nodoc
abstract mixin class _$BonusEntryDraftCopyWith<$Res> implements $BonusEntryDraftCopyWith<$Res> {
  factory _$BonusEntryDraftCopyWith(_BonusEntryDraft value, $Res Function(_BonusEntryDraft) _then) = __$BonusEntryDraftCopyWithImpl;
@override @useResult
$Res call({
 String clubId, String bonusReasonId, DateTime date, String note, List<String> memberIds
});




}
/// @nodoc
class __$BonusEntryDraftCopyWithImpl<$Res>
    implements _$BonusEntryDraftCopyWith<$Res> {
  __$BonusEntryDraftCopyWithImpl(this._self, this._then);

  final _BonusEntryDraft _self;
  final $Res Function(_BonusEntryDraft) _then;

/// Create a copy of BonusEntryDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? clubId = null,Object? bonusReasonId = null,Object? date = null,Object? note = null,Object? memberIds = null,}) {
  return _then(_BonusEntryDraft(
clubId: null == clubId ? _self.clubId : clubId // ignore: cast_nullable_to_non_nullable
as String,bonusReasonId: null == bonusReasonId ? _self.bonusReasonId : bonusReasonId // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,memberIds: null == memberIds ? _self._memberIds : memberIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
