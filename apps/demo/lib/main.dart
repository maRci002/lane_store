import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TicklaneApp());
}

class TicklaneApp extends StatelessWidget {
  const TicklaneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Ticklane',
      home: Scaffold(body: Center(child: Text('Ticklane'))),
    );
  }
}
