/// Formats an amount of cents, such as $1,234.50.
String formatMoney(int cents) {
  final dollars = '${cents ~/ 100}'.replaceAll(
    RegExp(r'\B(?=(\d{3})+$)'), // Before every group of three digits.
    ',',
  );
  return '\$$dollars.${_twoDigits(cents % 100)}';
}

/// Formats a relative change, such as +1.20% for 0.012.
String formatChange(double change) {
  final percent = (change * 100).toStringAsFixed(2);
  return '${change < 0 ? '' : '+'}$percent%';
}

/// Formats the time of the day, such as 09:05:00.
String formatTime(DateTime time) =>
    [time.hour, time.minute, time.second].map(_twoDigits).join(':');

String _twoDigits(int number) => '$number'.padLeft(2, '0');
