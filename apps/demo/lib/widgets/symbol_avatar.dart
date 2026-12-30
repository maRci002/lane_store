import 'package:material_ui/material_ui.dart';

/// Stands in for the logo of an instrument.
class SymbolAvatar extends StatelessWidget {
  const SymbolAvatar(this.symbol, {super.key});

  final String symbol;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(child: Text(symbol.substring(0, 2))),
  );
}
