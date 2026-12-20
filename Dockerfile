# Base image containing the .NET SDK used to install the CodeAlta tools.
ARG BASE_IMAGE=mcr.microsoft.com/dotnet/sdk:11.0
FROM ${BASE_IMAGE}
ARG BASE_IMAGE
ARG CODEALTA_VERSION=latest
LABEL org.opencontainers.image.base.name="${BASE_IMAGE}"
LABEL com.codealta.release.version="${CODEALTA_VERSION}"

# System tools required for container operation and development.
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    ripgrep \
    nodejs \
    npm \
    libsecret-1-0 \
    bubblewrap \
    slirp4netns \
    && rm -rf /var/lib/apt/lists/*

# Install Dev Tunnel for the amd64 or arm64 architecture.
RUN case "$(dpkg --print-architecture)" in \
        amd64) devtunnel_arch=x64 ;; \
        arm64) devtunnel_arch=arm64 ;; \
        *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;; \
    esac \
    && curl -fsSL "https://tunnelsassetsprod.blob.core.windows.net/cli/linux-${devtunnel_arch}-devtunnel" \
        -o /usr/local/bin/devtunnel \
    && chmod 0755 /usr/local/bin/devtunnel \
    && devtunnel --version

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

# Prepare persistent directories and assign ownership to the coder user.
USER root
RUN mkdir -p /home/coder/.alta && chown -R coder:coder /home/coder/.alta
RUN mkdir -p /home/coder/code && chown -R coder:coder /home/coder/code
USER coder

# Working directory used for projects mounted in the container.
WORKDIR /workspace

# Start Altanode and listen on all network interfaces.
ENTRYPOINT ["altanode"]
CMD ["run","--listen-all"]