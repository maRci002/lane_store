# 2. Run asynchronous work on lanes

Status: Accepted, 2026-12-29

## Context

The trades screen loads data in two ways: `refresh` replaces the list, and `loadMore` appends the next page. If the user refreshes while a page is loading, that page can arrive last and end up in a list it does not belong to.

Leaving the screen is similar: a reply arrives that nobody needs. With a Cubit, the usual answer to this one is [an `isClosed` check after every `await`][bloc-3069]. It is easy to forget, and it does not help with the refresh, because the screen is still open.

In both cases the code after an `await` cannot know whether its result is still wanted.

## Decision

Operations that write the same data share a `Lane`. Only one operation at a time may change the state through a lane:

```dart
final _state = Store(const TradesState());
late final _pages = Lane(_state);

// Replaces a running page load: that page belongs to the old list.
Future<void> refresh() => _pages.restart(() async* {
  yield (s) => s.copyWith(status: TradesStatus.loading);
  final page = await _repository.fetchPage();
  yield (s) => s.copyWith(status: TradesStatus.loaded, trades: page.trades);
});

// Skipped while the lane is busy.
Future<void> loadMore() => _pages.drop(() async* {
  yield (s) => s.copyWith(status: TradesStatus.paginating);
  final page = await _repository.fetchPage(after: _state.value.nextCursor);
  yield (s) => s.copyWith(
    status: TradesStatus.loaded,
    trades: [...s.trades, ...page.trades],
  );
});
```

(Cursor and failure handling are left out.)

- The lane defines which operations compete. The call decides what happens when the lane is busy: `restart` replaces the running operation, `drop` skips the new one.
- An operation returns a stream of changes, not finished states. Usually it is an `async*` function, and a live feed is mapped to changes with `Stream.map`. Each change is applied to the current state, so a display setting changed while the page was loading is kept.
- Every `yield` is a stopping point. A replaced operation, or one whose store was closed, ends at its next `yield`, and its caller stops waiting at once. Saving and reloading is therefore one operation with a `yield` in between: if the user leaves during the save, the reload is never requested.
- The operation turns expected failures, such as being offline, into state. Any other error is a bug and completes the returned future when the stream delivers it. An error in a feed's `onCancel` always goes to the zone, and so does an error in the rest of an `async*` body after the operation was replaced or closed.
- A lost live connection is an event of the feed, not an error, so the last prices stay visible. An error would end the operation, and `try`/`catch` around `yield*` does not catch it.
- A store takes an optional `LaneObserver`, for example for a log. It hears when an operation is started, dropped, replaced, closed, completed or failed. The `debugLabel` of a lane and of a call names them for the observer, and has no other effect. An error in the observer goes to the zone and does not disturb the lane.

## Alternatives

- **A request counter in the view model.** Works, but it has to be checked after every `await`.
- **A rule per event type, like Bloc's event transformers.** With `restartable` refreshing and `droppable` paging, neither knows about the other, and the late page still lands in the new list.
- **An `emit` callback, like Bloc today.** More developers know it than `async*`, and the first change could be immediate. But a callback keeps running after it was replaced. Its late `emit` is ignored, yet skipping the rest of the work takes a check after every `await`, such as `emit.isDone`. With streams, a page load and a live feed are also cancelled in the same way.
- **Yielding finished states.** A state computed before an `await` overwrites whatever has changed since. On the web, nested generators get it wrong even without an `await` ([dart-lang/sdk#44616][sdk-44616], reproduced in Chrome with Dart 3.14.4).
- **One global observer, like `Bloc.observer`.** Set once, it covers the whole app. But it hears every screen at once, and a test that sets it has to reset it. A store gets its observer like any other dependency.
- **A `queue` rule.** No screen needs it yet.

## Consequences

- Only the state is protected. A replaced operation still runs from its `await` to the next `yield`, and a request that was already sent is not aborted.
- `restart` does not wait for the old operation. Its `finally` blocks may still run while the new one is already loading.
- The returned future tells when to stop waiting, not what happened. A skipped or replaced call completes normally, the outcome is in the state. Only an observer hears what happened to the call.
- Replacing or closing an operation cancels its stream at once. This also discards an error that the stream has not delivered yet, and on the web even one that an `async*` body threw just before. Such a bug goes unnoticed, but the state stays correct. Cancelling later would not save every error, and a replaced feed would stay connected in the meantime.
- The first change comes shortly after the call, because an `async*` body starts asynchronously. The lane is busy at once, so a double tap cannot start two loads. An immediate change uses `update`.
- A feed should not be read with `await for`. The loop would hold its subscription until the next event, which may never come.
- The observer is called at once, and that can be in the middle of a build: a load may start in `initState`, and a scope closes its store when it leaves the tree. Flutter refuses to rebuild a widget then ([ADR 3](0003-flutter-integration-and-lifecycle.md)). So an observer that changes a log shown on the screen has to do it later, for example in a microtask.

[bloc-3069]: https://github.com/felangel/bloc/issues/3069#issuecomment-2764251377
[sdk-44616]: https://github.com/dart-lang/sdk/issues/44616
