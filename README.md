# Altanode Docker

Docker container for running CodeAlta Node on a Raspberry Pi or any other Linux machine.

## Contents

- .NET 11 SDK
- Git, curl, ripgrep, Node.js, and npm
- CodeAlta.Node and CodeAlta.Cli global tools
- Port `2585` exposed for node access
- Persistent volumes for the workspace and CodeAlta configuration

## Prerequisites

- Docker
- Docker Compose

## Start

Build the image and start the service:

```sh
docker compose up -d --build
```

The node will be available on port `2585` of the host machine:

```text
http://localhost:2585
```

From another device, replace `localhost` with the host machine's IP address or Tailscale name.

## Manage the service

View logs:

```sh
docker compose logs -f
```

Stop the service:

```sh
docker compose down
```

Rebuild after changing the `Dockerfile`:

```sh
docker compose up -d --build
```

## Persistent data

Docker Compose uses two named volumes:

| Volume | Container path | Contents |
| --- | --- | --- |
| `codealta_workspace` | `/workspace` | Files and projects |
| `codealta_config` | `/home/coder/.alta` | CodeAlta configuration and data |

List the volumes:

```sh
docker volume ls
```

Remove the service and its persistent volumes:

```sh
docker compose down -v
```

> This command permanently deletes the workspace files and local configuration.

## Configuration

The `DOTNET_CLI_TELEMETRY_OPTOUT=1` variable is configured by default.

Variables such as `ANTHROPIC_API_KEY` or `OPENAI_API_KEY` can be added to the service in `compose.yaml`:

```yaml
environment:
  - DOTNET_CLI_TELEMETRY_OPTOUT=1
  - ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY}
  - OPENAI_API_KEY=${OPENAI_API_KEY}
```

You can also set the variables in the host environment before starting Docker Compose:

```sh
ANTHROPIC_API_KEY=your_key docker compose up -d
```

On Windows PowerShell:

```powershell
$env:ANTHROPIC_API_KEY="your_key"
docker compose up -d
```

Never commit API keys to `compose.yaml` or the Git repository.

## Host network mode

The service uses the `2585:2585` port mapping by default. To use the host machine's network interface directly, especially with Tailscale, enable this in `compose.yaml`:

```yaml
network_mode: host
```

In this mode, also remove the `ports` section because Docker ignores port mappings with `network_mode: host`.
