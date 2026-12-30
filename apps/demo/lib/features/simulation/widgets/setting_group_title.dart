import 'package:material_ui/material_ui.dart';

/// Names the screen that the settings below it belong to.
class SettingGroupTitle extends StatelessWidget {
  const SettingGroupTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Text(
      title,
      style: TextTheme.of(context).titleSmall
          ?.copyWith(color: ColorScheme.of(context).primary),
    ),
  );
}
