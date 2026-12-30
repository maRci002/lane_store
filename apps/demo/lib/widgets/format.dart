/// Formats an amount of cents, such as $1,234.50.
String formatMoney(int cents) {
  final dollars = '${cents ~/ 100}'.replaceAll(
    RegExp(r'\B(?=(\d{3})+$)'), // Before every group of three digits.
    ',',
  );
  return '\$$dollars.${_twoDigits(cents % 100)}';
}

String _twoDigits(int number) => '$number'.padLeft(2, '0');
