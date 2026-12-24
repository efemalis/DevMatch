# DevMatch

> **CV claims. Source code proves.**

**DevMatch** is an evidence-based technical hiring platform that verifies developer CV claims against real GitHub repositories and source files (**Truth Matrix 2.0**) and matches candidates with companies using dynamic stack compatibility (**Job Match Score**).

---

## Key Features

* **Truth Matrix 2.0 (File-Level Verification):** Scans non-fork, active GitHub repositories and inspects root project files (`.csproj`, `.sln`, `pubspec.yaml`, `package.json`, `Dockerfile`, `go.mod`, `.sql`, etc.) to classify CV claims as `Verified`, `Partial`, or `NoEvidence`.
* **Asynchronous Analysis Engine:** Uses `System.Threading.Channels` and a `BackgroundService` (`AnalysisBackgroundWorker`) to process GitHub scans asynchronously (`202 Accepted` + polling) with automatic restart recovery for pending jobs.
* **Dynamic Job Match Score:** Compares a developer's verified `TopStack` against each job posting's `RequiredStack` to compute a real-time compatibility score and skill breakdown.
* **End-to-End Hiring Workflow:** Role-based flows for **Companies/HR** (candidate discovery, job CRUD, interview invites, application status management) and **Developers** (job discovery, one-click apply with duplicate prevention, interview slot confirmation).
* **Security:** JWT Bearer authentication with role-based access control and IDOR protection across jobs, applications, invites, and analysis results.

---

## Tech Stack

| Layer | Technologies |
|---|---|
| **Backend (`DevMatch.Api`)** | ASP.NET Core Web API, Entity Framework Core, SQL Server, JWT Bearer Auth, `System.Threading.Channels`, Swagger |
| **Frontend (`devmatch_mobile`)** | Flutter (Windows & Mobile), Dart, HTTP REST Client |
| **External API** | GitHub REST API (`/repos`, `/contents`) |

---

## Project Structure

```text
DevMatch/
├── DevMatch.Api/           # ASP.NET Core Web API, EF Core, Background Worker
└── devmatch_mobile/        # Flutter cross-platform client
```

---

## Getting Started

### 1. Backend (`DevMatch.Api`)
Make sure SQL Server / LocalDB is running and update the connection string in `DevMatch.Api/appsettings.json` if needed.

```bash
cd DevMatch.Api
dotnet ef database update
dotnet run
```

Swagger UI will be available at the configured localhost HTTPS/HTTP URL (`/swagger`).

The API listens on `http://localhost:5000` and applies pending migrations on startup.

To raise the GitHub limit for web scans from 60 to 5,000 requests per hour, create `DevMatch.Api/appsettings.Local.json` (git-ignored) with `{"GitHub":{"Token":"..."}}`, or set the `GitHub__Token` environment variable. A token with public read access is enough.

Tests: `dotnet test DevMatch.Api.Tests`

### 2. Frontend (`devmatch_mobile`)
Verify the API base URL in `devmatch_mobile/lib/services/api_service.dart`, then run:

```bash
cd devmatch_mobile
flutter pub get
flutter run -d windows
```

---

## Demo Accounts

The database seeder (`DbSeeder.cs`) creates ready-to-use demo accounts on first startup:

| Role | Email | Password |
|---|---|---|
| **Company / HR** | `ik@devmatch.io` | `123456` |
| **Developer** | `dev@devmatch.io` | `123456` |

---

## API Overview

* `POST /api/auth/login` · `POST /api/auth/register` — Authentication & JWT generation
* `GET /api/discovery/candidates` · `GET /api/discovery/jobs` — Candidate discovery & dynamic match-scored jobs
* `POST /api/analysis/run` · `GET /api/analysis/{jobId}` — Asynchronous GitHub + CV analysis & status polling
* `POST /api/applications` · `PATCH /api/applications/{id}/status` — Application lifecycle (`Applied` → `UnderReview` → `Interview` → `Offer` / `Rejected`)
* `/api/web/*` — Endpoints for the web app: account state, evidence scans, job applications, interviews, notes and messages
* `POST /api/invites` · `PATCH /api/invites/{id}/select-slot` — Interview scheduling with automatic business-day slots
