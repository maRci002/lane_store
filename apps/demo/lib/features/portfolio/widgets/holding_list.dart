import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_state.dart';
import 'package:lane_store_demo/features/portfolio/portfolio_view_model.dart';
import 'package:lane_store_demo/features/portfolio/widgets/holding_row.dart';
import 'package:material_ui/material_ui.dart';

class HoldingList extends StatelessWidget {
  const HoldingList({super.key});

  @override
  Widget build(BuildContext context) {
    final holdings = context.select((PortfolioState s) => s.holdings);
    // A dragged row moves to the nearest overlay. This one is below the scope of
    // the view model wherever that is, so the row can still select its data.
    return Overlay.wrap(
      child: ReorderableListView.builder(
        buildDefaultDragHandles: false,
        itemCount: holdings.length,
        itemBuilder: (_, index) => ValueScope(
          key: ValueKey(holdings[index].instrument),
          value: holdings[index],
          child: Row(
            children: [
              const Expanded(child: HoldingRow()),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.drag_handle, semanticLabel: 'Move'),
                ),
              ),
            ],
          ),
        ),
        onReorderItem: (from, to) =>
            context.read<PortfolioViewModel>().move(from, to),
      ),
    );
  }
}
