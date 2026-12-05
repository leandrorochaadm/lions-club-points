import 'dart:convert';
import 'dart:typed_data';

/// Bytes of a VAPID public key written in base64url, with or without the `=` padding.
Uint8List vapidKeyBytes(String base64UrlKey) => base64Url.decode(base64Url.normalize(base64UrlKey));
