# Meridian Trade — Changes Guide (Hinglish)

Line numbers neeche **aapki ORIGINAL files** ke hain (jo zip me aayi thi).
Zyada tar files me UI ka har widget badla hai, isliye wahan "poori file replace karo" bolna safe hai —
line-by-line patch karne se galti hoti. Jahan surgical change hai wahan exact lines di hain.

> Note: Flutter SDK is environment me nahi tha, isliye code compile/run **nahi** hua. Apply karne ke baad
> `flutter pub get && flutter analyze && flutter test` chalao. Agar koi error aaye to mujhe paste kar do.

---

## 0. Apply karne ka sabse aasan tareeka

1. `lib/` ke andar **11 files REPLACE** karo aur **7 naye files ADD** karo (neeche table).
2. `test/money_test.dart`, `README.md`, `pubspec.yaml` (line 2) update karo.
3. `pubspec.yaml` me **koi naya package nahi** — `hive`, `hive_flutter`, `get` pehle se hain.
4. Purana saved data (Hive) compatible hai: `Holding.fromJson` purana `averagePrice` format bhi padh leta hai.

| File | Action |
|---|---|
| `lib/core/app_colors.dart` | REPLACE (naya dark palette + per-stock colors) |
| `lib/core/app_theme.dart` | REPLACE (dark theme; `money()`/`percent()` ab `money.dart` me) |
| `lib/core/app_styles.dart` | REPLACE (tabular-figure text styles) |
| `lib/core/money.dart` | **NEW** (`divRound`, Indian grouping, `money`, `percent`, `formatDateTime`) |
| `lib/models/models.dart` | REPLACE |
| `lib/services/market_feed.dart` | REPLACE |
| `lib/services/portfolio_store.dart` | REPLACE |
| `lib/services/order_validator.dart` | **NEW** |
| `lib/controllers/app_controller.dart` | REPLACE |
| `lib/widgets/trade_widgets.dart` | REPLACE |
| `lib/views/trading_home_view.dart` | REPLACE (ab sirf shell; baaki screens alag files me) |
| `lib/views/market_view.dart` | **NEW** (original lines 70–140 yahin gaye) |
| `lib/views/watchlists_view.dart` | **NEW** (original lines 142–374) |
| `lib/views/holdings_view.dart` | **NEW** (original lines 376–466) |
| `lib/views/orders_view.dart` | **NEW** (order history screen) |
| `lib/views/ticket_view.dart` | REPLACE |
| `lib/main.dart` | REPLACE (status-bar style + dark mode; ~10 lines) |
| `test/money_test.dart` | REPLACE |
| `README.md` | REPLACE |

---

## 1. File-wise changes (kya delete / kya add)

### `lib/core/app_colors.dart` (original 1–14)
- **Delete** lines 3–13 (light palette: `primary`, `navy`, `canvas`, `surface`, ...).
- **Add** naya dark palette: `ink`, `surface`, `surfaceHigh`, `border`, `gold` (brand), `cyan`, `gain` (mint), `loss` (coral),
  `heroGradient` aur `stockColor(symbol)` (har stock ka apna rang).

### `lib/core/app_theme.dart` (original 1–47)
- **Edit** lines 7–35: `ThemeData` ko light → dark (`ColorScheme.dark`, gold primary), saath me `navigationBarTheme`,
  `bottomSheetTheme`, `dialogTheme`, `snackBarTheme`, `filledButtonTheme`, `outlinedButtonTheme` add.
- **Delete** lines 38–47 (`money()` / `percent()`): ab `core/money.dart` me hain. File ke top par
  `export 'money.dart'; export 'app_styles.dart';` add kiya hai, isliye purane imports **toot te nahi**.

### `lib/core/money.dart` — NEW
- `money()` ab Indian grouping deta hai (`₹1,23,456.78`) aur **double use nahi karta** (pehle `value / 100` double tha, line 41).
- `divRound()` = integer rounding. Pehle `~/` truncate karta tha (models.dart line 6, holdings view line 441/458).

### `lib/models/models.dart` (original 1–36)
- **Line 6** `changePercent`: `change * 10000 ~/ open` → `divRound(change * 10000, open)` (rounding sahi).
- **Line 7** `isUp` (`last >= previous`) **delete** → `int get direction => last.compareTo(previous);`
  (Bug: price same rehne par bhi green flash aata tha.)
- **Lines 19–26** `Holding`: field `averagePrice` **hata ke** `invested` (total cost, paise) rakho; `averagePrice` ab getter hai.
  `applyBuy()` / `applySell()` / `pnl()` methods add. (Reason: line 43 of portfolio_store me
  `(avg*qty + cost) ~/ (qty+q)` har buy par paisa kaat deta tha → invested total galat hota tha.)
- **End me add**: `OrderResult` class, `enum HoldingSort`.

### `lib/services/market_feed.dart` (original 1–43)
- **Line 16** `static const tickInterval = 350ms` **delete** → `ValueNotifier<int> ticksPerSecond` + `normalTps = 12`, `stressTps = 80`.
- **Lines 24–40** `_tick()` replace: ab 50 ms pump, accumulator se exact rate, ±0.12% random walk + pull-to-open.
  Purana: har 350 ms me sirf 2 ticks (≈5.7/s total) aur stress ke liye code edit karna padta tha.
- **Add**: `history` map (sparkline ke liye last 48 prices).
- **Line 39** `revision.value++` pehle **har tick** par chalta tha → ab **pump me ek baar** (max 20/s).

### `lib/services/portfolio_store.dart` (original 1–50)
- **Lines 21–29** `_restore()`: `try/catch` add (corrupt save par app crash hota tha).
- **Line 31** `_save()`: try/catch.
- **Lines 35–49** `execute()`: ab `OrderResult` return karta hai (success par `Order`), `invested` use karta hai.
- **Line 9** magic number `10000000` → `static const startingBalance`.

### `lib/controllers/app_controller.dart` (original 1–44)
- **Lines 15–25** `placeOrder`: `price` parameter **hata do**. Ab controller khud `ltp(symbol)` us waqt padhta hai
  (spec: "executes at LTP at the moment of submission").
- **Line 36** `updateWatchlist()` delete → `renameWatchlist`, `toggleSymbol`, `removeSymbol`, `insertSymbol (undo)`, `reorder`.
- `createWatchlist`/`rename` ab validation error (empty / duplicate / >24 chars) return karte hain.
- **Add**: `selectedWatchlist`, `holdingSort` (tab badalne par state na khoye; pehle `_selectedIndex`/`_sortBy` reset ho jate the).

### `lib/widgets/trade_widgets.dart` (original 1–164)
- **Lines 6–18** `AppCard`: Material + border (splash dikhe), gradient option.
- **Lines 20–49** `DeltaText`: param `percent` → `basisPoints`, arrow (▲▼) add.
- **Lines 51–126** `QuoteTile`: poora replace. Bugs fixed:
  - line 79–88: har tick par `setState` + naya `Future.delayed` (stress me timers ka dher) → ek cancellable `Timer`.
  - line 91 + `watchlist _watchlistTrailing` (line 274): same row **do baar** `ValueListenableBuilder` se rebuild hota tha.
  - flash tabhi jab price sach me badle.
  - `didUpdateWidget` add (listener rebind).
- **Add**: `StockBadge`, `Sparkline`, `LivePill`.
- **Lines 128–164** `EmptyState`: sirf styling.

### `lib/views/trading_home_view.dart` (original 1–470) — ab sirf 1–68 wala hissa
- **Delete lines 70–470** (Market/Watchlists/Holdings/_openTicket) → alag files me.
- **Lines 25–42** AppBar: purana icon-box + tab title **delete** → brand mark `M · MERIDIAN` + order history button.
- **Lines 44–64** bottom bar: `_rounded` icons; theme se gold indicator.

### `lib/views/market_view.dart` — NEW  (original 70–140)
- "Market is live" card (107–140) → **Wallet hero**: balance + `LivePill` + **Normal/Stress feed switch** (debug setting requirement).
- "Top movers" label (line 82) galat tha (list sorted nahi thi) → "Live market".

### `lib/views/watchlists_view.dart` — NEW  (original 142–374)
- **Lines 206–228** Dropdown → horizontal **chips** + "New" chip.
- **Lines 286** drag icon sirf decoration tha → `ReorderableDragStartListener` (+ `buildDefaultDragHandles: false`).
- **Lines 315–335** **BUG**: picker sheet me checkbox tick nahi dikhta tha (bottom sheet parent ke `setState` se rebuild nahi hoti).
  Ab `ListenableBuilder(store)` se rebuild.
- **Lines 254–257** swipe-remove par **UNDO** snackbar.
- Dialogs ab `_NameDialog` (inline error, controller sahi dispose). Pehle empty name chup-chaap ignore hota tha,
  last list delete par kuch nahi hota tha — ab message milta hai.
- Row key: `'${watchlist.id}-$symbol'` (list ke beech state share nahi hoti).

### `lib/views/holdings_view.dart` — NEW  (original 376–466)
- **Line 391** `AnimatedBuilder(merge([store, market.revision]))` → har tick par **poori list + sort** rebuild hoti thi.
  Ab: har row apne quote ko sunta hai, summary sirf held symbols ko, order tabhi rebuild jab order badle
  (`listEquals`) → spec "P&L update without re-rendering entire list" pura.
- **Lines 396–400** sort me tie-break (`symbol`) add — barabar P&L par rows hilte nahi.
- Summary hero card: Total P&L (₹ + %), Invested, Current value.

### `lib/views/ticket_view.dart` (original 1–150)
- **Lines 28–42** `_submitOrder(price)`: price build se aata tha (purana frame) → ab submit ke waqt `app.ltp()`.
  Double-tap guard (`_submitting`) add.
- **Lines 30–33, 85** validation sirf submit dabane par → ab **live** (`OrderValidator`): zero / negative / fractional /
  > balance / > held — inline error + button disabled.
- Qty input: `[0-9.-]` filter, +/- stepper, quick chips (1/5/10/25/50, Max for sell).
- Summary: price, qty, order value, balance, **balance after order**.
- `OrderConfirmationView(order, balance)`: ab `Order` object leta hai; "View holdings" button.

### `lib/views/orders_view.dart` — NEW
- Order history screen (pehle orders save hote the par kahin dikhte nahi the).

### `lib/main.dart` (original 1–27)
- **After line 11** add `SystemChrome.setSystemUIOverlayStyle(...)`; **line 24** ke baad `themeMode: ThemeMode.dark,`.
- README me galat likha tha ki `tickInterval` `main.dart` me hai — wo line hata di.

### `README.md` (original line 14–15)
- Galat instruction ("change `MarketFeed.tickInterval` in `lib/main.dart`") **delete** → stress switch ka description.

---

## 2. Assignment audit (original code vs requirements)

Legend: ✅ tha · 🔧 tha par bug/weak (fixed) · ❌ missing (added)

### Feature 1 — Watchlist
| Requirement | Status |
|---|---|
| Multiple lists: create / rename / delete | ✅ (validation 🔧) |
| Picker with 10 stocks | 🔧 checkbox visually update nahi hota tha |
| Reorder by drag | 🔧 handle icon wired nahi tha (sirf long-press chalta) |
| Remove stock | ✅ (+ undo) |
| Row: symbol, price, change, % | ✅ |
| Live in-place update | ✅ |
| Persist | ✅ (corrupt data par crash 🔧) |
| Tap → ticket pre-filled | ✅ |
| Empty state | ✅ |
| Reorder ke baad price binding sahi | ✅ (key by symbol) |

### Feature 2 — Live prices
| Requirement | Status |
|---|---|
| 10 stocks, flash up/down | 🔧 equal price par bhi green; timers pile-up |
| Realistic rate | 🔧 ~5.7 ticks/s total |
| Configurable tick rate | 🔧 sirf compile-time constant, README galat file batata tha → runtime Normal/Stress switch |
| Single source of truth | ✅ |
| Only affected cell rebuilds | 🔧 Holdings poori list rebuild karti thi; row double-build |
| Stress 50+ ticks/s smooth | 🔧 ab 80/s switch + coalesced updates |
| Navigate away/back = current prices | ✅ (state ab controller me) |

### Feature 3 — Buy/Sell ticket
| Requirement | Status |
|---|---|
| Prefill, side, qty, live LTP | ✅ |
| Order value = qty × LTP **at submission** | 🔧 purana rendered price use hota tha |
| Balance / held check + inline errors | 🔧 sirf submit ke baad; ab live + button disable |
| Fractional / negative / zero blocked | 🔧 generic message; ab specific |
| Precise decimals | 🔧 average price truncate hota tha (paise ka drift) |
| Confirmation screen | ✅ |
| Persist wallet + order history | ✅ save · ❌ **history dikhti nahi thi** → Orders screen added |
| Double-submit | ❌ guard added |

### Feature 4 — Holdings
| Requirement | Status |
|---|---|
| Symbol, qty, avg, LTP, value, P&L ₹/% | ✅ |
| Sort P&L (default desc) / symbol / value | ✅ (selection tab badalne par reset 🔧) |
| Aggregate summary == sum of rows | ✅ (ab same math, rounding exact) |
| Tap row → ticket | ✅ |
| Empty state, persist | ✅ |
| Sell to zero removes holding | ✅ |
| No full re-render on ticks | 🔧 fixed |

### Submission checklist (code se bahar ke items)
- ❌ **Public GitHub repo + clear commit history** — yahan git nahi tha. Neeche suggested commits.
- ❌ **Walkthrough video** — aapko record karna hai (demo script neeche).
- ✅ `flutter pub get && flutter run`, no backend, README.

---

## 3. Suggested commit history

```
chore: add dark design tokens and Indian money formatting
refactor: store holdings as exact invested paise (no average drift)
feat(feed): runtime tick rate, stress mode, price history
feat(validation): live order validation and submit-time execution price
fix(watchlist): picker checkmarks, drag handle, undo remove
perf(holdings): per-row listeners, order recompute only on change
feat(ui): wallet hero, sparklines, stock badges, redesigned ticket
feat(orders): order history screen
test: money, cost basis and order validation
docs: README architecture and stress-test notes
```

## 4. Walkthrough video — demo script (~3 min)

1. Watchlists: new list → Add stocks (ticks dikhte hain) → drag reorder → swipe remove + Undo → rename → delete.
2. App kill & restart → lists/holdings/balance wapas.
3. Market: Normal → **Stress 80/s** (smooth, sirf rows flash).
4. Ticket: qty `0`, `-3`, `1.5`, bahut bada qty → inline errors; valid Buy → confirmation → wallet kam.
5. Holdings: sort P&L/Symbol/Value, ek aur buy (avg update), poora sell (row gayab).
6. Orders history dikhao.
