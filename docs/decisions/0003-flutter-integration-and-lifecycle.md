# 3. Connect view models to Flutter through a scope

Status: Accepted, 2026-12-29

## Context

`lane_store` and the view models are pure Dart and know nothing about widgets. Something has to create the view model of a screen, rebuild the widgets when the state changes, and release everything when the screen goes away. A price feed can change the state many times a second, so only the widgets whose data has changed should rebuild.

## Decision

- `ViewModelScope` creates the view model, offers it to the widgets below, and closes it when it leaves the tree.
- `context.select` returns a part of the state and rebuilds the widget only when that part changes. `context.read` returns the view model, for example in `onPressed`. Both names come from `provider`, which many Flutter developers know. The library adds no other extension methods.
- Widgets are small and select their own data. A price row selects its own price, so a new price rebuilds that row and not the whole list.
- `ValueScope` offers a plain value, such as the item of a list row, to the widgets below, like `Provider.value`. They read it with `context.select`, so the row needs no parameter and can be `const`. It is not rebuilt together with the list, for example after a new page, and a change of its item rebuilds only the widgets that show the changed part.
- Everything has one owner. The scope closes the view model, the view model closes its store, and the store ends its listeners, lanes and subscriptions.
- `close()` works in two steps. Immediately, the state is frozen, listeners are removed, running operations are cancelled, and their callers stop waiting. Later, when the cancelled operations have finished their `finally` blocks, the returned future completes.
- Changing a closed store or starting work on it is a bug, as with `StreamController` and Bloc. `update` throws a `StateError`. `restart` and `drop` deliver it through their future, like every other error of an operation.

## Alternatives

- **`InheritedModel`.** Flutter's own way to depend on a part of inherited data. It [keeps every aspect a widget has asked for][inherited-model]. With selectors as aspects, they would pile up with every build, and a row that switched from AAPL to MSFT would still rebuild for AAPL. The scope has its own `InheritedElement`, which starts over at the first `select` of each build.
- **Builder widgets**, like `ValueListenableBuilder`. They need no extension methods, but add a level of nesting for every selected value.
- **A `ViewModel` interface** with `state` and `close()`. The scope would need two fewer parameters, but every view model would have to implement a type of the library.
- **A constructor parameter for the item of a row**, in place of `ValueScope`. The usual way, and enough for a simple row. But every widget in the row has to pass the item on, and all visible rows are rebuilt together with the list.

## Consequences

- `select` works only in the `build` method of a widget. In a callback, an `itemBuilder` or a `LayoutBuilder`, an assert explains what to do instead.
- A widget below the scope must not call `update` in `initState`, `build` or `dispose`. The scope is already listening, and Flutter refuses to rebuild it while it builds or removes widgets, as with `setState`. A load that starts with the screen therefore runs on a lane, whose first change comes after the build. Inside `create`, `update` is fine, because nobody is listening yet.
- When an item is removed, the selector of its row may throw while the scope checks which widgets to rebuild. The scope counts that as a change and marks the row for rebuilding. A removed row is gone before that happens, so the screen survives. In a row that stays, the selector throws again in `build`, where Flutter reports the error, so real bugs are not hidden. Such a row is built again after every change of the state, so it recovers when its data comes back.
- A widget that calls `select` only under a condition keeps its old selections after a build that selects nothing. Until one of them changes, their selectors may still run on every change of the state. That change rebuilds the widget one unneeded time and drops them.
- The state is found by its type, and so is the value of a `ValueScope`. If two scopes above a widget offer the same type, the nearest one wins. So a value needs a type of its own, such as `Trade`, and not `String`.
- A row that is dragged in a `ReorderableListView` is shown in an overlay, which is not below the scope of the screen. There `select` finds the state only if the screen has an `Overlay` of its own below the scope, and then the row also follows live data. A `ValueScope` around the row moves with it, but Flutter keeps the row as it was when the drag began, so a new value shows only after the drop.
- An app that also imports `provider` has to hide `ScopeContext`, or `ReadContext` and `SelectContext` of `provider`, because `read` and `select` would be ambiguous.
- The scope does not wait for `close()`. If a request never answers, that future never completes, but the screen still closes at once.
- `close()` learns from `StreamSubscription.cancel()` when a cleanup is over, and Dart gets this wrong in three rare cases. If a feed ends by itself and closes the store in its `onCancel`, the future completes too early. If the cleanup of a feed waits for a future that fails in another [error zone][error-zone], it never completes. If a stream inside `yield*` closes the store in its `onListen`, that stream stays connected, and the future completes only after the stream has ended. The state is frozen in all three. Cancelling a microtask later would solve the first and the last, but then a feed would still be connected when `close()` returns.
- An error in the cleanup of a feed that ends by itself can reach the zone twice. Dart reports it, and so does the store if the feed is replaced or closed in the meantime, because `close()` has to wait for that cleanup too.

[inherited-model]: https://github.com/flutter/flutter/blob/3.50.4/packages/flutter/lib/src/widgets/inherited_model.dart#L224
[error-zone]: https://api.dart.dev/dart-async/runZonedGuarded.html
