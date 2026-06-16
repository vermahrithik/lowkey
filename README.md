# 📝 Lowkey Notes — Offline-First Flutter App

A Flutter notes application with full offline support, automatic background sync, and conflict resolution. Notes are saved locally using SQLite and synced to a remote REST API when connectivity is available.

---

## 📱 Features

- **Create, edit, and delete notes** — all changes saved instantly to local SQLite database
- **Offline-first** — app works fully without internet; all changes are queued as `pending`
- **Auto sync** — as soon as connectivity is restored, pending notes are pushed to the server automatically
- **Manual sync** — sync button in the top bar for on-demand synchronization
- **Connectivity indicator** — real-time Online / Offline pill shown in the app bar
- **Sync status badges** — every note shows its current status: `Pending`, `Synced`, or `Conflict`
- **Conflict detection** — if a note was edited both locally and on the server, a conflict is flagged
- **Conflict resolution UI** — side-by-side view of local vs server version with clear action buttons
- **Soft delete** — deleted notes are marked and propagated to the server on next sync

---

## 🏗️ Architecture

```
lib/
├── main.dart                        # App entry point, ProviderScope setup
├── models/
│   └── note.dart                    # Note model — toMap, fromMap, toApiMap, fromApiMap
├── providers/
│   ├── notes_provider.dart          # NotesNotifier — CRUD + sync logic via Riverpod
│   └── connectivity_provider.dart   # ConnectivityNotifier — real-time network state
├── services/
│   ├── database_service.dart        # SQLite CRUD — sqflite
│   ├── api_service.dart             # REST API calls — Dio
│   └── sync_service.dart            # Sync orchestration — push/pull/conflict detection
└── screens/
    ├── notes_screen.dart            # Main screen — note list, sync button, conflict banner
    ├── edit_note_screen.dart        # Create / edit note screen
    └── conflict_resolution_screen.dart  # Side-by-side conflict resolver
```

---

## 🔄 Sync Flow

```
App starts / comes online
        ↓
Load all pending notes from local SQLite
        ↓
For each pending note:
  ├── isDeleted = 1  →  DELETE on server → hard delete locally
  ├── Not on server  →  POST to server → mark synced
  ├── Conflict       →  Mark as 'conflict' → user resolves manually
  └── Local ahead    →  PUT to server → mark synced
        ↓
Pull all notes from server
  ├── New on server  →  INSERT locally
  └── Server ahead   →  UPDATE locally
```

---

## ⚔️ Conflict Detection

A conflict is flagged when:
- Local note has `syncStatus = 'pending'` (was edited offline)
- The same note exists on the server
- The `updatedAt` timestamps differ (both sides were modified)

When a conflict is detected:
- Note is marked `conflict` in local DB
- A warning banner appears on the notes screen
- User can open the conflict resolver and choose: **Keep local** or **Accept server version**

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter |
| State Management | Riverpod (`StateNotifier`) |
| Local Database | SQLite via `sqflite` |
| HTTP Client | Dio |
| Connectivity | `connectivity_plus` |
| Unique IDs | `uuid` (v4) |
| Mock Backend | MockAPI.io |

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.x or above)
- Dart SDK
- Android Studio / VS Code
- A [MockAPI.io](https://mockapi.io) account (free)

### Setup MockAPI

1. Create a new project on MockAPI
2. Add a resource named `notes` with this schema:

| Field | Type |
|---|---|
| `id` | Object ID (auto) |
| `title` | String |
| `body` | String |
| `updatedAt` | String |
| `isDeleted` | Number |
| `noteId` | String |

3. Copy your endpoint URL — it will look like:
   `https://xxxxxxxxxxxxxxxx.mockapi.io/notes`

### Installation

```bash
# Clone the repo
git clone https://github.com/yourusername/lowkey-notes.git
cd lowkey-notes

# Install dependencies
flutter pub get
```

### Configure API URL

Open `lib/services/api_service.dart` and replace the base URL:

```dart
const String _base = 'https://YOUR_MOCKAPI_URL/notes';
```

### Run the App

```bash
flutter run
```

---

## 📦 Dependencies

```yaml
dependencies:
  flutter_riverpod: ^2.x.x
  sqflite: ^2.x.x
  path: ^1.x.x
  dio: ^5.x.x
  connectivity_plus: ^5.x.x
  uuid: ^4.x.x
```

---

## 📋 Sync Status Reference

| Status | Meaning |
|---|---|
| 🔵 `Pending` | Created/edited/deleted locally, not yet pushed to server |
| 🟢 `Synced` | Local and server versions are in sync |
| 🟡 `Conflict` | Both local and server were modified — needs manual resolution |

---

## 🔌 Offline Behaviour

| Action | Offline | Online |
|---|---|---|
| Create note | Saved locally as `pending` | Pushed to server immediately |
| Edit note | Saved locally as `pending` | Pushed to server immediately |
| Delete note | Soft-deleted locally as `pending` | Propagated to server on sync |
| Sync button | Disabled (grayed out) | Triggers full push + pull |
| Auto sync | — | Triggers when connectivity restored |
