import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Convite para colocar o ícone na tela inicial do celular.
///
/// O navegador dispara `beforeinstallprompt` **uma vez**, e antes de o Flutter
/// terminar de carregar. Por isso o evento é capturado em `web/index.html`, que
/// o guarda em `window.conviteInstalacao`; aqui só o usamos.
class PwaInstall {
  const PwaInstall();

  static const String _dismissedKey = 'convite-instalacao-dispensado';

  JSObject? get _deferred =>
      globalContext.getProperty<JSObject?>('conviteInstalacao'.toJS);

  bool get isAvailable => _deferred != null && !wasDismissed;

  /// Não volta depois de dispensado — a faixa aparece no primeiro acesso pelo
  /// celular e não insiste.
  bool get wasDismissed =>
      web.window.localStorage.getItem(_dismissedKey) != null;

  Future<bool> prompt() async {
    final deferred = _deferred;
    if (deferred == null) return false;

    deferred.callMethod<JSAny?>('prompt'.toJS);
    globalContext.setProperty('conviteInstalacao'.toJS, null);
    dismiss();
    return true;
  }

  void dismiss() => web.window.localStorage.setItem(_dismissedKey, '1');
}
