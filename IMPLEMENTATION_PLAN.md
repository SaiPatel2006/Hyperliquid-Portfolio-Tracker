# Hyperliquid Portfolio Tracker Implementation Plan

## Goal

Finish all required features first, then use remaining time to improve the UI and add polish.

## Main Strategy

Build in this order:

1. get a working app shell running
2. complete all assignment requirements
3. stabilize loading, error, and reconnect behavior
4. improve design and add extra touches

Do not optimize for perfect architecture before the basic app works.

## Project Requirements To Complete First

- live prices for BTC, ETH, and SOL from Hyperliquid WebSocket
- asset list with 24h percentage changes
- wallet address input
- account summary:
  - total net equity
  - withdrawable balance
  - leverage or margin usage
- open positions list:
  - size
  - entry price
  - mark price
  - unrealized PnL

## Recommended Build Order

### Step 1. Set Up The Project

- create the Flutter app
- add dependencies
- set up a simple folder structure
- create a single home screen with placeholder sections

Target result:
- app launches
- screen shows placeholders for market data and portfolio data

### Step 2. Build The Static UI Shell

Create the page structure before integrating real data.

Sections:
- app header/title
- live market section
- wallet input section
- account summary section
- open positions section

Target result:
- app layout is visible
- mock data can be rendered in each section

### Step 3. Implement Market Data First

This is the first real integration because it gives visible progress quickly.

Tasks:
- create WebSocket client
- subscribe to BTC, ETH, and SOL
- map incoming data into app models
- render live prices
- show 24h percentage change

Target result:
- market section updates live from Hyperliquid

### Step 4. Add Wallet Address Input

Tasks:
- create text input for public wallet address
- basic validation for empty/invalid input
- submit button or automatic fetch trigger

Target result:
- user can enter an address and trigger portfolio loading

### Step 5. Implement Portfolio Summary Fetch

Tasks:
- create HTTP/API client
- call Hyperliquid account endpoints
- map account response into domain models
- render:
  - total net equity
  - withdrawable balance
  - leverage or margin usage

Target result:
- account summary displays correctly for a valid address

### Step 6. Implement Open Positions List

Tasks:
- fetch active positions
- map API response into position models
- render a list/table with:
  - symbol
  - size
  - entry price
  - mark price
  - unrealized PnL

Target result:
- positions list displays correctly

### Step 7. Add Loading, Error, and Empty States

Tasks:
- loading state for market and portfolio sections
- error state with retry action
- empty state when there are no open positions
- reconnect handling for WebSocket disconnects

Target result:
- app behaves well when APIs fail or data is missing

### Step 8. Refine Performance

Tasks:
- avoid rebuilding the full page on every price update
- keep WebSocket connection shared
- update only affected widgets

Target result:
- UI stays smooth during rapid price changes

### Step 9. Polish The UI

Only do this after all required features work.

Tasks:
- improve spacing and hierarchy
- add better cards and section styling
- improve typography
- color-code gains/losses
- improve mobile layout

Target result:
- app looks intentional and clean

### Step 10. Final Submission Work

Tasks:
- update README
- summarize architecture
- note limitations and future improvements
- run final checks

Target result:
- repo is ready to submit

## Suggested 2-Day Schedule

### Day 1

- project setup
- static UI shell
- market WebSocket integration
- start wallet input and portfolio fetch

### Day 2

- finish account summary
- finish positions list
- add loading/error states
- improve UI
- update README

## Rules To Keep You On Track

- finish one working vertical slice at a time
- use mock data first if a UI section blocks progress
- do not spend too much time on abstraction early
- do not add bonus features before all requirements are done
- keep the code organized, but favor momentum

## Best Immediate Next Step

Start by scaffolding:

- Flutter app
- dependencies
- basic folder structure
- home screen with placeholder sections

After that, implement market data before portfolio data.
