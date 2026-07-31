// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'invite_sign_up.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InviteSignUp {

 String get code; String get fullName; String get whatsApp; String get password; String get confirmation;/// O tipo do convite, lido da prévia. Decide se o cargo é perguntado.
 InviteKind get kind;/// Só é usado em convite de fundador; no de parceiro o cargo vem do
/// convite, e o que estiver aqui é ignorado pelo banco.
 ClubRole? get role;
/// Create a copy of InviteSignUp
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InviteSignUpCopyWith<InviteSignUp> get copyWith => _$InviteSignUpCopyWithImpl<InviteSignUp>(this as InviteSignUp, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InviteSignUp&&(identical(other.code, code) || other.code == code)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.password, password) || other.password == password)&&(identical(other.confirmation, confirmation) || other.confirmation == confirmation)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.role, role) || other.role == role));
}


@override
int get hashCode => Object.hash(runtimeType,code,fullName,whatsApp,password,confirmation,kind,role);

@override
String toString() {
  return 'InviteSignUp(code: $code, fullName: $fullName, whatsApp: $whatsApp, password: $password, confirmation: $confirmation, kind: $kind, role: $role)';
}


}

/// @nodoc
abstract mixin class $InviteSignUpCopyWith<$Res>  {
  factory $InviteSignUpCopyWith(InviteSignUp value, $Res Function(InviteSignUp) _then) = _$InviteSignUpCopyWithImpl;
@useResult
$Res call({
 String code, String fullName, String whatsApp, String password, String confirmation, InviteKind kind, ClubRole? role
});




}
/// @nodoc
class _$InviteSignUpCopyWithImpl<$Res>
    implements $InviteSignUpCopyWith<$Res> {
  _$InviteSignUpCopyWithImpl(this._self, this._then);

  final InviteSignUp _self;
  final $Res Function(InviteSignUp) _then;

/// Create a copy of InviteSignUp
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? fullName = null,Object? whatsApp = null,Object? password = null,Object? confirmation = null,Object? kind = null,Object? role = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,whatsApp: null == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,confirmation: null == confirmation ? _self.confirmation : confirmation // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InviteKind,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole?,
  ));
}

}


/// Adds pattern-matching-related methods to [InviteSignUp].
extension InviteSignUpPatterns on InviteSignUp {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InviteSignUp value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InviteSignUp() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InviteSignUp value)  $default,){
final _that = this;
switch (_that) {
case _InviteSignUp():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InviteSignUp value)?  $default,){
final _that = this;
switch (_that) {
case _InviteSignUp() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String fullName,  String whatsApp,  String password,  String confirmation,  InviteKind kind,  ClubRole? role)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InviteSignUp() when $default != null:
return $default(_that.code,_that.fullName,_that.whatsApp,_that.password,_that.confirmation,_that.kind,_that.role);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String fullName,  String whatsApp,  String password,  String confirmation,  InviteKind kind,  ClubRole? role)  $default,) {final _that = this;
switch (_that) {
case _InviteSignUp():
return $default(_that.code,_that.fullName,_that.whatsApp,_that.password,_that.confirmation,_that.kind,_that.role);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String fullName,  String whatsApp,  String password,  String confirmation,  InviteKind kind,  ClubRole? role)?  $default,) {final _that = this;
switch (_that) {
case _InviteSignUp() when $default != null:
return $default(_that.code,_that.fullName,_that.whatsApp,_that.password,_that.confirmation,_that.kind,_that.role);case _:
  return null;

}
}

}

/// @nodoc


class _InviteSignUp extends InviteSignUp {
  const _InviteSignUp({required this.code, required this.fullName, required this.whatsApp, required this.password, required this.confirmation, required this.kind, this.role}): super._();
  

@override final  String code;
@override final  String fullName;
@override final  String whatsApp;
@override final  String password;
@override final  String confirmation;
/// O tipo do convite, lido da prévia. Decide se o cargo é perguntado.
@override final  InviteKind kind;
/// Só é usado em convite de fundador; no de parceiro o cargo vem do
/// convite, e o que estiver aqui é ignorado pelo banco.
@override final  ClubRole? role;

/// Create a copy of InviteSignUp
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InviteSignUpCopyWith<_InviteSignUp> get copyWith => __$InviteSignUpCopyWithImpl<_InviteSignUp>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InviteSignUp&&(identical(other.code, code) || other.code == code)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.whatsApp, whatsApp) || other.whatsApp == whatsApp)&&(identical(other.password, password) || other.password == password)&&(identical(other.confirmation, confirmation) || other.confirmation == confirmation)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.role, role) || other.role == role));
}


@override
int get hashCode => Object.hash(runtimeType,code,fullName,whatsApp,password,confirmation,kind,role);

@override
String toString() {
  return 'InviteSignUp(code: $code, fullName: $fullName, whatsApp: $whatsApp, password: $password, confirmation: $confirmation, kind: $kind, role: $role)';
}


}

/// @nodoc
abstract mixin class _$InviteSignUpCopyWith<$Res> implements $InviteSignUpCopyWith<$Res> {
  factory _$InviteSignUpCopyWith(_InviteSignUp value, $Res Function(_InviteSignUp) _then) = __$InviteSignUpCopyWithImpl;
@override @useResult
$Res call({
 String code, String fullName, String whatsApp, String password, String confirmation, InviteKind kind, ClubRole? role
});




}
/// @nodoc
class __$InviteSignUpCopyWithImpl<$Res>
    implements _$InviteSignUpCopyWith<$Res> {
  __$InviteSignUpCopyWithImpl(this._self, this._then);

  final _InviteSignUp _self;
  final $Res Function(_InviteSignUp) _then;

/// Create a copy of InviteSignUp
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? fullName = null,Object? whatsApp = null,Object? password = null,Object? confirmation = null,Object? kind = null,Object? role = freezed,}) {
  return _then(_InviteSignUp(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,whatsApp: null == whatsApp ? _self.whatsApp : whatsApp // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,confirmation: null == confirmation ? _self.confirmation : confirmation // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InviteKind,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as ClubRole?,
  ));
}


}

// dart format on
