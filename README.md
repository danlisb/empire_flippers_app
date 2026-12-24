# Empire Flippers API Integration

> **Note:** I built this project as a take-home challenge during the Empire Flippers hiring process, before joining the company. It uses only the public marketplace API and contains no internal company code.

A Ruby on Rails application that syncs listings from the Empire Flippers public marketplace API to PostgreSQL and creates the corresponding deals in HubSpot CRM. The sync runs daily, is safe to re-run, and prevents duplicate deals.

## Architecture Overview

```
Sidekiq Scheduler (daily at 06:00 UTC)
        │
        ▼
DailyListingsSyncJob
        │
        ├──► SyncListingsService
        │         │
        │         └──► EmpireFlippersApiService  ──► EF Public API
        │                    (paginates, rate-limits)
        │         │
        │         └──► Listing (ActiveRecord) ──► PostgreSQL
        │
        └──► HubspotSyncService
                  │
                  ├── Search HubSpot (prevent duplicates)
                  └── Create Deal ──► HubSpot CRM API
```

## Prerequisites

- Ruby 3.2.2
- PostgreSQL 14+
- Redis 7+
- A free [HubSpot Developer account](https://developers.hubspot.com/)

## Setup

### 1. Clone and install

```bash
git clone https://github.com/danlisb/empire_flippers_app.git && cd empire_flippers_app
bundle install
```

### 2. Environment variables

Create a `.env` file in the project root with the following variables:

```
DATABASE_URL=postgres://your_user@localhost:5432/empire_flippers_development
REDIS_URL=redis://localhost:6379/0
HUBSPOT_ACCESS_TOKEN=pat-na1-your-token-here
```

#### Getting a HubSpot Access Token

1. Go to [https://developers.hubspot.com/](https://developers.hubspot.com/) and create a free Developer account.
2. In your HubSpot account, go to **Settings → Integrations → Private Apps**.
3. Click **Create a private app** and give it a name (e.g. "EF Challenge").
4. Under the **Scopes** tab, grant: `crm.objects.deals.read` and `crm.objects.deals.write`.
5. Click **Create app** and copy the generated token (starts with `pat-na1-...`) into your `.env` as `HUBSPOT_ACCESS_TOKEN`.

### 3. Start PostgreSQL and Redis

```bash
brew services start postgresql@14
brew services start redis
```

### 4. Create and migrate the database

```bash
bundle exec rails db:create db:migrate
```

### 5. Start Sidekiq

```bash
bundle exec sidekiq -C config/sidekiq.yml
```

## Running the sync manually

```bash
# Via Rails runner
bundle exec rails runner "DailyListingsSyncJob.new.perform"

# Or inside the Rails console
bundle exec rails console
> DailyListingsSyncJob.new.perform

# Or enqueue as a background job
> DailyListingsSyncJob.perform_async
```

## Running tests

```bash
bundle exec rspec
```

---

## Project Structure

### Service Layers (Service Object Pattern)

#### `app/services/empire_flippers_api_service.rb`
Makes HTTP requests to the Empire Flippers public API. Handles automatic pagination (up to 100 listings per page) and respects the documented rate limit of 1 req/sec using `sleep(1.1)` between pages. Uses Faraday with automatic retry middleware for transient failures.

#### `app/services/sync_listings_service.rb`
Calls `EmpireFlippersApiService` and upserts the results into the local `listings` table using `find_or_initialize_by`. Idempotent — safe to run multiple times without creating duplicates.

#### `app/services/hubspot_sync_service.rb`
For each "For Sale" listing without a `hubspot_deal_id`, it:
1. Searches HubSpot by deal name to prevent duplicates even across re-runs
2. Creates the deal with the required fields (name, amount, close date, description)
3. Saves the returned HubSpot deal ID back to the listing record in the database

### Background Job

#### `app/jobs/daily_listings_sync_job.rb`
Sidekiq job that orchestrates the full sync pipeline: calls `SyncListingsService` then `HubspotSyncService`. Re-raises errors so Sidekiq can automatically retry failed jobs. Scheduled via `sidekiq-scheduler` to run every day at 06:00 UTC.

### Model

#### `app/models/listing.rb`
ActiveRecord model for the `listings` table. Contains validations, scopes (`for_sale`, `sold`, `with_deal`, `without_deal`) and helper methods (`for_sale?`, `synced_to_hubspot?`).

### Configuration

#### `.env`
Stores sensitive environment variables (HubSpot token, database URL, Redis URL). Never committed to version control.

#### `config/database.yml`
PostgreSQL connection configuration, reads `DATABASE_URL` from `.env`.

#### `config/sidekiq.yml`
Defines Sidekiq queues and the daily cron schedule (06:00 UTC) for `DailyListingsSyncJob`.

#### `config/initializers/sidekiq.rb`
Connects Sidekiq to Redis and loads the schedule from `sidekiq.yml` on startup.

#### `db/migrate/..._create_listings.rb`
Creates the `listings` table with all relevant columns, including `hubspot_deal_id` to track which listings already have a corresponding HubSpot deal.

---

## RSpec Tests (Full Coverage)

- Model validations and scopes
- Pagination, errors, and invalid JSON handling in `EmpireFlippersApiService`
- Upsert logic, duplicates, and failure handling in `SyncListingsService`
- HubSpot duplicate prevention using a two-layer strategy: local DB check + HubSpot API search
- Job retry behavior, ensuring errors are re-raised for Sidekiq retry

---

## Key Design Decisions

| Decision | Rationale |
|---|---|
| `find_or_initialize_by` in `SyncListingsService` | Idempotent upserts — safe to run multiple times |
| HubSpot name-based search before creating | Guards against duplicates even if `hubspot_deal_id` column is wiped |
| `hubspot_deal_id` column on `listings` | Fastest duplicate check — avoids an extra HubSpot API call on every re-run |
| Service objects (`app/services/`) | Keeps jobs thin and makes logic unit-testable without DB or HTTP |
| `Faraday::Retry` middleware | Handles transient EF API failures automatically |
| Rate-limit sleep (1.1s) between pages | Respects EF's documented 1 req/sec limit |
