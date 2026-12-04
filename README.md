# Digital Library Management System

Practice II · Development for Smart Devices · 10°A BIS
Universidad Tecnológica de Durango (UTD) · Instructor: Ing. Luis Ángel Martínez Vargas

A full-stack library loan system: a **Flutter** client talks to our own **AdonisJS 6** REST API, which stores the inventory and loans in **MySQL** and reads book metadata from the public **Open Library API**.

![Student catalog](docs/screenshots/03-student-catalog.png)

---

## Contents

1. [General description](#general-description)
2. [Objectives](#objectives)
3. [Team members](#team-members)
4. [Technologies](#technologies)
5. [Architecture and project structure](#architecture-and-project-structure)
6. [Main features](#main-features)
7. [Installation and configuration](#installation-and-configuration)
8. [Database configuration](#database-configuration)
9. [REST API endpoints](#rest-api-endpoints)
10. [Running the backend and the frontend](#running-the-backend-and-the-frontend)
11. [Testing](#testing)
12. [Screenshots](#screenshots)
13. [Conclusions](#conclusions)

---

## General description

The Digital Library lets **students** browse the library catalog, search any book in Open Library, request loans, ask the library to add books it does not own yet, and follow their own history. **Administrators** manage the catalog (import books from Open Library, add, edit and delete books), review the books students asked for, approve or reject loan requests, register returns, review users and read general statistics.

Open Library provides metadata only (title, author, cover). The number of copies the library owns, and every loan, live in our MySQL database. Approving a loan locks the book row inside a transaction, so the system can never lend more copies than it owns.

## Objectives

**General objective:** build a functional mobile/web application with Flutter, AdonisJS 6, TypeScript and MySQL that manages a library's books and loans and integrates an external REST API (Open Library).

**Specific objectives:**

- Design a relational database with migrations, foreign keys, unique keys and indexes.
- Expose a REST API with token authentication, role-based authorization (student / administrator) and VineJS validation on every input.
- Integrate Open Library with timeouts, caching and controlled errors (`503`) so an outage never blocks the local catalog.
- Prevent inconsistent inventory with database transactions and row locking.
- Build a Flutter client that shows loading, empty and error states and works on the web and Android.
- Apply consistent naming conventions and coding standards, verified by linters, formatters and automated tests.

## Team members

| Full name | GitHub | Role in the team | Responsibilities |
|---|---|---|---|
| Alejandro Puentes De Busk | [@AlejandroPuentesDeBusk](https://github.com/AlejandroPuentesDeBusk) | Project lead, integration and documentation | Repository and project structure, frontend–backend integration, README and technical documentation |
| Edson Rodrigo Burciaga Govea | [@BurciagaGovea](https://github.com/BurciagaGovea) | Backend developer | AdonisJS API: controllers, services, validators, authentication and roles |
| Emiliano Holguin Flores | [@EmilianoHolguin](https://github.com/EmilianoHolguin) | Frontend developer | Flutter client: screens, navigation, API client, loading and error states |
| Oscar Leonardo Perez Romero | [@Oscar2702](https://github.com/Oscar2702) | QA and testing | Test cases, automated tests (Japa and Flutter), evidence of the verification table |
| Alan Mauricio Alvarado Martinez | [@AlanAlvarado76](https://github.com/AlanAlvarado76) | Database designer | MySQL schema, migrations, entity–relationship diagram and demo data |

## Technologies

| Layer | Technology | Version used |
|---|---|---|
| Mobile / web client | Flutter, Dart, `http` package | Flutter 3.50 · Dart 3.14 |
| REST API | AdonisJS 6, TypeScript, VineJS, Lucid ORM, `@adonisjs/auth` access tokens | AdonisJS core 6.18 · Node.js 24 |
| Database | MySQL | 8.x / 9.x |
| External API | [Open Library Search API](https://openlibrary.org/dev/docs/api/search) and Covers API | public, no API key |
| Testing | Japa (API), `flutter_test` (client) | — |
| Code quality | ESLint + Prettier (`@adonisjs/eslint-config`), `dart format` + `flutter_lints` | — |

## Architecture and project structure

```mermaid
flowchart LR
  A[Flutter app<br/>web · Android] -- HTTPS JSON<br/>Bearer token --> B[Routes /api]
  subgraph API [AdonisJS 6 API]
    B --> C[Middleware<br/>auth · role]
    C --> D[Controllers<br/>+ VineJS validators]
    D --> E[Services<br/>books · loans · Open Library]
    E --> F[Lucid models]
  end
  F --> G[(MySQL)]
  E -- search · covers --> H[Open Library API]
```

Each layer has one responsibility:

| Layer | Folder | Responsibility |
|---|---|---|
| Routes | `backend/start/routes.ts` | Maps each URL and HTTP method to a controller action and its middleware |
| Middleware | `backend/app/middleware` | `auth` checks the Bearer token; `role` checks `student` / `admin` on the server |
| Validators | `backend/app/validators` | VineJS rules for every body and query string (`422` on invalid input) |
| Controllers | `backend/app/controllers` | Thin HTTP layer: read the request, call a service, return a response |
| Services | `backend/app/services` | Business rules: loan transitions, inventory checks, Open Library cache and timeouts |
| Models | `backend/app/models` | Lucid models and relations (`User`, `Book`, `Loan`) |
| Exceptions | `backend/app/exceptions` | Expected errors (`404`, `409`, `503`) sent as `{ "message": "..." }` without stack traces |

```text
digital-library/
├── README.md
├── .gitignore
├── docs/
│   └── screenshots/                 # Evidence of the working application
├── backend/                         # AdonisJS 6 + TypeScript REST API
│   ├── app/
│   │   ├── controllers/             # auth, users, books, external_books, book_suggestions, loans, dashboard
│   │   ├── exceptions/              # handler.ts, library_exception.ts
│   │   ├── middleware/              # auth_middleware.ts, role_middleware.ts
│   │   ├── models/                  # user.ts, book.ts, loan.ts, book_suggestion.ts
│   │   ├── services/                # book, loan, open_library and book_suggestion services
│   │   └── validators/              # auth.ts, book.ts, loan.ts, book_suggestion.ts
│   ├── config/                      # cors.ts, database.ts, auth.ts…
│   ├── database/
│   │   ├── migrations/              # users, access tokens, role, books, loans
│   │   └── seeders/demo_seeder.ts
│   ├── start/                       # routes.ts, kernel.ts, env.ts
│   ├── tests/                       # functional/ and unit/ (Japa)
│   ├── .env.example                 # Configuration template without secrets
│   └── .env.test                    # Test database name (no secrets)
└── frontend/                        # Flutter + Dart client
    ├── lib/
    │   ├── core/                    # api_client.dart, app_theme.dart, formatters.dart
    │   ├── models/                  # app_user, book, loan, book_suggestion, dashboard_stats
    │   ├── services/                # library_repository.dart (one method per endpoint)
    │   ├── screens/                 # login_screen, home_screen, views/
    │   ├── widgets/                 # book_cover, loan_tile, status_chip, dialogs…
    │   ├── app.dart
    │   └── main.dart
    ├── test/                        # unit and widget tests
    └── pubspec.yaml
```

### Naming conventions used

| Element | Convention | Example |
|---|---|---|
| TypeScript and Dart variables, functions, JSON fields | camelCase | `availableCopies`, `requestLoan()` |
| Classes, models, widgets, types | PascalCase | `LoanService`, `BookCover`, `LoanStatus` |
| Files and folders (both projects), database tables and columns | snake_case | `loan_service.ts`, `book_cover.dart`, `external_key` |
| URL paths | kebab-case | `/api/external-books/search` |
| Constants and environment variables | SCREAMING_SNAKE_CASE | `LOAN_PERIOD_DAYS`, `DB_PASSWORD` |

## Main features

| Module | Student | Administrator |
|---|---|---|
| Authentication | Register, sign in, sign out | Sign in, sign out |
| Catalog | Browse, filter, see available copies, request a loan | Browse, edit and delete books; **Import from Open Library** opens the search page; **Add manually** creates a book without Open Library (no cover) |
| Open Library | Search by title or author. Each result says whether the library has it: **Request loan** if it does, **Ask the library to add it** if it does not | Search and import a work with its cover and number of copies |
| Suggestions | Ask once per book; the result then shows **Suggested** | See the books students asked for, grouped and sorted by how many students asked, with their names; **Import to catalog** or **Dismiss** |
| Loans | Own history with status, due date and return date | Approve, reject, register returns, filter by status |
| Users | — | List of accounts and roles |
| Dashboard | — | Titles, copies, available copies, students and loans by status |

Business rules enforced by the API:

- A student can have only one active (pending or approved) loan per book → `409 Active request already exists`.
- Approving more loans than copies → `409 No copies available` (the book row is locked with `SELECT … FOR UPDATE`).
- Returning a loan frees the copy immediately; approved loans are due in 14 days.
- A work can be imported only once (`books.external_key` is unique) → `409 Book already imported`.
- Copies can never be set below the number of copies currently on loan → `409 Copies below active loans`.
- A book with pending or approved loans cannot be deleted → `409 Cannot delete a book with pending or active loans`. A book whose loans are all returned or rejected is deleted together with that finished history, in one transaction.
- Open Library timeout (8 s), error or overload → `503 Book provider unavailable`; the local catalog keeps working.
- Searches are cached for 5 minutes and spaced about 1 second apart to respect the public API.
- A student can suggest a book only once and only if the library does not own it → `409 You already suggested this book` / `409 This book is already in the library`. The title, author and cover of a suggestion are read from Open Library, never taken from the client.
- Importing a work marks every pending suggestion for it as imported; dismissing closes them without importing.

## Installation and configuration

### Prerequisites

| Tool | Version | Check |
|---|---|---|
| Node.js | 20.6 or newer (tested with 24) | `node -v` |
| npm | 10 or newer | `npm -v` |
| Flutter SDK | 3.x stable (tested with 3.50) | `flutter --version` |
| MySQL | 8.0 or newer | `mysql --version` |
| Google Chrome | any recent version | for `flutter run -d chrome` |
| Git | any | `git --version` |

### 1. Clone the repository

```bash
git clone https://github.com/AlejandroPuentesDeBusk/digital-library-management-system-team.git
cd digital-library-management-system-team
```

### 2. Create the database

See [Database configuration](#database-configuration).

### 3. Configure and start the backend

```bash
cd backend
npm install
cp .env.example .env
node ace generate:key        # writes APP_KEY into .env
```

Edit `.env` with your MySQL values (`DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_DATABASE`). Then:

```bash
node ace migration:run       # creates the tables
node ace db:seed             # demo users and books (local only)
node ace serve --hmr         # http://localhost:3333
```

### 4. Configure and start the frontend

```bash
cd ../frontend
flutter pub get
flutter run -d chrome --web-port=8080
```

The API only accepts browser requests from `http://localhost:8080` (see `backend/config/cors.ts`), so keep that port.

### Demo accounts (created by the seeder, local use only)

| Role | Email | Password |
|---|---|---|
| Administrator | `admin@library.test` | `DemoAdmin123!` |
| Student | `student@library.test` | `DemoStudent123!` |

### Environment variables (`backend/.env`)

| Variable | Example | Purpose |
|---|---|---|
| `PORT` / `HOST` | `3333` / `localhost` | Where the API listens |
| `APP_KEY` | generated | Encryption key; never share it |
| `NODE_ENV` | `development` | `development`, `production` or `test` |
| `DB_HOST` / `DB_PORT` | `127.0.0.1` / `3306` | MySQL server |
| `DB_USER` / `DB_PASSWORD` | `library_app` / your password | Dedicated MySQL account |
| `DB_DATABASE` | `digital_library` | Database name |

`.env` is ignored by Git. Only `.env.example` (no secrets) and `.env.test` (test database name only) are committed.

## Database configuration

Create the database, a test database and a dedicated account with privileges only on those databases:

```sql
CREATE DATABASE digital_library CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE digital_library_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER 'library_app'@'localhost' IDENTIFIED BY 'choose-a-local-password';
GRANT ALL PRIVILEGES ON digital_library.* TO 'library_app'@'localhost';
GRANT ALL PRIVILEGES ON digital_library_test.* TO 'library_app'@'localhost';
FLUSH PRIVILEGES;
```

Run `node ace migration:run` to create the tables. Migrations live in `backend/database/migrations` and run in this order:

| Migration | Creates or changes |
|---|---|
| `…288_create_users_table` | `users` (starter kit) |
| `…289_create_access_tokens_table` | `auth_access_tokens` (starter kit) |
| `…290_add_role_to_users_table` | `users.role` enum `student` / `admin`, default `student` |
| `…291_create_books_table` | `books` with unique `external_key` |
| `…292_create_loans_table` | `loans` with foreign keys and status indexes |
| `…293_create_book_suggestions_table` | `book_suggestions`, unique per student and work |

### Entity–relationship diagram

```mermaid
erDiagram
  USERS ||--o{ LOANS : requests
  BOOKS ||--o{ LOANS : "is lent in"
  USERS ||--o{ AUTH_ACCESS_TOKENS : owns
  USERS ||--o{ BOOK_SUGGESTIONS : suggests

  USERS {
    int id PK
    varchar full_name
    varchar email UK
    enum role "student | admin"
    varchar password "scrypt hash"
    timestamp created_at
    timestamp updated_at
  }
  BOOKS {
    int id PK
    varchar title
    varchar author
    varchar external_key UK "Open Library work key"
    varchar cover_url
    int copies "unsigned"
    timestamp created_at
    timestamp updated_at
  }
  LOANS {
    int id PK
    int user_id FK
    int book_id FK
    enum status "pending | approved | rejected | returned"
    timestamp due_at
    timestamp returned_at
    timestamp created_at
    timestamp updated_at
  }
  AUTH_ACCESS_TOKENS {
    int id PK
    int tokenable_id FK
    varchar hash
    timestamp expires_at
  }
  BOOK_SUGGESTIONS {
    int id PK
    int user_id FK
    varchar external_key "Open Library work key"
    varchar title
    varchar author
    varchar cover_url
    enum status "pending | imported | dismissed"
    timestamp created_at
    timestamp updated_at
  }
```

- `loans.user_id → users.id` (`ON DELETE CASCADE`), `loans.book_id → books.id` (`ON DELETE RESTRICT`).
- `book_suggestions.user_id → users.id` (`ON DELETE CASCADE`); `UNIQUE(user_id, external_key)` stops a student from suggesting the same work twice. Suggestions link to books through `external_key`, because the book may not exist yet.
- Indexes on `loans(book_id, status)` and `loans(user_id, status)` speed up the availability and history queries.
- Copies are interchangeable: the system counts copies instead of tracking individual barcodes.

## REST API endpoints

Base URL: `http://localhost:3333/api`. Private routes need the header `Authorization: Bearer <token>`.

| Method | Endpoint | Role | Description |
|---|---|---|---|
| POST | `/auth/register` | Public | Create a student account |
| POST | `/auth/login` | Public | Get an access token and the profile |
| POST | `/auth/logout` | Authenticated | Delete the current token |
| GET | `/users/me` | Authenticated | Current profile |
| GET | `/users` | Administrator | List users |
| GET | `/books` | Authenticated | Catalog with available copies |
| GET | `/books/:id` | Authenticated | One book |
| POST | `/books` | Administrator | Add a book |
| PATCH | `/books/:id` | Administrator | Edit title, author or copies |
| DELETE | `/books/:id` | Administrator | Delete a book without pending or active loans |
| GET | `/external-books/search?q=` | Authenticated | Search Open Library (2–100 characters) |
| POST | `/books/import` | Administrator | Import a work by key (`/works/OL…W`) with copies |
| POST | `/loans` | Student | Request a loan (`{ "bookId": 1 }`) |
| GET | `/loans/me` | Authenticated | Own loan history |
| GET | `/loans` | Administrator | All loans with book and user |
| PATCH | `/loans/:id/approve` | Administrator | Approve a pending loan |
| PATCH | `/loans/:id/reject` | Administrator | Reject a pending loan |
| POST | `/loans/:id/return` | Administrator | Register the return of an approved loan |
| POST | `/book-suggestions` | Student | Ask the library to add a work (`{ "key": "/works/OL…W" }`) |
| GET | `/book-suggestions` | Administrator | Pending suggestions grouped by work |
| PATCH | `/book-suggestions/:workId/dismiss` | Administrator | Dismiss every pending suggestion for a work (for example `OL27513W`) |
| GET | `/dashboard` | Administrator | Statistics, including pending suggestions |

Example:

```bash
curl -X POST http://localhost:3333/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"student@library.test","password":"DemoStudent123!"}'
# {"token":"oat_...","user":{"id":2,"fullName":"Demo Student","email":"student@library.test","role":"student",...}}
```

Error responses:

| Status | When | Body |
|---|---|---|
| `400` | Wrong email or password | `{ "errors": [{ "message": "Invalid user credentials" }] }` |
| `401` | Missing or invalid token | `{ "errors": [{ "message": "Unauthorized access" }] }` |
| `403` | Wrong role | `{ "message": "This action requires the admin role" }` |
| `404` | Book or loan not found | `{ "message": "Book not found" }` |
| `409` | Business rule broken | `{ "message": "No copies available" }` |
| `422` | Invalid input | `{ "errors": [{ "field": "email", "message": "..." }] }` |
| `503` | Open Library unavailable | `{ "message": "Book provider unavailable" }` |

## Running the backend and the frontend

| What | Command | Folder |
|---|---|---|
| API in development (hot reload) | `node ace serve --hmr` | `backend` |
| List routes | `node ace list:routes` | `backend` |
| Reset database with demo data | `node ace migration:fresh --seed` | `backend` |
| Flutter on Chrome | `flutter run -d chrome --web-port=8080` | `frontend` |
| Flutter on the Android emulator | `flutter run --dart-define=API_URL=http://10.0.2.2:3333/api` | `frontend` |
| Flutter web release build | `flutter build web` (serve `build/web` on port 8080) | `frontend` |

The Android emulator reaches your computer at `10.0.2.2`. Plain HTTP is allowed only in the debug manifest (`android/app/src/debug/AndroidManifest.xml`); a deployed API must use HTTPS.

## Testing

```bash
cd backend
node ace test          # 32 tests: unit + functional, on the digital_library_test database
npm run lint           # ESLint
npm run typecheck      # TypeScript

cd ../frontend
flutter analyze        # static analysis, no issues
flutter test           # 15 unit and widget tests
```

Verification table from the practice guide, covered by the automated tests and checked against the running API:

| Test | Input | Expected result | Result |
|---|---|---|---|
| Login | Valid demo credentials | Token and profile | ✅ 200 |
| Authorization | Student tries `POST /api/books` | 403 | ✅ 403 |
| External search | `q=the hobbit` | Normalized metadata or controlled 503 | ✅ 200 (503 when the provider fails) |
| Duplicate request | Same student and book twice | 409 | ✅ 409 |
| Inventory | Approve more requests than copies | 409 | ✅ 409 |
| Return | Approved loan | Returned status and freed capacity | ✅ 200, next request can be approved |
| Privacy | Student requests `GET /api/loans` | 403 | ✅ 403 |

## Screenshots

| | |
|---|---|
| **Sign in** ![Sign in](docs/screenshots/01-login.png) | **Form validation** ![Registration validation](docs/screenshots/02-register-validation.png) |
| **Student catalog** ![Catalog](docs/screenshots/03-student-catalog.png) | **Duplicate request handled (409)** ![Duplicate request](docs/screenshots/04-duplicate-request-error.png) |
| **Open Library search: request or suggest** ![Open Library search](docs/screenshots/23-student-search-actions.png) | **Book suggested** ![Book suggested](docs/screenshots/24-student-suggested.png) |
| **My loans** ![My loans](docs/screenshots/07-my-loans.png) | **Administrator: suggestions from students** ![Suggestions](docs/screenshots/25-admin-suggestions.png) |
| **Administrator: suggestion imported** ![Suggestion imported](docs/screenshots/26-admin-suggestion-imported.png) | |
| **Administrator: loan requests** ![Loan requests](docs/screenshots/09-admin-loan-requests.png) | **Administrator: all loans** ![All loans](docs/screenshots/11-admin-all-loans.png) |
| **Administrator: import from Open Library** ![Import dialog](docs/screenshots/16-admin-import-dialog.png) | **Administrator: dashboard** ![Dashboard](docs/screenshots/13-admin-dashboard.png) |
| **Administrator: users** ![Users](docs/screenshots/12-admin-users.png) | **Administrator: edit book** ![Edit book](docs/screenshots/14-admin-edit-book.png) |
| **Administrator: catalog with import, add and delete** ![Admin catalog](docs/screenshots/08-admin-catalog.png) | **Administrator: delete confirmation** ![Delete confirmation](docs/screenshots/19-admin-delete-confirm.png) |
| **Delete refused: book has a pending loan (409)** ![Delete refused](docs/screenshots/20-admin-delete-blocked.png) | **Book deleted** ![Book deleted](docs/screenshots/21-admin-book-deleted.png) |

All screenshots are in [`docs/screenshots`](docs/screenshots).

## Conclusions

- **Separating responsibilities pays off.** Keeping routes, validators, controllers, services and models apart made each business rule easy to find, test and change. The loan rules live in one service instead of being repeated in controllers.
- **The database protects consistency.** Transactions with row locking and unique keys stop overbooking and duplicate imports even when two requests arrive at the same time; the client alone could not guarantee this.
- **External APIs must be treated as unreliable.** Timeouts, caching and a controlled `503` keep the library usable when Open Library is slow or down, and the app never stores a book twice.
- **Security belongs on the server.** Passwords are hashed, every private route checks the token, and roles are verified in the API on every request; the Flutter client only hides buttons.
- **Consistent conventions and automated checks** (naming rules, formatters, linters and 47 automated tests) made the code readable and let us change it with confidence.

**Known limitations and next steps:** tokens are kept in memory (closing the app signs the user out), copies are counted rather than tracked individually, and lists return at most 200 rows without pagination. Next steps would be secure token storage, pagination, due-date reminders and deployment with HTTPS.
