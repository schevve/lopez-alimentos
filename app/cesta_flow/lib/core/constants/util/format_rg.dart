import 'package:cesta_flow/core/constants/util/format_cpf.dart';
import 'package:flutter/services.dart';

const kRgMaxDigits = 9;

String formatRg(String rawRg) {
  final digits = onlyDigits(rawRg);
  if (digits.isEmpty) return '';
  final capped = digits.length > kRgMaxDigits
      ? digits.substring(0, kRgMaxDigits)
      : digits;
  return _maskRgDigits(capped);
}

String _maskRgDigits(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i == 2 || i == 5) buffer.write('.');
    if (i == 8) buffer.write('-');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Máscara incremental de RG (use com [FilteringTextInputFormatter.digitsOnly]).
class RgInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text;
    if (digits.length > kRgMaxDigits) {
      return oldValue;
    }
    final buffer = StringBuffer();
    var cursor = 0;
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5) buffer.write('.');
      if (i == 8) buffer.write('-');
      buffer.write(digits[i]);
      if (i < newValue.selection.extentOffset) cursor = buffer.length;
    }
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}