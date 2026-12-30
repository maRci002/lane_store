import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/trade_repository.dart';
import 'package:lane_store_demo/features/trades/trades_state.dart';
import 'package:lane_store_demo/features/trades/trades_view_model.dart';

import 'fake_trade_repository.dart';

void main() {
  late FakeTradeRepository repository;
  late TradesViewModel viewModel;

  setUp(() {
    repository = FakeTradeRepository();
    viewModel = TradesViewModel(repository);
  });

  TradesState state() => viewModel.state.value;

  void expectList(List<int> ids, TradesStatus status) {
    expect(state().trades.map((trade) => trade.id), ids);
    expect(state().status, status);
  }

  /// Starts an operation, and answers its request with [page].
  Future<void> answer(Future<void> Function() start, TradePage page) async {
    final done = start();
    await pumpEventQueue();
    repository.requests.last.reply.complete(page);
    await done;
  }

  /// Starts an operation, and lets its request fail.
  Future<void> fail(Future<void> Function() start) async {
    final done = start();
    await pumpEventQueue();
    repository.requests.last.reply.completeError(Failure.timeout);
    await done;
  }

  test('loads the first page, and appends the next one', () async {
    await answer(viewModel.refresh, pageOf(9, 7));
    expectList([9, 8, 7], TradesStatus.loaded);

    final loadMore = viewModel.loadMore();
    await pumpEventQueue();
    expectList([9, 8, 7], TradesStatus.paginating);

    repository.requests.last.reply.complete(pageOf(6, 4));
    await loadMore;
    expectList([9, 8, 7, 6, 5, 4], TradesStatus.loaded);
    expect(repository.requests.map((request) => request.after), [null, '7']);
  });

  test('a page that arrives after a refresh is not added', () async {
    await answer(viewModel.refresh, pageOf(9, 7));
    final loadMore = viewModel.loadMore();
    await pumpEventQueue();
    final latePage = repository.requests.last.reply;

    await answer(viewModel.refresh, pageOf(12, 10));
    await expectLater(loadMore, completes);
    latePage.complete(pageOf(6, 4));
    await pumpEventQueue();

    expectList([12, 11, 10], TradesStatus.loaded);
    expect(state().nextCursor, '10');
  });

  test('scrolling on while a page is loading sends no other request', () async {
    await answer(viewModel.refresh, pageOf(9, 7));

    for (var i = 0; i < 3; i++) {
      unawaited(viewModel.loadMore());
    }
    await pumpEventQueue();
    unawaited(viewModel.loadMore());
    await pumpEventQueue();

    expect(repository.requests, hasLength(2));
  });

  test('a failed refresh keeps the list, and scrolling sends no '
      'request', () async {
    await answer(viewModel.refresh, pageOf(9, 7));
    await fail(viewModel.refresh);
    final failed = state();
    expectList([9, 8, 7], TradesStatus.loadingError);
    expect(failed.failure, Failure.timeout);

    await viewModel.loadMore();

    expect(state(), failed);
    expect(repository.requests, hasLength(2));
  });

  test('retry repeats a failed refresh', () async {
    await fail(viewModel.refresh);

    await answer(viewModel.retry, pageOf(9, 7));

    expectList([9, 8, 7], TradesStatus.loaded);
    expect(repository.requests.map((request) => request.after), [null, null]);
  });

  test('after a failed page only retry sends a request, and only '
      'one', () async {
    await answer(viewModel.refresh, pageOf(9, 7));
    await fail(viewModel.loadMore);
    expect(state().status, TradesStatus.paginatingError);

    await viewModel.loadMore();
    await pumpEventQueue();
    expect(repository.requests, hasLength(2));

    final retry = viewModel.retry();
    unawaited(viewModel.retry()); // A double tap.
    await pumpEventQueue();
    expect(repository.requests, hasLength(3));

    repository.requests.last.reply.complete(pageOf(6, 4));
    await retry;
    expectList([9, 8, 7, 6, 5, 4], TradesStatus.loaded);
    expect(repository.requests.last.after, '7');
  });

  test('nothing is loaded after the last page, nor by a needless '
      'retry', () async {
    await answer(viewModel.refresh, pageOf(3, 1, isLastPage: true));

    await viewModel.loadMore();
    await viewModel.retry();

    expect(repository.requests, hasLength(1));
  });

  test('nobody else can change the list, and a new status does not '
      'copy it', () async {
    await answer(viewModel.refresh, pageOf(9, 7));
    final trades = state().trades;
    expect(trades.clear, throwsUnsupportedError);

    unawaited(viewModel.loadMore());
    await pumpEventQueue();

    expect(state().status, TradesStatus.paginating);
    expect(state().trades, same(trades));
  });

  test('a page that arrives after closing changes nothing', () async {
    await answer(viewModel.refresh, pageOf(9, 7));
    final loadMore = viewModel.loadMore();
    await pumpEventQueue();
    final before = state();
    var isClosed = false;

    final closed = viewModel.close().then((_) => isClosed = true);
    await expectLater(loadMore, completes);
    expect(isClosed, isFalse); // The request is still running.

    repository.requests.last.reply.complete(pageOf(6, 4));
    await expectLater(closed, completes);
    expect(state(), before);
  });
}
