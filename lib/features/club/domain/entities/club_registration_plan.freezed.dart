// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_registration_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClubRegistrationPlan {

 Club get club; ClubInvite get founderInvite; Member get founder; ClubAccess get access; Term get term; List<ActivityType> get defaultTypes; ClubInvite get partnerInvite;
/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClubRegistrationPlanCopyWith<ClubRegistrationPlan> get copyWith => _$ClubRegistrationPlanCopyWithImpl<ClubRegistrationPlan>(this as ClubRegistrationPlan, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClubRegistrationPlan&&(identical(other.club, club) || other.club == club)&&(identical(other.founderInvite, founderInvite) || other.founderInvite == founderInvite)&&(identical(other.founder, founder) || other.founder == founder)&&(identical(other.access, access) || other.access == access)&&(identical(other.term, term) || other.term == term)&&const DeepCollectionEquality().equals(other.defaultTypes, defaultTypes)&&(identical(other.partnerInvite, partnerInvite) || other.partnerInvite == partnerInvite));
}


@override
int get hashCode => Object.hash(runtimeType,club,founderInvite,founder,access,term,const DeepCollectionEquality().hash(defaultTypes),partnerInvite);

@override
String toString() {
  return 'ClubRegistrationPlan(club: $club, founderInvite: $founderInvite, founder: $founder, access: $access, term: $term, defaultTypes: $defaultTypes, partnerInvite: $partnerInvite)';
}


}

/// @nodoc
abstract mixin class $ClubRegistrationPlanCopyWith<$Res>  {
  factory $ClubRegistrationPlanCopyWith(ClubRegistrationPlan value, $Res Function(ClubRegistrationPlan) _then) = _$ClubRegistrationPlanCopyWithImpl;
@useResult
$Res call({
 Club club, ClubInvite founderInvite, Member founder, ClubAccess access, Term term, List<ActivityType> defaultTypes, ClubInvite partnerInvite
});


$ClubCopyWith<$Res> get club;$ClubInviteCopyWith<$Res> get founderInvite;$MemberCopyWith<$Res> get founder;$ClubAccessCopyWith<$Res> get access;$TermCopyWith<$Res> get term;$ClubInviteCopyWith<$Res> get partnerInvite;

}
/// @nodoc
class _$ClubRegistrationPlanCopyWithImpl<$Res>
    implements $ClubRegistrationPlanCopyWith<$Res> {
  _$ClubRegistrationPlanCopyWithImpl(this._self, this._then);

  final ClubRegistrationPlan _self;
  final $Res Function(ClubRegistrationPlan) _then;

/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? club = null,Object? founderInvite = null,Object? founder = null,Object? access = null,Object? term = null,Object? defaultTypes = null,Object? partnerInvite = null,}) {
  return _then(_self.copyWith(
club: null == club ? _self.club : club // ignore: cast_nullable_to_non_nullable
as Club,founderInvite: null == founderInvite ? _self.founderInvite : founderInvite // ignore: cast_nullable_to_non_nullable
as ClubInvite,founder: null == founder ? _self.founder : founder // ignore: cast_nullable_to_non_nullable
as Member,access: null == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as ClubAccess,term: null == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as Term,defaultTypes: null == defaultTypes ? _self.defaultTypes : defaultTypes // ignore: cast_nullable_to_non_nullable
as List<ActivityType>,partnerInvite: null == partnerInvite ? _self.partnerInvite : partnerInvite // ignore: cast_nullable_to_non_nullable
as ClubInvite,
  ));
}
/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res> get club {
  
  return $ClubCopyWith<$Res>(_self.club, (value) {
    return _then(_self.copyWith(club: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<$Res> get founderInvite {
  
  return $ClubInviteCopyWith<$Res>(_self.founderInvite, (value) {
    return _then(_self.copyWith(founderInvite: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberCopyWith<$Res> get founder {
  
  return $MemberCopyWith<$Res>(_self.founder, (value) {
    return _then(_self.copyWith(founder: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubAccessCopyWith<$Res> get access {
  
  return $ClubAccessCopyWith<$Res>(_self.access, (value) {
    return _then(_self.copyWith(access: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TermCopyWith<$Res> get term {
  
  return $TermCopyWith<$Res>(_self.term, (value) {
    return _then(_self.copyWith(term: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<$Res> get partnerInvite {
  
  return $ClubInviteCopyWith<$Res>(_self.partnerInvite, (value) {
    return _then(_self.copyWith(partnerInvite: value));
  });
}
}


/// Adds pattern-matching-related methods to [ClubRegistrationPlan].
extension ClubRegistrationPlanPatterns on ClubRegistrationPlan {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClubRegistrationPlan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClubRegistrationPlan() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClubRegistrationPlan value)  $default,){
final _that = this;
switch (_that) {
case _ClubRegistrationPlan():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClubRegistrationPlan value)?  $default,){
final _that = this;
switch (_that) {
case _ClubRegistrationPlan() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Club club,  ClubInvite founderInvite,  Member founder,  ClubAccess access,  Term term,  List<ActivityType> defaultTypes,  ClubInvite partnerInvite)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClubRegistrationPlan() when $default != null:
return $default(_that.club,_that.founderInvite,_that.founder,_that.access,_that.term,_that.defaultTypes,_that.partnerInvite);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Club club,  ClubInvite founderInvite,  Member founder,  ClubAccess access,  Term term,  List<ActivityType> defaultTypes,  ClubInvite partnerInvite)  $default,) {final _that = this;
switch (_that) {
case _ClubRegistrationPlan():
return $default(_that.club,_that.founderInvite,_that.founder,_that.access,_that.term,_that.defaultTypes,_that.partnerInvite);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Club club,  ClubInvite founderInvite,  Member founder,  ClubAccess access,  Term term,  List<ActivityType> defaultTypes,  ClubInvite partnerInvite)?  $default,) {final _that = this;
switch (_that) {
case _ClubRegistrationPlan() when $default != null:
return $default(_that.club,_that.founderInvite,_that.founder,_that.access,_that.term,_that.defaultTypes,_that.partnerInvite);case _:
  return null;

}
}

}

/// @nodoc


class _ClubRegistrationPlan implements ClubRegistrationPlan {
  const _ClubRegistrationPlan({required this.club, required this.founderInvite, required this.founder, required this.access, required this.term, required final  List<ActivityType> defaultTypes, required this.partnerInvite}): _defaultTypes = defaultTypes;
  

@override final  Club club;
@override final  ClubInvite founderInvite;
@override final  Member founder;
@override final  ClubAccess access;
@override final  Term term;
 final  List<ActivityType> _defaultTypes;
@override List<ActivityType> get defaultTypes {
  if (_defaultTypes is EqualUnmodifiableListView) return _defaultTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_defaultTypes);
}

@override final  ClubInvite partnerInvite;

/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClubRegistrationPlanCopyWith<_ClubRegistrationPlan> get copyWith => __$ClubRegistrationPlanCopyWithImpl<_ClubRegistrationPlan>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClubRegistrationPlan&&(identical(other.club, club) || other.club == club)&&(identical(other.founderInvite, founderInvite) || other.founderInvite == founderInvite)&&(identical(other.founder, founder) || other.founder == founder)&&(identical(other.access, access) || other.access == access)&&(identical(other.term, term) || other.term == term)&&const DeepCollectionEquality().equals(other._defaultTypes, _defaultTypes)&&(identical(other.partnerInvite, partnerInvite) || other.partnerInvite == partnerInvite));
}


@override
int get hashCode => Object.hash(runtimeType,club,founderInvite,founder,access,term,const DeepCollectionEquality().hash(_defaultTypes),partnerInvite);

@override
String toString() {
  return 'ClubRegistrationPlan(club: $club, founderInvite: $founderInvite, founder: $founder, access: $access, term: $term, defaultTypes: $defaultTypes, partnerInvite: $partnerInvite)';
}


}

/// @nodoc
abstract mixin class _$ClubRegistrationPlanCopyWith<$Res> implements $ClubRegistrationPlanCopyWith<$Res> {
  factory _$ClubRegistrationPlanCopyWith(_ClubRegistrationPlan value, $Res Function(_ClubRegistrationPlan) _then) = __$ClubRegistrationPlanCopyWithImpl;
@override @useResult
$Res call({
 Club club, ClubInvite founderInvite, Member founder, ClubAccess access, Term term, List<ActivityType> defaultTypes, ClubInvite partnerInvite
});


@override $ClubCopyWith<$Res> get club;@override $ClubInviteCopyWith<$Res> get founderInvite;@override $MemberCopyWith<$Res> get founder;@override $ClubAccessCopyWith<$Res> get access;@override $TermCopyWith<$Res> get term;@override $ClubInviteCopyWith<$Res> get partnerInvite;

}
/// @nodoc
class __$ClubRegistrationPlanCopyWithImpl<$Res>
    implements _$ClubRegistrationPlanCopyWith<$Res> {
  __$ClubRegistrationPlanCopyWithImpl(this._self, this._then);

  final _ClubRegistrationPlan _self;
  final $Res Function(_ClubRegistrationPlan) _then;

/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? club = null,Object? founderInvite = null,Object? founder = null,Object? access = null,Object? term = null,Object? defaultTypes = null,Object? partnerInvite = null,}) {
  return _then(_ClubRegistrationPlan(
club: null == club ? _self.club : club // ignore: cast_nullable_to_non_nullable
as Club,founderInvite: null == founderInvite ? _self.founderInvite : founderInvite // ignore: cast_nullable_to_non_nullable
as ClubInvite,founder: null == founder ? _self.founder : founder // ignore: cast_nullable_to_non_nullable
as Member,access: null == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as ClubAccess,term: null == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as Term,defaultTypes: null == defaultTypes ? _self._defaultTypes : defaultTypes // ignore: cast_nullable_to_non_nullable
as List<ActivityType>,partnerInvite: null == partnerInvite ? _self.partnerInvite : partnerInvite // ignore: cast_nullable_to_non_nullable
as ClubInvite,
  ));
}

/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res> get club {
  
  return $ClubCopyWith<$Res>(_self.club, (value) {
    return _then(_self.copyWith(club: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<$Res> get founderInvite {
  
  return $ClubInviteCopyWith<$Res>(_self.founderInvite, (value) {
    return _then(_self.copyWith(founderInvite: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberCopyWith<$Res> get founder {
  
  return $MemberCopyWith<$Res>(_self.founder, (value) {
    return _then(_self.copyWith(founder: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubAccessCopyWith<$Res> get access {
  
  return $ClubAccessCopyWith<$Res>(_self.access, (value) {
    return _then(_self.copyWith(access: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TermCopyWith<$Res> get term {
  
  return $TermCopyWith<$Res>(_self.term, (value) {
    return _then(_self.copyWith(term: value));
  });
}/// Create a copy of ClubRegistrationPlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<$Res> get partnerInvite {
  
  return $ClubInviteCopyWith<$Res>(_self.partnerInvite, (value) {
    return _then(_self.copyWith(partnerInvite: value));
  });
}
}

// dart format on
