// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'admin_club_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AdminClubDetail {

 Club get club;/// Quem ocupa cada cargo. Vem vazia quando o clube perdeu os dois acessos —
/// que é o caso que traz o administrador até aqui.
 List<AdminAccess> get accesses;/// Os associados **ativos**, para escolher quem passa a ocupar um cargo sem
/// uma segunda ida ao banco.
 List<Member> get members;/// Só os anos de fato encerrados. É o que permite oferecer reabertura
/// apenas do que existe: reabrir um ano que nunca foi encerrado é uma
/// escrita que não afeta linha nenhuma e não avisa.
 List<LionsYear> get closedYears;/// O convite de parceiro em aberto do clube, se houver.
 PartnerInvite? get pendingPartnerInvite;
/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminClubDetailCopyWith<AdminClubDetail> get copyWith => _$AdminClubDetailCopyWithImpl<AdminClubDetail>(this as AdminClubDetail, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminClubDetail&&(identical(other.club, club) || other.club == club)&&const DeepCollectionEquality().equals(other.accesses, accesses)&&const DeepCollectionEquality().equals(other.members, members)&&const DeepCollectionEquality().equals(other.closedYears, closedYears)&&(identical(other.pendingPartnerInvite, pendingPartnerInvite) || other.pendingPartnerInvite == pendingPartnerInvite));
}


@override
int get hashCode => Object.hash(runtimeType,club,const DeepCollectionEquality().hash(accesses),const DeepCollectionEquality().hash(members),const DeepCollectionEquality().hash(closedYears),pendingPartnerInvite);

@override
String toString() {
  return 'AdminClubDetail(club: $club, accesses: $accesses, members: $members, closedYears: $closedYears, pendingPartnerInvite: $pendingPartnerInvite)';
}


}

/// @nodoc
abstract mixin class $AdminClubDetailCopyWith<$Res>  {
  factory $AdminClubDetailCopyWith(AdminClubDetail value, $Res Function(AdminClubDetail) _then) = _$AdminClubDetailCopyWithImpl;
@useResult
$Res call({
 Club club, List<AdminAccess> accesses, List<Member> members, List<LionsYear> closedYears, PartnerInvite? pendingPartnerInvite
});


$ClubCopyWith<$Res> get club;$PartnerInviteCopyWith<$Res>? get pendingPartnerInvite;

}
/// @nodoc
class _$AdminClubDetailCopyWithImpl<$Res>
    implements $AdminClubDetailCopyWith<$Res> {
  _$AdminClubDetailCopyWithImpl(this._self, this._then);

  final AdminClubDetail _self;
  final $Res Function(AdminClubDetail) _then;

/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? club = null,Object? accesses = null,Object? members = null,Object? closedYears = null,Object? pendingPartnerInvite = freezed,}) {
  return _then(_self.copyWith(
club: null == club ? _self.club : club // ignore: cast_nullable_to_non_nullable
as Club,accesses: null == accesses ? _self.accesses : accesses // ignore: cast_nullable_to_non_nullable
as List<AdminAccess>,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as List<Member>,closedYears: null == closedYears ? _self.closedYears : closedYears // ignore: cast_nullable_to_non_nullable
as List<LionsYear>,pendingPartnerInvite: freezed == pendingPartnerInvite ? _self.pendingPartnerInvite : pendingPartnerInvite // ignore: cast_nullable_to_non_nullable
as PartnerInvite?,
  ));
}
/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res> get club {
  
  return $ClubCopyWith<$Res>(_self.club, (value) {
    return _then(_self.copyWith(club: value));
  });
}/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PartnerInviteCopyWith<$Res>? get pendingPartnerInvite {
    if (_self.pendingPartnerInvite == null) {
    return null;
  }

  return $PartnerInviteCopyWith<$Res>(_self.pendingPartnerInvite!, (value) {
    return _then(_self.copyWith(pendingPartnerInvite: value));
  });
}
}


/// Adds pattern-matching-related methods to [AdminClubDetail].
extension AdminClubDetailPatterns on AdminClubDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AdminClubDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AdminClubDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AdminClubDetail value)  $default,){
final _that = this;
switch (_that) {
case _AdminClubDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AdminClubDetail value)?  $default,){
final _that = this;
switch (_that) {
case _AdminClubDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Club club,  List<AdminAccess> accesses,  List<Member> members,  List<LionsYear> closedYears,  PartnerInvite? pendingPartnerInvite)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AdminClubDetail() when $default != null:
return $default(_that.club,_that.accesses,_that.members,_that.closedYears,_that.pendingPartnerInvite);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Club club,  List<AdminAccess> accesses,  List<Member> members,  List<LionsYear> closedYears,  PartnerInvite? pendingPartnerInvite)  $default,) {final _that = this;
switch (_that) {
case _AdminClubDetail():
return $default(_that.club,_that.accesses,_that.members,_that.closedYears,_that.pendingPartnerInvite);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Club club,  List<AdminAccess> accesses,  List<Member> members,  List<LionsYear> closedYears,  PartnerInvite? pendingPartnerInvite)?  $default,) {final _that = this;
switch (_that) {
case _AdminClubDetail() when $default != null:
return $default(_that.club,_that.accesses,_that.members,_that.closedYears,_that.pendingPartnerInvite);case _:
  return null;

}
}

}

/// @nodoc


class _AdminClubDetail extends AdminClubDetail {
  const _AdminClubDetail({required this.club, required final  List<AdminAccess> accesses, required final  List<Member> members, required final  List<LionsYear> closedYears, this.pendingPartnerInvite}): _accesses = accesses,_members = members,_closedYears = closedYears,super._();
  

@override final  Club club;
/// Quem ocupa cada cargo. Vem vazia quando o clube perdeu os dois acessos —
/// que é o caso que traz o administrador até aqui.
 final  List<AdminAccess> _accesses;
/// Quem ocupa cada cargo. Vem vazia quando o clube perdeu os dois acessos —
/// que é o caso que traz o administrador até aqui.
@override List<AdminAccess> get accesses {
  if (_accesses is EqualUnmodifiableListView) return _accesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_accesses);
}

/// Os associados **ativos**, para escolher quem passa a ocupar um cargo sem
/// uma segunda ida ao banco.
 final  List<Member> _members;
/// Os associados **ativos**, para escolher quem passa a ocupar um cargo sem
/// uma segunda ida ao banco.
@override List<Member> get members {
  if (_members is EqualUnmodifiableListView) return _members;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_members);
}

/// Só os anos de fato encerrados. É o que permite oferecer reabertura
/// apenas do que existe: reabrir um ano que nunca foi encerrado é uma
/// escrita que não afeta linha nenhuma e não avisa.
 final  List<LionsYear> _closedYears;
/// Só os anos de fato encerrados. É o que permite oferecer reabertura
/// apenas do que existe: reabrir um ano que nunca foi encerrado é uma
/// escrita que não afeta linha nenhuma e não avisa.
@override List<LionsYear> get closedYears {
  if (_closedYears is EqualUnmodifiableListView) return _closedYears;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_closedYears);
}

/// O convite de parceiro em aberto do clube, se houver.
@override final  PartnerInvite? pendingPartnerInvite;

/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AdminClubDetailCopyWith<_AdminClubDetail> get copyWith => __$AdminClubDetailCopyWithImpl<_AdminClubDetail>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AdminClubDetail&&(identical(other.club, club) || other.club == club)&&const DeepCollectionEquality().equals(other._accesses, _accesses)&&const DeepCollectionEquality().equals(other._members, _members)&&const DeepCollectionEquality().equals(other._closedYears, _closedYears)&&(identical(other.pendingPartnerInvite, pendingPartnerInvite) || other.pendingPartnerInvite == pendingPartnerInvite));
}


@override
int get hashCode => Object.hash(runtimeType,club,const DeepCollectionEquality().hash(_accesses),const DeepCollectionEquality().hash(_members),const DeepCollectionEquality().hash(_closedYears),pendingPartnerInvite);

@override
String toString() {
  return 'AdminClubDetail(club: $club, accesses: $accesses, members: $members, closedYears: $closedYears, pendingPartnerInvite: $pendingPartnerInvite)';
}


}

/// @nodoc
abstract mixin class _$AdminClubDetailCopyWith<$Res> implements $AdminClubDetailCopyWith<$Res> {
  factory _$AdminClubDetailCopyWith(_AdminClubDetail value, $Res Function(_AdminClubDetail) _then) = __$AdminClubDetailCopyWithImpl;
@override @useResult
$Res call({
 Club club, List<AdminAccess> accesses, List<Member> members, List<LionsYear> closedYears, PartnerInvite? pendingPartnerInvite
});


@override $ClubCopyWith<$Res> get club;@override $PartnerInviteCopyWith<$Res>? get pendingPartnerInvite;

}
/// @nodoc
class __$AdminClubDetailCopyWithImpl<$Res>
    implements _$AdminClubDetailCopyWith<$Res> {
  __$AdminClubDetailCopyWithImpl(this._self, this._then);

  final _AdminClubDetail _self;
  final $Res Function(_AdminClubDetail) _then;

/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? club = null,Object? accesses = null,Object? members = null,Object? closedYears = null,Object? pendingPartnerInvite = freezed,}) {
  return _then(_AdminClubDetail(
club: null == club ? _self.club : club // ignore: cast_nullable_to_non_nullable
as Club,accesses: null == accesses ? _self._accesses : accesses // ignore: cast_nullable_to_non_nullable
as List<AdminAccess>,members: null == members ? _self._members : members // ignore: cast_nullable_to_non_nullable
as List<Member>,closedYears: null == closedYears ? _self._closedYears : closedYears // ignore: cast_nullable_to_non_nullable
as List<LionsYear>,pendingPartnerInvite: freezed == pendingPartnerInvite ? _self.pendingPartnerInvite : pendingPartnerInvite // ignore: cast_nullable_to_non_nullable
as PartnerInvite?,
  ));
}

/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res> get club {
  
  return $ClubCopyWith<$Res>(_self.club, (value) {
    return _then(_self.copyWith(club: value));
  });
}/// Create a copy of AdminClubDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PartnerInviteCopyWith<$Res>? get pendingPartnerInvite {
    if (_self.pendingPartnerInvite == null) {
    return null;
  }

  return $PartnerInviteCopyWith<$Res>(_self.pendingPartnerInvite!, (value) {
    return _then(_self.copyWith(pendingPartnerInvite: value));
  });
}
}

/// @nodoc
mixin _$AdminAccess {

 ClubRole get role; String get memberId; String get memberName;/// A conta no provedor de autenticação. É o que `restoreAccess` reaproveita
/// ao apontar o cargo para outro associado.
 String get authUserId;/// Como a pessoa entra: o nome de usuário, **sem** o domínio.
///
/// Todo login do sistema é um endereço sintético em `@clube.invalid`;
/// mostrar o domínio seria exibir algo que não existe fora do provedor. É o
/// mesmo recorte que `ClubAccess.identity` e `reset_club_access` já fazem.
 String? get identity;
/// Create a copy of AdminAccess
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminAccessCopyWith<AdminAccess> get copyWith => _$AdminAccessCopyWithImpl<AdminAccess>(this as AdminAccess, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminAccess&&(identical(other.role, role) || other.role == role)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.authUserId, authUserId) || other.authUserId == authUserId)&&(identical(other.identity, identity) || other.identity == identity));
}


@override
int get hashCode => Object.hash(runtimeType,role,memberId,memberName,authUserId,identity);

@override
String toString() {
  return 'AdminAccess(role: $role, memberId: $memberId, memberName: $memberName, authUserId: $authUserId, identity: $identity)';
}


}

/// @nodoc
abstract mixin class $AdminAccessCopyWith<$Res>  {
  factory $AdminAccessCopyWith(AdminAccess value, $Res Function(AdminAccess) _then) = _$AdminAccessCopyWithImpl;
@useResult
$Res call({
 ClubRole role, String memberId, String memberName, String authUserId, String? identity
});




}
/// @nodoc
class _$AdminAccessCopyWithImpl<$Res>
    implements $AdminAccessCopyWith<$Res> {
  _$AdminAccessCopyWithImpl(this._self, this._then);

  final AdminAccess _self;
  final $Res Function(AdminAccess) _then;

/// Create a copy of AdminAccess
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? role = null,Object? memberId = null,Object? memberName = null,Object? authUserId = null,Object? identity = freezed,}) {
  return _then(_self.copyWith(
role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,authUserId: null == authUserId ? _self.authUserId : authUserId // ignore: cast_nullable_to_non_nullable
as String,identity: freezed == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminAccess].
extension AdminAccessPatterns on AdminAccess {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AdminAccess value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AdminAccess() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AdminAccess value)  $default,){
final _that = this;
switch (_that) {
case _AdminAccess():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AdminAccess value)?  $default,){
final _that = this;
switch (_that) {
case _AdminAccess() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ClubRole role,  String memberId,  String memberName,  String authUserId,  String? identity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AdminAccess() when $default != null:
return $default(_that.role,_that.memberId,_that.memberName,_that.authUserId,_that.identity);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ClubRole role,  String memberId,  String memberName,  String authUserId,  String? identity)  $default,) {final _that = this;
switch (_that) {
case _AdminAccess():
return $default(_that.role,_that.memberId,_that.memberName,_that.authUserId,_that.identity);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ClubRole role,  String memberId,  String memberName,  String authUserId,  String? identity)?  $default,) {final _that = this;
switch (_that) {
case _AdminAccess() when $default != null:
return $default(_that.role,_that.memberId,_that.memberName,_that.authUserId,_that.identity);case _:
  return null;

}
}

}

/// @nodoc


class _AdminAccess extends AdminAccess {
  const _AdminAccess({required this.role, required this.memberId, required this.memberName, required this.authUserId, this.identity}): super._();
  

@override final  ClubRole role;
@override final  String memberId;
@override final  String memberName;
/// A conta no provedor de autenticação. É o que `restoreAccess` reaproveita
/// ao apontar o cargo para outro associado.
@override final  String authUserId;
/// Como a pessoa entra: o nome de usuário, **sem** o domínio.
///
/// Todo login do sistema é um endereço sintético em `@clube.invalid`;
/// mostrar o domínio seria exibir algo que não existe fora do provedor. É o
/// mesmo recorte que `ClubAccess.identity` e `reset_club_access` já fazem.
@override final  String? identity;

/// Create a copy of AdminAccess
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AdminAccessCopyWith<_AdminAccess> get copyWith => __$AdminAccessCopyWithImpl<_AdminAccess>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AdminAccess&&(identical(other.role, role) || other.role == role)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.memberName, memberName) || other.memberName == memberName)&&(identical(other.authUserId, authUserId) || other.authUserId == authUserId)&&(identical(other.identity, identity) || other.identity == identity));
}


@override
int get hashCode => Object.hash(runtimeType,role,memberId,memberName,authUserId,identity);

@override
String toString() {
  return 'AdminAccess(role: $role, memberId: $memberId, memberName: $memberName, authUserId: $authUserId, identity: $identity)';
}


}

/// @nodoc
abstract mixin class _$AdminAccessCopyWith<$Res> implements $AdminAccessCopyWith<$Res> {
  factory _$AdminAccessCopyWith(_AdminAccess value, $Res Function(_AdminAccess) _then) = __$AdminAccessCopyWithImpl;
@override @useResult
$Res call({
 ClubRole role, String memberId, String memberName, String authUserId, String? identity
});




}
/// @nodoc
class __$AdminAccessCopyWithImpl<$Res>
    implements _$AdminAccessCopyWith<$Res> {
  __$AdminAccessCopyWithImpl(this._self, this._then);

  final _AdminAccess _self;
  final $Res Function(_AdminAccess) _then;

/// Create a copy of AdminAccess
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? role = null,Object? memberId = null,Object? memberName = null,Object? authUserId = null,Object? identity = freezed,}) {
  return _then(_AdminAccess(
role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole,memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,memberName: null == memberName ? _self.memberName : memberName // ignore: cast_nullable_to_non_nullable
as String,authUserId: null == authUserId ? _self.authUserId : authUserId // ignore: cast_nullable_to_non_nullable
as String,identity: freezed == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
