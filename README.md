# iamhere SwiftUI App

Native multiplatform SwiftUI application for the iamhere desk check-in/check-out system.

## Overview

A native app for iOS, iPadOS, and macOS that provides:
- User login and authentication
- Dashboard with check-in/check-out functionality
- Visual desk selection with real-time occupancy status
- Check-in history view
- Admin panel for managing users, desks, zones, and viewing reports
- Offline support with data caching

## Depends on

This app requires [iamhere-backend](https://github.com/vernonstinebaker/iamhere-backend), a PostgreSQL plus PostgREST API. Set the server URL in Settings (it defaults to a local API on port 3001).

The web client is a sibling project: [iamhere-frontend](https://github.com/vernonstinebaker/iamhere-frontend).

GitHub links are placeholders until those repositories are published.


## Requirements

- Xcode 15+
- iOS 17+ / iPadOS 17+ / macOS 14+
- Swift 5.9+
- Backend API running (configurable server URL)

## Quick Start

### Using Swift Package Manager

```bash
# Build the app
swift build

# Run tests
swift test

# Run a specific test
swift test --filter testLoginWithValidCredentials
```

### Using Xcode

```bash
# Open in Xcode
open iamhere.xcodeproj
```

Then select your target device/simulator and run (⌘R).

## Project Structure

```
swiftapp/
├── Package.swift              # SPM configuration
├── Sources/iamhere/
│   ├── iamhereApp.swift       # App entry point, AuthManager
│   ├── API/
│   │   ├── APIClient.swift    # Network layer
│   │   └── CacheManager.swift # Offline caching
│   ├── Models/
│   │   └── Models.swift       # Data models
│   └── Views/
│       ├── LoginView.swift
│       ├── MainTabView.swift
│       ├── DashboardView.swift
│       ├── HistoryView.swift
│       ├── AdminUsersView.swift
│       ├── AdminDesksView.swift
│       ├── AdminZonesView.swift
│       ├── AdminReportsView.swift
│       └── SettingsView.swift
├── Tests/iamhereTests/
│   ├── APIClientTests.swift
│   ├── ModelsTests.swift
│   └── ViewTests.swift
└── iamhere.xcodeproj/
```

## Features

### User Features
- Login/logout with JWT authentication
- Configurable server URL
- View current check-in status with live duration
- Check in to available desks
- Check out from current desk
- View personal check-in history with search
- See occupied desks (grayed out, showing occupant)
- Offline mode with cached data

### Admin Features
- Manage users (create, update, delete, activate/deactivate)
- Manage desks (create, update, delete, activate/deactivate)
- Manage zones (create, update, delete)
- View all active check-ins with force checkout (long-press)
- View check-in history with date range filtering
- View audit logs with search

### Technical Features
- Native SwiftUI with iOS 17+ APIs
- `@Observable` macro for state management
- Async/await for all network operations
- `NWPathMonitor` for network status detection
- Local caching with automatic expiry
- Pull-to-refresh on all lists
- Context menus for admin actions

## Configuration

The server URL can be configured in the app's Settings screen or defaults to:

```swift
static let defaultURL = "http://localhost:3001"
```

## Architecture

- **APIClient**: Singleton actor handling all network requests with JWT authentication
- **CacheManager**: Actor-based caching for offline support
- **NetworkMonitor**: Observable class monitoring network connectivity
- **AuthManager**: Environment object managing authentication state

## License and support

This project is licensed under the MIT License (see LICENSE). The software is provided "as is", without warranty of any kind, including merchantability or fitness for a particular purpose. There is no guarantee of ongoing development, maintenance, or support.
