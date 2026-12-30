import 'package:material_ui/material_ui.dart';

enum HomeTab {
  portfolio('Portfolio', Icons.pie_chart_outline),
  markets('Markets', Icons.show_chart);

  const HomeTab(this.label, this.icon);

  final String label;
  final IconData icon;
}
