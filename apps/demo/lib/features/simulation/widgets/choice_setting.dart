import 'package:material_ui/material_ui.dart';

/// Lets the user pick one of a few values.
class ChoiceSetting<T> extends StatelessWidget {
  const ChoiceSetting({
    required this.title,
    required this.choices,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String title;

  /// The values and their labels.
  final List<(T, String)> choices;

  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    // On a narrow screen the buttons go below the title.
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(title),
        SegmentedButton(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            visualDensity: VisualDensity.compact,
          ),
          segments: [
            for (final (value, label) in choices)
              ButtonSegment(value: value, label: Text(label)),
          ],
          selected: {selected},
          onSelectionChanged: (values) => onSelected(values.single),
        ),
      ],
    ),
  );
}
