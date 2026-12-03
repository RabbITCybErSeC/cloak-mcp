FROM docker.io/cloakhq/cloakbrowser:latest@sha256:77bdb67e5c139ed8e08982f45128d83490bbb83128fe0d1e7bc6054d0f43cf5c

ARG DEBIAN_FRONTEND=noninteractive
ARG PLAYWRIGHT_MCP_VERSION=0.0.75

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      dumb-init \
      fluxbox \
      novnc \
      procps \
      python3 \
      supervisor \
      websockify \
      x11-utils \
      x11vnc \
      xvfb && \
    rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - && \
    apt-get update && \
    apt-get install -y --no-install-recommends nodejs && \
    rm -rf /var/lib/apt/lists/* && \
    npm install -g @playwright/mcp@${PLAYWRIGHT_MCP_VERSION} && \
    npm cache clean --force

RUN mkdir -p /profiles /outputs /workspace /run/secrets /run/mcp /var/log/supervisor

ENV DISPLAY=:99
ENV MCP_PORT=8931
ENV NOVNC_PORT=6080
ENV VNC_PORT=5900
ENV XVFB_WHD=1920x1080x24
ENV PROFILE_NAME=default
ENV VIEWER=none
ENV HEADLESS=auto
ENV PLAYWRIGHT_MCP_ALLOWED_HOSTS=
ENV PLAYWRIGHT_MCP_CAPS=
ENV PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT=true
ENV ENABLE_CDP=false
ENV CDP_PORT=9222
ENV INSECURE_NO_SANDBOX=false
ENV TZ=UTC
ENV LANG=C.UTF-8

COPY entrypoint.sh /entrypoint.sh
COPY supervisord.conf /etc/supervisor/supervisord.conf

RUN chmod 755 /entrypoint.sh

EXPOSE 8931 6080 9222

ENTRYPOINT ["/usr/bin/dumb-init", "--", "/entrypoint.sh"]
