# Hyperliquid Portfolio Tracker Architecture

## 1. Purpose

This document describes the architecture for a mobile-first Hyperliquid Portfolio Tracker.

The application needs to do two things well:

- show live market data for major assets like BTC, ETH, and SOL
- show read-only account and position data for a wallet address

The architecture should make the app:

- easy to reason about
- easy to test
- responsive during live price updates
- clean enough to explain in a take-home submission

## 2. Recommended High-Level Approach

The app should use a layered architecture:

- Presentation layer
- Domain layer
- Data layer

This means:

- the UI is responsible for rendering and user interaction
- the domain layer is responsible for app logic and business rules
- the data layer is responsible for Hyperliquid API communication

This separation keeps the code organized and prevents API logic from leaking into UI code.

## 3. High-Level System Diagram

```mermaid
flowchart LR
    USER["User"] --> APP["Mobile App"]

    subgraph APP["Hyperliquid Portfolio Tracker"]
        PRESENT["Presentation Layer<br/>Screens, widgets, state"]
        DOMAIN["Domain Layer<br/>Entities, use cases, rules"]
        DATA["Data Layer<br/>API clients, repositories, mappers"]
        PRESENT --> DOMAIN
        DOMAIN --> DATA
    end

    DATA --> WS["Hyperliquid WebSocket API<br/>Live market data"]
    DATA --> HTTP["Hyperliquid HTTP/API endpoints<br/>Account and position data"]
```

## 4. Internal Architecture Diagram

```mermaid
flowchart TD
    UI["Presentation Layer"] --> USECASES["Domain Use Cases"]
    USECASES --> REPOINT["Repository Interfaces"]
    REPOINT --> REPOIMPL["Repository Implementations"]
    REPOIMPL --> WS["WebSocket Client"]
    REPOIMPL --> HTTP["HTTP Client"]
    REPOIMPL --> CACHE["In-Memory Cache"]
```

## 5. Layer-by-Layer Design

### 5.1 Presentation Layer

This is everything the user sees and interacts with.

Examples:

- home screen
- wallet address input field
- market price cards
- account summary cards
- open positions list
- loading and error states

Responsibilities:

- display data
- react to user input
- trigger data loading
- subscribe to live updates
- render loading, empty, and error states

What should not live here:

- raw HTTP request code
- WebSocket parsing
- JSON parsing
- business logic like PnL calculation rules

### 5.2 Domain Layer

This is the core logic of the app.

It should be independent from Flutter widgets and API response shapes.

Responsibilities:

- define app entities
- define repository interfaces
- define use cases
- keep business logic separate from UI and networking

Example entities:

- `AssetTicker`
- `AccountSummary`
- `Position`

Example repository interfaces:

- `MarketRepository`
- `PortfolioRepository`

Example use cases:

- `WatchMarketTickers`
- `GetAvailableAssets`
- `GetPortfolioSnapshot`
- `GetOpenPositions`

This layer makes the app easier to test because you can validate logic without rendering UI or calling real APIs.

### 5.3 Data Layer

This layer talks to Hyperliquid.

Responsibilities:

- open and manage WebSocket connections
- make HTTP requests
- parse JSON responses
- map API models into domain entities
- cache latest values in memory
- retry or reconnect when network issues happen

Main components:

- WebSocket client for live prices
- HTTP client for account and position data
- repository implementations
- DTO/model classes
- mappers

This layer is the only place that should know exact Hyperliquid API shapes.

## 6. Core App Features and How They Flow

### 6.1 Market Data Flow

The app needs live market data for top assets.

Flow:

1. the market screen asks for ticker data
2. the presentation layer subscribes to a provider/state source
3. that provider calls a domain use case
4. the use case talks to the `MarketRepository`
5. the repository uses the WebSocket client
6. live price updates arrive from Hyperliquid
7. the data layer maps them into `AssetTicker`
8. the UI updates only the widgets that need the changed values

### 6.2 Portfolio Data Flow

The app also needs read-only account data for a wallet address.

Flow:

1. the user enters a public wallet address
2. the presentation layer validates basic input
3. the presentation layer triggers a portfolio load
4. the domain use case asks the `PortfolioRepository` for data
5. the repository calls Hyperliquid HTTP/API endpoints
6. API responses are parsed and mapped into domain entities
7. the UI renders:
   - net equity
   - withdrawable balance
   - leverage or margin usage
   - open positions

## 7. Suggested Folder Structure

```text
lib/
  app/
    app.dart
    router.dart
    providers.dart
  core/
    error/
    network/
    constants/
    utils/
  features/
    market/
      data/
        datasources/
        models/
        mappers/
        repositories/
      domain/
        entities/
        repositories/
        usecases/
      presentation/
        providers/
        screens/
        widgets/
    portfolio/
      data/
        datasources/
        models/
        mappers/
        repositories/
      domain/
        entities/
        repositories/
        usecases/
      presentation/
        providers/
        screens/
        widgets/
```

## 8. Why This Structure Is Good

This structure is useful because:

- market and portfolio features are separated cleanly
- each feature owns its own data, domain, and presentation code
- you avoid putting the entire app into one big folder
- it becomes easier to test one feature at a time
- it is easy to explain during a review

This is especially helpful for a take-home because reviewers can immediately see that the app is organized intentionally.

## 9. State Management Recommendation

For this project, Riverpod is a good fit.

Why:

- it handles async state well
- it handles streams well
- it supports dependency injection cleanly
- it reduces the need for manual wiring
- it allows more granular rebuilds than a simplistic global state setup

This matters because market prices may update frequently, and you do not want the whole screen rebuilding on every price tick.

If you are new to Riverpod, think of it as a structured way to:

- expose state
- fetch data
- subscribe to streams
- inject dependencies

without putting everything into widget state.

## 10. Repository Pattern

Repositories act as the boundary between the domain layer and data layer.

For example:

- the domain layer asks `MarketRepository` for tickers
- the domain layer does not care whether the data came from WebSocket, cache, or HTTP

That is useful because:

- the UI stays simple
- the domain stays independent from transport details
- tests can replace repositories with fake implementations

Example idea:

- `MarketRepository.watchTopTickers()`
- `PortfolioRepository.getAccountSummary(address)`
- `PortfolioRepository.getOpenPositions(address)`

## 11. Data Modeling

The app should not pass raw JSON around the entire codebase.

Instead:

- API responses become DTOs or response models in the data layer
- those DTOs are mapped into clean domain entities
- the UI consumes those domain entities

This avoids tight coupling to Hyperliquid response formats.

Example:

- raw API response might have nested maps and inconsistent names
- your domain model should expose cleaner fields like:
  - `symbol`
  - `markPrice`
  - `entryPrice`
  - `unrealizedPnl`

## 12. Performance Strategy

This project explicitly asks for smooth performance during rapid market updates.

To support that:

- use one shared WebSocket connection for market streaming
- keep latest ticker values in memory
- rebuild only the affected market widgets
- avoid recomputing large UI sections unnecessarily
- separate market streaming from portfolio fetching

If the full screen rebuilds every time BTC ticks, the app may feel laggy. The architecture should prevent that.

## 13. Error Handling Strategy

The app should handle the following cleanly:

- invalid or empty wallet address
- HTTP request failures
- WebSocket disconnects
- malformed or partial API responses
- empty positions

User-facing behavior should be simple:

- show useful loading states
- show retry options on failures
- show clear empty states when no positions exist
- reconnect market streams automatically when possible

## 14. Testing Strategy

A good testing plan for this app:

- unit tests for use cases
- unit tests for calculations and mapping logic
- repository tests with mocked clients
- widget tests for loading, success, and error states

For a take-home, even a modest but clear testing setup creates a strong impression.

## 15. Suggested Technology Stack

### Recommended Stack

- Flutter
- Riverpod
- Dio
- `web_socket_channel`
- `go_router`
- `freezed`
- `json_serializable`
- `intl`

### What Each Tool Does

- Flutter: builds the mobile UI
- Riverpod: manages state and data flow
- Dio: handles HTTP requests
- `web_socket_channel`: handles live WebSocket streams
- `go_router`: app navigation
- `freezed`: immutable models and unions
- `json_serializable`: JSON parsing code generation
- `intl`: number/date formatting

## 16. Why This Stack Fits Your Background

You said you know C++, Python, and Java, but not Flutter or Riverpod yet.

That means the stack should:

- be typed
- have clear interfaces
- support structured architecture
- not force excessive boilerplate

This stack fits well because:

- Flutter uses Dart, which will feel more familiar coming from Java than JavaScript-heavy stacks
- the layered architecture will match how you think from C++ and Java
- Riverpod is easier to reason about than Redux for this use case
- you can learn the framework while still writing code in an organized, object-oriented way

## 17. What Not To Overcomplicate

For this take-home, avoid:

- full offline persistence
- authentication or wallet signing
- over-abstracting every class
- building custom state frameworks
- trying to support every single asset immediately

A strong version should focus on:

- clear UI
- correct live prices
- correct portfolio metrics
- stable architecture
- readable code

## 18. Suggested Implementation Order

1. set up Flutter project and dependencies
2. create folder structure for market and portfolio features
3. build the market screen with mock data first
4. connect market screen to real WebSocket data
5. build wallet address input and portfolio fetch flow
6. render account summary and open positions
7. polish loading, error, and reconnect behavior
8. add tests and finish README notes

## 19. Final Summary

The best architecture for this project is a layered architecture with feature-based organization:

- presentation for UI
- domain for logic and contracts
- data for API integration

This gives you:

- clean separation of concerns
- easier testing
- smoother live updates
- a professional structure for the take-home

If you are learning Flutter during the project, this architecture is still a good choice because it keeps each responsibility clear and prevents the app from turning into one large file with mixed concerns.
