import 'package:lane_store_demo/widgets/format.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a change with its sign, so it can be read without the color too.
class ChangeText extends StatelessWidget {
  const ChangeText(this.change, {super.key});

  final double change;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shade = theme.brightness == Brightness.light ? 700 : 300;
    return Text(
      formatChange(change),
      style: theme.textTheme.bodySmall?.copyWith(
        color: (change < 0 ? Colors.red : Colors.green)[shade],
      ),
    );
  }
}
