# AGENTS.md

Guide for AI agents working in this repo. Humans: see [README.md](README.md).

## What this is

A Docker Compose distribution of the Elastic Stack (Elasticsearch, Logstash, Kibana, APM, Beats). The runtime is **Docker Compose v2**; the stack runs as a mise daemon (`mise run dev`) and also keeps the documented **`elk:` tasks** (`mise run elk:setup`, `mise run elk`, `mise run elk:down`, … see `mise tasks`) as the users' interface, so renaming `elk:*` tasks is a breaking change. There is no application source to build; the repo is compose files, service configs (YAML), Dockerfiles, and shell setup scripts.

## Toolchain (mise)

[**mise**](https://mise.jdx.dev) pins the linters/formatters, exposes tasks, runs the local stack as a daemon, and wires git hooks. `mise.toml` is the source of truth. Don't install tools by hand or bolt on an ad-hoc script; add a mise tool or task instead. Run `mise fmt` after each edit of `mise.toml`.

**Setup** (once, and per new worktree): `mise run setup`. It installs pinned tools (and git hooks via `postinstall`), registers local daemons, runs `mise doctor project` (checks Docker + Compose), and stamps `.config/mise/setup`. `mise run dev` stops and names `mise run setup` when setup is missing or stale: run it, never work around it.

**Run via mise.** The git hooks run `mise run check` and `mise run test`; run them by hand outside the hooks:

```sh
mise run check                    # all linters/formatters/validators (alias: lint); add --fix to auto-fix
mise run check --all              # whole tree (default: uncommitted changes; --pr = changed vs main)
mise run check --step shellcheck  # one step, for a short feedback loop (--skip-step to exclude)
mise run test                     # fast local tests (no-op; stack smoke test runs in CI)
mise run dev                      # start the local ELK stack in the background (safe to run again)
mise tasks                        # discover every task (dev, elk, elk:setup, elk:down, …)
mise run <task> --help            # a task's flags
```

## Local services (mise daemons)

- **`mise run dev`** (alias `dev:up`) runs the fast `doctor` checks (`doctor:setup`, `doctor:docker`), ensures certs and keystore exist via `dev:setup` (`elk:init`), starts the `[daemons.elk]` compose stack in the background, and prints `dev:status`. `mise run elk` calls `mise run dev`, and `mise run elk:all` runs `dev` then `elk:monitoring`. Optional compose overlays (`docker-compose.monitor.yml`, `docker-compose.nodes.yml`, `docker-compose.logs.yml`) sit outside the `dev` daemon stack and keep their `main` port bindings (such as `9114:9114`). `mise run dev` is safe to run again and is the repair command for a crashed or `errored` stack. It leaves a running daemon as it is: after editing `mise.toml` or `docker-compose.yml`, run `mise run dev:down`, then `mise run dev`.
- **Connect through env**, never hardcoded ports: `ELK_PORT` (Elasticsearch HTTPS), `ELK_KIBANA_PORT` (Kibana HTTPS), `ELK_APM_PORT` (APM HTTPS), `ELK_LOGSTASH_PORT`, `ELK_BEATS_PORT`, `ELK_TRANSPORT_PORT`, `ELK_BIND_ADDR` (`127.0.0.1`), `ELK_NETWORK_NAME`, and `COMPOSE_PROJECT_NAME` come from mise (overriding `.env` for the dev stack; bare `docker compose up -d` without mise keeps `.env`'s defaults and `main`'s port bindings). Because the containers serve HTTPS with self-signed certs directly, `proxy = false` (no `*.localhost:8443` proxy URL). In a shell without mise activation, run commands as `mise x -- <command>`.
- **The stack outlives your shell.** Inspect it with `mise run dev:status`, read `mise run dev:logs elk -n 50`, stop it with `mise run dev:down`, and wipe its compose volumes with `mise run --yes dev:reset elk`. Before removing a worktree, run `mise run dev:down` and `mise x -- docker compose down --volumes` in it.
- **Setup before start:** `dev:setup` runs `elk:init`, and `[daemons.init]` runs the same oneshot task before `[daemons.elk]` starts. `mise run elk:setup` forces regeneration of certs and keystore.

## Git hooks (hk)

Commits run [hk](https://hk.jdx.dev) commit gates on staged files (including `mise-lock`, which checks `mise.lock` offline), and a push runs push gates and `mise run test`; CI runs the lint gates as `mise run check`, so a green commit is not yet a green CI. Fix failures with `mise run check --fix`; don't disable steps to push a commit through. `git commit --no-verify` skips hooks for a WIP commit. `mise run setup` installs the hooks via `postinstall`; on Git 2.54+ they live in git config, so an empty `.git/hooks/` does not mean no hooks.

## Linters

Steps live in `.config/hk.pkl` (importing `hk:/Config.pkl` and `hk:/Builtins.pkl`), grouped into `commitGates`, `pushGates`, and `testGates`; the `check` hook mounts `commitGates` + `pushGates`. `mise run check --step <TAB>` completes step names, and `hk check --plan --all` lists them.

Linter configs live beside `.config/hk.pkl` in `.config/`. Each step routes to its file there (native discovery, builtin option, env var, or `--config` spliced by `withFlag`); prove any new route by breaking the file once. `betterleaks` uses `config = ".config/betterleaks.toml"` (`.env` placeholder defaults are allowlisted there, not a real secret store). `arbitre` lints GitHub Actions workflows, security audits, and SHA-pinning offline (with `shellcheck` for `run:` blocks).

## CI

- `.github/workflows/lint.yml` runs `mise run check --github-annotations --sarif hk.sarif` (`--pr` on PRs, `--all` on push/schedule/dispatch) with read-only permissions; separate `sarif` and `comment` jobs upload SARIF to Code Scanning and maintain one sticky PR comment pointing at `mise run check --fix`. Keep this green by running `mise run check --all` locally.
- `.github/workflows/smoke-test.yml` boots the core stack via `mise run setup && mise run dev`, smoke-tests Elasticsearch + Kibana via `$ELK_PORT` / `$ELK_KIBANA_PORT`, and Trivy-scans the built Elasticsearch image to the Security tab.
- `.github/workflows/release.yml` tags and publishes a release when a PR merges. Each PR needs one label: `release:major`, `release:minor`, `release:patch`, or `release:skip`.

## Extending the setup

- **`mise.toml`**: `[tools]`, `[env]` (loads `.env` + worktree `COMPOSE_PROJECT_NAME`), `[vars]`, `[task_config]` + `[tasks]`, `[daemons]`, `[hooks]`, `[doctor.checks]`, and `[settings]`. Run `mise fmt` after edits.
- **`mise.lock`**: resolved versions + checksums for `macos-arm64`, `linux-x64`, `linux-arm64` (plus any sidecars in `mise lock --sidecars`). Commit it; regenerate with `mise lock` after a `[tools]` change (`mise-lock` fails commits until you do).
- **`.config/mise/`**: `.config/mise/tasks/shared.toml` holds the shared tasks (`mise.toml` links to it via `[task_config] includes`): never edit it; override repo-specific tasks (like `dev:reset`) in `mise.toml`. `.config/mise/.gitignore` ignores the setup stamp `.config/mise/setup`.
- **`.config/hk.pkl`**: the lint pipeline, with linter configs beside it in `.config/`. Add fast file-scoped steps to `commitGates`, slower ones to `pushGates` (routing to a mise task).
