# Base image containing the .NET SDK used to install the CodeAlta tools.
ARG BASE_IMAGE=mcr.microsoft.com/dotnet/sdk:11.0
FROM ${BASE_IMAGE} AS base
ARG BASE_IMAGE
ARG CODEALTA_VERSION=latest
LABEL org.opencontainers.image.base.name="${BASE_IMAGE}"
LABEL com.codealta.release.version="${CODEALTA_VERSION}"

# System tools required for container operation and development.
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    openssh-client \
    curl \
    ca-certificates \
    ripgrep \
    nodejs \
    npm \
    libsecret-1-0 \
    bubblewrap \
    slirp4netns \
    && rm -rf /var/lib/apt/lists/*

# Run the container with a non-root user for regular operations.
RUN useradd -m -s /bin/bash coder
USER coder
WORKDIR /home/coder

# Disable .NET CLI telemetry and add global tools to the PATH.
ENV PATH="/home/coder/.dotnet/tools:${PATH}"
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1

# Install the CodeAlta Node and CLI applications as global tools.
RUN if [ "$CODEALTA_VERSION" = "latest" ]; then \
        dotnet tool install -g CodeAlta.Node \
        && dotnet tool install -g CodeAlta.Cli; \
    else \
        dotnet tool install -g CodeAlta.Node --version "$CODEALTA_VERSION" \
        && dotnet tool install -g CodeAlta.Cli --version "$CODEALTA_VERSION"; \
    fi

# Prepare persistent directories.
USER root
RUN mkdir -p /home/coder/.alta /home/coder/code /home/coder/.ssh \
    && chown -R coder:coder /home/coder/.alta /home/coder/code /home/coder/.ssh \
    && chmod 0700 /home/coder/.ssh
WORKDIR /workspace
COPY --chown=root:root altanode-entrypoint.sh /usr/local/bin/altanode-entrypoint
RUN chmod 0755 /usr/local/bin/altanode-entrypoint

# Standard image without Dev Tunnel or Tailscale.
FROM base AS latest
USER coder
ENTRYPOINT ["/usr/local/bin/altanode-entrypoint", "altanode"]
CMD ["run","--listen-all"]

# Dev Tunnel image.
FROM base AS devtunnel
RUN case "$(dpkg --print-architecture)" in \
        amd64) devtunnel_arch=x64 ;; \
        arm64) devtunnel_arch=arm64 ;; \
        *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;; \
    esac \
    && curl -fsSL "https://tunnelsassetsprod.blob.core.windows.net/cli/linux-${devtunnel_arch}-devtunnel" \
        -o /usr/local/bin/devtunnel \
    && chmod 0755 /usr/local/bin/devtunnel \
    && devtunnel --version
USER coder
ENTRYPOINT ["/usr/local/bin/altanode-entrypoint", "altanode"]
CMD ["run","--listen-all"]

# Tailscale image.
FROM base AS tailscale
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
    iproute2 \
    iptables \
    && rm -rf /var/lib/apt/lists/* \
    && bash -o pipefail -c 'curl -fsSL https://tailscale.com/install.sh | sh' \
    && tailscale --version \
    && mkdir -p /var/lib/tailscale /var/run/tailscale \
    && chown -R coder:coder /var/lib/tailscale /var/run/tailscale \
    && chmod -R u+rwX,go-rwx /var/lib/tailscale /var/run/tailscale
    
COPY --chown=root:root docker-entrypoint.sh /usr/local/bin/docker-entrypoint
RUN chmod 0755 /usr/local/bin/docker-entrypoint
USER coder
ENTRYPOINT ["/usr/local/bin/docker-entrypoint"]
CMD ["/usr/local/bin/altanode-entrypoint", "altanode", "run", "--listen-all"]
