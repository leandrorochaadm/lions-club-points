import 'package:freezed_annotation/freezed_annotation.dart';

part 'zip_code.freezed.dart';

/// Validated zip code, digits only. Used to find the city and never stored.
@freezed
abstract class ZipCode with _$ZipCode {
  const factory ZipCode({required String digits}) = _ZipCode;

  static const int digitCount = 8;

  static final RegExp _nonDigits = RegExp('[^0-9]');

  // REQ-101: only the digits count, and there must be exactly [digitCount] of them.
  static ZipCode? tryParse(String raw) {
    final digits = raw.replaceAll(_nonDigits, '');
    return digits.length == digitCount ? ZipCode(digits: digits) : null;
  }
}
