<p align="center">
<img width="500px" src="https://user-images.githubusercontent.com/16992394/147855783-07b747f3-d033-476f-9e06-96a4a88a54c6.png" alt="Elastdocker">
</p>
<h2 align="center"><b>Elast</b>ic Stack on <b>Docker</b></h2>
<h3 align="center">Logs, metrics, traces and security for your apps and containers, with one command</h3>
<p align="center">
   <img src="https://img.shields.io/badge/Elastic%20Stack-9-blue?style=flat&logo=elasticsearch" alt="Elastic Stack 9">
   <img src="https://img.shields.io/github/v/tag/sherifabdlnaby/elastdocker?label=release&amp;sort=semver" alt="Latest release">
   <a href="https://github.com/sherifabdlnaby/elastdocker/actions/workflows/smoke-test.yml">
      <img src="https://github.com/sherifabdlnaby/elastdocker/actions/workflows/smoke-test.yml/badge.svg" alt="Smoke test">
   </a>
   <a href="LICENSE">
      <img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license">
   </a>
</p>

Elastdocker runs Elasticsearch, Kibana, Logstash and two OpenTelemetry collectors with Docker Compose. TLS and logins are on, your data survives a restart, and the stack monitors itself. Use it for development, demos and small deployments.

> Upgrading from v5? Read [Upgrade from v5](#upgrade-from-v5) before you pull.

## Start

You need [Docker](https://docs.docker.com/get-docker/) with Compose 2.30 or newer, and 8 GB of memory for it.

```bash
git clone https://github.com/sherifabdlnaby/elastdocker.git
cd elastdocker
mise run elk        # without mise: docker compose up -d
```

Open Kibana at <https://localhost:5601>. The user is `elastic` and the password is `changeme`. Your browser warns about the certificate, because the stack signs its own.

![The home page of Kibana after the first start](assets/home.png)

> [!IMPORTANT]
> Every machine that can reach yours can reach these ports. Before you run the stack on a server, copy `.env.example` to `.env` and set `ELASTIC_PASSWORD`. To close the ports, set `ELK_BIND_ADDR=127.0.0.1`.

On Linux, Elasticsearch needs a higher memory map limit: `sudo sysctl -w vm.max_map_count=1048576`.

[mise](https://mise.jdx.dev) is optional. It gives you the short `elk` commands on this page.

<details>
<summary><b>Install mise (first time on this machine)</b></summary>

```sh
brew install mise  # macOS / Linux (Homebrew); on Windows: winget install jdx.mise
```

Without Homebrew, follow the [installation docs](https://mise.jdx.dev/installing-mise.html). On apt and dnf, you add mise's package repository first.

Activate mise in your shell and restart it:

```sh
echo 'eval "$(mise activate zsh)"'  >> ~/.zshrc   # zsh
echo 'eval "$(mise activate bash)"' >> ~/.bashrc  # bash
```

Confirm your install is healthy:

```sh
mise doctor
```

In a new clone it can say that the config files are not trusted. That is normal: the first `mise run` trusts them.

</details>

### What runs

| Container       | What it does                                                                        | Address                                          |
|-----------------|-------------------------------------------------------------------------------------|--------------------------------------------------|
| `elasticsearch` | Stores and searches the data                                                        | `https://localhost:9200`                         |
| `kibana`        | Shows it                                                                            | `https://localhost:5601`                         |
| `logstash`      | Receives data from Beats, and runs [your pipeline](logstash/pipeline/main.conf)     | `localhost:5044`                                 |
| `collector`     | Receives logs, metrics and traces from your apps over OpenTelemetry (OTLP)          | `localhost:4318` (HTTP), `localhost:4317` (gRPC) |
| `monitor`       | Collects the health of the other containers                                         |                                                  |

`setup` and `dashboards` also start. They create certificates, logins and dashboards, and exit.

To check that data arrives, run `mise run elk:verify`.

### License

A new cluster starts with Elastic's trial license. It opens every feature for 30 days, e.g. anomaly detection and the AI agent. `mise run elk` shows the days that are left.

After that, the stack switches to the free Basic license by itself and keeps your data. To switch earlier, run `mise run elk:license basic`. To start without a trial, set `ELK_LICENSE=basic` in `.env` before the first start.

## Add-ons

`mise run elk` starts the core stack. An add-on is a set of extra containers that you start by name.

```bash
mise run elk                # the core stack
mise run elk docker         # the core stack and one add-on
mise run elk docker demo    # the core stack and two add-ons
```

| You want to                                                      | Add-on       |
|------------------------------------------------------------------|--------------|
| See the logs and metrics of every container on this machine      | `docker`     |
| Try the stack with a sample app                                  | `demo`       |
| Install Elastic integrations, or use Elastic Security            | `fleet`      |
| Reach the stack from your other devices with Tailscale           | `tailscale`  |
| Scrape Elasticsearch from Prometheus                             | `prometheus` |
| Connect apps that use an Elastic APM agent                       | `apm-server` |
| Experiment with a cluster of three nodes                         | `nodes`      |

- **Add one later:** run the command again with its name. The stack stays up.
- **Stop one:** `mise run elk:stop docker`. The name is the name of its container. `mise run elk:ps` lists them.
- **Start the same ones every time:** set `COMPOSE_PROFILES=docker,demo` in `.env`.
- **Without mise:** `docker compose --profile docker up -d`.

> [!WARNING]
> The `docker` add-on reads the Docker socket and the disk of this machine. The `nodes` add-on moves data to the new nodes, so the cluster does not work without them afterward.

## Use cases

### See every container on this machine

```bash
mise run elk docker
```

The logs of each container are in **Discover**, with the name of the container.

![Discover shows the logs of two containers](assets/logs.png)

Kibana adds dashboards for the containers and the machine when their first metrics arrive.

![The Docker dashboard lists the containers and their CPU usage](assets/docker.png)

### Trace your app

```bash
mise run elk:connect
```

It prints the settings that connect any app with an [OpenTelemetry SDK](https://opentelemetry.io/docs/languages/). Run them in the shell of your app, and the app appears in **Applications**.

No app at hand? `mise run elk demo` starts a shop at <http://localhost:8090> that buys from itself. Select **Break payments**, and follow the error from the shop to the failed payment and its log.

![The timeline of a failed checkout in the demo shop](assets/trace.png)

### Watch what Claude Code does

```bash
eval "$(mise run elk:connect claude-code)"
claude
```

The **Claude Code** dashboard shows cost, tokens, tool calls and the most expensive sessions. Claude Code leaves out your prompts and its replies. It does send your account's email address and IDs.

To connect every session, put the variables under `env` in `~/.claude/settings.json`.

![The Claude Code dashboard with sample data](assets/claude-code.png)

### Collect metrics from your databases and servers

```bash
cp recipes.env.example recipes.env    # name the tools and fill in their addresses
mise run elk
```

There are recipes for PostgreSQL, MySQL, Redis, MongoDB, nginx, RabbitMQ and Kafka, and for any Prometheus target. Kibana adds a matching dashboard when the first metrics arrive.

The collector has [more receivers](https://github.com/elastic/elastic-agent/blob/main/internal/edot/README.md). To use one, add a file to [`collector/recipes`](collector/recipes).

### Watch the stack itself

**Stack Monitoring** in Kibana shows the health of Elasticsearch, Kibana and Logstash from the first start.

![Stack Monitoring shows Elasticsearch, Kibana and Logstash](assets/monitoring.png)

To watch Elasticsearch from your own Prometheus, run `mise run elk prometheus` and scrape `localhost:9114`.

### Send your data to a second backend

Set the endpoint in `.env`, then run `mise run elk`. The collector sends a copy of what your apps send to any OTLP backend, e.g. Grafana Cloud, Honeycomb or Datadog.

```bash
FORWARD_OTLP_ENDPOINT=https://otlp.example.com
FORWARD_OTLP_HEADERS=Authorization=Bearer your-token
```

### Reach the stack from your other devices

With [Tailscale](https://tailscale.com), Kibana gets a name and a trusted certificate in your tailnet. Your other machines can send their data to the same stack.

First [turn on HTTPS](https://tailscale.com/kb/1153/enabling-https) for your tailnet. The name of the machine then appears in the public certificate logs. There are two ways:

- **The `tailscale` add-on** joins your tailnet as its own device. Set `TS_AUTHKEY` in `.env` to an [auth key](https://login.tailscale.com/admin/settings/keys), and run `mise run elk tailscale`. Kibana is at `https://elk.<your-tailnet>.ts.net`, and apps send to port `4318` of the same name. [`tailscale/serve.json`](tailscale/serve.json) lists what it shares.
- **The Tailscale of this machine** can share the stack too: run `mise run elk:tailscale`. To stop, run `mise run elk:tailscale --off`.

### Use Elastic integrations and Security

```bash
mise run elk fleet
```

It starts a Fleet Server, which can show as unhealthy for its first five minutes. In Kibana, open **Fleet** to add agents, and **Integrations** to choose what they collect. Agents on other machines need `FLEET_SERVER_URL` and `FLEET_ELASTICSEARCH_URL` in `.env`, set to addresses that they can reach.

### More in Kibana

**Alerts** tell you when a rule breaks, e.g. when too many payments fail.

![An active alert for failed payments in the demo shop](assets/alerts.png)

**Anomaly detection** learns what is normal in your data. It needs the trial or a paid license.

![The Anomaly Explorer with the sample data of Kibana](assets/anomalies.png)

**Maps** show data that has a location.

![A map of web requests with the sample data of Kibana](assets/map.png)

To try these screens without your own data, select **Try sample data** on the home page of Kibana.

## Configuration

- **Settings:** copy [`.env.example`](.env.example) to `.env`. It lists passwords, memory, ports and versions with their defaults.
- **Config files:** [`elasticsearch.yml`](elasticsearch/config/elasticsearch.yml), [`kibana.yml`](kibana/config/kibana.yml), [`logstash.yml`](logstash/config/logstash.yml), the [Logstash pipeline](logstash/pipeline/main.conf) and the [collectors](collector). After a change, run `mise run elk:restart <container>`.
- **Plugins:** add them to the `Dockerfile` of [Elasticsearch](elasticsearch/Dockerfile), [Kibana](kibana/Dockerfile) or [Logstash](logstash/Dockerfile), then run `mise run elk`.
- **Keystore:** add secure settings to [`setup/keystore.sh`](setup/keystore.sh), e.g. credentials for S3 snapshots.
- **Dashboards:** every `.json` file in [`kibana/dashboards`](kibana/dashboards) becomes a dashboard. A dashboard that is already in Kibana keeps your changes.
- **Extra containers or settings:** put them in `docker-compose.override.yml`. Compose reads it by itself.

### Logins and certificates

The first start creates `./secrets`. Keep this folder private, and keep it with your data.

- **Each container has its own login**, with only the [rights it needs](elasticsearch/config/roles.yml).
- **The certificate authority** is `secrets/certs/ca/ca.crt`. Give it to your clients, e.g. `curl --cacert secrets/certs/ca/ca.crt -u elastic https://localhost:9200`.
- **To create all of them again**, run `mise run elk:setup`, then `mise run elk:restart`. Clients need the new authority.

## Commands

| Command                                 | What it does                                                 |
|-----------------------------------------|--------------------------------------------------------------|
| `mise run elk [add-on…]`                | Starts the stack, and updates it after a change              |
| `mise run elk:verify`                   | Checks that logs, metrics and traces arrive                  |
| `mise run elk:connect [claude-code]`    | Prints the settings that connect an app                      |
| `mise run elk:license [basic]`          | Shows the license, or switches to another one                |
| `mise run elk:ps`                       | Shows the containers                                         |
| `mise run elk:logs [container…]`        | Follows the logs                                             |
| `mise run elk:stop [container…]`        | Stops containers                                             |
| `mise run elk:restart [container…]`     | Restarts containers                                          |
| `mise run elk:down`                     | Stops the stack and its add-ons, and keeps the data          |
| `mise run elk:prune`                    | Stops the stack and **deletes its data**                     |

`mise tasks` lists every command.

## Upgrade from v5

Your data, password and certificates stay. `git pull` stops when it would replace your `.env`, because Git does not track that file in v6.

1. Stop v5: `mise run elk:down`
2. Keep your settings: `cp .env .env.v5`, then `git checkout .env`
3. Update: `git pull`
4. Copy the settings that you changed from `.env.v5` to a new `.env`. [`.env.example`](.env.example) lists the names.
5. Start: `mise run elk`

| v5                                                       | v6                                                                                                    |
|----------------------------------------------------------|-------------------------------------------------------------------------------------------------------|
| APM Server runs by default                               | Add it with `mise run elk apm-server`, or [send OpenTelemetry data](#trace-your-app) to the collector |
| `elk:monitoring` and Metricbeat                          | Monitoring is always on. The Prometheus exporter is the `prometheus` add-on                           |
| `elk:collect-docker-logs` and Filebeat                   | The `docker` add-on. Logs go to `logs-docker-default`, and no longer pass through Logstash            |
| `elk:nodes`, `elk:all`                                   | `mise run elk nodes`, `mise run elk docker prometheus`. The old names still work                      |
| `docker-compose.monitor.yml`, `.logs.yml`, `.nodes.yml`  | Profiles in `docker-compose.yml`                                                                      |
| `KIBANA_PORT`, `ELASTICSEARCH_PORT`, `APMSERVER_PORT`    | `ELK_KIBANA_PORT`, `ELK_PORT`, `ELK_APM_PORT`                                                         |
| Logstash pipelines log in as `elastic`                   | They log in as `logstash`, which can write to every index that is not a system index                  |
| A new cluster has the Basic license                      | A new cluster has the trial license. Your cluster keeps the license it has                            |

The `fleet` add-on needs certificates that v5 did not create. Run `mise run elk:setup` and `mise run elk:restart` before you start it.

Do you come from Elasticsearch 8? [Upgrade to 8.19 first](https://www.elastic.co/docs/deploy-manage/upgrade).

## Other ways to run the Elastic Stack on Docker

- [elastic/start-local](https://github.com/elastic/start-local) is Elastic's script for a quick local test. It has no TLS, and Elastic says not to use it in production.
- [deviantony/docker-elk](https://github.com/deviantony/docker-elk) is a minimal stack to build on. TLS is on a separate branch.

## Development

The repo uses [**mise**](https://mise.jdx.dev) to run the local stack, pin linters/formatters, and wire git hooks, so everyone lints with the same tool versions as CI. [Install it](#start) first.

Set up the toolchain once:

```bash
mise run setup  # install pinned tools, register daemons, check prerequisites; git hooks self-install
```

Setup runs `mise doctor project` before stamping setup, checking prerequisites mise can't install (a running Docker engine and Compose v2) and printing how to fix any that fail. Run `mise doctor project` anytime to diagnose your machine.

### Run a development stack

```bash
mise run dev    # alias: mise run dev:up
```

This starts a second, isolated core stack for work on this repo, in the background, and prints its status with the ports. It is safe to run again. The stack of `mise run elk` can keep running: `dev` has its own containers, network, volumes and ports, on `127.0.0.1` only. Both share the logins and certificates in `./secrets`. `dev` leaves a running stack as it is: after you edit `mise.toml` or `docker-compose.yml`, run `mise run dev:down`, then `mise run dev`.

| Command                     | What it does                                                                  |
| --------------------------- | ----------------------------------------------------------------------------- |
| `mise run dev`              | Start the development stack and show its status                               |
| `mise run dev:status`       | Show daemon state and Docker Compose service ports                            |
| `mise run dev:logs [name…]` | Follow logs (add `-n 50` to skip old lines); Ctrl+C closes them               |
| `mise run dev:down`         | Stop the stack (volume data is kept)                                          |
| `mise run dev:reset elk`    | Stop the stack and delete its Compose volumes (asks first)                    |
| `mise run doctor`           | Run the fast checks that `mise run dev` runs first                            |

In the main checkout Elasticsearch is at `https://127.0.0.1:19200`, Kibana at `https://127.0.0.1:19201` and the collector at `http://127.0.0.1:19202`. mise exports the ports as `ELK_PORT`, `ELK_KIBANA_PORT` and `ELK_OTLP_PORT`.

### Many checkouts at once

Each git worktree runs its own isolated stack with its own `COMPOSE_PROJECT_NAME`, Docker network, volumes, and ports (shifted by 10 per worktree from `19200-19209`). In a new worktree:

```sh
mise run setup
mise run dev
```

Before you delete a worktree, stop its daemon and remove its containers and volumes:

```sh
mise run dev:down
mise x -- docker compose down --volumes
```

After removing old worktrees, run `mise daemons prune` (`mise daemons prune --yes` without a terminal) to remove stale daemon registrations.

### Everyday commands

| Command                            | What it does                                                       |
|------------------------------------|-------------------------------------------------------------------|
| `mise run dev` (alias `dev:up`)    | Start the isolated development stack and show its status.         |
| `mise run check` (alias `lint`)    | Run every linter/formatter/validator. Add `--fix` to auto-fix.    |
| `mise run test`                    | Check that the config files agree, in seconds.                    |
| `mise run test:stack [scenario…]`  | Start isolated stacks and test them. CI runs every scenario.      |
| `mise run <task> --help`           | Show a task's flags.                                              |

To move to another Elastic Stack version, change `ELK_VERSION` in `docker-compose.yml` and run `mise run test:stack`. It also fails when the stack uses something that Elastic has deprecated.

On commit, [hk](https://hk.jdx.dev) formats and lints your staged files (including checking `mise.lock`); a push runs the push gates and `mise run test`. CI runs the lint gates as `mise run check`, so lint problems surface before review. Need to bypass it for a WIP commit? `git commit --no-verify`. Tools, tasks, and daemons live in `mise.toml` (shared tasks in `.config/mise/tasks/shared.toml`), and the hook pipeline in `.config/hk.pkl`.

## License

[MIT License](https://raw.githubusercontent.com/sherifabdlnaby/elastdocker/master/LICENSE)
Copyright (c) 2022-2026 Sherif Abdel-Naby

## Contribution

PR(s) are Open and Welcomed. Run `mise run check` before opening one (see [Development](#development)).
