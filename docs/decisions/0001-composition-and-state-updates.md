# 1. Compose view models from a store and notify synchronously

Status: Accepted, 2026-12-29

## Context

The screens follow MVVM: a widget calls a method on its view model, the view model changes its state, and the widgets show the new state. Two questions remain: what is a view model built from, and when do the widgets hear about a change?

The second one is visible on the screen. Flutter builds a frame in two steps, and a reorderable list reports a drop during the first one. A notification sent through an asynchronous stream waits for a microtask, and on the web Flutter [runs no microtasks between the two steps][frame]. The list is drawn once more in the old order, and the moved row flickers. I reported this for Bloc in [felangel/bloc#3896][bloc-3896].

## Decision

- A view model is a plain Dart class without a base class. It keeps a private `Store` and exposes it as a read-only `Readable`.
- `Store.update` takes a pure function that turns the current state into the next one. The state changes at once, and the listeners are called before `update` returns. A listener that was removed in the meantime is skipped, and a state equal to the current one is not announced.
- A listener gets no value, it reads the store. So it always sees the latest state, and it may skip an intermediate one when another listener changes the state again.

## Alternatives

- **A base class, like Cubit.** Saves a few lines, but every view model inherits the library's public methods and is limited to one state.
- **Reducers with an event class per action.** Changes are easy to trace, but every action needs its own class and a branch in the reducer.
- **Asynchronous notification, like Bloc.** Causes the flicker above. A synchronous `StreamController` is error-prone, because a listener must not add an event while another one is being delivered. A store has no such rule: its listeners only read the current state.
- **`ValueNotifier`.** Also synchronous, and [pure Dart by now][listen]. But outside Flutter one throwing listener keeps the others from being notified, and a listener cannot dispose the notifier. A store has to handle both.
- **`ValueListenable` in place of `Readable`.** It works, and a `ValueListenableBuilder` could then read a store. But the demo reads the state through `context.select`, so today it would only add a dependency to a package that has none. An adapter in `flutter_lane_store` can add it later.

## Consequences

- The state must be immutable. A list changed in place still equals itself, so nobody would be told. The demo's `copyWith` stores new lists with `List.unmodifiable`, which turns this mistake into an error.
- A value-based `==` saves needless rebuilds. The demo uses `equatable` for it, the library does not need it.
- Listeners run inside `update`, so a widget must not call it during a build ([ADR 3](0003-flutter-integration-and-lifecycle.md)).
- The function passed to `update` must not call `update` on the same store, because one of the changes would be lost. An assert catches this in debug mode.
- An error in a listener goes to the current zone, and the other listeners are still called. This code is our own, so it needs its own tests.

[frame]: https://github.com/flutter/flutter/blob/3.50.4/engine/src/flutter/lib/web_ui/lib/src/engine/frame_service.dart#L206
[bloc-3896]: https://github.com/felangel/bloc/issues/3896
[listen]: https://pub.dev/packages/listen
