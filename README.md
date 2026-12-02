# 021 Trade: Flutter trading app (assignment)

A simulated equity trading app for 10 NSE stocks with:

1. **Watchlists**: multiple named lists (create, rename, delete and reorder them from the Manage watchlists sheet), add stocks via a searchable picker, long-press to reorder stocks, swipe to remove (with undo), all persisted.
2. **Live prices**: a market overview driven by a mock feed, with green/red flashes and a configurable tick rate.
3. **Buy/Sell ticket**: market orders against an in-memory wallet, with live LTP, live order value and inline validation. The floating **Trade** button on every tab opens a blank ticket where you pick the stock; tapping a stock row opens it pre-filled (and the stock can still be changed).
4. **Holdings**: live P&L per position and in aggregate, sortable, with exact totals.

**Test coverage: 99.0% of lines** across unit and widget tests (see [Tests and coverage](#tests-and-coverage)).

> **Walkthrough video:** [watch it on Google Drive](https://drive.google.com/file/d/1upzko94QuEBaId1m127yX0yRRHrCFX57/view?usp=sharing)

---

## Run it

Requirements: Flutter **3.47 or newer** on the stable channel (`flutter --version`). Material widgets come from the standalone [`material_ui`](https://pub.dev/packages/material_ui) package.

```bash
flutter pub get
flutter run            # any connected device, simulator, Chrome or desktop
```

No backend, API keys or extra setup. The mock market feed runs inside the app.

```bash
flutter test           # unit + widget tests
flutter analyze
```

Optional: start with a different tick rate (ticks per second, per stock):

```bash
flutter run --dart-define=TICKS_PER_SECOND=5
```

The rate can also be changed while the app runs: tap the **LIVE** chip in any app bar.

### Debug controls (tap **LIVE** in any app bar)

| Control | What it's for |
|---|---|
| Live prices on/off | Simulates a stalled feed. Orders are refused while paused. |
| Tick rate 0.5 to 50 per stock | 5/s per stock = 50 ticks/s overall (the stress level in the brief); 50/s per stock = 500 ticks/s. Shows the measured rate. |
| Reset account | Wallet back to ₹10,00,000; clears holdings and orders. |

To check frame times under load, run `flutter run --profile` on a device and press `P` for Flutter's performance overlay.

### Tests and coverage

**Line coverage: 99.0%** (`flutter test --coverage`). To reproduce the HTML report:

```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html   # genhtml comes with lcov (brew install lcov)
open coverage/html/index.html
```

The `test/` folder mirrors `lib/`, so the tests for a file sit at the same path:

* **Domain and data** (`test/core`, `test/features/*/domain`, `test/features/*/data`): money and percent arithmetic, order rules and execution, every use case (with `mocktail` mocks of the repositories), JSON models (including corrupt and old saves), and repositories against in-memory storage.
* **Presentation** (`test/features/*/presentation`): every bloc and cubit with `bloc_test`, plus widget tests for each page and widget. Page tests run the whole app against a hand-driven feed (`test/support/manual_market_feed.dart`) and in-memory storage.
* **Flows** (`test/flows`): journeys that cross features, such as placing an order and following it to the confirmation, the Orders tab and Holdings, or managing watchlists end to end.
* Most of the 28 uncovered lines are equality getters (`props`) on value classes that no test compares. The rest are the platform storage plugin's own failure branches (which can't be triggered without mocking the plugin), the unknown-stock failure message, the snackbar shown when a watchlist action is rejected, and one defensive branch in the order ticket bloc.

---

## Architecture

Clean Architecture, feature by feature. Each feature has three layers, and dependencies only point inwards:

| Layer | Contains | Depends on |
|---|---|---|
| `domain/` | entities, failures, repository *interfaces*, use cases, domain services | nothing but pure Dart (`equatable`, `dartz`) |
| `data/` | data sources, JSON models, repository implementations | domain |
| `presentation/` | blocs and cubits, pages, widgets, UI models | domain (through use cases) |

* **Use cases are the only way into the domain.** Each is a small callable class (`placeMarketOrder(PlaceMarketOrderParam(...))`) that depends on repository interfaces, never on the data layer.
* **Failures are values, not exceptions.** Use cases return `Either<Failure, T>` (`dartz`); a failure carries a message written for the user. Order and watchlist failures are `sealed` classes, so a `switch` must handle every reason.
* **State management is `flutter_bloc`.** Blocs only call use cases and follow repository streams; widgets select just the slice they render. `SafeBloc`/`SafeCubit` ignore events that arrive after a screen has closed.
* **Dependency injection is `get_it`**, wired in one place (`core/injector/injector.dart`). Repositories are singletons, use cases are lazy singletons, and blocs are factories.
* **Navigation is `go_router`.** Each page declares its `path` and builds its own locations with `route(...)`; the routes live in `core/navigation/`.
* Events, states and failures are `sealed` classes, and entities are immutable `Equatable` values.

```
lib/
├── main.dart                     entry point: opens storage, registers dependencies
├── core/
│   ├── app/                      TradingApp, app-wide bloc providers
│   ├── bloc/                     SafeBloc, SafeCubit
│   ├── error/                    Failure, GenericFailure, StorageFailure
│   ├── injector/                 get_it registrations
│   ├── navigation/               go_router routes
│   ├── services/database/        KeyValueStore over shared_preferences
│   ├── shared/                   Money, Percent; shared widgets
│   ├── theme/                    gain/loss colours, tabular figures
│   ├── usecase/                  UseCase, SyncUseCase, StreamUseCase
│   └── utils/                    SerialQueue, IdGenerator, formatting
└── features/
    ├── market/                   mock feed, quotes, feed control, Markets tab
    ├── watchlist/                watchlists, Watchlist tab, manage sheet, stock picker
    ├── trading/                  portfolio, orders, order ticket, confirmation, Orders tab
    ├── holdings/                 live sort and totals, Holdings tab
    ├── settings/                 debug feed sheet, reset account
    └── home/                     the tab bar
```

Every feature folder has the same shape, for example:

```
features/trading/
├── data/          datasource/  models/  repositories/
├── domain/        entities/  failures/  repositories/  services/  usecases/
└── presentation/  bloc/  pages/  ui_models/  widgets/
```

### Data flow

```
MockMarketFeedDataSource ─ticks─▶ MarketRepositoryImpl ─┬─ latestQuote(symbol)   ← PlaceMarketOrder (fills at the newest tick)
 (the only source of prices)                            ├─ watchQuotes()         ← QuotesBloc → QuoteBuilder (one stock per cell)
                                                        └─ watchFeedStatus()     ← MarketFeedCubit, OrderTicketBloc

OrderTicketBloc ─▶ ValidateOrder      (on every change, at the price on screen)
                └▶ PlaceMarketOrder ─▶ PortfolioRepository.save ─▶ watchPortfolio() ─▶ PortfolioBloc, OrderTicketBloc
```

* **One feed, one repository.** `MarketRepositoryImpl` is the feed's only subscriber; every screen and every order reads prices through it, so two watchlists showing the same stock can't disagree.
* **Frame conflation.** Each tick updates the latest quote at once, but the screen gets at most one new snapshot per frame (`SchedulerBinding.scheduleFrameCallback`), so 500 ticks between two frames cost one rebuild. Orders still fill at the newest tick, not the price last painted.
* **Fine-grained rebuilds.** Rows are built once; only the price cells select their own stock from `QuotesBloc` (`QuoteBuilder`, a `BlocSelector`). `FlashingPrice` animates the highlight without relaying out the text, and rows sit in `RepaintBoundary`s. A widget test asserts that a tick on RELIANCE doesn't rebuild TCS's cells.
* **One-way data.** A bloc event runs a use case, the use case saves through the repository, and the repository's stream brings the new state back to every bloc that shows it. The order ticket, the Holdings and Orders tabs and the confirmation can't drift apart.
* **Only the visible tab is built.** All four tabs are one route (`/home/:tab`) that keeps the same page as you switch, so hidden tabs don't rebuild on every tick, there's no transition between tabs, and scroll positions are kept. Returning to a tab builds it from the current prices.

### Navigation

| Location | Page |
|---|---|
| `/home/watchlist`, `/home/market`, `/home/holdings`, `/home/orders` | the tabs |
| `/ticket`, `/ticket?symbol=TCS`, `/ticket?symbol=TCS&side=sell` | the order ticket, blank or pre-filled |
| `/order/<id>` | an executed order (looked up in the order history) |

`/`, an unknown tab or an unknown location opens the watchlist.

### The mock feed

`MockMarketFeedDataSource` simulates a mean-reverting random walk (Ornstein–Uhlenbeck on log price) around each stock's opening price. Open is within ±1.2% of the previous close, with a ±10% circuit band. Every price is snapped to the NSE ₹0.05 tick grid. Each tick goes to a randomly chosen stock, so arrivals look like a real feed rather than a metronome. The driver timer uses `Timer.tick` to account for missed periods, so the long-run rate stays accurate under load (catch-up is capped after a stall). The feed pauses when the app is backgrounded and resumes when it returns.

The model runs in `double` internally, but what leaves the feed is always an exact integer number of paise.

---

## Money and decimal handling

* **`Money` is an integer number of paise.** Prices, balances, order values and P&L are all `Money`, with integer arithmetic: `₹0.10 + ₹0.20 == ₹0.30` exactly, and there is no `double` anywhere in money paths.
* **Holdings store total cost, not average price.** Average cost is derived for display (rounded once, to the paisa). P&L is `qty × LTP − invested`, exactly.
* **Sells remove cost pro rata** (`invested × sold / held`, one rounding step), so the remaining shares keep their average. Selling the last share removes the *exact* remaining cost, so partial exits never leave a rounding residue (there's a test that buys 3 shares for ₹100.00, sells them one at a time and checks realised P&L to the paisa).
* **Percentages are basis points** computed from exact `Money`, rounded once, so they always show exactly two decimals.
* **Totals equal the sum of rows** because both use the same displayed quotes and integer sums (asserted in a widget test).
* Indian digit grouping (₹12,34,567.89) and tabular figures, so columns don't jitter as digits change.

## Orders, validation and edge cases

* `PortfolioEngine.execute` is a **pure domain service** (portfolio + order + price → fill or `OrderFailure`), and `OrderValidator` is the single home of the business rules. The ticket checks the order through `ValidateOrder` whenever the price, the portfolio, the feed or the form changes, to show inline errors and disable submit; `PlaceMarketOrder` applies the same rules again at execution.
* Every reason an order can be refused is an `OrderFailure` with a user-facing message: invalid quantity, insufficient funds (shows the shortfall), insufficient holdings, feed paused, order not saved. An unknown stock is the market's `UnknownStockFailure`.
* Quantity parsing is strict and specific: fractional, negative, zero, empty, non-numeric and over-limit (1,00,000 per order) input each get their own message.
* **Orders are serialised** (a `SerialQueue` inside `PlaceMarketOrder`, which is a singleton), so a double tap or concurrent submits can't both spend the same cash (there's a test that fires three orders at once).
* **Atomic persistence.** Wallet, holdings and order history are one JSON document under one key, so a trade is saved all-or-nothing. The new portfolio is published only after the save succeeds; if the save fails, the order is rejected and nothing changes.
* **Corrupt or unreadable saves** are moved aside (`<key>.corrupt`) and the app starts fresh instead of crashing. If platform storage can't be opened at all, the app runs with in-memory storage.
* Watchlists: names are validated (empty, duplicate, length), with at most 10 lists. Unknown or duplicate symbols in saved data are dropped.

## How each expected scenario is handled

| Scenario | Where | Test |
|---|---|---|
| Watchlists restored after restart | `WatchlistRepositoryImpl`, `WatchlistLocalDataSourceImpl` | `watchlist_repository_impl_test`, `watchlist_page_test` |
| Reorder keeps live price binding correct | rows keyed by symbol; `FlashingPrice.didUpdateWidget` rebinds safely | `watchlist_page_test` |
| Removed stock stops updating and is gone after restart | row disposed; change saved through `RemoveStockFromWatchlist` | `watchlist_page_test` |
| Same stock in two watchlists shows identical prices | both read the same quote from `QuotesBloc` | `watchlist_page_test` |
| Empty watchlist shows empty state | `WatchlistPage` | `watchlist_page_test` |
| Row tap opens pre-filled ticket | `OrderTicketPage.open` (`/ticket?symbol=…`) | `watchlist_page_test`, `holdings_page_test` |
| Only affected cells rebuild | `QuoteBuilder` selects one stock; `FlashingPrice` | `market_page_test` (build counts) |
| Smooth while scrolling / under stress | frame conflation in `MarketRepositoryImpl`, repaint boundaries | `market_repository_impl_test`, `market_page_test` (500-tick burst = 1 rebuild) |
| Flash colour differs up vs down | `FlashingPrice` | `market_page_test` |
| Prices current after navigating back | pages read the current snapshot on build | `market_page_test` |
| Ticket LTP and order value update live | `OrderTicketBloc` follows the quote, portfolio and feed | `order_ticket_bloc_test`, `order_ticket_page_test` |
| Order value over balance blocked | `OrderValidator` via `ValidateOrder` → inline error, disabled submit | `order_ticket_page_test`, `order_validator_test` |
| Buy debits qty × LTP and creates/updates holding | `PortfolioEngine`, `PlaceMarketOrder` | `portfolio_engine_test`, `place_market_order_test` |
| Sell more than held blocked | `OrderValidator` | `order_ticket_page_test`, `portfolio_engine_test` |
| Fractional / negative / zero quantity blocked | `QuantityInput` | `quantity_input_test`, `order_ticket_page_test` |
| No visible floating-point drift | `Money` (paise) | `money_test`, `portfolio_engine_test` |
| Buy appears in / updates Holdings | `PortfolioBloc` follows the portfolio repository | `holdings_page_test`, `portfolio_bloc_test` |
| Selling to zero removes the holding | `PortfolioEngine` | `portfolio_engine_test`, `holdings_page_test` |
| P&L updates without re-rendering the list | rows select their own quote; the list re-sorts only when the order changes | `holdings_page_test` |
| Sort order follows prices (loss → gain reorders) | `HoldingsSort`, `HoldingsSortCubit`, `HoldingsList` | `holdings_sort_test`, `holdings_page_test` |
| Summary equals sum of rows | `PortfolioSummary` over the same displayed quotes | `portfolio_summary_test`, `holdings_page_test` |
| All 10 held, still smooth | same per-row binding; keyed rows + `findChildIndexCallback` keep state across re-sorts | (manual: `flutter run --profile`, press `P`) |

## UI notes for dense data

The visual language follows the conventions of Indian broker apps. Each tab has a tinted header (title, tabs, search, summary cards) above a white sheet with rounded top corners that holds the list (`SheetLayout`). There are hairline dividers and a single blue accent:

* **Watchlist:** simulated index strip at the top (`021 INDEX`, `021 BANK`: equal-weighted indices computed from the same feed), underline tabs per watchlist, a "Search & add" bar, and rows with the LTP coloured by the day's change over a neutral change line. A briefcase badge shows the quantity held.
* **Markets:** an overview page: index cards, top gainers and losers (side by side, split by a divider), then every stock. Each row has a large neutral LTP (it flashes on ticks) with the change and change % together in one coloured pill (`▲ 20.50 · 1.38%`), so the price never competes with the numbers that describe it.
* **Order ticket:** an order-window layout with a header coloured by side (blue = buy, orange = sell, deliberately not green/red, so a buy isn't read as "profit"), a Buy/Sell switch, the live LTP, qty and price fields, and required vs available funds next to the action button.
* **Holdings / Orders:** compact three-line rows (`Qty · Avg` / symbol and P&L / current value and LTP), a summary card with a P&L pill, and side and status tags on orders.
* Tabular figures throughout, so numbers line up and don't shift as they tick. Separate light and dark palettes follow the system setting.
* Errors appear inline next to what they're about, rather than in transient toasts.

## Trade-offs and possible next steps

* **Clean Architecture adds files.** A small feature (a sort order, a reset button) still gets a use case, a cubit and tests. In exchange, every rule is testable without Flutter, and the data layer can change without touching a screen.
* `shared_preferences` with one JSON document per aggregate is enough here; a real app would use a database (e.g. drift/sqflite) for order history.
* Market orders only, with no order book, slippage, brokerage or taxes. Order history keeps the latest 1,000 orders.
* The feed is a `MarketFeedDataSource` interface; swapping in a WebSocket implementation wouldn't touch the domain or any screen.
