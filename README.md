# Altanode Docker

[![Build Docker image](https://github.com/ploufs/altanode-docker/actions/workflows/build-image.yml/badge.svg)](https://github.com/ploufs/altanode-docker/actions/workflows/build-image.yml)

Docker container for running CodeAlta Node on a Raspberry Pi or any other Linux machine.

## Contents

- .NET 11 SDK
- Git, curl, ripgrep, Node.js, and npm
- Dev Tunnel CLI
- CodeAlta.Node and CodeAlta.Cli global tools
- Port `2585` exposed for node access
- Persistent volumes for the workspace, CodeAlta configuration, and code directory

## Prerequisites

- Docker
- Docker Compose

## Published image

The GitHub Actions workflow publishes `linux/amd64` and `linux/arm64` images to Docker Hub on pushes that change the Dockerfile or workflow, and on manual runs. Daily at 18:00 UTC, it checks for a new CodeAlta release and a changed .NET SDK base image; it publishes a new image only when either has changed. The image installs the CodeAlta Node and CLI tools at the release version and is also tagged with that version (for example, `5.3.0`). The default-branch image is tagged `latest`; other branches use their branch name.

Before publishing, configure these GitHub Actions repository secrets:

- `DOCKERHUB_USERNAME`: your Docker Hub username
- `DOCKERHUB_TOKEN`: a Docker Hub access token with permission to push

The image is available as `ploufs/altanode-docker:latest`.

## Start

Build the image and start the service:

```sh
docker compose up -d --build
```

## Dev Tunnel

The Dev Tunnel CLI is installed in the container. For a headless Raspberry Pi or remote server, log in with device-code authentication:

```sh
docker compose exec codealta-node devtunnel user login -d
```

Open the URL printed by the command and enter the displayed code with a Microsoft or GitHub account.

Check the login status:

```sh
docker compose exec codealta-node devtunnel user show
```

Log out when the tunnel is no longer needed:

```sh
docker compose exec codealta-node devtunnel user logout
```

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

Docker Compose uses three named volumes:

| Volume | Container path | Contents |
| --- | --- | --- |
| `codealta_workspace` | `/workspace` | Files and projects |
| `codealta_config` | `/home/coder/.alta` | CodeAlta configuration and data |
| `codealta_code` | `/home/coder/code` | Projects |

List the volumes:

```sh
docker volume ls
```

Remove the service and its persistent volumes:

```sh
docker compose down -v
```

> This command permanently deletes the workspace files, local configuration, and code data.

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
