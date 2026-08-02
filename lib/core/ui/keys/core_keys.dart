// Chaves de widget dos componentes transversais de `core/ui/`.
//
// Convenção do valor: `<contexto>-<elemento>`, minúsculo, com hífen. Item de
// coleção é função — recebe o `id` — para o teste apontar uma linha
// específica sem depender da ordem da lista nem do texto exibido.
//
// Ver a doc de `core/ui/keys.dart` para o porquê deste arquivo existir.
library;

import 'package:flutter/widgets.dart';

/// Chaves de `AsyncView` — fronteira **notifier → widget, para leitura**.
abstract final class AsyncViewKeys {
  /// Esqueleto exibido enquanto não há dado (padrão ou customizado).
  static const Key loading = Key('async-view-loading');

  /// Faixa de erro montada a partir da `Failure` do `AsyncValue`.
  static const Key error = Key('async-view-error');
}

/// Chaves de `SubmitBar` — fronteira **widget → notifier, para escrita**.
abstract final class SubmitBarKeys {
  /// Botão principal de envio.
  static const Key submit = Key('submit-bar-submit');

  /// Ação secundária, à esquerda do botão principal.
  static const Key secondary = Key('submit-bar-secondary');

  /// Faixa de erro acima do botão.
  static const Key errorBanner = Key('submit-bar-error-banner');
}

/// Chaves dos estados compartilhados de `state_views.dart`.
abstract final class StateViewsKeys {
  static const Key emptyView = Key('state-views-empty');
  static const Key emptyAction = Key('state-views-empty-action');
  static const Key errorView = Key('state-views-error');
  static const Key retry = Key('state-views-retry');
  static const Key listSkeleton = Key('state-views-list-skeleton');
}

/// Chaves de `NoClubView`.
abstract final class NoClubViewKeys {
  /// Ação principal: seguir para o cadastro do clube. É o caminho de quem
  /// criou a conta pelo convite e parou no meio.
  static const Key registerClub = Key('no-club-view-register-club');
  static const Key signOut = Key('no-club-view-sign-out');
}

/// Chave do `SignOutButton` — o botão de sair da `AppBar` das telas sem gaveta.
abstract final class SignOutKeys {
  static const Key button = Key('sign-out-button');
}

/// Chaves de `CatalogPage` — tela de manutenção de tipos de atividade e de
/// motivos de pontos avulsos.
abstract final class CatalogPageKeys {
  static const Key addButton = Key('catalog-page-add');
  static const Key dialogName = Key('catalog-page-dialog-name');
  static const Key dialogPoints = Key('catalog-page-dialog-points');
  static const Key dialogSave = Key('catalog-page-dialog-save');
  static const Key dialogBack = Key('catalog-page-dialog-back');

  /// Linha de um item do catálogo.
  static Key row(String id) => Key('catalog-page-row-$id');

  /// Menu de ações (editar/arquivar) de um item do catálogo.
  static Key rowMenu(String id) => Key('catalog-page-row-menu-$id');
}

/// Chaves de `copyToClipboard` — o socorro quando o navegador recusa a cópia.
abstract final class CopyKeys {
  static const Key manualDialog = Key('copy-manual-dialog');

  /// O texto selecionável. É a última saída se o botão falhar de novo, e por
  /// isso tem chave própria: o teste precisa provar que ele está lá.
  static const Key manualText = Key('copy-manual-text');
  static const Key manualCopy = Key('copy-manual-copy');
  static const Key manualClose = Key('copy-manual-close');
}

/// Chaves de `InstallBanner`.
abstract final class InstallBannerKeys {
  static const Key install = Key('install-banner-install');
  static const Key later = Key('install-banner-later');
}

/// Chaves de `AppScaffold`.
abstract final class AppScaffoldKeys {
  static const Key scaffold = Key('app-scaffold-root');

  /// Seta de voltar. No iPhone instalado é a **única** saída da tela: não há
  /// botão do sistema nem barra do navegador.
  static const Key backButton = Key('app-scaffold-back');
}
