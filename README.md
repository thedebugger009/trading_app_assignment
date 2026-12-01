# Meridian Trade

A local-first Flutter trading simulator: live mock prices, persisted
watchlists, market buy/sell tickets and real-time holdings P&L.

## Run

```bash
flutter pub get
flutter run
```

No backend or account setup. State (wallet, watchlists, holdings, orders) is
stored on-device with Hive. The simulator starts with INR 1,00,000.00 cash.

```bash
flutter analyze && flutter test
```

## Stress-testing the feed

Open the **Market** tab and switch *Feed speed* to **Stress · 80/s**
(8 ticks per stock per second, 80 overall). The defaults are constants in
`lib/services/market_feed.dart` (`MarketFeed.normalTps`, `MarketFeed.stressTps`).

## Architecture

MVC with GetX:

| Folder | Responsibility |
| --- | --- |
| `lib/models` | Domain entities (`Quote`, `Holding`, `Order`, `Watchlist`) |
| `lib/services` | `MarketFeed` (single price source), `PortfolioStore` (Hive), `OrderValidator` |
| `lib/controllers` | `AppController`: every user action goes through here |
| `lib/views` | Feature-organized screens: `shell`, `splash`, `watchlist`, `market`, `portfolio`, and `orders` |
| `lib/widgets`, `lib/core` | Reusable widgets, design tokens, money formatting |

### Design decisions

- **Money is integer paise.** Nothing uses `double` for prices, balances or
  P&L. A holding stores its exact total cost (`invested`), so the average price
  is derived and never drifts.
- **Per-symbol `ValueNotifier`s.** A tick rebuilds only the rows bound to that
  symbol. Holdings rows listen individually, the summary listens only to held
  symbols, and list order is recomputed on a throttled `revision` (<= 20/s) and
  rebuilds the list only when the order really changed.
- **Orders execute at the LTP read at the instant of submission** and are
  validated live (balance, held quantity, whole positive numbers).
