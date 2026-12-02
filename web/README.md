# Megasploit Web

A controlled Metasploit control plane built with Ruby on Rails, Hotwire, and Tailwind CSS. The current MVP provides authenticated access to a live dashboard, a searchable module catalog with detailed metadata/options, and explicitly authorized `module.check` runs. Exploit execution and interactive sessions are not exposed.

## Stack

- Ruby 3.4.13
- Rails 8.1.4.1
- PostgreSQL 17
- Hotwire (Turbo + Stimulus) and importmap
- Tailwind CSS 4
- RSpec, RuboCop, Brakeman, bundler-audit, and importmap audit

## Current functionality

- Rails-generated signed session authentication and login rate limiting.
- Admin/operator/viewer roles. Only admins create target scopes; only operators/admins create runs; viewers have read access.
- Live Metasploit version, workspace/job/session counts, and recent module preview.
- Module search and a detailed view with description, rank, targets, operational notes, references, and basic/advanced options.
- Target scopes limited to literal IP/CIDR ranges and explicit ports. DNS hostnames are rejected.
- Explicit operator confirmation, server-side scope revalidation, and module metadata validation before every check.
- Background `module.check` with a unique idempotency key, RPC UUID/job ID, bounded result polling, durable results before `module.ack`, and completed/failed/unknown states. Exploit execution is not available.
- Audit events for scope creation, run creation, dispatch, completion, failure, and unknown outcomes.
- Fixed allowlist of read-only and check RPC methods. Browser parameters are never used as arbitrary RPC method names or arbitrary module options.
- Connection/read timeouts, loopback-only plain HTTP by default, TLS verification for HTTPS, optional custom CA file, and offline/empty states.
- RPC tokens come from environment variables and are not stored in the application database.

## Setup

Install Ruby 3.4.13 with `rbenv` or `rvm`, then install dependencies:

```bash
cd web
bundle install
```

Start an isolated PostgreSQL container (the credentials below are development-only examples):

```bash
podman run -d \
  --name megasploit-postgres \
  -e POSTGRES_USER=megasploit \
  -e POSTGRES_PASSWORD=megasploit \
  -e POSTGRES_DB=megasploit_development \
  -p 127.0.0.1:55432:5432 \
  docker.io/library/postgres:17.11
```

Prepare the database and create an administrator. Use a unique password in your own environment:

```bash
export DATABASE_PASSWORD=megasploit
bin/rails db:prepare
ADMIN_EMAIL=admin@example.test ADMIN_PASSWORD='replace-with-a-strong-password' bin/rails db:seed
```

## Metasploit JSON-RPC

The default endpoint is `http://127.0.0.1:8083/api/v1/json-rpc`.

Configure a default database connection in `msfconsole` first if workspace data is required:

```text
db_connect postgres://megasploit:megasploit@127.0.0.1:55432/msf
db_save
```

Create the `msf` database before that command if it does not exist. From the Metasploit source directory, start JSON-RPC with a token generated for the current shell:

```bash
export MSF_RPC_TOKEN="$(ruby -rsecurerandom -e 'puts SecureRandom.hex(32)')"
export MSF_WS_JSON_RPC_API_TOKEN="$MSF_RPC_TOKEN"
bundle exec puma msf-json-rpc.ru --bind tcp://127.0.0.1:8083 --environment production start
```

Keep this process running in a separate terminal. Do not commit the token.

## Run the application

From `web/`:

```bash
export DATABASE_PASSWORD=megasploit
export MSF_RPC_TOKEN
bin/rails server --binding 127.0.0.1 --port 3000
```

Open http://127.0.0.1:3000/session/new and sign in with the administrator created above. For CSS development, run `bin/rails tailwindcss:watch` in another terminal or use `bin/dev` to start the default development processes.

### Configuration

| Variable | Purpose | Default |
|---|---|---|
| `DATABASE_HOST` | PostgreSQL host | `127.0.0.1` |
| `DATABASE_PORT` | PostgreSQL port | `55432` |
| `DATABASE_USERNAME` | PostgreSQL user | `megasploit` |
| `DATABASE_PASSWORD` | PostgreSQL password | Empty; set explicitly |
| `MSF_RPC_URL` | JSON-RPC endpoint | `http://127.0.0.1:8083/api/v1/json-rpc` |
| `MSF_RPC_TOKEN` | JSON-RPC bearer token | Required for RPC views |
| `MSF_RPC_CA_FILE` | Optional CA certificate for HTTPS verification | Empty |
| `ALLOW_INSECURE_RPC` | Allows non-loopback plain HTTP only when set to `1` | Disabled; avoid outside an isolated lab |

Plain HTTP is accepted only for loopback unless `ALLOW_INSECURE_RPC=1` is explicitly set. HTTPS uses certificate verification and supports a custom CA file.

## Verification

```bash
export DATABASE_PASSWORD=megasploit
bundle exec rspec
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit check
bin/importmap audit
bin/ci
```

The GitHub Actions workflow runs from `web/` and starts its own PostgreSQL service. Tests cover the JSON-RPC contract, error paths, authentication, dashboard data, module search, and module metadata/options.

For the controlled-check MVP, also verify against a real Metasploit JSON-RPC instance:

1. Open `/` anonymously and confirm the redirect to `/session/new`.
2. Sign in and confirm live version and workspace data on the dashboard.
3. Search for `breeze` in `/modules` and open the module detail page.
4. As an administrator, create a `127.0.0.0/24` scope with ports `8081,8082`.
5. Select **Run check**, confirm the authorized target, and verify a completed result with code `appears` for port 8081 and `safe` for port 8082.
6. Try an out-of-scope address or port and confirm server-side rejection without a new run.
7. Confirm the RPC token is absent from rendered HTML and the run contains an audit trail.
8. Stop Metasploit and confirm the UI shows a connection error instead of a backtrace.

## Structure

```text
app/
├── controllers/       # Authentication, dashboard, modules, runs, and scopes
├── jobs/              # Bounded module.check dispatch and result persistence
├── models/            # Users, sessions, target scopes, module runs, audit events
├── services/msf_rpc/  # JSON-RPC client, configuration, overview, module entries
└── views/             # Responsive Hotwire/Tailwind interface
spec/
├── jobs/              # Dispatch, completion, failure, and unknown outcomes
├── models/            # Scope and run authorization invariants
├── requests/          # Authentication, dashboard, modules, runs, and scopes
└── services/msf_rpc/  # RPC contract and failures
```

## Current limitations

- No exploit execution, arbitrary RPC options, runbooks, scheduler, interactive sessions, or multi-tenancy.
- Checks are limited to RHOSTS/RPORT and modules whose metadata supports `check`. Other required module options are not yet supported.
- Target scopes have no edit/disable UI and are visible to all operators. Per-scope membership is a later milestone.
- Timeout/unknown runs are recorded but not automatically reconciled. Do not retry a check blindly after an uncertain RPC result.
- RPC secrets must be supplied through the environment; a production secret manager/encrypted persistence is a later milestone.
- Dashboard data is fetched synchronously, and run results currently require a page refresh. Turbo Streams and reconciliation are later improvements.
- Production deployment, retention, backup/restore, and accessibility hardening are not complete.
