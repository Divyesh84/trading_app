import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Left, Right, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/add_stock_to_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/create_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/delete_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/remove_stock_from_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/rename_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/select_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/update_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  late MockGetWatchlists getWatchlists;
  late MockWatchWatchlists watchWatchlists;
  late MockCreateWatchlist createWatchlist;
  late MockRenameWatchlist renameWatchlist;
  late MockDeleteWatchlist deleteWatchlist;
  late MockSelectWatchlist selectWatchlist;
  late MockReorderWatchlists reorderWatchlists;
  late MockUpdateWatchlistStocks updateWatchlistStocks;
  late MockAddStockToWatchlist addStockToWatchlist;
  late MockRemoveStockFromWatchlist removeStockFromWatchlist;
  late MockReorderWatchlistStocks reorderWatchlistStocks;

  WatchlistBloc build() => WatchlistBloc(
        getWatchlists: getWatchlists,
        watchWatchlists: watchWatchlists,
        createWatchlist: createWatchlist,
        renameWatchlist: renameWatchlist,
        deleteWatchlist: deleteWatchlist,
        selectWatchlist: selectWatchlist,
        reorderWatchlists: reorderWatchlists,
        updateWatchlistStocks: updateWatchlistStocks,
        addStockToWatchlist: addStockToWatchlist,
        removeStockFromWatchlist: removeStockFromWatchlist,
        reorderWatchlistStocks: reorderWatchlistStocks,
      );

  setUpAll(() {
    registerFallbackValue(const CreateWatchlistParam(''));
    registerFallbackValue(const RenameWatchlistParam('', ''));
    registerFallbackValue(const DeleteWatchlistParam(''));
    registerFallbackValue(const SelectWatchlistParam(''));
    registerFallbackValue(const ReorderWatchlistsParam(0, 0));
    registerFallbackValue(const UpdateWatchlistStocksParam('', {}));
    registerFallbackValue(const AddStockToWatchlistParam('', ''));
    registerFallbackValue(const RemoveStockFromWatchlistParam('', ''));
    registerFallbackValue(const ReorderWatchlistStocksParam('', 0, 0));
  });

  setUp(() {
    getWatchlists = MockGetWatchlists();
    watchWatchlists = MockWatchWatchlists();
    createWatchlist = MockCreateWatchlist();
    renameWatchlist = MockRenameWatchlist();
    deleteWatchlist = MockDeleteWatchlist();
    selectWatchlist = MockSelectWatchlist();
    reorderWatchlists = MockReorderWatchlists();
    updateWatchlistStocks = MockUpdateWatchlistStocks();
    addStockToWatchlist = MockAddStockToWatchlist();
    removeStockFromWatchlist = MockRemoveStockFromWatchlist();
    reorderWatchlistStocks = MockReorderWatchlistStocks();

    when(() => getWatchlists(const NoParams())).thenReturn(Right(starter));
    when(() => watchWatchlists(const NoParams())).thenAnswer((_) => const Stream.empty());
    when(() => createWatchlist(any())).thenReturn(Right(Watchlist(id: 'WL-3', name: 'Tech', symbols: const [])));
    when(() => renameWatchlist(any())).thenReturn(const Right(unit));
    when(() => deleteWatchlist(any())).thenReturn(const Right(unit));
    when(() => selectWatchlist(any())).thenReturn(const Right(unit));
    when(() => reorderWatchlists(any())).thenReturn(const Right(unit));
    when(() => updateWatchlistStocks(any())).thenReturn(const Right(unit));
    when(() => addStockToWatchlist(any())).thenReturn(const Right(unit));
    when(() => removeStockFromWatchlist(any())).thenReturn(const Right(unit));
    when(() => reorderWatchlistStocks(any())).thenReturn(const Right(unit));
  });

  test('starts with the saved watchlists', () {
    expect(build().state, WatchlistState(watchlists: starter));
  });

  blocTest<WatchlistBloc, WatchlistState>(
    'catches up, then follows every saved change',
    setUp: () {
      final caughtUp = starter.withSelected(banks.id);
      var reads = 0;
      when(() => getWatchlists(const NoParams())).thenAnswer((_) => Right(reads++ == 0 ? starter : caughtUp));
      when(() => watchWatchlists(const NoParams())).thenAnswer((_) => Stream.value(caughtUp.without(mine.id)));
    },
    build: build,
    act: (bloc) => bloc.add(const WatchWatchlistsEvent()),
    expect: () => [
      WatchlistState(watchlists: starter.withSelected(banks.id)),
      WatchlistState(watchlists: starter.withSelected(banks.id).without(mine.id)),
    ],
  );

  group('each event runs its use case', () {
    final cases = <(String, WatchlistEvent, void Function())>[
      ('create', const CreateWatchlistEvent('Tech'), () => verify(() => createWatchlist(const CreateWatchlistParam('Tech')))),
      ('rename', const RenameWatchlistEvent('WL-2', 'Private'), () => verify(() => renameWatchlist(const RenameWatchlistParam('WL-2', 'Private')))),
      ('delete', const DeleteWatchlistEvent('WL-2'), () => verify(() => deleteWatchlist(const DeleteWatchlistParam('WL-2')))),
      ('select', const SelectWatchlistEvent('WL-2'), () => verify(() => selectWatchlist(const SelectWatchlistParam('WL-2')))),
      ('reorder lists', const ReorderWatchlistsEvent(1, 0), () => verify(() => reorderWatchlists(const ReorderWatchlistsParam(1, 0)))),
      (
        'update stocks',
        const UpdateWatchlistStocksEvent('WL-1', {'TCS'}),
        () => verify(() => updateWatchlistStocks(const UpdateWatchlistStocksParam('WL-1', {'TCS'}))),
      ),
      (
        'add stock',
        const AddStockToWatchlistEvent('WL-1', 'INFY', index: 2),
        () => verify(() => addStockToWatchlist(const AddStockToWatchlistParam('WL-1', 'INFY', index: 2))),
      ),
      (
        'remove stock',
        const RemoveStockFromWatchlistEvent('WL-1', 'INFY'),
        () => verify(() => removeStockFromWatchlist(const RemoveStockFromWatchlistParam('WL-1', 'INFY'))),
      ),
      (
        'reorder stocks',
        const ReorderWatchlistStocksEvent('WL-1', 0, 2),
        () => verify(() => reorderWatchlistStocks(const ReorderWatchlistStocksParam('WL-1', 0, 2))),
      ),
    ];
    for (final (name, event, check) in cases) {
      blocTest<WatchlistBloc, WatchlistState>(
        name,
        build: build,
        act: (bloc) => bloc.add(event),
        // Success arrives through the repository stream, so nothing is
        // emitted directly.
        expect: () => <WatchlistState>[],
        verify: (_) => check(),
      );
    }
  });

  blocTest<WatchlistBloc, WatchlistState>(
    'reports a failed change',
    setUp: () => when(() => createWatchlist(any())).thenReturn(const Left(WatchlistLimitReached(10))),
    build: build,
    act: (bloc) => bloc.add(const CreateWatchlistEvent('One more')),
    expect: () => [WatchlistState(watchlists: starter, failure: const WatchlistLimitReached(10))],
  );

  test('the failure clears when the next saved change arrives', () async {
    final changes = StreamController<WatchlistCollection>();
    addTearDown(changes.close);
    when(() => watchWatchlists(const NoParams())).thenAnswer((_) => changes.stream);
    when(() => renameWatchlist(any())).thenReturn(const Left(DuplicateWatchlistName('Banks')));
    final bloc = build()
      ..add(const WatchWatchlistsEvent())
      ..add(const RenameWatchlistEvent('WL-1', 'Banks'));
    await pumpEventQueue();
    expect(bloc.state.failure, const DuplicateWatchlistName('Banks'));

    changes.add(starter.withSelected(banks.id));
    await pumpEventQueue();
    expect(bloc.state, WatchlistState(watchlists: starter.withSelected(banks.id)));

    await bloc.close();
  });
}
