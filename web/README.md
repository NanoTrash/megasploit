# Megasploit Web

A developer workbench for building and verifying Metasploit modules with Ruby on Rails, Hotwire, and Tailwind CSS. It combines a searchable module catalog, lab-only checks/exploits, and saved vulnerable/patched Compose laboratories so an analyst can move from a new public vulnerability to reproducible evidence and an upstream PR. Interactive browser terminals are not implemented.

## Stack

- Ruby 3.4.13
- Rails 8.1.4.1
- PostgreSQL 17
- Hotwire (Turbo + Stimulus) and importmap
- Tailwind CSS 4
- RSpec, RuboCop, Brakeman, bundler-audit, and importmap audit

## Current functionality

- Public developer-focused landing at `/` with a sign-in CTA; authenticated users go directly to `/dashboard`.
- Independent local module library pinned above the standard framework catalog. Modules are loaded from `MEGASPLOIT_MODULES_ROOT`, outside the Metasploit checkout, remain visible during RPC outages, and are deduplicated from framework search results.
- Rails-generated signed session authentication and login rate limiting.
- Admin/operator/viewer roles. Only admins create target scopes; only operators/admins create runs; viewers have read access.
- Live Metasploit version, workspace/job/session counts, and recent module preview.
- Module search and a detailed view with description, rank, targets, operational notes, references, and basic/advanced options.
- Target scopes limited to literal IP/CIDR ranges and explicit ports. DNS hostnames are rejected.
- Explicit operator confirmation, server-side scope revalidation, and module metadata validation before every check.
- Background `module.check` and lab-only `module.execute` with canonical fullnames, compatible payload validation, a unique idempotency key, bounded result polling, and durable results before `module.ack`.
- Exploit targets, RHOSTS/RPORT, callbacks, and module options are restricted to saved lab targets and a fixed non-credential allowlist. Session-based exploits require a new session; session metadata is saved and the session is closed.
- Audit events for scope creation, run creation, dispatch, completion, failure, and unknown outcomes.
- Fixed allowlist of read-only, check, exploit, and session-stop RPC methods. Browser parameters are never used as arbitrary RPC method names, credential options, or arbitrary module options.
- Connection/read timeouts, loopback-only plain HTTP by default, TLS verification for HTTPS, optional custom CA file, and offline/empty states.
- Admin-only settings for one Metasploit instance. RPC tokens are encrypted with Active Record encryption, never rendered after save, and preserved when the edit field is left blank.
- Instance creation, updates, and token rotation produce audit events without token values. Saved settings take precedence over the `MSF_RPC_*` environment fallback.
- Saved Docker Compose labs with isolated project names, background start/stop/restart, bounded output, live service status, and the last 100 log lines. **Prepare lab** starts containers, waits for every target, checks listener ports with temporary sockets, probes container-to-host callbacks, and reports each step before showing **Ready for verification**. A prominent **Lab status** panel directly under the header shows **PREPARING LAB**, **READY FOR VERIFICATION**, **PREPARATION FAILED**, **CLEAN & STOPPED**, or **LAB STOPPED**, including the current step and completed-check counter. Lab pages refresh automatically while an operation is running.
- Reusable msfconsole presets stored with each lab. The lab page provides four short verification steps, copyable module/payload/callback commands, automatic RHOSTS/RPORT from saved targets, and a short patched control.
- Configured helper services are stopped after lab Start/Restart/Reset and before exploit listeners start, avoiding callback port conflicts for both console and UI workflows.
- Named vulnerable/patched/other targets with expected versions and HTTP/TCP health checks. Lab targets accept only loopback, private, or link-local literal IPs.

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
mkdir -p storage/labs
ADMIN_EMAIL=admin@example.test ADMIN_PASSWORD='replace-with-a-strong-password' bin/rails db:seed
```

### Encryption keys

Development and test use explicitly local-only defaults so the lab starts without extra secrets. Production boot fails closed unless all three Active Record encryption values are supplied through environment variables or Rails credentials:

- `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`
- `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`
- `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT`

Generate unique values with `bin/rails db:encryption:init` and store them in the deployment secret manager. Keep them outside PostgreSQL and Git, and include them in the backup/restore procedure. Existing encrypted RPC tokens cannot be recovered if these values are lost.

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
| `MEGASPLOIT_CONSOLE_COMMAND` | Command displayed as the lab's msfconsole launcher; use a wrapper that loads the framework and independent modules | `msfconsole` |
| `MEGASPLOIT_LABS_ROOT` | Allowed root for registered Compose lab directories | `web/storage/labs` |
| `MEGASPLOIT_MODULES_ROOT` | Independent local module library shown above the framework catalog | Top-level `modules/` in the Megasploit repository |
| `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY` | Primary key for encrypted instance tokens | Local-only default outside production; required in production |
| `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY` | Rails encryption deterministic key | Local-only default outside production; required in production |
| `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | Salt for Rails key derivation | Local-only default outside production; required in production |

Administrators can instead open **Settings** and save the endpoint, token, and optional CA file. Saved settings take precedence over `MSF_RPC_*`; environment variables remain a fallback for existing installations. Plain HTTP is accepted only for loopback unless `ALLOW_INSECURE_RPC=1` is explicitly set. HTTPS always uses certificate verification and supports a custom CA file.

## Independent local module library

The top-level tracked `modules/` directory is the canonical source for Megasploit-developed modules. Rails, labs, `msfconsole`, and RPC use those files directly, so a fresh `git clone` restores both modules and laboratories without relying on a framework topic branch or an untracked runtime copy. Use Metasploit's standard user-module layout:

```text
modules/
├── exploits/linux/http/my_module.rb
├── auxiliary/scanner/http/my_scanner.rb
└── post/linux/gather/my_post_module.rb
```

`MEGASPLOIT_MODULES_ROOT` defaults to this directory. `bin/setup` also creates an idempotent symlink from `MSF_CFGROOT_CONFIG/modules` to the tracked library, while leaving an existing real modules directory untouched. Database configuration and logs remain outside Git. Framework switching, rebasing, and upstream updates do not change these sources.

`/modules` pins this library under **Your modules**, enriches names/ranks/dates from RPC when available, and removes duplicates from the standard framework results below. Local entries remain listed with filesystem-derived names if RPC is unavailable. Fork topic branches are used only for upstream PR packaging; compare the tracked source with the PR branch manually before publishing. No automatic two-way sync is required.

## Compose laboratories

This checkout keeps the Breeze and FUXA source definitions in the tracked top-level `labs/` directory, including their text console evidence. The local configuration uses `MEGASPLOIT_LABS_ROOT=/home/lolkek/git/megasploit/labs`, and registered labs run directly from those directories. Each lab has a small `lab.yml` with its Compose metadata, targets, and verification preset. After a clone or pull, open **Labs → Load definitions** to add or update them idempotently without starting containers, creating duplicates, deleting targets, or losing existing scope links. Named volumes, logs, vendor archives, and exploit artifacts remain outside Git. See `labs/README.md` and `labs/lab.yml.example` for the short storage and authoring instructions.

Install Docker Compose v2 with the `docker-compose` executable and ensure the current user can manage the selected lab. Open **Labs → Register lab** and provide:

- a stable Compose project name;
- an existing absolute directory inside `MEGASPLOIT_LABS_ROOT`;
- one or more relative Compose files in override order;
- optional managed service names; leave blank to operate on all services;
- vulnerable/patched targets with literal local/private IP, port, expected version, and HTTP/TCP health settings; the vulnerable target also needs its `compose_service` for container-to-host callback probes.

**Prepare lab** is the recommended startup path. It runs in a background job and publishes each preparation step while the page refreshes automatically. Raw start, stop, and restart also use a unique operation token. **Stop always stops the whole Compose project.** **Reset & clean** and **Reset & Stop** use independent CSRF-protected forms: the first recreates the lab, while the second recreates a clean state and then stops every service. Removing a saved lab deletes only its Megasploit record, never its files, containers, images, or volumes.

Use **Test module** on a linked target to preserve it through module search and prefill check/exploit forms. Helper services listed in `exploit_stop_services_text` are stopped after Start/Restart/Reset and again before UI exploit dispatch, leaving listener ports free for both manual and RPC workflows. **Reset & clean** requires typing `RESET`, then runs `down --volumes --remove-orphans` followed by `up -d`; this intentionally deletes lab data, comments, uploads, and other persistent artefacts before recreating the environment.

For manual console verification, open **Edit lab → Quick msfconsole verification** and save the module full name, `Check only` or `Check + exploit`, and one `NAME=value` option per line. The lab page then generates copyable `reload_all`, `use`, `set`, `check`, and optional `run` commands. The initial `reload_all` refreshes Metasploit's cache so newly developed external modules are available after framework updates. RHOSTS/RPORT always come from the selected saved target, so a stale preset cannot redirect them. The patched block reuses the current console configuration and needs only target host, port, and `check`. In PHP Meterpreter sessions use `getuid`/`sysinfo`; command shells accept OS commands such as `id`, `pwd`, and `whoami`.

Set `MEGASPLOIT_CONSOLE_COMMAND` to a local wrapper that starts the intended development checkout with the independent module library configured. It is displayed for the analyst to copy, not executed by Rails. Do not store credentials in preset options.

The current implementation registers a lab in place and loads `lab.yml` definitions directly from the repository. ZIP archive import/export is not used for this workflow; `labs/lab.yml.example` is the shared starting template.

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

The GitHub Actions workflow runs from `web/` and starts its own PostgreSQL service. Tests cover the JSON-RPC contract, encrypted instance settings, lab path containment and target restrictions, Compose background operation state, target health, authentication, dashboard data, module search, controlled checks, and module metadata/options.

For lab-backed module verification, also verify against a real Metasploit JSON-RPC instance:

1. Open `/` anonymously and confirm the developer landing page loads. Follow **Open Megasploit** and confirm the sign-in form at `/session/new`.
2. Sign in as an administrator, open **Settings**, and save the JSON-RPC URL and token. Reopen **Edit settings** and confirm that the token field is empty and the existing token survives a blank-token update.
3. Open the dashboard and confirm live version and workspace data. Sign in as a viewer or operator and confirm that direct access to `/settings/instance` is denied.
4. Search for `breeze` in `/modules` and open the module detail page.
5. As an administrator, create a `127.0.0.0/24` scope with ports `8081,8082`.
6. Select **Run check**, confirm the authorized target, and verify a completed result with code `appears` for port 8081 and `safe` for port 8082.
7. Try an out-of-scope address or port and confirm server-side rejection without a new run.
8. Confirm the RPC token is absent from rendered HTML and audit metadata, and the run contains an audit trail.
9. Stop Metasploit and confirm the UI shows a connection error instead of a backtrace.
10. In **Labs**, register the Breeze Compose directory with `docker-compose.yml docker-compose.module.yml`, add vulnerable `127.0.0.1:8081` and patched `127.0.0.1:8082` targets, then run Start → Stop → Start → Restart. Confirm successful background operations, live services, logs, unreachable targets after Stop, and HTTP 200 after Start/Restart.

## Structure

```text
app/
├── controllers/       # Authentication, labs, targets, modules, runs, scopes, and settings
├── jobs/              # Bounded module.check and Compose operation persistence
├── models/            # Users, encrypted instance, labs, targets, scopes, and runs
├── services/msf_rpc/  # JSON-RPC client, configuration, overview, module entries
├── services/developer_modules/ # Independent local module library catalog
├── services/labs/     # Compose process isolation, path policy, and target health
└── views/             # Responsive Hotwire/Tailwind interface
spec/
├── jobs/              # Module checks and successful/failed/stale lab operations
├── models/            # Lab paths, target restrictions, scopes, and run invariants
├── requests/          # Authentication, labs, dashboard, modules, runs, and scopes
└── services/          # RPC contract/failures and HTTP/TCP target health
```

## Current limitations

- Exploit execution currently targets session-based modules using the fixed option allowlist. Arbitrary RPC options, non-session payload workflows, runbooks, scheduler, and interactive browser terminals are not implemented.
- Checks are limited to RHOSTS/RPORT and modules whose metadata supports `check`. Other required module options are not yet supported.
- Target scopes have no edit/disable UI and are visible to all operators. Per-scope membership is a later milestone.
- Timeout/unknown runs are recorded but not automatically reconciled. Do not retry a check or exploit blindly after an uncertain RPC result.
- RPC tokens can be encrypted in PostgreSQL or supplied through the environment. External secret-manager integration and encryption-key rotation/recovery runbooks are later milestones.
- Labs reference an existing directory in place and discover `lab.yml` definitions from it. ZIP archive import/export and one-click module+target verification are not implemented; repository definitions and Prepare are used instead.
- Dashboard data is fetched synchronously. Lab pages refresh automatically only while an operation is running; run pages still require a manual refresh. Turbo Streams and reconciliation are later improvements.
- Production deployment, retention, backup/restore, and accessibility hardening are not complete.
