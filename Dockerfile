FROM mcr.microsoft.com/dotnet/sdk:11.0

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

RUN mkdir -p /etc/apparmor.d \
    && for p in bwrap unshare; do \
        printf 'abi <abi/4.0>,\ninclude <tunables/global>\n\nprofile %s /usr/bin/%s flags=(unconfined) {\n userns,\n\n include if exists <local/%s>\n}\n' "$p" "$p" "$p" \
            > "/etc/apparmor.d/$p"; \
    done

RUN case "$(dpkg --print-architecture)" in \
        amd64) devtunnel_arch=x64 ;; \
        arm64) devtunnel_arch=arm64 ;; \
        *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;; \
    esac \
    && curl -fsSL "https://tunnelsassetsprod.blob.core.windows.net/cli/linux-${devtunnel_arch}-devtunnel" \
        -o /usr/local/bin/devtunnel \
    && chmod 0755 /usr/local/bin/devtunnel \
    && devtunnel --version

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