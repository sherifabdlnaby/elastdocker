# AGENTS.md

Guide for AI agents working in this repo. Humans: see [README.md](README.md).

## What this is

A Docker Compose distribution of the Elastic Stack (Elasticsearch, Kibana, Logstash, and Elastic Agent as an OpenTelemetry collector). The runtime is **Docker Compose v2**; users drive the stack with the **`elk:` tasks** (`mise run elk:setup`, `mise run elk`, `mise run elk:down`, … see `mise tasks`), and `mise run dev` runs a second, isolated stack for work on this repo. The `elk:` tasks are the users' interface: a renamed task, or another project name, volume or port under them, is a breaking change. There is no application source to build, except the small `demo` app; the repo is a compose file, service configs (YAML), Dockerfiles, and shell scripts.

## Toolchain (mise)

[**mise**](https://mise.jdx.dev) pins the linters/formatters, exposes tasks, runs the local stack as a daemon, and wires git hooks. `mise.toml` is the source of truth. Don't install tools by hand or bolt on an ad-hoc script; add a mise tool or task instead. Run `mise fmt` after each edit of `mise.toml`.

**Setup** (once, and per new worktree): `mise run setup`. It installs pinned tools (and git hooks via `postinstall`), registers local daemons, runs `mise doctor project` (checks Docker + Compose), and stamps `.config/mise/setup`. `mise run dev` stops and names `mise run setup` when setup is missing or stale: run it, never work around it.

**Run via mise.** The git hooks run `mise run check` and `mise run test`; run them by hand outside the hooks:

```sh
mise run check                    # all linters/formatters/validators (alias: lint); add --fix to auto-fix
mise run check --all              # whole tree (default: uncommitted changes; --pr = changed vs main)
mise run check --step shellcheck  # one step, for a short feedback loop (--skip-step to exclude)
mise run test                     # fast checks of the config files (no Docker engine needed)
mise run test:stack core docker   # start isolated stacks and check these scenarios (no name: all of them)
mise run dev                      # start the isolated development stack in the background (safe to run again)
mise tasks                        # discover every task (dev, elk, elk:verify, elk:down, …)
mise run <task> --help            # a task's flags
```

## Local services (mise daemons)

- **`mise run dev`** (alias `dev:up`) runs the fast `doctor` checks (`doctor:setup`, `doctor:docker`), builds the images (`dev:setup`), starts the `[daemons.elk]` compose stack in the background, and prints `dev:status`. It runs the core stack only, without add-ons. `mise run dev` is safe to run again and is the repair command for a crashed or `errored` stack. It leaves a running daemon as it is: after editing `mise.toml` or `docker-compose.yml`, run `mise run dev:down`, then `mise run dev`.
- **`elk` and `elk:*` never touch the dev stack.** They run compose through `vars.elk_compose`, which drops the dev stack's variables, so they use `.env`'s project (`elastic`), volumes, network and ports, as a bare `docker compose` does. A new variable of the dev stack that `docker-compose.yml` reads goes in that list too.
- **Connect through env**, never hardcoded ports: `ELK_PORT` (Elasticsearch HTTPS), `ELK_KIBANA_PORT` (Kibana HTTPS), `ELK_OTLP_PORT` and `ELK_OTLP_GRPC_PORT` (collector), `ELK_LOGSTASH_PORT`, `ELK_BEATS_PORT`, `ELK_TRANSPORT_PORT`, `ELK_BIND_ADDR` (`127.0.0.1`), `ELK_NETWORK_NAME`, and `COMPOSE_PROJECT_NAME` come from mise and belong to the dev stack. Because the containers serve HTTPS with self-signed certs directly, `proxy = false` (no `*.localhost:8443` proxy URL). In a shell without mise activation, run commands as `mise x -- <command>`.
- **The stack outlives your shell.** Inspect it with `mise run dev:status`, read `mise run dev:logs elk -n 50`, stop it with `mise run dev:down`, and wipe its compose volumes with `mise run --yes dev:reset elk`. Before removing a worktree, run `mise run dev:down` and `mise x -- docker compose down --volumes` in it.

## How the stack fits together

- **`setup` runs on every start** (`setup/setup.sh`) and creates what is missing in `./secrets`: certificates, the keystore, and one login per container in the file realm. Roles are in `elasticsearch/config/roles.yml`. No container but `setup` and `dashboards` gets the `elastic` password, except Elasticsearch for its healthcheck.
- **Mount folders of `./secrets`, never single files:** Compose creates all containers before `setup` runs, and a missing file stops it.
- **Only the `elasticsearch` service has `build`** for its image. Compose labels an image with the service that built it, so a second builder changes the image ID and restarts Elasticsearch on each start.
- **A container that exits needs another one that waits for it** (`service_completed_successfully`), or `up --wait` fails.
- **The collectors share one image and `collector/start.sh`**, which adds the health check, the recipes and the forwarding. `collector` is the one entry point for data from apps and machines. `docker` is the shipper of one machine: it sends to `SHIP_TO` and has no login, so that it also runs alone on another machine (`elk:ship`).
- **Monitoring is separate from ingestion.** `monitor` reads the metrics and log files of Elasticsearch, Kibana and Logstash, and writes straight to Elasticsearch. The label `co.elastic.logs/enabled: "false"` keeps these containers out of the `docker` add-on.
- **An add-on is a compose profile** plus the labels `elastdocker.addon` and `elastdocker.about` (its line in `elk:add`), a choice of the `elk` task, a row in the README and a scenario in `tests/stack.sh`. `mise run test` fails when the task and the profiles differ.
- **A recipe is a file in `collector/recipes`** plus its settings in `recipes.env.example`, and a server in `tests/recipes.compose.yml`.
- **Nothing deprecated, and no preview feature in the defaults.** Every scenario ends with `no_deprecations` (`tests/lib.sh`). Its list `elastic_calls` holds only calls that Elastic's own code makes and that no setting avoids.

## Git hooks (hk)

Commits run [hk](https://hk.jdx.dev) commit gates on staged files (including `mise-lock`, which checks `mise.lock` offline), and a push runs push gates and `mise run test`; CI runs the lint gates as `mise run check`, so a green commit is not yet a green CI. Fix failures with `mise run check --fix`; don't disable steps to push a commit through. `git commit --no-verify` skips hooks for a WIP commit. `mise run setup` installs the hooks via `postinstall`; on Git 2.54+ they live in git config, so an empty `.git/hooks/` does not mean no hooks.

## Linters

Steps live in `.config/hk.pkl` (importing `hk:/Config.pkl` and `hk:/Builtins.pkl`), grouped into `commitGates`, `pushGates`, and `testGates`; the `check` hook mounts `commitGates` + `pushGates`. `mise run check --step <TAB>` completes step names, and `hk check --plan --all` lists them.

Linter configs live beside `.config/hk.pkl` in `.config/`. Each step routes to its file there (native discovery, builtin option, env var, or `--config` spliced by `withFlag`); prove any new route by breaking the file once. `betterleaks` uses `config = ".config/betterleaks.toml"` (the placeholder defaults of `docker-compose.yml` and `.env.example` are allowlisted there). `arbitre` lints GitHub Actions workflows, security audits, and SHA-pinning offline (with `shellcheck` for `run:` blocks).

## CI

- `.github/workflows/lint.yml` runs `mise run check --github-annotations --sarif hk.sarif` (`--pr` on PRs, `--all` on push/schedule/dispatch) with read-only permissions; separate `sarif` and `comment` jobs upload SARIF to Code Scanning and maintain one sticky PR comment pointing at `mise run check --fix`. Keep this green by running `mise run check --all` locally.
- `.github/workflows/smoke-test.yml` runs every scenario of `tests/stack.sh` on its own runner with `mise run test:stack <scenario>`, and Trivy-scans the built Elasticsearch image to the Security tab. The `smoke` job passes when every scenario passed.
- `.github/workflows/release.yml` tags and publishes a release when a PR merges. Each PR needs one label: `release:major`, `release:minor`, `release:patch`, or `release:skip`. The major version of a release follows the major version of Elasticsearch: `release:major` moves to it, and bumps the minor version when it is there already. Text for a release goes in `.github/release-notes/<tag>.md`.

## Extending the setup

- **`mise.toml`**: `[tools]`, `[env]` (loads the user's `.env` + worktree `COMPOSE_PROJECT_NAME`), `[vars]`, `[task_config]` + `[tasks]`, `[daemons]`, `[hooks]`, `[doctor.checks]`, and `[settings]`. Run `mise fmt` after edits.
- **`mise.lock`**: resolved versions + checksums for `macos-arm64`, `linux-x64`, `linux-arm64` (plus any sidecars in `mise lock --sidecars`). Commit it; regenerate with `mise lock` after a `[tools]` change (`mise-lock` fails commits until you do).
- **`.config/mise/`**: `.config/mise/tasks/shared.toml` holds the shared tasks (`mise.toml` links to it via `[task_config] includes`): never edit it; override repo-specific tasks (like `dev:reset`) in `mise.toml`. `.config/mise/.gitignore` ignores the setup stamp `.config/mise/setup`.
- **`.config/hk.pkl`**: the lint pipeline, with linter configs beside it in `.config/`. Add fast file-scoped steps to `commitGates`, slower ones to `pushGates` (routing to a mise task).
