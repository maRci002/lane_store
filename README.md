# lane_store

A small state management library for Dart and Flutter, with a demo trading app. State changes synchronously, and asynchronous work runs on *lanes*. Only one operation at a time may change the state through a lane, so a late reply cannot overwrite newer data.

[![CI](https://github.com/maRci002/lane_store/actions/workflows/ci.yaml/badge.svg)](https://github.com/maRci002/lane_store/actions/workflows/ci.yaml)

**[Try the live demo](https://marci002.github.io/lane_store/)** in the browser, without installing anything.

![The trades of the demo beside the simulation panel. The activity log shows that a refresh has replaced a page load.](docs/images/trades.png)

| Folder | Content |
| --- | --- |
| [`packages/lane_store`](packages/lane_store) | The library in pure Dart: `Store`, `Readable`, `Lane` and `LaneObserver`. It has no dependencies. |
| [`packages/flutter_lane_store`](packages/flutter_lane_store) | Connects it to widgets: `ViewModelScope`, `ValueScope`, `context.select` and `context.read`. |
| [`apps/demo`](apps/demo) | Ticklane, a trading app with simulated data. |

## A counter

A view model is a plain Dart class:

```dart
final class CounterViewModel {
  final _count = Store(0);

  Readable<int> get count => _count;

  void increment() => _count.update((n) => n + 1);

  Future<void> close() => _count.close();
}
```

The scope creates it, offers it to the widgets below, and closes it when it leaves the tree:

```dart
class CounterScreen extends StatelessWidget {
  const CounterScreen({super.key});

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () => CounterViewModel(),
    source: (vm) => vm.count,
    close: (vm) => vm.close(),
    child: const CounterButton(),
  );
}

class CounterButton extends StatelessWidget {
  const CounterButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => context.read<CounterViewModel>().increment(),
    child: Text('${context.select((int count) => count)}'),
  );
}
```

`context.select` rebuilds the widget only when the selected part of the state changes. `context.read` returns the view model, to call its methods.

## Lanes

The user can refresh the trades while the next page is still loading. That page belongs to the old list, so it must not get into the new one. Both operations write the same list, so they share a lane:

```dart
final _state = Store(const TradesState());
late final _pages = Lane(_state);

// Replaces the running operation.
Future<void> refresh() => _pages.restart(() async* {
  yield (s) => s.copyWith(status: TradesStatus.loading);
  final page = await _repository.fetchPage();
  yield (s) => s.copyWith(status: TradesStatus.loaded, trades: page.trades);
});

// Skipped while another operation is running.
Future<void> loadMore() => _pages.drop(() async* {
  yield (s) => s.copyWith(status: TradesStatus.paginating);
  final page = await _repository.fetchPage(after: _state.value.nextCursor);
  yield (s) => s.copyWith(
    status: TradesStatus.loaded,
    trades: [...s.trades, ...page.trades],
  );
});
```

An operation yields changes and not finished states, so a change that was made while it was waiting is kept. Every `yield` is also a stopping point: an operation that was replaced, or whose screen was closed, ends there. So the code needs no `isClosed` check after an `await`.

The example leaves out the cursor and the failures. [`TradesViewModel`](apps/demo/lib/features/trades/trades_view_model.dart) has them all.

## Run it

The project uses Flutter 3.50.4, pinned with [FVM](https://fvm.app). With FVM, run `fvm install` once and put `fvm` before every command below. Without FVM, use a Flutter version with Dart 3.14 or newer.

The demo is a mobile app, but it also runs in a browser with `flutter run -d chrome`:

```sh
flutter pub get
cd apps/demo
flutter run
```

Every package has its own tests:

```sh
cd packages/lane_store
dart test
dart test -p chrome
```

```sh
cd packages/flutter_lane_store
flutter test
```

```sh
cd apps/demo
flutter test
```

Disposal and resource cleanup are tested in [`close_test.dart`](packages/lane_store/test/close_test.dart) for the store, its operations and its feeds, and in [`view_model_scope_test.dart`](packages/flutter_lane_store/test/view_model_scope_test.dart) for the scope.

## What the demo shows

The portfolio is static data, the markets are a price feed that never stops, and the trades are an infinite scrolling list. The prices and the trades are generated, so there is no server to set up.

<img src="docs/images/portfolio.png" width="260" alt="The portfolio while a row is dragged to another place."> <img src="docs/images/markets.png" width="260" alt="The markets. Every row shows how many times it was built.">

The icon at the top right opens the simulation panel, which a wide window shows from the start. It makes the requests slow or lets them fail, holds back the next page, and disconnects the price feed. Its activity log shows what the lanes did.

| Topic | Where | Try this |
| --- | --- | --- |
| Reactivity | Markets | Every row counts how many times it was built. Only the row with a new price counts up. |
| Data flow | Portfolio | Drag a row to another place, or hide the balances. The widget calls the view model, the view model changes the store, and only the widgets that show the changed part are rebuilt. |
| Concurrency | Trades | Turn on "Hold the next page", scroll to the end, and refresh. Then turn it off: the held page arrives, but it does not get into the new list. The log shows that the refresh has replaced it, and that the lane has dropped the calls that came while it was busy. |
| API design | [`TradesViewModel`](apps/demo/lib/features/trades/trades_view_model.dart), [`MarketsViewModel`](apps/demo/lib/features/markets/markets_view_model.dart) | Paging, refreshing, retrying and a live feed are a few lines each, without a base class or a flag. |
| Cleanup | Any other tab | Leave the markets or the trades. The log shows that the price feed or the running request was closed. |

A failed request appears in the log as `completed`, because the operation has turned the failure into state. `failed` would mean a bug.

## Architecture

The demo follows MVVM, and the data flows in one direction:

```mermaid
flowchart LR
  Widget -- "context.read" --> VM["View model"]
  VM -- "update or lane" --> Store
  Store -- "context.select" --> Widget
  VM -- "asks" --> Interface["TradeRepository, MarketFeed"]
  Simulated["SimulatedTradeRepository, SimulatedMarketFeed"] -. "implement" .-> Interface
```

The main decisions, with the alternatives and the consequences in the linked records:

- **Composition, no base class.** A view model owns a `Store` and shows it to the widgets as a read-only `Readable`. ([ADR 1](docs/decisions/0001-composition-and-state-updates.md))
- **Synchronous updates.** The listeners are called before `update` returns. With an asynchronous notification, a dropped row of a reorderable list flickers on the web. ([ADR 1](docs/decisions/0001-composition-and-state-updates.md))
- **The rule belongs to the data.** Operations that write the same data share a lane. The lane defines which operations compete, and the call decides what happens when the lane is busy: `restart` or `drop`. ([ADR 2](docs/decisions/0002-lane-based-concurrency.md))
- **Expected failures are state, any other error is a bug.** The operation turns a `Failure` into state. A bug reaches the caller or the global error handler. ([ADR 2](docs/decisions/0002-lane-based-concurrency.md))
- **Everything has one owner.** The scope closes the view model, the view model closes its store, and the store ends its listeners, operations and subscriptions. ([ADR 3](docs/decisions/0003-flutter-integration-and-lifecycle.md))
- **The scope decides how long a state lives.** The markets and the trades live as long as their tab is open. The portfolio lives above the tabs, so its order is kept. ([`app.dart`](apps/demo/lib/app.dart), [`home_screen.dart`](apps/demo/lib/features/home/home_screen.dart))

## How the UI and the domain stay apart

- `lane_store` knows nothing about Flutter. Only widgets import `flutter_lane_store`.
- `lib/domain` holds the data types and two interfaces, `TradeRepository` and `MarketFeed`. The view models know only these. `lib/data` has a simulated version of both, and `SimulatedServer` puts them together. With a real server, the three screens and their view models would stay the same. Only `app.dart`, the files in `features/home` and the simulation panel know the simulated one.
- A repository throws a `Failure`, the view model puts it into the state, and the `FailureText` widget finds the words for it.
- A [test](apps/demo/test/architecture_test.dart) fails if anything but the UI imports Flutter.

## Packages

The two libraries need only Dart and Flutter. There is no state management package anywhere, not even for the tests.

| Package | Used by | Why |
| --- | --- | --- |
| [`equatable`](https://pub.dev/packages/equatable) | Demo | Compares the states by value, so a change that changes nothing rebuilds nothing. It saves writing `==` and `hashCode` for every class. |
| [`material_ui`](https://pub.dev/packages/material_ui) | Demo | The official Material widgets. They have moved from the Flutter framework to this package. |
| [`flutter_lints`](https://pub.dev/packages/flutter_lints), [`test`](https://pub.dev/packages/test), `flutter_test` | Development | Lint rules and tests. |

## Trade-offs

- **`async*` instead of an `emit` callback.** A replaced operation stops at its next `yield` by itself. In exchange, fewer developers know generators, and the first change comes shortly after the call, not at once.
- **The state is found by its type.** `context.select((TradesState s) => s.status)` is short, but a missing scope is found only at runtime. Of two scopes with the same state type, the inner one hides the outer one.
- **`ViewModelScope` takes three functions.** An interface with `state` and `close()` would need fewer, but then every view model would have to implement a type of the library.
- **Own listeners instead of `ValueNotifier`.** One failing listener must not silence the others, and a listener must be able to close the store. This is our own code, so it needs its own tests.
- **Only the open tab is alive.** No hidden screen keeps a feed running, but the trades start over when the user comes back. If that matters, their scope can move above the tabs, like the one of the portfolio.

## Known limitations

- A request that was already sent is not aborted, only its result is ignored.
- `close()` returns a future that completes when the running operations have cleaned up. If a request never answers, it never completes. The screen does not wait for it.
- In three rare cases, Dart does not report the end of a cleanup correctly, so this future completes too early, too late or never. An error in the cleanup of a feed that ends by itself can be reported twice. [ADR 3](docs/decisions/0003-flutter-integration-and-lifecycle.md) has the details.
- If an operation throws just when it is replaced or closed, that error may be lost. The state stays correct. ([ADR 2](docs/decisions/0002-lane-based-concurrency.md))
- `context.select` works only in the `build` method of a widget. In an `itemBuilder` or a `LayoutBuilder`, an assert explains what to do instead.
- The demo is in English only, and it forgets everything when it is closed. The iOS project was generated but never built, because that needs a Mac.

## With more time

- Let an operation hear that it was cancelled, so that a repository could abort its request.
- Add more rules for a busy lane, such as a queue for orders that must all be sent, once a screen needs one.
- Derive a state from several stores, such as the portfolio value from live prices.

## How AI was used

I designed the architecture and made the technical decisions. I used Claude Code to implement most of the code and documentation, and OpenAI Codex to review the implementation and challenge the design.

- **Design before code.** The alternatives were compared, and the ideas were tried in a throwaway prototype, before the first commit here. The accepted and the rejected options are in the [decision records](docs/decisions).
- **Two agents with different roles.** Claude Code wrote the code, and OpenAI Codex reviewed it. A finding needed a failing test or exact steps, and the review kept proven bugs, suspicions and matters of taste apart.
- **Written rules.** [`AGENTS.md`](AGENTS.md) holds the rules for every agent, and CI checks whatever a machine can check.
- **What the review found.** For example, cancelling one stream may make another one fail, so `close()` has to end every operation before it cancels the first. And an error thrown in `dispose` would keep Flutter from disposing the other widgets.
- **What came from me.** For example, the synchronous updates go back to a [flicker that I reported for Bloc](https://github.com/felangel/bloc/issues/3896), and the `copyWith` of the states follows [my answer on Stack Overflow](https://stackoverflow.com/a/72099971/4609658).

The agents never push. I merge every pull request myself, after CI has passed.

## License

[MIT](LICENSE)
