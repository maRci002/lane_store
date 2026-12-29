# 3. Connect view models to Flutter through a scope

Status: Accepted, 2026-12-29

## Context

`lane_store` and the view models are pure Dart and know nothing about widgets. Something has to create the view model of a screen, rebuild the widgets when the state changes, and release everything when the screen goes away. A price feed can change the state many times a second, so only the widgets whose data has changed should rebuild.

## Decision

- `ViewModelScope` creates the view model, offers it to the widgets below, and closes it when it leaves the tree.
- `context.select` returns a part of the state and rebuilds the widget only when that part changes. `context.read` returns the view model, for example in `onPressed`. Both names come from `provider`, which many Flutter developers know. The library adds no other extension methods.
- Widgets are small and select their own data. A price row selects its own price, so a new price rebuilds that row and not the whole list.
- Everything has one owner. The scope closes the view model, the view model closes its store, and the store ends its listeners, lanes and subscriptions.
- `close()` works in two steps. Immediately, the state is frozen, listeners are removed, running operations are cancelled, and their callers stop waiting. Later, when the cancelled operations have finished their `finally` blocks, the returned future completes.
- Changing a closed store or starting work on it is a bug, as with `StreamController` and Bloc. `update` throws a `StateError`. `restart` and `drop` deliver it through their future, like every other error of an operation.

## Alternatives

- **`InheritedModel`.** Flutter's own way to depend on a part of inherited data. It [keeps every aspect a widget has asked for][inherited-model]. With selectors as aspects, they would pile up with every build, and a row that switched from AAPL to MSFT would still rebuild for AAPL. The scope has its own `InheritedElement`, which starts over with each build.
- **Builder widgets**, like `ValueListenableBuilder`. They need no extension methods, but add a level of nesting for every selected value.
- **A `ViewModel` interface** with `state` and `close()`. The scope would need two fewer parameters, but every view model would have to implement a type of the library.

## Consequences

- `select` works only in the `build` method of a widget. In a callback or an `itemBuilder`, an assert explains what to do instead.
- A widget below the scope must not call `update` in `initState` or `build`. The scope is already listening, and Flutter refuses to rebuild it in the middle of a build, as with `setState`. A load that starts with the screen therefore runs on a lane, whose first change comes after the build. Inside `create`, `update` is fine, because nobody is listening yet.
- When an item is removed, the selector of its row may throw while the scope checks which widgets to rebuild. The scope counts that as a change and marks the row for rebuilding. A removed row is gone before that happens, so the screen survives. In a row that stays, the selector throws again in `build`, where Flutter reports the error, so real bugs are not hidden.
- The state is found by its type. If two scopes above a widget have the same state type, the nearest one wins.
- An app that also imports `provider` has to hide one pair of extensions, because `read` and `select` would be ambiguous.
- The scope does not wait for `close()`. If a request never answers, that future never completes, but the screen still closes at once.

[inherited-model]: https://github.com/flutter/flutter/blob/3.50.4/packages/flutter/lib/src/widgets/inherited_model.dart#L224
