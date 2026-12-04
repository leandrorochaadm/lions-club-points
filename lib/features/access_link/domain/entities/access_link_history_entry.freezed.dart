// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'access_link_history_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccessLinkHistoryEntry {

 AccessLink get link; bool get holdsAccess;
/// Create a copy of AccessLinkHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccessLinkHistoryEntryCopyWith<AccessLinkHistoryEntry> get copyWith => _$AccessLinkHistoryEntryCopyWithImpl<AccessLinkHistoryEntry>(this as AccessLinkHistoryEntry, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccessLinkHistoryEntry&&(identical(other.link, link) || other.link == link)&&(identical(other.holdsAccess, holdsAccess) || other.holdsAccess == holdsAccess));
}


@override
int get hashCode => Object.hash(runtimeType,link,holdsAccess);

@override
String toString() {
  return 'AccessLinkHistoryEntry(link: $link, holdsAccess: $holdsAccess)';
}


}

/// @nodoc
abstract mixin class $AccessLinkHistoryEntryCopyWith<$Res>  {
  factory $AccessLinkHistoryEntryCopyWith(AccessLinkHistoryEntry value, $Res Function(AccessLinkHistoryEntry) _then) = _$AccessLinkHistoryEntryCopyWithImpl;
@useResult
$Res call({
 AccessLink link, bool holdsAccess
});


$AccessLinkCopyWith<$Res> get link;

}
/// @nodoc
class _$AccessLinkHistoryEntryCopyWithImpl<$Res>
    implements $AccessLinkHistoryEntryCopyWith<$Res> {
  _$AccessLinkHistoryEntryCopyWithImpl(this._self, this._then);

  final AccessLinkHistoryEntry _self;
  final $Res Function(AccessLinkHistoryEntry) _then;

/// Create a copy of AccessLinkHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? link = null,Object? holdsAccess = null,}) {
  return _then(_self.copyWith(
link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as AccessLink,holdsAccess: null == holdsAccess ? _self.holdsAccess : holdsAccess // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of AccessLinkHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccessLinkCopyWith<$Res> get link {
  
  return $AccessLinkCopyWith<$Res>(_self.link, (value) {
    return _then(_self.copyWith(link: value));
  });
}
}


/// Adds pattern-matching-related methods to [AccessLinkHistoryEntry].
extension AccessLinkHistoryEntryPatterns on AccessLinkHistoryEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccessLinkHistoryEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccessLinkHistoryEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccessLinkHistoryEntry value)  $default,){
final _that = this;
switch (_that) {
case _AccessLinkHistoryEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccessLinkHistoryEntry value)?  $default,){
final _that = this;
switch (_that) {
case _AccessLinkHistoryEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AccessLink link,  bool holdsAccess)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccessLinkHistoryEntry() when $default != null:
return $default(_that.link,_that.holdsAccess);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AccessLink link,  bool holdsAccess)  $default,) {final _that = this;
switch (_that) {
case _AccessLinkHistoryEntry():
return $default(_that.link,_that.holdsAccess);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AccessLink link,  bool holdsAccess)?  $default,) {final _that = this;
switch (_that) {
case _AccessLinkHistoryEntry() when $default != null:
return $default(_that.link,_that.holdsAccess);case _:
  return null;

}
}

}

/// @nodoc


class _AccessLinkHistoryEntry extends AccessLinkHistoryEntry {
  const _AccessLinkHistoryEntry({required this.link, required this.holdsAccess}): super._();
  

@override final  AccessLink link;
@override final  bool holdsAccess;

/// Create a copy of AccessLinkHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccessLinkHistoryEntryCopyWith<_AccessLinkHistoryEntry> get copyWith => __$AccessLinkHistoryEntryCopyWithImpl<_AccessLinkHistoryEntry>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccessLinkHistoryEntry&&(identical(other.link, link) || other.link == link)&&(identical(other.holdsAccess, holdsAccess) || other.holdsAccess == holdsAccess));
}


@override
int get hashCode => Object.hash(runtimeType,link,holdsAccess);

@override
String toString() {
  return 'AccessLinkHistoryEntry(link: $link, holdsAccess: $holdsAccess)';
}


}

/// @nodoc
abstract mixin class _$AccessLinkHistoryEntryCopyWith<$Res> implements $AccessLinkHistoryEntryCopyWith<$Res> {
  factory _$AccessLinkHistoryEntryCopyWith(_AccessLinkHistoryEntry value, $Res Function(_AccessLinkHistoryEntry) _then) = __$AccessLinkHistoryEntryCopyWithImpl;
@override @useResult
$Res call({
 AccessLink link, bool holdsAccess
});


@override $AccessLinkCopyWith<$Res> get link;

}
/// @nodoc
class __$AccessLinkHistoryEntryCopyWithImpl<$Res>
    implements _$AccessLinkHistoryEntryCopyWith<$Res> {
  __$AccessLinkHistoryEntryCopyWithImpl(this._self, this._then);

  final _AccessLinkHistoryEntry _self;
  final $Res Function(_AccessLinkHistoryEntry) _then;

/// Create a copy of AccessLinkHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? link = null,Object? holdsAccess = null,}) {
  return _then(_AccessLinkHistoryEntry(
link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as AccessLink,holdsAccess: null == holdsAccess ? _self.holdsAccess : holdsAccess // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of AccessLinkHistoryEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccessLinkCopyWith<$Res> get link {
  
  return $AccessLinkCopyWith<$Res>(_self.link, (value) {
    return _then(_self.copyWith(link: value));
  });
}
}

// dart format on
