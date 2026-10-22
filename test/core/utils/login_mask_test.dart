import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';

TextEditingValue _type(String text, {String old = ''}) => Masks.login.formatEditUpdate(
  TextEditingValue(text: old),
  TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  ),
);

void main() {
  test('digits get the phone mask', () {
    expect(_type('69999990001').text, '(69) 99999-0001');
  });

  test('+55 is cut to 11 digits like Masks.phone', () {
    const input = '+55 69 99999-0001';
    final expected = Masks.phone.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: input,
        selection: TextSelection.collapsed(offset: input.length),
      ),
    );
    expect(_type(input).text, expected.text);
    expect(RegExp(r'\d').allMatches(_type(input).text).length, 11);
  });

  test('letters and @ pass through untouched', () {
    expect(_type('admin@exemplo.com').text, 'admin@exemplo.com');
    expect(_type('admin').text, 'admin');
  });

  test('deleting the letters brings the mask back', () {
    expect(_type('6999').text, '(69) 99');
  });
}
