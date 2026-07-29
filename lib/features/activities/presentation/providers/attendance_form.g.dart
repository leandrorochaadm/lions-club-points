// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attendance_form.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Envio da presença.
///
/// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
/// marcado é estado local da tela, do formulário: não é regra de negócio, é o
/// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
/// derrubar a marcação.

@ProviderFor(AttendanceForm)
final attendanceFormProvider = AttendanceFormFamily._();

/// Envio da presença.
///
/// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
/// marcado é estado local da tela, do formulário: não é regra de negócio, é o
/// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
/// derrubar a marcação.
final class AttendanceFormProvider
    extends $AsyncNotifierProvider<AttendanceForm, void> {
  /// Envio da presença.
  ///
  /// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
  /// marcado é estado local da tela, do formulário: não é regra de negócio, é o
  /// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
  /// derrubar a marcação.
  AttendanceFormProvider._({
    required AttendanceFormFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'attendanceFormProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$attendanceFormHash();

  @override
  String toString() {
    return r'attendanceFormProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  AttendanceForm create() => AttendanceForm();

  @override
  bool operator ==(Object other) {
    return other is AttendanceFormProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$attendanceFormHash() => r'15c78ab825f2734e060ee3fcfc0fd3cba8091c93';

/// Envio da presença.
///
/// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
/// marcado é estado local da tela, do formulário: não é regra de negócio, é o
/// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
/// derrubar a marcação.

final class AttendanceFormFamily extends $Family
    with
        $ClassFamilyOverride<
          AttendanceForm,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          (String, String)
        > {
  AttendanceFormFamily._()
    : super(
        retry: null,
        name: r'attendanceFormProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Envio da presença.
  ///
  /// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
  /// marcado é estado local da tela, do formulário: não é regra de negócio, é o
  /// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
  /// derrubar a marcação.

  AttendanceFormProvider call(String activityId, String clubId) =>
      AttendanceFormProvider._(argument: (activityId, clubId), from: this);

  @override
  String toString() => r'attendanceFormProvider';
}

/// Envio da presença.
///
/// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
/// marcado é estado local da tela, do formulário: não é regra de negócio, é o
/// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
/// derrubar a marcação.

abstract class _$AttendanceForm extends $AsyncNotifier<void> {
  late final _$args = ref.$arg as (String, String);
  String get activityId => _$args.$1;
  String get clubId => _$args.$2;

  FutureOr<void> build(String activityId, String clubId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}
