import 'categories.dart';
String? sizeFromLabel(String? labelText, String category) {
  if (labelText == null) return null;

  final text = labelText.toUpperCase();
  final sizes = groupOf(category).sizes;

  if (sizes == shoeSizes) {
    final number = _europeanNumber(text);
    return shoeSizes.contains('$number') ? '$number' : null;
  }

  if (sizes.contains('Univerzalna') &&
      RegExp(r'\b(ONE SIZE|ONESIZE|OS|UNI|UNIVERZALNA|TU)\b').hasMatch(text)) {
    return 'Univerzalna';
  }

  final waist = RegExp(r'\bW\s?(\d{2})\b').firstMatch(text);
  if (waist != null) return _fromWaist(int.parse(waist[1]!));

  final letters = RegExp(
    r'(?<![A-Z0-9])(XS|S|M|L|XXL|2XL|XL)(?![A-Z0-9])',
  ).firstMatch(text);
  if (letters != null) return letters[1] == '2XL' ? 'XXL' : letters[1];

  return _fromEuropean(_europeanNumber(text));
}

int? _europeanNumber(String text) {
  final marked = RegExp(r'\bEUR?\s*:?\s*(\d{2})(?!\d)').firstMatch(text);
  if (marked != null) return int.parse(marked[1]!);

  if (RegExp(r'\b(UK|USA?|FR|F|IT|I|MEX|JP|CN)\b').hasMatch(text)) return null;

  final plain = RegExp(r'(?<!\d)(\d{2})(?!\d)').firstMatch(text);
  return plain == null ? null : int.parse(plain[1]!);
}

String? _fromEuropean(int? number) => switch (number) {
  32 || 34 => 'XS',
  36 => 'S',
  38 => 'M',
  40 => 'L',
  42 => 'XL',
  44 => 'XXL',
  46 => 'S',
  48 => 'M',
  50 => 'L',
  52 => 'XL',
  54 => 'XXL',
  _ => null,
};

String? _fromWaist(int inches) => switch (inches) {
  >= 23 && <= 25 => 'XS',
  26 || 27 => 'S',
  28 || 29 => 'M',
  30 || 31 => 'L',
  32 || 33 => 'XL',
  34 || 35 => 'XXL',
  _ => null,
};
