import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_lane_store/flutter_lane_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store/lane_store.dart';

final class CounterViewModel {
  final _count = Store(0);

  Readable<int> get count => _count;

  void increment() => _count.update((n) => n + 1);

  /// Shows the numbers of a live feed.
  Future<void> watch(Stream<int> feed) => Lane(_count).restart(
    () => feed.map(
      (next) =>
          (_) => next,
    ),
  );

  Future<void> close() => _count.close();
}

/// A source that fails when the scope stops listening.
final class BrokenSource implements Readable<int> {
  @override
  int get value => 0;

  @override
  void Function() listen(void Function() onChange) =>
      () => throw StateError('bug');
}

class IncrementButton extends StatelessWidget {
  const IncrementButton({super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => context.read<CounterViewModel>().increment(),
  );
}

Widget counterScope({
  required CounterViewModel Function() create,
  Future<void> Function(CounterViewModel vm)? close,
  Widget child = const IncrementButton(),
  Key? key,
}) => ViewModelScope(
  key: key,
  create: create,
  source: (vm) => vm.count,
  close: close ?? (CounterViewModel vm) => vm.close(),
  child: child,
);

void main() {
  testWidgets('a widget below the scope can call the view model', (
    tester,
  ) async {
    final vm = CounterViewModel();
    await tester.pumpWidget(counterScope(create: () => vm));

    await tester.tap(find.byType(IncrementButton));

    expect(vm.count.value, 1);
  });

  testWidgets('the view model is created once and closed once', (tester) async {
    final log = <String>[];
    Widget screen(Widget child) => counterScope(
      create: () {
        log.add('created');
        return CounterViewModel();
      },
      close: (vm) {
        log.add('closed');
        return vm.close();
      },
      child: child,
    );

    await tester.pumpWidget(screen(const SizedBox()));
    await tester.pumpWidget(screen(const IncrementButton()));
    expect(log, ['created']);

    await tester.pumpWidget(const SizedBox());
    expect(log, ['created', 'closed']);
  });

  testWidgets('another key starts over with a new view model', (tester) async {
    final first = CounterViewModel();
    final second = CounterViewModel();
    await tester.pumpWidget(
      counterScope(key: const ValueKey(1), create: () => first),
    );
    await tester.pumpWidget(
      counterScope(key: const ValueKey(2), create: () => second),
    );

    await tester.tap(find.byType(IncrementButton));

    expect(first.increment, throwsStateError); // It is closed.
    expect(second.count.value, 1);
  });

  testWidgets('leaving the screen disconnects a live feed', (tester) async {
    final feed = StreamController<int>();
    var stopped = false;
    await tester.pumpWidget(
      counterScope(
        create: () {
          final vm = CounterViewModel();
          unawaited(vm.watch(feed.stream).then((_) => stopped = true));
          return vm;
        },
      ),
    );
    expect(feed.hasListener, isTrue);

    await tester.pumpWidget(const SizedBox());

    expect((feed.hasListener, stopped), (false, true));
  });

  testWidgets('an error in close goes to the zone', (tester) async {
    final errors = <Object>[];
    await tester.pumpWidget(
      counterScope(
        create: CounterViewModel.new,
        close: (_) async => throw StateError('bug'),
      ),
    );

    await runZonedGuarded(
      () => tester.pumpWidget(const SizedBox()),
      (error, _) => errors.add(error),
    );

    expect(errors, [isStateError]);
  });

  testWidgets('a source that throws still closes the view model', (
    tester,
  ) async {
    final vm = CounterViewModel();
    await tester.pumpWidget(
      ViewModelScope<CounterViewModel, int>(
        create: () => vm,
        source: (_) => throw StateError('bug'),
        close: (vm) => vm.close(),
        child: const SizedBox(),
      ),
    );

    expect(tester.takeException(), isStateError);
    expect(vm.increment, throwsStateError); // It is closed.
  });

  testWidgets('the view model may change its state in create and close', (
    tester,
  ) async {
    final vm = CounterViewModel();
    await tester.pumpWidget(
      counterScope(
        create: () => vm..increment(),
        close: (vm) {
          vm.increment();
          return vm.close();
        },
      ),
    );

    await tester.pumpWidget(const SizedBox());

    expect(vm.count.value, 2);
  });

  testWidgets('a close that throws at once does not stop the next scope', (
    tester,
  ) async {
    final errors = <Object>[];
    final next = CounterViewModel();
    await tester.pumpWidget(
      Column(
        children: [
          counterScope(
            create: CounterViewModel.new,
            close: (_) => throw StateError('bug'),
            child: const SizedBox(),
          ),
          counterScope(create: () => next, child: const SizedBox()),
        ],
      ),
    );

    await runZonedGuarded(
      () => tester.pumpWidget(const SizedBox()),
      (error, _) => errors.add(error),
    );

    expect(errors, [isStateError]);
    expect(next.increment, throwsStateError); // It is closed.
  });

  testWidgets('a source that fails to stop does not keep a scope open', (
    tester,
  ) async {
    final errors = <Object>[];
    final broken = CounterViewModel();
    final next = CounterViewModel();
    await tester.pumpWidget(
      Column(
        children: [
          ViewModelScope(
            create: () => broken,
            source: (_) => BrokenSource(),
            close: (vm) => vm.close(),
            child: const SizedBox(),
          ),
          counterScope(create: () => next, child: const SizedBox()),
        ],
      ),
    );

    await runZonedGuarded(
      () => tester.pumpWidget(const SizedBox()),
      (error, _) => errors.add(error),
    );

    expect(errors, [isStateError]);
    expect(broken.increment, throwsStateError); // It is closed.
    expect(next.increment, throwsStateError);
  });

  testWidgets('the nearest view model of a type wins', (tester) async {
    final outer = CounterViewModel();
    final inner = CounterViewModel();
    await tester.pumpWidget(
      counterScope(
        create: () => outer,
        child: counterScope(create: () => inner),
      ),
    );

    await tester.tap(find.byType(IncrementButton));

    expect((outer.count.value, inner.count.value), (0, 1));
  });

  testWidgets('without a scope, the error names the missing type', (
    tester,
  ) async {
    await tester.pumpWidget(const IncrementButton());

    await tester.tap(find.byType(IncrementButton));

    expect(
      tester.takeException(),
      isFlutterError.having(
        (error) => error.toString(),
        'message',
        contains('CounterViewModel'),
      ),
    );
  });
}
