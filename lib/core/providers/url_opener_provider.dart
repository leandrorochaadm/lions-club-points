import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

part 'url_opener_provider.g.dart';

/// Opens an external address; answers false when nothing could open it.
typedef UrlOpener = Future<bool> Function(Uri url);

@Riverpod(keepAlive: true)
UrlOpener urlOpener(Ref ref) =>
    (url) => launchUrl(url, mode: LaunchMode.externalApplication);
