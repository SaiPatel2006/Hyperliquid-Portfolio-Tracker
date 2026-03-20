# Hyperliquid Portfolio Tracker

Mobile-first Flutter app for tracking a public Hyperliquid wallet with live market data, account summary metrics, open positions, and spot balances.

## What It Does

- Streams live market prices over Hyperliquid WebSocket
- Shows available trading pairs with 24h change percentages
- Accepts a public Hyperliquid wallet address for read-only tracking
- Displays account summary metrics:
  - total net equity
  - withdrawable balance
  - leverage / margin usage
- Displays open positions with:
  - size
  - entry price
  - mark price
  - unrealized PnL
- Shows wallet spot holdings / balances
- Supports watchlisting assets and opening per-asset detail sheets

## Tech Stack

- Flutter
- Riverpod
- Dio
- `shared_preferences`
- `web_socket_channel`
- `intl`

## Architecture Overview

The app follows a layered architecture so API logic, business models, and UI stay separated.

### Presentation Layer

Lives under `lib/features/**/presentation`.

Responsibilities:
- screens and widgets
- tab shell and navigation
- Riverpod providers for UI state
- loading / empty / error states
- wallet onboarding flow

Examples:
- `lib/features/dashboard/presentation/screens/dashboard_screen.dart`
- `lib/features/markets/presentation/screens/markets_screen.dart`
- `lib/features/portfolio/presentation/screens/portfolio_screen.dart`

### Domain Layer

Lives under `lib/features/**/domain`.

Responsibilities:
- entities used by the app
- repository interfaces
- clean app-facing models independent of raw API JSON

Examples:
- `MarketTicker`
- `PortfolioSnapshot`
- `PortfolioSummary`
- `PortfolioPosition`
- `SpotBalance`

### Data Layer

Lives under `lib/features/**/data` and `lib/core/network`.

Responsibilities:
- Hyperliquid HTTP calls
- Hyperliquid WebSocket subscription handling
- parsing API payloads
- mapping raw responses into domain entities

Examples:
- `HyperliquidApi`
- `HyperliquidMarketRepository`
- `HyperliquidPortfolioRepository`

## Data Flow

### Market Data

1. The market repository fetches the initial universe and 24h context from Hyperliquid.
2. It opens a shared WebSocket subscription to `allMids`.
3. Incoming updates are merged into the current market list.
4. Riverpod providers expose that stream to Home, Markets, Watchlist, and asset detail views.

### Portfolio Data

1. The user enters a public wallet address.
2. The address is stored in shared app state.
3. The portfolio repository fetches:
   - `clearinghouseState`
   - `spotClearinghouseState`
4. The responses are mapped into:
   - summary metrics
   - open positions
   - spot balances
5. Home and Portfolio both consume the same active snapshot provider.

## State Management

Riverpod is used for:
- shared active wallet state
- shared portfolio snapshot state
- market stream state
- shell tab state
- watchlist state
- app settings state

This keeps the WebSocket alive across tab switches and avoids refetching more than necessary.

## Project Structure

```text
lib/
  app/
    app.dart
    theme.dart
  core/
    network/
  features/
    dashboard/
    market/
    markets/
    portfolio/
    settings/
    shell/
    watchlist/
  shared/
    presentation/widgets/
```

## Performance Notes

- Market data is streamed through a shared provider instead of reconnecting per screen
- Portfolio state is centralized so Home and Portfolio do not duplicate wallet fetch logic
- UI is split into smaller widgets and cards to keep rebuilds manageable
- Compact markets mode reduces visual weight and makes the list easier to scan under rapid updates

## Setup Instructions

### Prerequisites

- Flutter SDK installed
- Dart SDK installed with Flutter
- Google Chrome for the quickest local preview
- Optional:
  - Xcode for iOS simulator
  - Android Studio / Android SDK for Android emulator

### 1. Clone the project

```bash
git clone <your-repo-url>
cd plutus-sai-take-home
```

### 2. Install dependencies

```bash
flutter pub get
```

If your local Flutter install needs a temporary config path, you can use:

```bash
XDG_CONFIG_HOME=/tmp/codex-flutter-config flutter pub get
```

### 3. Run the app in Chrome

```bash
flutter run -d chrome
```

If needed in restricted environments:

```bash
XDG_CONFIG_HOME=/tmp/codex-flutter-config flutter run -d chrome
```

### 4. Run checks

```bash
flutter analyze
flutter test
```

If needed in restricted environments:

```bash
XDG_CONFIG_HOME=/tmp/codex-flutter-config flutter analyze
XDG_CONFIG_HOME=/tmp/codex-flutter-config flutter test
```

### 5. Optional iOS setup

If you want to run the app on iOS simulator:

1. Install full Xcode from the App Store
2. Open Xcode once and complete first-run setup
3. Install an iOS simulator runtime in `Xcode > Settings > Platforms`
4. Run:

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
sudo xcodebuild -license
open -a Simulator
flutter run
```

### 6. Optional Android setup

1. Install Android Studio
2. Install an Android SDK + emulator device
3. Run:

```bash
flutter devices
flutter run
```

## Known Limitations

- Live market prices currently use Hyperliquid mid prices from `allMids`, not trade-last price
- Market alerts and heatmap are derived client-side from the streamed market snapshot, not a dedicated alerting backend
- UI update flashes are lightweight and intentionally subtle rather than full terminal-style animations
- Wallet validation is format-based first; some wallet states may still need deeper empty-state refinement
- iOS simulator setup depends on local Xcode simulator runtimes being installed

## If I Had More Time

- Add stronger terminal-style animations for connection state, price ticks, and alert transitions
- Add richer risk analytics and liquidation visualizations
- Add historical per-asset charts instead of only compact sparklines
- Improve wallet onboarding with saved recent addresses and demo addresses
- Add more comprehensive tests around repository mapping and UI state transitions

## Notes

- This app is read-only.
- Wallet signing and trade execution are intentionally out of scope.
