# Contacts Manager

An offline-first contacts management application built with **Flutter**, **Riverpod**, and **Hive**. The app allows users to manage contacts even without an internet connection and automatically synchronizes pending changes when connectivity is restored.

## Features

- **Contact Management:** Create, view, edit, and delete contacts.
- **Offline-First:** Access cached contacts and perform CRUD operations without an internet connection.
- **Local Persistence:** Store contacts and pending synchronization operations using Hive.
- **Automatic Synchronization:** Synchronize pending changes when network connectivity is restored.
- **Search:** Search contacts locally and through the remote API, with debouncing to avoid unnecessary requests.
- **Pagination:** Load contacts in pages instead of fetching the entire dataset at once.
- **Error Handling:** Handle network failures and retain pending operations for retry.
- **Responsive UI:** Reusable contact cards, form validation, and loading/error states.

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI framework |
| Dart | Programming language |
| Riverpod | State management and dependency injection |
| Hive | Local database |
| Dio | HTTP client |
| DummyJSON API | Remote contacts data |
| connectivity_plus | Network connectivity monitoring |
| GoRouter | Navigation |
| UUID | Local contact identifiers |
| Cached Network Image | Contact profile images |
| Mocktail | Mocking dependencies in tests |

## Architecture

The application follows a layered architecture to separate UI, business logic, and data operations.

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

### Layer responsibilities

- **Presentation:** Screens, reusable widgets, Riverpod providers, and UI state management.
- **Domain:** Contact entities and repository contracts.
- **Data:** API communication, local persistence, repository implementation, and synchronization logic.
- **Core:** Shared database and network functionality.

## Offline-First Approach

Hive acts as the local source of truth for contact data.

1. The application loads cached contacts from local storage.
2. When online, it fetches contact data from the DummyJSON API.
3. New contacts are saved locally immediately.
4. Edits and deletions are reflected in the local database.
5. Operations that require remote synchronization are added to a persistent sync queue.
6. When connectivity returns, the synchronization service processes pending operations.
7. Failed operations remain queued and can be retried.

### Synchronization Queue

Pending operations are stored locally with information such as:

- Contact identifier
- Operation type (create, update, or delete)
- Creation timestamp
- Retry attempt count

The synchronization service processes queued operations and updates the local contact's synchronization status after successful operations.

## API

This project uses the [DummyJSON Users API](https://dummyjson.com/users).

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/users` | Fetch paginated contacts |
| GET | `/users/search?q=` | Search contacts |
| POST | `/users/add` | Simulate contact creation |
| PUT | `/users/{id}` | Simulate contact update |
| DELETE | `/users/{id}` | Simulate contact deletion |

**Important API limitation:** DummyJSON is a demonstration API. Its create, update, and delete endpoints return simulated responses and do not permanently modify the server database. The application therefore relies on Hive for persistent local data and demonstrates synchronization using the API responses.

## Getting Started

### Prerequisites

- Flutter SDK 3.35.7 or compatible version
- Dart SDK 3.9.2 or compatible version
- Android Studio or Visual Studio Code
- Android device or emulator

### Installation

1. Clone the repository:

```bash
git clone https://github.com/JayaramReddyK/contacts_manager.git
```

2. Navigate to the project:

```bash
cd contacts_manager
```

3. Install dependencies:

```bash
flutter pub get
```

4. Run the application:

```bash
flutter run
```

## Running Tests

Run all tests:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

The test suite covers:

- Contact creation and local persistence.
- Updating locally created contacts.
- Deleting locally created contacts.
- Handling API refresh failures while preserving cached contacts.
- Successful synchronization of create, update, and delete operations.
- Retaining failed synchronization operations for retry.
- Contact card rendering and user interactions.

## Assumptions and Known Limitations

- Hive is the local source of truth.
- The application is designed and tested primarily for Android.
- DummyJSON is used as a demonstration backend, not a production persistence service.
- Remote mutations cannot be verified against permanently stored server data because DummyJSON does not persist them.
- Contact images depend on remote image URLs and may not load without internet access.
- Synchronization requires network connectivity and retries operations that previously failed.

## Future Improvements

- Replace DummyJSON with a persistent backend.
- Add authentication and user-specific contacts.
- Improve synchronization conflict resolution.
- Add more comprehensive integration and end-to-end tests.

## Author

**Jayaram Reddy K**

GitHub: [JayaramReddyK](https://github.com/JayaramReddyK)
