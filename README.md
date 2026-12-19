# Contacts Manager

An offline-first contact management application built using Flutter and Dart. The application allows users to create, view, update, and delete contacts while maintaining local data availability even without an internet connection.

## Features

- Create, view, edit, and delete contacts.
- Offline-first contact management.
- Local data persistence using Hive.
- Automatic synchronization when internet connectivity is restored.
- Persistent synchronization queue for pending operations.
- Contact search with debounce.
- Paginated contact loading.
- Network failure handling and retry support.
- Form validation and prevention of duplicate submissions.
- Responsive UI with reusable contact cards.

## Tech Stack

- **Flutter:** UI framework.
- **Dart:** Programming language.
- **Riverpod:** State management and dependency injection.
- **Hive:** Local database.
- **Dio:** HTTP networking.
- **DummyJSON:** Remote contacts API.
- **connectivity_plus:** Network connectivity monitoring.
- **GoRouter:** Navigation.
- **UUID:** Unique local identifiers.
- **Cached Network Image:** Contact profile images.
- **Mocktail:** Unit testing and mocking.

## Architecture

The project follows a layered architecture that separates presentation, business logic, and data operations.

```text
lib/
├── core/
│   ├── database/
│   └── network/
│
├── features/
│   └── contacts/
│       ├── data/
│       │   ├── datasources/
│       │   ├── models/
│       │   ├── repositories/
│       │   └── services/
│       │
│       ├── domain/
│       │   ├── entities/
│       │   └── repositories/
│       │
│       └── presentation/
│           ├── providers/
│           ├── screens/
│           └── widget/
│
└── main.dart

test/
├── contact_repository_impl_test.dart
├── contact_sync_service_test.dart
└── widget_test.dart
```

### Layer Responsibilities

- **Presentation Layer:** Handles screens, reusable widgets, UI state, and user interactions.
- **Domain Layer:** Contains contact entities and repository contracts.
- **Data Layer:** Handles API communication, local database operations, repository implementation, and synchronization.
- **Core Layer:** Contains shared database and network functionality.

## Offline-First Implementation

Hive is used as the local source of truth for contact data.

1. Contacts are loaded from local storage.
2. When internet connectivity is available, the application fetches remote contacts from the API.
3. New contacts are immediately saved locally.
4. Contact updates and deletions are reflected in local storage.
5. Operations requiring remote synchronization are stored in a persistent synchronization queue.
6. When connectivity is restored, pending operations are processed automatically.
7. Failed operations remain in the queue and can be retried.

## Synchronization Mechanism

The synchronization service processes pending operations stored in Hive.

The synchronization queue maintains:

- Contact identifier.
- Operation type (create, update, delete).
- Creation timestamp.
- Retry attempt count.

The service processes queued operations and updates local synchronization status after successful operations.

It also prevents overlapping synchronization runs.

## API Integration

This application uses the [DummyJSON Users API](https://dummyjson.com/users).

| HTTP Method | Endpoint | Description |
|---|---|---|
| GET | `/users` | Fetch paginated contacts |
| GET | `/users/search?q=` | Search contacts |
| POST | `/users/add` | Simulate contact creation |
| PUT | `/users/{id}` | Simulate contact update |
| DELETE | `/users/{id}` | Simulate contact deletion |

**Note:** DummyJSON is a demonstration API. Its create, update, and delete endpoints return simulated responses and do not permanently modify server data. Therefore, Hive maintains persistent local contact data.

## Getting Started

### Prerequisites

- Flutter SDK 3.35.7
- Dart SDK 3.9.2
- Android Studio or Visual Studio Code
- Android device or emulator

### Installation

Clone the repository:

```bash
git clone https://github.com/JayaramReddyK/contacts_manager.git
```

Navigate to the project directory:

```bash
cd contacts_manager
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

## Testing

Run all tests:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

Generate a test coverage report:

```bash
flutter test --coverage
```

The coverage report is generated at:

`coverage/lcov.info`

### Test Cases

The project includes tests for:

- Creating contacts and saving them locally.
- Updating locally created contacts.
- Deleting locally created contacts.
- Handling API refresh failures while preserving cached data.
- Successfully synchronizing create, update, and delete operations.
- Retaining failed synchronization operations for retry.
- Contact card rendering and user interactions.

## Building a Release APK

Generate the release APK using:

```bash
flutter build apk --release
```

The generated APK will be available at:

`build/app/outputs/flutter-apk/app-release.apk`

## Assumptions and Known Limitations

- Hive acts as the local source of truth.
- DummyJSON is used as a demonstration backend and does not permanently persist mutations.
- Contact synchronization is performed when network connectivity is available.
- Contact profile images require remote image access.
- The application is primarily developed and tested for Android.

## Future Improvements

- Integration with a persistent backend.
- User authentication and account-specific contacts.
- Improved synchronization conflict resolution.
- Additional integration and end-to-end tests.

## Author

**Jayaram Reddy K**

GitHub: [JayaramReddyK](https://github.com/JayaramReddyK)
