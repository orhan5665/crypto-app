# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Flutter cryptocurrency trading strategy application that allows users to backtest and run trading strategies on crypto markets. The app supports both built-in Dart strategies and custom JavaScript strategies, with features including paper trading, technical analysis, risk management, and real-time market data via WebSocket connections to Binance.

## Core Architecture

### Service-Oriented Design

The application follows a service-oriented architecture with distinct responsibilities:

- **TradingBotService** (`TradingBotService.dart`): Central service managing market data, strategy execution, backtesting, and live trading. Uses ChangeNotifier for state management via Provider.
- **StrategyEngine** (`strategy_engine.dart`): Isolated strategy execution engine that runs backtests without UI dependencies. All strategies are pure functions that take candle data and return signals.
- **PaperTradingService** (`paper_trading_service.dart`): Manages simulated trading positions and trades using SharedPreferences for persistence.
- **RiskManager** (`risk_manager.dart`): Handles position sizing, risk calculations, and validates trades against risk limits.
- **PerformanceAnalyzer** (`performance_analyzer.dart`): Calculates detailed trading metrics (win rate, Sharpe ratio, drawdown, etc.).
- **OrderBookService** (`order_book_service.dart`): Fetches and manages real-time order book data from Binance.
- **WatchlistService** (`watchlist_service.dart`): Manages user's cryptocurrency watchlist with price updates.

### Data Flow

1. **Historical Data**: Fetched via HTTP from Binance REST API (`/api/v3/klines`)
2. **Live Data**: WebSocket connection to Binance streams (`wss://stream.binance.com:9443/ws`)
3. **Strategy Execution**: Candle data → StrategyEngine → Signals → Trade simulation → Performance metrics
4. **State Management**: Services use Provider/ChangeNotifier pattern to propagate state changes to UI

### Strategy System

Strategies are defined in two ways:

1. **Built-in Dart Strategies** (in `strategy_engine.dart`):
   - `ema_crossover`: EMA crossover with configurable periods
   - `rsi_oversold`: RSI-based oversold/overbought detection
   - `aggressive_rsi`: High-frequency RSI strategy
   - Test strategies for debugging

2. **Custom JavaScript Strategies** (via `flutter_js` package):
   - Users can write custom strategies in JavaScript
   - Execute via JavascriptRuntime in `TradingBotService`
   - Strategy templates available in `strategy_templates.dart`

Each strategy returns `StrategySignal` objects containing:
- Timestamp
- Signal type (buy/sell)
- Optional stop loss and take profit levels

### Technical Indicators

The `technical_indicators.dart` file provides calculations for:
- Moving Averages (SMA, EMA)
- MACD
- RSI
- Bollinger Bands
- ATR
- Stochastic Oscillator

All indicators are static methods that operate on price arrays and return nullable arrays (null for periods where calculation is impossible).

### Background Task Support

Background execution is managed via `flutter_foreground_task` package:
- `background_task_handler.dart`: Defines foreground task callbacks
- Can run strategies in background while app is minimized
- Sends notifications for signals and performance alerts

## Common Development Tasks

### Running the Application

```bash
# Get dependencies
flutter pub get

# Run on Linux (primary target platform based on build directory)
flutter run -d linux

# Run on Android
flutter run -d android

# Run on Web
flutter run -d chrome
```

### Testing

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage
```

### Code Analysis

```bash
# Run Flutter analyzer
flutter analyze

# The project uses flutter_lints package for linting rules
```

### Building

```bash
# Build for Linux
flutter build linux

# Build APK for Android
flutter build apk

# Build web version
flutter build web
```

### Working with Strategies

When adding a new built-in strategy:

1. Add strategy type case in `StrategyEngine.runStrategy()` method
2. Implement strategy as private static method (e.g., `_myNewStrategy`)
3. Strategy signature: `List<StrategySignal> _strategyName(List<CandleData> candles, Map<String, dynamic> params)`
4. Use `TechnicalIndicators` helper methods for calculations
5. Return list of `StrategySignal` objects for buy/sell points

When debugging strategies:

- Use test strategies like `test_every_candle` for quick signal generation
- Check `error_handler.dart` for logging utilities
- Performance metrics are calculated in `performance_analyzer.dart`

### Data Models

All data models are defined in `models.dart`:

- **CandleData**: OHLC candlestick data with indicator storage
- **SignalData**: Buy/sell signals for chart visualization
- **StrategyParam**: Dynamic strategy parameters for UI generation
- **PaperPosition**: Active paper trading position
- **PaperTrade**: Completed paper trade with P&L
- **OrderBook**: Order book with bids/asks
- **NotificationSettings**: User notification preferences

Models use `toJson()` and `fromJson()` for SharedPreferences persistence.

### WebSocket Connection

The app connects to Binance WebSocket for live data:

- Symbol format: `btcusdt@kline_5m` (lowercase, interval appended)
- Connection managed in `TradingBotService._connectToWebSocket()`
- Auto-reconnection with exponential backoff (max 5 attempts)
- Always disconnect when switching symbols or stopping live mode

### Notifications

Two notification services:

1. **NotificationService** (`notification_service.dart`): Basic Flutter local notifications
2. **AdvancedNotificationService** (`advanced_notification_service.dart`): Rich notifications with actions

Initialize both in `main()` before app starts.

## Key Configuration

### Supported Platforms

- Linux (primary development target)
- Android
- Web

iOS/macOS support exists but not actively developed.

### External Dependencies

Critical packages:
- `provider`: State management
- `http`: REST API calls
- `web_socket_channel`: WebSocket connections
- `flutter_js`: JavaScript strategy execution
- `syncfusion_flutter_charts`: Advanced charting
- `flutter_foreground_task`: Background execution
- `flutter_local_notifications`: Notification system
- `shared_preferences`: Local data persistence

### API Endpoints

Binance REST API:
- Base URL: `https://api.binance.com`
- Klines: `/api/v3/klines?symbol={SYMBOL}&interval={INTERVAL}&limit={LIMIT}`
- Order book: `/api/v3/depth?symbol={SYMBOL}&limit={LIMIT}`

Binance WebSocket:
- URL: `wss://stream.binance.com:9443/ws/{symbol}@kline_{interval}`

## Code Style

- File naming: snake_case for Dart files
- Class naming: PascalCase
- Use trailing commas for better git diffs
- Prefer const constructors when possible
- Document complex calculations with comments
- Turkish comments are acceptable (mixed Turkish/English codebase)

## Important Notes

- Risk management is enforced via `RiskManager` - always validate trades
- Background tasks require Android permissions (configured in AndroidManifest.xml)
- JavaScript strategies run synchronously - avoid heavy computations
- WebSocket connections must be properly disposed to prevent memory leaks
- SharedPreferences used for all persistence (no database)
- Charts use Syncfusion library - requires proper license for production
