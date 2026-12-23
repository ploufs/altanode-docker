# Altanode Docker

[![Build Docker image](https://github.com/ploufs/altanode-docker/actions/workflows/build-image.yml/badge.svg)](https://github.com/ploufs/altanode-docker/actions/workflows/build-image.yml)

Docker container for running CodeAlta Node on a Raspberry Pi or any other Linux machine.

## Contents

- .NET 11 SDK
- Git, OpenSSH client, curl, ripgrep, Node.js, and npm
- Dev Tunnel image variant
- Tailscale image variant
- CodeAlta.Node and CodeAlta.Cli global tools
- Port `2585` exposed for node access
- Persistent volumes for the workspace, CodeAlta configuration, code directory, and SSH keys

## Prerequisites

- Docker
- Docker Compose

## Published image

The GitHub Actions workflow publishes separate `linux/amd64` and `linux/arm64` standard, Dev Tunnel, and Tailscale images on changes to the Dockerfile, Tailscale entrypoint, or workflow. Daily at 18:00 UTC, it checks for a new CodeAlta release and a changed .NET SDK base image; it publishes the images only when either has changed. The default-branch tags are `ploufs/altanode-docker:latest`, `ploufs/altanode-docker:devtunnel`, and `ploufs/altanode-docker:tailscale`. The standard image is the default and does not include Dev Tunnel or Tailscale. The plain CodeAlta version tag identifies the standard image; variant-specific version tags end in `-devtunnel` or `-tailscale`.

Before publishing, configure these GitHub Actions repository secrets:

- `DOCKERHUB_USERNAME`: your Docker Hub username
- `DOCKERHUB_TOKEN`: a Docker Hub access token with permission to push

The default `latest` image is `ploufs/altanode-docker:latest` (standard, without Dev Tunnel or Tailscale).

## Start

Build and start the Dev Tunnel variant:

```sh
docker compose up -d --build
```

## Dev Tunnel

The Dev Tunnel CLI is installed in the container. For a headless Raspberry Pi or remote server, log in with device-code authentication using a Microsoft account:

```sh
docker compose exec codealta-node devtunnel user login -d -g
```

For GitHub-only authentication, add `-g`:

```sh
docker compose exec codealta-node devtunnel user login -g -d
```

Open the URL printed by the command and enter the displayed code with the corresponding account type.

Create a persistent tunnel with a unique ID (replace `altanode-pi` if needed) and add the CodeAlta Node port (`2585`):

```sh
docker compose exec codealta-node devtunnel create altanode-pi
docker compose exec codealta-node devtunnel port create -p 2584 --protocol auto
```

The tunnel is registered to your Dev Tunnels account and remains available after the container stops. Start hosting it with its ID:

```sh
docker compose exec codealta-node devtunnel host altanode-pi
```

Activate Connect a phone in codealta desktop for node ans scan qr code.

Keep this command running to serve the tunnel. To stop hosting, press `Ctrl+C`; to host it again after a container restart, run the same command. The registered tunnel remains, but the host process must be started again. If the CLI requests authentication after the container is recreated, repeat the device-code login command. To remove the tunnel permanently, run `docker compose exec codealta-node devtunnel delete altanode-pi`.

The tunnel is private by default and requires authorized access. Only enable anonymous access if the node is intentionally public: anyone who knows the tunnel URL can connect.

Check the login status or log out:

```sh
docker compose exec codealta-node devtunnel user show
docker compose exec codealta-node devtunnel user logout
```

See the [Dev Tunnels CLI reference](https://learn.microsoft.com/en-us/azure/developer/dev-tunnels/cli-commands) for additional tunnel and access-control commands.

## Tailscale image

The Tailscale variant has its own image and Compose override. It grants the
required network capabilities and persists Tailscale state in the
`codealta_tailscale` volume. Its startup entrypoint prepares the state
volume's ownership before dropping privileges; Tailscale and the terminal
then run as `coder`.

Set an auth key before starting the service with the Tailscale variant:

```powershell
$env:TS_AUTHKEY="tskey-auth-your-key"
docker compose -f compose.tailscale.yaml up -d --build
```

On Linux/macOS:

```sh
TS_AUTHKEY=tskey-auth-your-key docker compose -f compose.tailscale.yaml up -d --build
```

Optional settings are `TS_HOSTNAME` (advertised hostname), `TS_ACCEPT_DNS`
(accept tailnet DNS, defaults to `true`), and `TS_DAEMON_READY_TIMEOUT` (seconds
to wait for `tailscaled`, defaults to `60` when unset or empty). If no auth key
is supplied, authenticate from inside the running container:

```sh
docker compose -f compose.yaml -f compose.tailscale.yaml exec codealta-node tailscale up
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

Docker Compose uses named volumes:

| Volume | Container path | Contents |
| --- | --- | --- |
| `codealta_workspace` | `/workspace` | Files and projects |
| `codealta_config` | `/home/coder/.alta` | CodeAlta configuration and data |
| `codealta_code` | `/home/coder/code` | Projects |
| `codealta_ssh` | `/home/coder/.ssh` | SSH keys and configuration |
| `codealta_tailscale` | `/var/lib/tailscale` | Tailscale identity and state (Tailscale variant only) |

List the volumes:

```sh
docker volume ls
```

Remove the service and its persistent volumes:

```sh
docker compose down -v
```

> This command permanently deletes the workspace files, local configuration, code data, SSH keys, and (for the Tailscale variant) Tailscale identity.

## Configuration

The `DOTNET_CLI_TELEMETRY_OPTOUT=1` variable is configured by default. Set
`MACHINENAME` to pass the machine name to `altanode run` as `--name`.

On Windows PowerShell:

```powershell
$env:MACHINENAME="my-node"
docker compose up -d --build
```

On Linux/macOS:

```sh
MACHINENAME=my-node docker compose up -d --build
```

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

The service uses the `2585:2585` port mapping by default. To use the host
machine's network interface directly, enable this in the selected Compose
configuration:

```yaml
network_mode: host
```

In this mode, also remove the `ports` section because Docker ignores port mappings with `network_mode: host`.
