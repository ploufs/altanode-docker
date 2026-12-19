FROM mcr.microsoft.com/dotnet/sdk:11.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    ca-certificates \
    ripgrep \
    nodejs \
    npm \
    bubblewrap \
    slirp4netns \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash coder
USER coder
WORKDIR /home/coder

ENV PATH="/home/coder/.dotnet/tools:${PATH}"
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1

RUN dotnet tool install -g CodeAlta.Node \
    && dotnet tool install -g CodeAlta.Cli

USER root
RUN mkdir -p /home/coder/.alta && chown -R coder:coder /home/coder/.alta
USER coder

WORKDIR /workspace

ENTRYPOINT ["altanode"]
CMD ["run","--listen-all"]