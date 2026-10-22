// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'invite_acceptance_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InviteAcceptancePlan {

 ClubInvite get claimed; ClubAccess? get access; Member? get member; Term? get term; Club? get clubOfficerUpdate;
/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InviteAcceptancePlanCopyWith<InviteAcceptancePlan> get copyWith => _$InviteAcceptancePlanCopyWithImpl<InviteAcceptancePlan>(this as InviteAcceptancePlan, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InviteAcceptancePlan&&(identical(other.claimed, claimed) || other.claimed == claimed)&&(identical(other.access, access) || other.access == access)&&(identical(other.member, member) || other.member == member)&&(identical(other.term, term) || other.term == term)&&(identical(other.clubOfficerUpdate, clubOfficerUpdate) || other.clubOfficerUpdate == clubOfficerUpdate));
}


@override
int get hashCode => Object.hash(runtimeType,claimed,access,member,term,clubOfficerUpdate);

@override
String toString() {
  return 'InviteAcceptancePlan(claimed: $claimed, access: $access, member: $member, term: $term, clubOfficerUpdate: $clubOfficerUpdate)';
}


}

/// @nodoc
abstract mixin class $InviteAcceptancePlanCopyWith<$Res>  {
  factory $InviteAcceptancePlanCopyWith(InviteAcceptancePlan value, $Res Function(InviteAcceptancePlan) _then) = _$InviteAcceptancePlanCopyWithImpl;
@useResult
$Res call({
 ClubInvite claimed, ClubAccess? access, Member? member, Term? term, Club? clubOfficerUpdate
});


$ClubInviteCopyWith<$Res> get claimed;$ClubAccessCopyWith<$Res>? get access;$MemberCopyWith<$Res>? get member;$TermCopyWith<$Res>? get term;$ClubCopyWith<$Res>? get clubOfficerUpdate;

}
/// @nodoc
class _$InviteAcceptancePlanCopyWithImpl<$Res>
    implements $InviteAcceptancePlanCopyWith<$Res> {
  _$InviteAcceptancePlanCopyWithImpl(this._self, this._then);

  final InviteAcceptancePlan _self;
  final $Res Function(InviteAcceptancePlan) _then;

/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? claimed = null,Object? access = freezed,Object? member = freezed,Object? term = freezed,Object? clubOfficerUpdate = freezed,}) {
  return _then(_self.copyWith(
claimed: null == claimed ? _self.claimed : claimed // ignore: cast_nullable_to_non_nullable
as ClubInvite,access: freezed == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as ClubAccess?,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as Member?,term: freezed == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as Term?,clubOfficerUpdate: freezed == clubOfficerUpdate ? _self.clubOfficerUpdate : clubOfficerUpdate // ignore: cast_nullable_to_non_nullable
as Club?,
  ));
}
/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<$Res> get claimed {
  
  return $ClubInviteCopyWith<$Res>(_self.claimed, (value) {
    return _then(_self.copyWith(claimed: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubAccessCopyWith<$Res>? get access {
    if (_self.access == null) {
    return null;
  }

  return $ClubAccessCopyWith<$Res>(_self.access!, (value) {
    return _then(_self.copyWith(access: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $MemberCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TermCopyWith<$Res>? get term {
    if (_self.term == null) {
    return null;
  }

  return $TermCopyWith<$Res>(_self.term!, (value) {
    return _then(_self.copyWith(term: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res>? get clubOfficerUpdate {
    if (_self.clubOfficerUpdate == null) {
    return null;
  }

  return $ClubCopyWith<$Res>(_self.clubOfficerUpdate!, (value) {
    return _then(_self.copyWith(clubOfficerUpdate: value));
  });
}
}


/// Adds pattern-matching-related methods to [InviteAcceptancePlan].
extension InviteAcceptancePlanPatterns on InviteAcceptancePlan {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InviteAcceptancePlan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InviteAcceptancePlan() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InviteAcceptancePlan value)  $default,){
final _that = this;
switch (_that) {
case _InviteAcceptancePlan():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InviteAcceptancePlan value)?  $default,){
final _that = this;
switch (_that) {
case _InviteAcceptancePlan() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ClubInvite claimed,  ClubAccess? access,  Member? member,  Term? term,  Club? clubOfficerUpdate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InviteAcceptancePlan() when $default != null:
return $default(_that.claimed,_that.access,_that.member,_that.term,_that.clubOfficerUpdate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ClubInvite claimed,  ClubAccess? access,  Member? member,  Term? term,  Club? clubOfficerUpdate)  $default,) {final _that = this;
switch (_that) {
case _InviteAcceptancePlan():
return $default(_that.claimed,_that.access,_that.member,_that.term,_that.clubOfficerUpdate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ClubInvite claimed,  ClubAccess? access,  Member? member,  Term? term,  Club? clubOfficerUpdate)?  $default,) {final _that = this;
switch (_that) {
case _InviteAcceptancePlan() when $default != null:
return $default(_that.claimed,_that.access,_that.member,_that.term,_that.clubOfficerUpdate);case _:
  return null;

}
}

}

/// @nodoc


class _InviteAcceptancePlan extends InviteAcceptancePlan {
  const _InviteAcceptancePlan({required this.claimed, this.access, this.member, this.term, this.clubOfficerUpdate}): assert((access == null) == (member == null) && (member == null) == (term == null) && (term == null) == (clubOfficerUpdate == null), 'parceiro leva acesso, associado, mandato e clube; fundador, nenhum'),super._();
  

@override final  ClubInvite claimed;
@override final  ClubAccess? access;
@override final  Member? member;
@override final  Term? term;
@override final  Club? clubOfficerUpdate;

/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InviteAcceptancePlanCopyWith<_InviteAcceptancePlan> get copyWith => __$InviteAcceptancePlanCopyWithImpl<_InviteAcceptancePlan>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InviteAcceptancePlan&&(identical(other.claimed, claimed) || other.claimed == claimed)&&(identical(other.access, access) || other.access == access)&&(identical(other.member, member) || other.member == member)&&(identical(other.term, term) || other.term == term)&&(identical(other.clubOfficerUpdate, clubOfficerUpdate) || other.clubOfficerUpdate == clubOfficerUpdate));
}


@override
int get hashCode => Object.hash(runtimeType,claimed,access,member,term,clubOfficerUpdate);

@override
String toString() {
  return 'InviteAcceptancePlan(claimed: $claimed, access: $access, member: $member, term: $term, clubOfficerUpdate: $clubOfficerUpdate)';
}


}

/// @nodoc
abstract mixin class _$InviteAcceptancePlanCopyWith<$Res> implements $InviteAcceptancePlanCopyWith<$Res> {
  factory _$InviteAcceptancePlanCopyWith(_InviteAcceptancePlan value, $Res Function(_InviteAcceptancePlan) _then) = __$InviteAcceptancePlanCopyWithImpl;
@override @useResult
$Res call({
 ClubInvite claimed, ClubAccess? access, Member? member, Term? term, Club? clubOfficerUpdate
});


@override $ClubInviteCopyWith<$Res> get claimed;@override $ClubAccessCopyWith<$Res>? get access;@override $MemberCopyWith<$Res>? get member;@override $TermCopyWith<$Res>? get term;@override $ClubCopyWith<$Res>? get clubOfficerUpdate;

}
/// @nodoc
class __$InviteAcceptancePlanCopyWithImpl<$Res>
    implements _$InviteAcceptancePlanCopyWith<$Res> {
  __$InviteAcceptancePlanCopyWithImpl(this._self, this._then);

  final _InviteAcceptancePlan _self;
  final $Res Function(_InviteAcceptancePlan) _then;

/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? claimed = null,Object? access = freezed,Object? member = freezed,Object? term = freezed,Object? clubOfficerUpdate = freezed,}) {
  return _then(_InviteAcceptancePlan(
claimed: null == claimed ? _self.claimed : claimed // ignore: cast_nullable_to_non_nullable
as ClubInvite,access: freezed == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as ClubAccess?,member: freezed == member ? _self.member : member // ignore: cast_nullable_to_non_nullable
as Member?,term: freezed == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as Term?,clubOfficerUpdate: freezed == clubOfficerUpdate ? _self.clubOfficerUpdate : clubOfficerUpdate // ignore: cast_nullable_to_non_nullable
as Club?,
  ));
}

/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubInviteCopyWith<$Res> get claimed {
  
  return $ClubInviteCopyWith<$Res>(_self.claimed, (value) {
    return _then(_self.copyWith(claimed: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubAccessCopyWith<$Res>? get access {
    if (_self.access == null) {
    return null;
  }

  return $ClubAccessCopyWith<$Res>(_self.access!, (value) {
    return _then(_self.copyWith(access: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MemberCopyWith<$Res>? get member {
    if (_self.member == null) {
    return null;
  }

  return $MemberCopyWith<$Res>(_self.member!, (value) {
    return _then(_self.copyWith(member: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TermCopyWith<$Res>? get term {
    if (_self.term == null) {
    return null;
  }

  return $TermCopyWith<$Res>(_self.term!, (value) {
    return _then(_self.copyWith(term: value));
  });
}/// Create a copy of InviteAcceptancePlan
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res>? get clubOfficerUpdate {
    if (_self.clubOfficerUpdate == null) {
    return null;
  }

  return $ClubCopyWith<$Res>(_self.clubOfficerUpdate!, (value) {
    return _then(_self.copyWith(clubOfficerUpdate: value));
  });
}
}

// dart format on
