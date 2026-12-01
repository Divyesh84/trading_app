# 021 Trade: Flutter trading app (assignment)

A simulated equity trading app for 10 NSE stocks with:

1. **Watchlists**: multiple named lists (create, rename, delete and reorder them from the Manage watchlists sheet), add stocks via a searchable picker, long-press to reorder stocks, swipe to remove (with undo), all persisted.
2. **Live prices**: a market overview driven by a mock feed, with green/red flashes and a configurable tick rate.
3. **Buy/Sell ticket**: market orders against an in-memory wallet, with live LTP, live order value and inline validation. The floating **Trade** button on every tab opens a blank ticket where you pick the stock; tapping a stock row opens it pre-filled (and the stock can still be changed).
4. **Holdings**: live P&L per position and in aggregate, sortable, with exact totals.

**Test coverage: 99.7% of lines** across unit and widget tests (see [Tests and coverage](#tests-and-coverage)).

> Walkthrough video: _add link here_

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
| Performance overlay | Frame-time graphs, to check for jank under load (not on web). |
| Reset account | Wallet back to ₹10,00,000; clears holdings and orders. |

### Tests and coverage

**Line coverage: 99.7%** (`flutter test --coverage`). To reproduce the HTML report:

```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html   # genhtml comes with lcov (brew install lcov)
open coverage/html/index.html
```

* **Unit tests** (`test/core`, `test/features`) cover money and percent arithmetic, order validation and execution, holdings sorting and totals, the quote store's per-frame batching, the mock feed, persistence (including corrupt saves and failed writes) and the watchlist controller.
* **Widget tests** (`test/widget`) run the whole app against a hand-driven feed (`test/support/manual_market_feed.dart`) and in-memory storage. They cover every tab, the order ticket and confirmation screens (including save failures), watchlist management (search & add, undo, drag reorder, the 10-list limit), the debug feed sheet, and pausing the feed while the app is in the background.
* The handful of uncovered lines are the platform storage plugin's own failure branches, which can't be triggered without mocking the plugin, and one defensive code path in the holdings list.

---

## Architecture

Feature-first folders, each split into `domain` (pure Dart models and rules), `data` (persistence, feed), `application` (controllers/state) and `presentation` (widgets). There are no state-management packages: everything is `ValueNotifier`/`ChangeNotifier`, so each widget subscribes to exactly the piece of state it renders.

```
lib/
├── main.dart                       entry point (opens storage, starts services)
├── app/                            composition root, DI scope, navigation shell
├── core/
│   ├── money/                      Money (paise), Percent (basis points), formatting
│   ├── storage/                    KeyValueStore port over shared_preferences
│   ├── theme/                      gain/loss colours, tabular figures
│   ├── util/                       SerialQueue, IdGenerator, TimeFormat
│   └── widgets/                    EmptyState, InlineMessage
└── features/
    ├── market/                     feed → QuoteStore → flashing price cells, overview
    ├── watchlist/                  model, repository, controller, screens
    ├── trading/                    order engine, portfolio, ticket, confirmation, orders
    ├── holdings/                   live sort & summary, holdings screen
    └── settings/                   debug feed sheet
```

### Data flow

```
MockMarketFeed ──ticks──▶ QuoteStore ──┬─ latest(symbol)        ← order execution (always the true LTP)
 (only source of prices)               ├─ listenable(symbol)    ← one ValueNotifier per stock, flushed ≤ once/frame
                                       └─ revision              ← aggregates (indices, movers, totals, sort order)
```

* **One feed, one store.** `QuoteStore` is the feed's only subscriber; every screen, and order execution, reads from it. Two watchlists containing the same stock bind to the *same* notifier, so they can't disagree.
* **Frame conflation.** Ticks update `latest` synchronously, while the UI notifiers are flushed in a batch at most once per frame (`SchedulerBinding.scheduleFrameCallback`). 500 ticks between two frames cost one rebuild of that stock's cells. Orders still fill at the newest tick, not the price last painted.
* **Fine-grained rebuilds.** Rows are built once; only the LTP/change cells listen to their own stock. `FlashingPrice` rebuilds its text once per price change and animates the highlight in an `AnimatedBuilder` that reuses the text child, so a flash is a repaint, not a relayout. Rows sit in `RepaintBoundary`s. A widget test asserts that a tick on RELIANCE doesn't rebuild TCS's cell.
* **Only the visible tab is mounted**, so hidden screens don't do work on every tick. Returning to a tab builds it from the store's current quotes (never stale), and `PageStorageKey`s restore scroll positions.

### The mock feed

`MockMarketFeed` simulates a mean-reverting random walk (Ornstein–Uhlenbeck on log price) around each stock's opening price. Open is within ±1.2% of the previous close, with a ±10% circuit band. Every price is snapped to the NSE ₹0.05 tick grid. Each tick goes to a randomly chosen stock, so arrivals look like a real feed rather than a metronome. The driver timer uses `Timer.tick` to account for missed periods, so the long-run rate stays accurate under load (catch-up is capped after a stall). The feed pauses when the app is backgrounded and resumes when it returns.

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

* `PortfolioEngine.execute` is a **pure function** (portfolio + order + price → fill or typed rejection) and `OrderValidator` is the single home of the business rules. The ticket runs the validator with the live price on every tick to show inline errors and disable submit; the engine runs it again at execution.
* Typed rejections with user-facing messages: invalid quantity, insufficient funds (shows the shortfall), insufficient holdings, feed paused, order not saved.
* Quantity parsing is strict and specific: fractional, negative, zero, empty, non-numeric and over-limit (1,00,000 per order) input each get their own message.
* **Orders are serialised** (`SerialQueue`), so a double tap or concurrent submits can't both spend the same cash (there's a test that fires three orders at once).
* **Atomic persistence.** Wallet, holdings and order history are one JSON document under one key, so a trade is saved all-or-nothing. The new portfolio is published only after the save succeeds; if the save fails, the order is rejected and nothing changes.
* **Corrupt or unreadable saves** are moved aside (`<key>.corrupt`) and the app starts fresh instead of crashing. If platform storage can't be opened at all, the app runs with in-memory storage.
* Watchlists: names are validated (empty, duplicate, length), with at most 10 lists. Unknown or duplicate symbols in saved data are dropped.

## How each expected scenario is handled

| Scenario | Where | Test |
|---|---|---|
| Watchlists restored after restart | `WatchlistRepository`, `WatchlistController.load` | `watchlist_controller_test`, `watchlist_screen_test` |
| Reorder keeps live price binding correct | rows keyed by symbol; `FlashingPrice.didUpdateWidget` rebinds safely | `watchlist_screen_test` |
| Removed stock stops updating and is gone after restart | row disposed (listener removed); persisted | `watchlist_screen_test` |
| Same stock in two watchlists shows identical prices | one shared notifier per symbol in `QuoteStore` | `watchlist_screen_test` |
| Empty watchlist shows empty state | `WatchlistScreen` | `watchlist_screen_test` |
| Row tap opens pre-filled ticket | `OrderTicketScreen.open` | `watchlist_screen_test`, `holdings_screen_test` |
| Only affected cells rebuild | per-symbol notifiers, `FlashingPrice` | `market_screen_test` (build counts) |
| Smooth while scrolling / under stress | frame conflation, repaint boundaries | `quote_store_test`, `market_screen_test` (500-tick burst = 1 rebuild) |
| Flash colour differs up vs down | `FlashingPrice` | `market_screen_test` |
| Prices current after navigating back | screens read the store's current quote on build | `market_screen_test` |
| Ticket LTP and order value update live | `ListenableBuilder` over quote + wallet + feed state | `order_ticket_test` |
| Order value over balance blocked | `OrderValidator` → inline error, disabled submit | `order_ticket_test`, `portfolio_engine_test` |
| Buy debits qty × LTP and creates/updates holding | `PortfolioEngine` | `portfolio_engine_test`, `order_ticket_test` |
| Sell more than held blocked | `OrderValidator` | `order_ticket_test`, `portfolio_engine_test` |
| Fractional / negative / zero quantity blocked | `QuantityInput` | `quantity_input_test`, `order_ticket_test` |
| No visible floating-point drift | `Money` (paise) | `money_test`, `portfolio_engine_test` |
| Buy appears in / updates Holdings | portfolio controller notifies the holdings screen | `holdings_screen_test` |
| Selling to zero removes the holding | `PortfolioEngine` | `portfolio_engine_test`, `holdings_screen_test` |
| P&L updates without re-rendering the list | rows listen to their own quote; list re-sorts only when the order changes | `holdings_screen_test` |
| Sort order follows prices (loss → gain reorders) | `HoldingsSort` + `HoldingsList` | `holdings_domain_test`, `holdings_screen_test` |
| Summary equals sum of rows | `PortfolioSummary` over the same displayed quotes | `holdings_domain_test`, `holdings_screen_test` |
| All 10 held, still smooth | same per-row binding; keyed rows + `findChildIndexCallback` keep state across re-sorts | (perf overlay in debug sheet) |

## UI notes for dense data

The visual language follows the conventions of Indian broker apps. Each tab has a tinted header (title, tabs, search, summary cards) above a white sheet with rounded top corners that holds the list (`SheetLayout`). There are hairline dividers and a single blue accent:

* **Watchlist:** simulated index strip at the top (`021 INDEX`, `021 BANK`: equal-weighted indices computed from the same feed), underline tabs per watchlist, a "Search & add" bar, and rows with the LTP coloured by the day's change over a neutral change line. A briefcase badge shows the quantity held.
* **Markets:** an overview page: index cards, top gainers and losers (side by side, split by a divider), then every stock. Each row has a large neutral LTP (it flashes on ticks) with the change and change % together in one coloured pill (`▲ 20.50 · 1.38%`), so the price never competes with the numbers that describe it.
* **Order ticket:** an order-window layout with a header coloured by side (blue = buy, orange = sell, deliberately not green/red, so a buy isn't read as "profit"), a Buy/Sell switch, the live LTP, qty and price fields, and required vs available funds next to the action button.
* **Holdings / Orders:** compact three-line rows (`Qty · Avg` / symbol and P&L / current value and LTP), a summary card with a P&L pill, and side and status tags on orders.
* Tabular figures throughout, so numbers line up and don't shift as they tick. Separate light and dark palettes follow the system setting.
* Errors appear inline next to what they're about, rather than in transient toasts.

## Trade-offs and possible next steps

* **No state-management package.** For this size, `ValueNotifier` + an `InheritedWidget` scope keeps rebuild scope explicit and dependencies at zero; Riverpod/Bloc would be reasonable at larger scale.
* `shared_preferences` with one JSON document per aggregate is enough here; a real app would use a database (e.g. drift/sqflite) for order history.
* Market orders only, with no order book, slippage, brokerage or taxes. Order history keeps the latest 1,000 orders.
* The feed is a `MarketDataFeed` interface; swapping in a WebSocket implementation wouldn't touch any screen.
