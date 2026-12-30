import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // The UI may use everything else, but nothing else may use the UI. So the
  // rest can be tested, and could be used, without Flutter.
  test('only the UI depends on Flutter', () {
    final ui = RegExp(r'widgets/|(main|app|home_tab|_screen|_panel)\.dart$');
    final flutter = RegExp('^(dart:ui|package:(flutter|material_ui))');
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => !ui.hasMatch(file.path.replaceAll(r'\', '/')));

    final wrong = [
      for (final file in files)
        for (final import in _imports(file))
          if (flutter.hasMatch(import) || ui.hasMatch(import))
            '${file.path} imports $import',
    ];

    expect(files, isNotEmpty);
    expect(wrong, isEmpty);
  });
}

Iterable<String> _imports(File file) => RegExp(
  '^(?:import|export) [\'"](.+?)[\'"]',
  multiLine: true,
).allMatches(file.readAsStringSync()).map((match) => match[1]!);
