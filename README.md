<p align="center">
<img width="500px" src="https://user-images.githubusercontent.com/16992394/147855783-07b747f3-d033-476f-9e06-96a4a88a54c6.png">
</p>
<h2 align="center"><b>Elast</b>ic Stack on <b>Docker</b></h2>
<h3 align="center">Preconfigured Security, Tools, and Self-Monitoring</h3>
<h4 align="center">Configured to be ready to be used for Log, Metrics, APM, Alerting, Machine Learning, and Security (SIEM) usecases.</h4>
<p align="center">
   <a>
      <img src="https://img.shields.io/badge/Elastic%20Stack-9.6.0-blue?style=flat&logo=elasticsearch" alt="Elastic Stack Version 9^^">
   </a>
   <a>
      <img src="https://img.shields.io/github/v/tag/sherifabdlnaby/elastdocker?label=release&amp;sort=semver">
   </a>
   <a href="https://github.com/sherifabdlnaby/elastdocker/actions/workflows/smoke-test.yml">
      <img src="https://github.com/sherifabdlnaby/elastdocker/actions/workflows/smoke-test.yml/badge.svg">
   </a>
   <a>
      <img src="https://img.shields.io/badge/contributions-welcome-brightgreen.svg?style=flat" alt="contributions welcome">
   </a>
   <a href="https://github.com/sherifabdlnaby/elastdocker/network">
      <img src="https://img.shields.io/github/forks/sherifabdlnaby/elastdocker.svg" alt="GitHub forks">
   </a>
   <a href="https://github.com/sherifabdlnaby/elastdocker/issues">
        <img src="https://img.shields.io/github/issues/sherifabdlnaby/elastdocker.svg" alt="GitHub issues">
   </a>
   <a href="https://raw.githubusercontent.com/sherifabdlnaby/elastdocker/blob/master/LICENSE">
      <img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="GitHub license">
   </a>
</p>

# Introduction

Elastic Stack (**ELK**) Docker Composition, preconfigured with **Security**, **Monitoring**, and **Tools**; Up with a Single Command.

Suitable for Demoing, MVPs and small production deployments.

Stack Version: [9.6.0](https://www.elastic.co/docs/release-notes/elasticsearch#elasticsearch-9.6.0-release-notes) 🎉 - Based on [Official Elastic Docker Images](https://www.docker.elastic.co/)
> You can change Elastic Stack version by setting `ELK_VERSION` in `.env` file and rebuild your images. Use version `9.6.0` or newer with this template.
>
> ⚠️ **Upgrading from Elastdocker v5?** See [Upgrade Notes from v5 to v9](#upgrade-notes-from-v5-to-v9) before you pull.
>
> ⚠️ **Upgrading from Elasticsearch 8.x?** See the [Upgrade Notes](#upgrade-notes-from-8x-to-9x) section below for breaking changes and migration steps.
---

## Main Features 📜

- <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@v2.17.0/icons/elasticsearch/elasticsearch-original.svg" alt="" width="16" height="16"> Configured as a Production Single Node Cluster. (With a multi-node cluster option for experimenting).
- Security Enabled By Default.
- Configured to Enable:
  - Logging & Metrics Ingestion
    - <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@v2.17.0/icons/docker/docker-original.svg" alt="" width="16" height="16"> Option to collect logs of all Docker Containers running on the host. via `mise run elk:collect-docker-logs`.
  - APM
  - Alerting
  - Machine Learning
  - Anomaly Detection
  - SIEM (Security information and event management).
  - Enabling Trial License
- Use Docker Compose and `.env` to configure your entire stack parameters.
- Persist Elasticsearch's Keystore and SSL Certifications.
- Self-Monitoring Metrics Enabled (using Elastic Agent for ES 9+).
- Prometheus Exporter for Elasticsearch Metrics.
- Embedded Container Healthchecks for Stack Images.
- <img src="https://cdn.jsdelivr.net/gh/devicons/devicon@v2.17.0/icons/opentelemetry/opentelemetry-original.svg" alt="" width="16" height="16"> **OpenTelemetry** Collector to receive Logs, Metrics and Traces from your apps.
- <img src="https://cdn.simpleicons.org/claude" alt="" width="16" height="16"> **Monitor Claude Code** with a ready dashboard for its cost, tokens and tools, or any other agent that supports OpenTelemetry. See [Monitor Claude Code](#monitor-claude-code).
- Optional [Add-ons](#add-ons) such as Fleet Server, APM Server, Tailscale and a demo app.

### More points

And comparing Elastdocker and the popular [deviantony/docker-elk](https://github.com/deviantony/docker-elk)

<details><summary>Expand...</summary>
<p>

One of the most popular ELK on Docker repositories is the awesome [deviantony/docker-elk](https://github.com/deviantony/docker-elk).
Elastdocker differs from `deviantony/docker-elk` in the following points.

- Security enabled by default.

- Persisting data by default in a volume.

- Run in Production Mode (by enabling SSL on Transport Layer, and add initial master node settings).

- Persisting Generated Keystore, and create an extendable script that makes it easier to recreate it every-time the container is created.

- Parameterize credentials in .env instead of hardcoding `elastich:changeme` in every component config.

- Parameterize all other Config like Heap Size.

- Add recommended environment configurations as Ulimits and Swap disable to Docker Compose.

- Make it ready to be extended into a multinode cluster.

- Configuring the Self-Monitoring and the Elastic Agent that ship ELK logs to ELK itself. (as a step to shipping it to a monitoring cluster in the future).

- Configured Prometheus Exporter.

- mise tasks that wrap every stack operation into one short command.

</p>
</details>

### Automatic Docker Container Log Collection

Collect logs from **all Docker containers** on your host with a single command:

```bash
mise run elk:collect-docker-logs
```

Elastic Agent automatically discovers containers, and ships their logs and metrics to Elasticsearch. View and analyze everything in Kibana with zero configuration.

![Docker Logs](assets/logs.png)

---

## Requirements

- [Docker](https://docs.docker.com/install/) `25` or higher with Docker Compose `v2.30` or higher
- 8GB RAM, as the stack uses around 5GB on average before adding your data and add-ons. (For Windows and macOS make sure Docker's VM has 8GB+ memory.)
- [mise](https://mise.jdx.dev) `2026.12.14` or newer. All stack and dev commands are mise tasks. If you used the old `make` commands before, see [Moving from `make`](#moving-from-make).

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

## Setup

1. Clone the repository

    ```bash
    git clone https://github.com/sherifabdlnaby/elastdocker.git
    cd elastdocker
    ```

2. Start the Elastic Stack

    ```bash
    mise run elk       # <OR>  docker compose up -d
    ```

   The first start also creates the Elasticsearch keystore, the self-signed TLS certificates, and the logins of the stack in `./secrets`.

   > **For Linux Docker hosts only.** By default virtual memory [is not enough](https://www.elastic.co/guide/en/elasticsearch/reference/current/vm-max-map-count.html), so run as root: `sysctl -w vm.max_map_count=1048576`

3. Visit Kibana at [https://localhost:5601](https://localhost:5601) or `https://<your_public_ip>:5601`

   Default Username: `elastic`, Password: `changeme`

   > - Elasticsearch and Kibana serve HTTPS with self-signed certificates, so write `https://` in the browser and pass `--insecure` (or `--cacert secrets/certs/ca/ca.crt`) to `curl`.
   > - To change the defaults, copy `.env.example` to `.env` and modify it for your needs, most importantly `ELASTIC_PASSWORD`, the password of the superuser `elastic`, and `ELASTICSEARCH_HEAP` and `LOGSTASH_HEAP`. Then run `mise run elk` again.

4. (Optional) Check that logs, metrics and traces can reach Elasticsearch

    ```bash
    mise run elk:verify
    ```

> Whatever your host (e.g. AWS EC2, Azure, DigitalOcean, or an on-premise server), once you expose it to the network, the ELK components are accessible on their ports (`9200`, `5601`). You can set `ELK_BIND_ADDR=127.0.0.1` in `.env` to keep them on your machine only. The enabled TLS uses a self-signed certificate, so terminate public traffic using your signed certificates.
>
> To start ingesting your host's container logs, run `mise run elk:collect-docker-logs`.

![Intro](assets/home.png)

### Additional Commands

All stack commands live under the `elk:` namespace. Run `mise tasks` to list them, and `mise run <task> --help` to see a task's arguments (e.g. `mise run elk:logs kibana` tails one service).

<details><summary>Expand</summary>
<p>

#### To Start the Stack with [Add-ons](#add-ons)

```shell
mise run elk docker demo
```

##### To Start the Prometheus Exporter

```shell
mise run elk:monitoring
```

##### To Ship Docker Container Logs to ELK

```shell
mise run elk:collect-docker-logs
```

##### To Start **Elastic Stack, Tools and Monitoring**

```text
mise run elk:all
```

##### To Start 2 Extra Elasticsearch nodes (recommended for experimenting only)

```shell
mise run elk:nodes
```

##### To Show or Change the License

```shell
mise run elk:license          # show the license and when it ends
mise run elk:license basic    # switch to the free Basic license
```

##### To Rebuild Images

```shell
mise run elk:build
```

##### Bring down the stack

```shell
mise run elk:down
```

##### Reset everything, Remove all containers, and delete **DATA**

```shell
mise run elk:prune
```

</p>
</details>

### Moving from `make`

<details><summary>Expand to see the mise command for each old <code>make</code> command</summary>
<p>

The `Makefile` is gone; the stack now needs [mise](https://mise.jdx.dev) (see [Requirements](#requirements)). Each old command maps to a mise task with the same compose files, flags, and services:

| Old command                                  | New command                        |
|----------------------------------------------|------------------------------------|
| `make setup` / `mise run stack:setup`        | `mise run elk:setup`               |
| `make certs` / `mise run certs`              | `mise run elk:certs`               |
| `make keystore` / `mise run keystore`        | `mise run elk:keystore`            |
| `make upgrade-keystore` / `mise run upgrade-keystore` | `mise run elk:keystore:upgrade` |
| `make elk`, `make up` / `mise run up`        | `mise run elk`                     |
| `make all` / `mise run all`                  | `mise run elk:all`                 |
| `make monitoring` / `mise run monitoring`    | `mise run elk:monitoring`          |
| `make nodes` / `mise run nodes`              | `mise run elk:nodes`               |
| `make collect-docker-logs` / `mise run collect-docker-logs` | `mise run elk:collect-docker-logs` |
| `make build` / `mise run build`              | `mise run elk:build`               |
| `make ps` / `mise run ps`                    | `mise run elk:ps`                  |
| `make images` / `mise run images`            | `mise run elk:images`              |
| `make logs` / `mise run logs`                | `mise run elk:logs`                |
| `make stop` / `mise run stop`                | `mise run elk:stop`                |
| `make restart` / `mise run restart`          | `mise run elk:restart`             |
| `make down` / `mise run down`                | `mise run elk:down`                |
| `make rm` / `mise run rm`                    | `mise run elk:rm`                  |
| `make prune` / `mise run prune`              | `mise run elk:prune`               |
| `make help`                                  | `mise tasks`                       |

`elk:rm` and `elk:prune` ask for confirmation; pass `-y` before the task name to skip it (`mise run -y elk:prune`).

</p>
</details>

## Add-ons

`mise run elk` starts the core stack: Elasticsearch, Logstash, Kibana, and two [Elastic Agents](https://www.elastic.co/elastic-agent) running as OpenTelemetry collectors. The one called `collector` receives the data of your apps and machines, and the one called `monitor` collects the metrics and logs of the stack itself. They are separate, so you can still see what is wrong when the `collector` or Logstash has a problem.

Everything else is an add-on. An add-on is one or more extra containers that you can start together with the stack by adding its name to the command, and you can use as many as you want:

```bash
mise run elk                # only the core stack
mise run elk docker         # the core stack + the docker add-on
mise run elk docker demo    # the core stack + the docker and demo add-ons
```

| **Add-on**   | **Description**                                                                                            |
|--------------|------------------------------------------------------------------------------------------------------------|
| `docker`     | Ships the logs and metrics of all Docker containers on your host, and the metrics of the host itself.      |
| `demo`       | A small shop app that sends logs, metrics and traces, so you can try the stack without having an app.      |
| `fleet`      | Fleet Server, to manage Elastic Agents, install Elastic integrations and use Elastic Security.             |
| `tailscale`  | Makes Kibana and the collector available to your other devices using [Tailscale](https://tailscale.com).   |
| `apm-server` | APM Server, for apps that use the Elastic APM agents instead of OpenTelemetry.                             |
| `prometheus` | Prometheus Exporter for Elasticsearch Metrics.                                                             |
| `nodes`      | Two extra Elasticsearch nodes, recommended for experimenting only.                                         |

You can add an add-on while the stack is running, just run the command again with the name of the add-on.

To always start the same add-ons, save them in your `.env` instead:

```bash
mise run elk:add                 # list the add-ons, and which ones are on
mise run elk:add docker demo     # save them in .env, and start them
mise run elk:remove demo         # stop it, and remove it from .env
```

- `elk:add` and `elk:remove` edit `COMPOSE_PROFILES` in `.env`, so `mise run elk` and `docker compose up -d` will start the same add-ons later.
- `elk:remove` also stops an add-on that you started without `elk:add`. The `nodes` add-on can't be removed, because the cluster depends on its nodes after they join.
- Add-ons are Docker Compose profiles, so without mise you can use `docker compose --profile docker up -d`.

> ⚠️ The `docker` add-on needs access to the Docker socket and the filesystem of your host to be able to read the logs and metrics.

## Use Cases

### Monitor your Docker Containers

```bash
mise run elk docker
```

You can find the logs of every container in **Discover**, and the **[Metrics Docker] Overview** dashboard in **Dashboards**. Kibana installs the dashboard automatically after it receives the first metrics.

![Docker Dashboard](assets/docker.png)

- Every log has the name of its container in `container.name`, and the name of its machine in `host.name`.
- The logs of the stack itself are not included, as the `monitor` container collects them.
- To exclude the logs of one of your containers, add the label `co.elastic.logs/enabled: "false"` to it.

### Collect from other Machines

The `docker` add-on works like an agent that you would install on a server. It doesn't have a login to Elasticsearch, it only knows the address of the `collector` and sends everything to it. That's why you can run the same agent on your other machines, and keep a single stack for all of them:

```mermaid
flowchart LR
  A[This machine<br>docker add-on] -->|OpenTelemetry :4318| C
  B[Another machine<br>elk:ship] -->|OpenTelemetry :4318| C
  F[Another machine<br>Filebeat] -->|Beats :5044| L
  subgraph Stack
    C[collector] --> E[(Elasticsearch)]
    L[Logstash] --> E
    M[monitor] -->|metrics and logs of the stack| E
  end
```

1. On the machine that runs the stack, set `ELK_OTLP_BIND_ADDR=0.0.0.0` in `.env` to open the port of the `collector` to other machines, and run `mise run elk`.

2. On every other machine, clone this repository and run the following with the address of your stack. This starts the agent only, not the whole stack:

   ```bash
   mise run elk:ship http://my-server:4318
   ```

To stop it, run `mise run elk:stop docker` on that machine. Without mise, start it using `SHIP_TO=http://my-server:4318 docker compose up -d --no-deps docker`.

If a machine already has Filebeat or any other Beat, you don't need to replace it. Set its Logstash output to `my-server:5044`, and edit `./logstash/pipeline/main.conf` if you want to parse or filter its logs.

> ⚠️ Ports `4318` and `5044` don't have authentication or encryption, so only open them in a private network. If your machines use [Tailscale](#access-the-stack-using-tailscale), you can use its `https` address of the collector with `elk:ship` instead.

### Trace your Application

Elastdocker accepts data from any application that uses OpenTelemetry. To see the environment variables that your app needs, run:

```bash
mise run elk:connect
```

Then start your app with them, and it will appear in **Observability > Applications**.

If you don't have an app to try it with, run `mise run elk demo` and open <http://localhost:8090>. The demo shop has a button that breaks its payments, so you can see how an error looks in Kibana and follow it from one service to the other.

![Trace](assets/trace.png)

### Monitor Claude Code

Claude Code can export its usage with OpenTelemetry. To send it to the stack, run the following in your terminal and then start Claude Code:

```bash
eval "$(mise run elk:connect claude-code)"
claude
```

Open the **Claude Code** dashboard to see the cost, the tokens, the tools it used, and the most expensive sessions. To have it for all your sessions, add the same variables to `env` in `~/.claude/settings.json`.

Other agents that support OpenTelemetry can send their data to the stack too, using the settings from `mise run elk:connect`. The ready dashboard is for Claude Code only, so you will need to create your own for them.

> Claude Code doesn't send your prompts or its responses by default, but it does send your account email and IDs.

![Claude Code](assets/claude-code.png)

(The screenshot uses sample data.)

### Monitor your Databases and Servers

Elastdocker can collect metrics from PostgreSQL, MySQL, Redis, MongoDB, NGINX, RabbitMQ, Kafka, and any Prometheus endpoint.

1. Copy the example file

    ```bash
    cp recipes.env.example recipes.env
    ```

2. Set `RECIPES` to the ones you want, for example `RECIPES=postgres,redis`, and fill in their address and credentials.

3. Run `mise run elk` again.

Kibana will install the matching dashboards automatically. Each recipe is a small OpenTelemetry Collector configuration in `./collector/recipes`, so you can add your own.

### Send your Data to Another Observability Backend

If you also use Grafana Cloud, Honeycomb, Datadog, or any other backend that supports OpenTelemetry (OTLP), the collector can send a copy of everything it receives to it. That's the data of your apps, and the logs and metrics that the `docker` add-on and `elk:ship` send. Set these in `.env` and run `mise run elk` again:

```bash
FORWARD_OTLP_ENDPOINT=https://otlp.example.com
FORWARD_OTLP_HEADERS=Authorization=Bearer your-token
```

### Access the Stack using Tailscale

Using [Tailscale](https://tailscale.com) you can open Kibana from your other devices with a valid certificate, and send data to the stack from your other machines. You need to [enable HTTPS](https://tailscale.com/kb/1153/enabling-https) in your tailnet first. Please note that this publishes the name of the machine in the public certificate logs.

There are two ways to do it:

1. Using the `tailscale` add-on, which adds the stack to your tailnet as its own device. Create an [auth key](https://login.tailscale.com/admin/settings/keys), set it as `TS_AUTHKEY` in `.env`, and run `mise run elk tailscale`. Kibana will be available at `https://elk.<your-tailnet>.ts.net`, and the collector on port `4318`. What is shared is configured in `./tailscale/serve.json`.

2. If your host already runs Tailscale, run `mise run elk:tailscale` to share the stack using the name of your host. To stop sharing it, run `mise run elk:tailscale --off`.

### Use Fleet and Elastic Security

```bash
mise run elk fleet
```

This starts a Fleet Server. In Kibana, go to **Fleet** to add Elastic Agents, and to **Integrations** to choose what they should collect. To add agents from other machines, set `FLEET_SERVER_URL` and `FLEET_ELASTICSEARCH_URL` in `.env` to addresses that these machines can reach. The certificates are only valid for `localhost` and the names of the containers, so you also need to add these addresses to `./setup/instances.yml` and run `mise run elk:certs`.

> Fleet Server may show as unhealthy during the first 5 minutes, this is normal.

## Configuration

- Some Configuration are parameterized in the `.env` file. Copy `.env.example` to `.env` to start, it has all the options with their default values.
  - `ELASTIC_PASSWORD`, user `elastic`'s password (default: `changeme` _pls_).
  - `ELK_VERSION` Elastic Stack Version (default: `9.6.0`)
  - `ELASTICSEARCH_HEAP`, how much Elasticsearch allocate from memory (default: 1GB -good for development only-)
  - `LOGSTASH_HEAP`, how much Logstash allocate from memory.
  - `ELK_LICENSE`, the license of a new cluster, `trial` or `basic` (default: `trial`).
  - Other configurations such as ports, cluster name, and node name, etc.
- Elasticsearch Configuration in `elasticsearch.yml` at `./elasticsearch/config`.
- Logstash Configuration in `logstash.yml` at `./logstash/config/logstash.yml`.
- Logstash Pipeline in `main.conf` at `./logstash/pipeline/main.conf`.
- Kibana Configuration in `kibana.yml` at `./kibana/config`.
- OpenTelemetry Collectors Configuration at `./collector`.
- Kibana Dashboards at `./kibana/dashboards`. Any dashboard you add here is created in Kibana on the next start.
- You can also add your own containers and settings in `docker-compose.override.yml`, which Docker Compose reads automatically.

### Setting Up Keystore

You can extend the Keystore generation script by adding keys to `./setup/keystore.sh` script. (e.g Add S3 Snapshot Repository Credentials)

The Keystore is re-generated on the next `mise run elk`. Restart Elasticsearch after that using `mise run elk:restart elasticsearch`.

To Re-generate Keystore manually:

```text
mise run elk:keystore
```

#### Notes

- ⚠️ Elasticsearch HTTP layer is using SSL, thus mean you need to configure your elasticsearch clients with the `CA` in `secrets/certs/ca/ca.crt`, or configure client to ignore SSL Certificate Verification (e.g `--insecure` in `curl`).

- Adding Two Extra Nodes to the cluster will make the cluster depending on them and won't start without them again.

- The stack is driven by mise tasks; run `mise tasks` to list them.

- Elasticsearch will save its data to a volume named `elasticsearch-data`

- Elasticsearch Keystore (that contains passwords and credentials), SSL Certificate and the logins of the other components are generated in the `./secrets` directory on the first start. To generate new ones, run `mise run elk:setup` and restart the stack.

- Make sure to run `mise run elk` if you changed `ELASTIC_PASSWORD` in `.env`.

- After the trial license ends, the stack switches to the free Basic license and your data stays. If you don't want the trial, set `ELK_LICENSE=basic` in `.env` before the first start, or run `mise run elk:license basic` at any time.

- The OpenTelemetry ports `4317` and `4318` don't have authentication, so they are only accessible from your host by default. You can change it using `ELK_OTLP_BIND_ADDR`.

- For Linux Users it's recommended to set the following configuration (run as `root`)

    ```text
    sysctl -w vm.max_map_count=1048576
    ```

  By default, Virtual Memory [is not enough](https://www.elastic.co/guide/en/elasticsearch/reference/current/vm-max-map-count.html).

---

![Alerting](assets/alerts.png)
![Maps](assets/map.png)
![ML](assets/anomalies.png)

## Working with Elastic APM

> If your application uses [OpenTelemetry](https://opentelemetry.io/docs/languages/), you don't need APM Server. See [Trace your Application](#trace-your-application).

After starting the APM Server using `mise run elk apm-server`, you will notice a container named apm-server which gives you deeper visibility into your applications and can help you to identify and resolve root cause issues with correlated traces, logs, and metrics.

### Authenticating with Elastic APM

In order to authenticate with Elastic APM, you will need the following:

- The value of `ELASTIC_APM_SECRET_TOKEN` defined in `.env` file (default: `secrettokengoeshere`) as we have [secret token](https://www.elastic.co/guide/en/apm/guide/master/secret-token.html) enabled by default
- The ability to reach port `8200`
- Install elastic apm client in your application e.g. for NodeJS based applications you need to install [elastic-apm-node](https://www.elastic.co/guide/en/apm/agent/nodejs/master/typescript.html)
- Import the package in your application and call the start function, In case of NodeJS based application you can do the following:

```text
const apm = require('elastic-apm-node').start({
  serviceName: 'foobar',
  secretToken: process.env.ELASTIC_APM_SECRET_TOKEN,

  // https is enabled by default as per elastdocker configuration
  serverUrl: 'https://localhost:8200',
})
```

> Make sure that the agent is started before you require any other modules in your Node.js application - i.e. before express, http, etc. as mentioned in [Elastic APM Agent - NodeJS initialization](https://www.elastic.co/guide/en/apm/agent/nodejs/master/express.html#express-initialization)

For more details or other languages you can check the following:

- [APM Agents in different languages](https://www.elastic.co/guide/en/apm/agent/index.html)

## Monitoring The Cluster

### Via Stack Monitoring

Stack Monitoring is enabled by default. Elastic Agent, running in the `monitor` container, will collect metrics and logs from Elasticsearch, Kibana and Logstash and send them directly to Elasticsearch.

Head to **Stack Monitoring** tab in Kibana to see cluster metrics and logs for all stack components. You can also find the logs in **Discover**, in `logs-elasticsearch.*`, `logs-kibana.*` and `logs-logstash.*`.

![Overview](assets/monitoring.png)

**Architecture Change in ES 9:**

- **ES 8.x and earlier**: Used internal `xpack.monitoring` for self-monitoring
- **ES 9.x**: Uses external collection (more scalable and reliable)

> In Production, cluster metrics should be shipped to another dedicated monitoring cluster.

#### Via Prometheus Exporter

If you started the Prometheus exporter with `mise run elk:monitoring`, it exposes metrics at the following port.

| **Prometheus Exporter**      | **Port**     | **Recommended Grafana Dashboard**                                         |
|--------------------------    |----------    |------------------------------------------------  |
| `elasticsearch-exporter`     | `9114`       | [Elasticsearch by Kristian Jensen](https://grafana.com/grafana/dashboards/4358)                                                |

**Note:** Elasticsearch Exporter uses updated flags for ES 9 compatibility (`--es.indices` instead of deprecated `--collector.indices`).

![Metrics](https://user-images.githubusercontent.com/16992194/78685076-89a58900-78f1-11ea-959b-ce374fe51500.jpg)

---

## Upgrade Notes from v5 to v9

Starting from this release, the major version of Elastdocker matches the major version of Elasticsearch. That's why it goes from v5 directly to v9, there is no v6, v7 or v8.

Your data, password and certificates stay as they are. The only thing that needs your attention is the `.env` file, which is no longer tracked by git, so that `git pull` doesn't conflict with your changes anymore.

1. Stop the stack using `mise run elk:down`.
2. Keep a copy of your settings using `cp .env .env.v5`, then run `git checkout .env`.
3. Run `git pull`.
4. Create a new `.env` with the values that you changed in `.env.v5`. You can find the names of all options in `.env.example`.
5. Start the stack using `mise run elk`.

<details><summary>Expand to see what changed...</summary>
<p>

- APM Server doesn't start by default anymore. Start it using `mise run elk apm-server`, or send your data to the collector using OpenTelemetry.
- Metricbeat and Filebeat are replaced by Elastic Agent. Monitoring, including the logs of the stack, is now always enabled. The logs of your containers are collected using `mise run elk docker`.
- The logs of your containers now go through the `collector` to the `logs-docker-default` data stream, and not through Logstash. If you have filters for them in `main.conf`, keep using your own Filebeat with its output set to port `5044`, this still works.
- All the services are now in `docker-compose.yml`. The files `docker-compose.monitor.yml`, `docker-compose.nodes.yml`, `docker-compose.logs.yml` and `docker-compose.setup.yml` are removed.
- The commands `elk:monitoring`, `elk:nodes`, `elk:all` and `elk:collect-docker-logs` still work, and start the matching add-ons.
- To change the ports, use `ELK_PORT`, `ELK_KIBANA_PORT` and `ELK_APM_PORT` instead of `ELASTICSEARCH_PORT`, `KIBANA_PORT` and `APMSERVER_PORT`.
- Logstash pipelines now use a user called `logstash` instead of the superuser. It can write to all indices except the system ones.
- New clusters start with the trial license. Your existing cluster keeps its license.
- If you want to use the `fleet` add-on, run `mise run elk:setup` and `mise run elk:restart` first, as it needs a certificate that v5 didn't generate.

</p>
</details>

---

## Upgrade Notes from 8.x to 9.x

<details><summary>Expand to see breaking changes and migration details...</summary>
<p>

Elasticsearch 9 introduced several breaking changes. This section documents the changes made to ElastDocker for ES 9 compatibility. Some of these files were later replaced in Elastdocker v9.

### Breaking Changes Fixed

#### 1. **Logstash Configuration Changes**

**File: `logstash/config/logstash.yml`**

- `http.host` → `api.http.host`

**File: `logstash/pipeline/main.conf`**

- `ssl` → `ssl_enabled`
- `ssl_certificate_verification` → `ssl_verification_mode`
- `cacert` → `ssl_certificate_authorities`

#### 2. **Monitoring Architecture Change**

**Before (ES 8.x):**

- Used internal `xpack.monitoring.collection.enabled` setting
- Components self-reported metrics

**After (ES 9.x):**

- Uses external Metricbeat for metric collection
- More scalable and follows Elastic's recommended approach
- New component: `metricbeat` service in `docker-compose.monitor.yml`

**Files Modified:**

- `elasticsearch/config/elasticsearch.yml` - Removed `xpack.monitoring.collection.enabled`
- `logstash/config/logstash.yml` - Removed `xpack.monitoring` settings
- `apm-server/config/apm-server.yml` - Removed monitoring section
- `metricbeat/config/metricbeat.yml` - **NEW FILE** for Stack Monitoring

#### 3. **Filebeat Migration to Filestream Input**

The `container` input type is deprecated in Filebeat 9. Migrated to the modern `filestream` input with container parser - the ES 9+ recommended approach.

**Files Modified:**

- `filebeat/filebeat.docker.logs.yml` - Now uses `type: filestream` with container parser
- `filebeat/filebeat.monitoring.yml` - All module inputs migrated to filestream

**Key Changes:**

- `type: container` → `type: filestream` with unique IDs
- Added `parsers.container` configuration for Docker log parsing
- Added `prospector.scanner.symlinks: true` for Docker log paths
- No deprecation warnings - fully ES 9 compliant

#### 4. **Certificate Generation Script**

**File: `setup/setup-certs.sh`**

- Updated password generation to work without `openssl` command (not available in ES 9 containers)
- Now uses `/dev/urandom` for random password generation

#### 5. **Elasticsearch Exporter Flags**

**File: `docker-compose.monitor.yml`**

- Updated exporter flags for compatibility with exporter v1.10.0+
- `--collector.indices` → `--es.indices`

### Known Deprecation Warnings

The following deprecation warnings are expected and originate from upstream Elastic components. They will be resolved in future component releases:

1. **Beats using `?local` parameter** (CRITICAL) - ~446 occurrences
   - Source: Metricbeat
   - Will be fixed in future Beats releases
   - **Note:** Filebeat no longer generates these warnings after migrating to filestream input

2. **Behavioral Analytics deprecated** (WARN) - ~37 occurrences
   - Source: Kibana cleanup process
   - Expected during ES 9 migration
   - Will resolve once cleanup completes

3. **APM System Index Access** (WARN) - ~13 occurrences
   - Source: APM Server
   - Will be fixed in future APM Server releases

These warnings don't affect functionality and are logged to the deprecation data stream for visibility.

### Upgrade Path

**Important:** You must upgrade to Elasticsearch 8.19.x before upgrading to 9.x.

**Recommended Path:**

```text
8.17.0 → 8.19.x (run Upgrade Assistant) → 9.x
```

For a clean installation on ES 9, simply:

1. Set `ELK_VERSION=9.6.0` in `.env`
2. Run `mise run elk:setup`
3. Run `mise run elk` (or `mise run elk:all` for full stack with monitoring)

</p>
</details>

---

## Development

The repo uses [**mise**](https://mise.jdx.dev) to run the local stack, pin linters/formatters, and wire git hooks, so everyone lints with the same tool versions as CI. Install it per [Requirements](#requirements).

Set up the toolchain once:

```bash
mise run setup  # install pinned tools, register daemons, check prerequisites; git hooks self-install
```

Setup runs `mise doctor project` before stamping setup, checking prerequisites mise can't install (a running Docker engine and Compose v2) and printing how to fix any that fail. Run `mise doctor project` anytime to diagnose your machine.

### Run a development stack

```bash
mise run dev    # alias: mise run dev:up
```

This starts a second, isolated core stack for work on this repo, in the background. It prints the status with the ports. It is safe to run again. The stack of `mise run elk` can keep running: `dev` has its own containers, network, volumes and ports, on `127.0.0.1` only. `dev` leaves a running stack as it is: after you edit `mise.toml` or `docker-compose.yml`, run `mise run dev:down`, then `mise run dev`.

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
| `mise run test`                    | Run fast local tests, without starting the stack.                 |
| `mise run test:stack`              | Start the full stack and test it (also runs in CI). Add a scenario name, e.g. `core`, to run only one. |
| `mise tasks`                       | List all tasks (`dev`, `elk`, `elk:down`, `elk:logs`, …).         |
| `mise run <task> --help`           | Show a task's flags.                                              |

On commit, [hk](https://hk.jdx.dev) formats and lints your staged files (including checking `mise.lock`); a push runs the push gates and `mise run test`. CI runs the lint gates as `mise run check`, so lint problems surface before review. Need to bypass it for a WIP commit? `git commit --no-verify`. Tools, tasks, and daemons live in `mise.toml` (shared tasks in `.config/mise/tasks/shared.toml`), and the hook pipeline in `.config/hk.pkl`.

## License

[MIT License](https://raw.githubusercontent.com/sherifabdlnaby/elastdocker/master/LICENSE)
Copyright (c) 2022-2026 Sherif Abdel-Naby

## Contribution

PR(s) are Open and Welcomed. Run `mise run check` before opening one (see [Development](#development)).
