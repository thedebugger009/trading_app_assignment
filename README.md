# Meridian Trade

Meridian Trade is a local-first Flutter trading simulator. It provides live
mock market prices, multiple watchlists, market buy/sell tickets, persisted
orders, and real-time holdings P&L without requiring a backend or account.

The simulator starts with **INR 1,00,000.00** virtual cash. All state stays on
the device.

## Run

```bash
flutter pub get
flutter run
```

Run the quality checks with:

```bash
flutter analyze
flutter test
```

## Features

- Live simulated NSE quote feed for ten stocks.
- Create, rename, reorder, and delete watchlists.
- Buy and sell at the latest traded price at submission time.
- Live holdings valuation and profit/loss sorting.
- Persistent wallet, watchlists, holdings, and order history.
- Branded native app icon and launch screen for Android and iOS.
- Stress mode for testing UI updates under frequent quote changes.

## Packages

| Package | Why it is used |
| --- | --- |
| `get` | Lightweight dependency injection and reactive UI state. `AppController` is registered once and owns navigation-level UI state. |
| `hive` + `hive_flutter` | Fast on-device key-value storage. The complete simulator state is serialized as JSON and restored when the app starts. |
| `google_fonts` | Applies the Poppins typeface consistently across the UI. |
| `cupertino_icons` | Provides iOS-style icon support where needed. |
| `flutter_launcher_icons` | Development-only tool used to generate Android and iOS launcher icon resources from `assets/app_logo/app_logo.png`. |
| `flutter_lints` | Recommended static-analysis rules used by `flutter analyze`. |

## Architecture

The app follows a practical MVC structure with clear ownership of state and
side effects.

| Layer | Location | Responsibility |
| --- | --- | --- |
| Model | `lib/models` | Immutable-style domain data: `Quote`, `Holding`, `Order`, and `Watchlist`. |
| View | `lib/views` | Feature-organized screens: `shell`, `splash`, `watchlist`, `market`, `portfolio`, and `orders`. Views render data and forward user intents. |
| Controller | `lib/controllers/app_controller.dart` | Coordinates user actions, maintains tab/watchlist/sort state, and exposes the latest market price. |
| Services | `lib/services` | `MarketFeed` produces quotes, `PortfolioStore` persists and executes state changes, and `OrderValidator` validates tickets. |
| Shared UI | `lib/widgets`, `lib/core` | Reusable widgets, app theme, color tokens, typography, and money formatting. |

### Why GetX?

GetX is used only for lightweight, app-wide reactive state and dependency
injection. `AppController` is created once at startup, while simple values such
as the selected tab, selected watchlist, and holdings sort are observable. This
keeps view code small without placing business rules in widgets.

### Why Hive?

Hive keeps the simulator fully local-first. `PortfolioStore` opens one local
box, restores the wallet/watchlists/holdings/orders on launch, and saves after
every successful mutation. If saved data is malformed, the store safely resets
to the default simulator state instead of preventing the app from starting.

## Data and performance decisions

- **Money uses integer paise.** Prices, balances, and P&L never use `double`,
  avoiding rounding drift. A holding stores its exact total cost (`invested`).
- **Quotes update per symbol.** Each quote uses a `ValueNotifier`, so a market
  tick rebuilds only the row that displays that symbol. Holdings recompute list
  order through a throttled market revision rather than on every tick.
- **Orders are validated at execution.** The controller reads the LTP at the
  moment an order is submitted; the store then checks cash, held quantity, and
  positive whole-number quantity before saving the order.

## Stress-testing the feed

Open the **Market** tab and select **Stress · 80/s**. This produces eight ticks
per stock per second (80 overall). Feed defaults are defined in
`lib/services/market_feed.dart` as `MarketFeed.normalTps` and
`MarketFeed.stressTps`.

## Assets and platform branding

- `assets/app_logo/app_logo.png` is the source image for launcher branding.
- `assets/splash/` contains Flutter splash assets.
- Android launch resources are under `android/app/src/main/res/`.
- iOS icons and launch resources are under `ios/Runner/Assets.xcassets/` and
  `ios/Runner/Base.lproj/LaunchScreen.storyboard`.
- `assets/company_logos/` contains all trading company logos
After changing a launcher icon, uninstall the existing Android app before
running again; some launchers cache the previous icon.
