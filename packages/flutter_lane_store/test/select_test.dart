import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store/lane_store.dart';

/// A price is null until the first trade.
typedef Prices = List<int?>;

final class MarketViewModel {
  MarketViewModel(Prices prices) : _prices = Store(prices);

  final Store<Prices> _prices;

  Readable<Prices> get prices => _prices;

  void publish(Prices prices) => _prices.update((_) => prices);

  Future<void> load() => Lane(_prices).restart(() async* {
    yield (_) => [7];
  });

  Future<void> close() => _prices.close();
}

/// Shows one of the prices, and tells when it is built.
class PriceText extends StatelessWidget {
  const PriceText(this.index, {this.onBuild, super.key});

  final int index;
  final void Function(int index)? onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild?.call(index);
    final price = context.select((Prices prices) => prices[index]);
    return Text(price == null ? 'no price' : '$price');
  }
}

/// Has a row for each price.
class PriceList extends StatelessWidget {
  const PriceList({required this.lazy, super.key});

  final bool lazy;

  @override
  Widget build(BuildContext context) {
    final count = context.select((Prices prices) => prices.length);
    if (!lazy) {
      return Column(children: [for (var i = 0; i < count; i++) PriceText(i)]);
    }
    return ListView.builder(
      itemCount: count,
      itemBuilder: (_, index) => PriceText(index),
    );
  }
}

/// Starts to load when it enters the tree.
class PriceLoader extends StatefulWidget {
  const PriceLoader({super.key});

  @override
  State<PriceLoader> createState() => _PriceLoaderState();
}

class _PriceLoaderState extends State<PriceLoader> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<MarketViewModel>().load());
  }

  @override
  Widget build(BuildContext context) => const PriceText(0);
}

Widget market(MarketViewModel vm, Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: ViewModelScope(
    create: () => vm,
    source: (vm) => vm.prices,
    close: (vm) => vm.close(),
    child: child,
  ),
);

void main() {
  testWidgets('a change rebuilds only the widgets that show it', (
    tester,
  ) async {
    final vm = MarketViewModel([1, 2]);
    final builds = <int>[];
    await tester.pumpWidget(
      market(
        vm,
        Column(
          children: [
            PriceText(0, onBuild: builds.add),
            PriceText(1, onBuild: builds.add),
          ],
        ),
      ),
    );
    builds.clear();

    vm.publish([3, 2]);
    vm.publish([4, 2]); // Before the next frame, so it causes no other build.
    await tester.pump();

    expect(builds, [0]);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('a widget can select several parts', (tester) async {
    final vm = MarketViewModel([1, 2, 3]);
    var builds = 0;
    await tester.pumpWidget(
      market(
        vm,
        Builder(
          builder: (context) {
            builds++;
            final (a, b) = context.select((Prices p) => (p[0], p[1]));
            final count = context.select((Prices p) => p.length);
            return Text('$a $b of $count');
          },
        ),
      ),
    );

    vm.publish([1, 2, 30]);
    await tester.pump();
    expect(builds, 1);

    vm.publish([1, 20, 30]);
    await tester.pump();
    expect(find.text('1 20 of 3'), findsOneWidget);

    vm.publish([1, 20]);
    await tester.pump();
    expect(find.text('1 20 of 2'), findsOneWidget);
    expect(builds, 3);
  });

  testWidgets('a widget that switches to another item forgets the old one', (
    tester,
  ) async {
    final vm = MarketViewModel([1, 2]);
    final builds = <int>[];
    await tester.pumpWidget(market(vm, PriceText(0, onBuild: builds.add)));
    await tester.pumpWidget(market(vm, PriceText(1, onBuild: builds.add)));
    builds.clear();

    vm.publish([3, 2]);
    await tester.pump();
    expect(builds, isEmpty);

    vm.publish([3, 4]);
    await tester.pump();
    expect(builds, [1]);
  });

  testWidgets('selectors do not pile up when a widget rebuilds itself', (
    tester,
  ) async {
    final vm = MarketViewModel([1, 2]);
    late StateSetter rebuild;
    var calls = 0;
    await tester.pumpWidget(
      market(
        vm,
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            final price = context.select((Prices prices) {
              calls++;
              return prices[0];
            });
            return Text('$price');
          },
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      rebuild(() {});
      await tester.pump();
    }
    calls = 0;

    vm.publish([1, 3]);
    await tester.pump();

    expect(calls, 1);
  });

  testWidgets('a widget that stops selecting is left alone', (tester) async {
    final vm = MarketViewModel([1]);
    late StateSetter rebuild;
    var isHidden = false;
    var builds = 0;
    await tester.pumpWidget(
      market(
        vm,
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            builds++;
            if (isHidden) return const Text('hidden');
            return Text('${context.select((Prices prices) => prices[0])}');
          },
        ),
      ),
    );
    rebuild(() => isHidden = true);
    await tester.pump();
    builds = 0;

    for (var price = 2; price < 6; price++) {
      vm.publish([price]);
      await tester.pump();
    }

    // The scope learns about it only when the old selection changes.
    expect(builds, 1);
  });

  for (final lazy in [false, true]) {
    final list = lazy ? 'a lazy list' : 'a column';
    testWidgets('a row that disappears from $list breaks nothing', (
      tester,
    ) async {
      final vm = MarketViewModel([1, 2, 3]);
      await tester.pumpWidget(market(vm, PriceList(lazy: lazy)));
      expect(find.byType(PriceText), findsNWidgets(3));

      vm.publish([1, 5]);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(PriceText), findsNWidgets(2));
      expect(find.text('5'), findsOneWidget);
    });
  }

  testWidgets('a broken row is reported, and recovers with its data', (
    tester,
  ) async {
    final vm = MarketViewModel([1, null]);
    await tester.pumpWidget(
      market(
        vm,
        const Column(
          children: [
            SizedBox(height: 20, child: PriceText(0)),
            SizedBox(height: 20, child: PriceText(1)),
          ],
        ),
      ),
    );

    vm.publish([3]);
    await tester.pump();
    expect(tester.takeException(), isRangeError);
    expect(find.text('3'), findsOneWidget); // The other row still works.

    vm.publish([3, null]); // The same as before the error.
    await tester.pump();
    expect(find.text('no price'), findsOneWidget);
  });

  testWidgets('a load can start in initState', (tester) async {
    final vm = MarketViewModel([1]);
    await tester.pumpWidget(market(vm, const PriceLoader()));
    expect(find.text('1'), findsOneWidget);

    await tester.pump();
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('each scope above a widget is followed on its own', (
    tester,
  ) async {
    final outer = MarketViewModel([1]);
    final inner = MarketViewModel([2]);
    final name = Store('AAPL');
    final text = Builder(
      builder: (context) {
        final title = context.select((String name) => name);
        final price = context.select((Prices prices) => prices[0]);
        return Text('$title $price');
      },
    );
    await tester.pumpWidget(
      ViewModelScope(
        create: () => name,
        source: (name) => name,
        close: (name) => name.close(),
        child: market(outer, market(inner, text)),
      ),
    );
    expect(find.text('AAPL 2'), findsOneWidget); // The nearest price.

    name.update((_) => 'MSFT');
    await tester.pump();
    expect(find.text('MSFT 2'), findsOneWidget);

    inner.publish([3]);
    await tester.pump();
    expect(find.text('MSFT 3'), findsOneWidget);
  });

  testWidgets('a widget that moves to another scope follows that one', (
    tester,
  ) async {
    final first = MarketViewModel([1]);
    final second = MarketViewModel([2]);
    final builds = <int>[];
    final price = PriceText(0, key: GlobalKey(), onBuild: builds.add);
    Widget screen({required bool moved}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          market(first, moved ? const SizedBox() : price),
          market(second, moved ? price : const SizedBox()),
        ],
      ),
    );
    await tester.pumpWidget(screen(moved: false));
    await tester.pumpWidget(screen(moved: true));
    expect(find.text('2'), findsOneWidget);
    builds.clear();

    first.publish([3]);
    await tester.pump();
    expect(builds, isEmpty);

    second.publish([4]);
    await tester.pump();
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('select in a callback is refused and changes nothing', (
    tester,
  ) async {
    final vm = MarketViewModel([1, 2]);
    await tester.pumpWidget(
      market(
        vm,
        Builder(
          builder: (context) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.select((Prices prices) => prices[1]),
            child: Text('${context.select((Prices prices) => prices[0])}'),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(GestureDetector));
    expect(tester.takeException(), isAssertionError);

    vm.publish([3, 2]);
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
  });

  final builders = <String, Widget>{
    'an itemBuilder': ListView.builder(
      itemCount: 1,
      itemBuilder: (context, index) =>
          Text('${context.select((Prices prices) => prices[index])}'),
    ),
    'a LayoutBuilder': LayoutBuilder(
      builder: (context, _) =>
          Text('${context.select((Prices prices) => prices[0])}'),
    ),
  };
  for (final MapEntry(key: place, value: widget) in builders.entries) {
    testWidgets('select in $place is refused', (tester) async {
      await tester.pumpWidget(market(MarketViewModel([1]), widget));

      expect(tester.takeException(), isAssertionError);
    });
  }

  testWidgets('without a scope, the error names the missing type', (
    tester,
  ) async {
    await tester.pumpWidget(const PriceText(0));

    expect(
      tester.takeException(),
      isFlutterError.having(
        (error) => error.toString(),
        'message',
        contains('List<int?>'),
      ),
    );
  });
}
