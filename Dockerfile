# camofox-browser of redf0x1, with the latest build of its browser, a click on
# coordinates, and paste in its screen. The browser is Camoucat, the new name of
# Camoufox.
FROM node:26-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS builder
WORKDIR /app

# Renovate updates these two lines together: renovate.json.
ARG CAMOFOX_VERSION=2.5.0
ARG CAMOFOX_COMMIT=512dc096866b8d4d2bc6d4f644f743a2eb68d7b2

RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
	&& rm -rf /var/lib/apt/lists/* \
	&& git clone https://github.com/redf0x1/camofox-browser.git . \
	&& git checkout "$CAMOFOX_COMMIT"

COPY patches/coordinates.patch /tmp/coordinates.patch
RUN git apply /tmp/coordinates.patch \
	&& rm /tmp/coordinates.patch \
	&& npm ci --ignore-scripts \
	&& npm run build

FROM node:26-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e
WORKDIR /app

ARG YT_DLP_VERSION=2026.02.21
# Renovate updates these two lines together: renovate.json.
ARG CAMOUCAT_VERSION=159.0-beta.54
ARG CAMOUCAT_SHA256=120c0be0073fb6918fd4af8b0c643cc43454146e39546c59b9b2ae41881e4336
ARG GEOLITE_RELEASE=2026.12.25
ARG GEOLITE_SHA256=818a6606dbe8aadecf5fbd460e5989bd626e33ae06de1e387fe5ccc76b04dcaa
ENV CAMOUFOX_INSTALL_DIR=/home/node/.cache/camoufox
ENV CAMOFOX_PROFILES_DIR=/home/node/.camofox/profiles

RUN mkdir -p /home/node/.camofox/profiles /home/node/.camofox/downloads "$CAMOUFOX_INSTALL_DIR" \
	&& chown -R node:node /home/node/.camofox /home/node/.cache

RUN apt-get update && apt-get install -y --no-install-recommends \
	autocutsel procps pulseaudio tini x11-utils xvfb x11vnc python3-websockify libgtk-3-0 libdbus-glib-1-2 libxt6 libx11-xcb1 \
	libasound2 libdrm2 libgbm1 libxcomposite1 libxcursor1 libxdamage1 libxfixes3 \
	libxi6 libxrandr2 libxrender1 libxss1 libxtst6 libnss3 libnspr4 libatk1.0-0 \
	libatk-bridge2.0-0 libcups2 libpango-1.0-0 libpangocairo-1.0-0 \
	libgl1 libegl1 libgles2 libglx-mesa0 libegl-mesa0 libgl1-mesa-dri \
	libxkbcommon0 libxshmfence1 fonts-freefont-ttf fonts-liberation fonts-noto \
	fonts-noto-color-emoji fontconfig ca-certificates curl python3 git make g++ \
	unzip \
	&& rm -rf /var/lib/apt/lists/*
RUN printf 'default-server = unix:/tmp/pulse/native\nautospawn = no\n' > /etc/pulse/client.conf

RUN git clone --depth 1 https://github.com/novnc/noVNC.git /opt/noVNC \
	&& rm -rf /opt/noVNC/.git

RUN curl -L "https://github.com/yt-dlp/yt-dlp/releases/download/${YT_DLP_VERSION}/yt-dlp" -o /usr/local/bin/yt-dlp \
	&& chmod +x /usr/local/bin/yt-dlp

COPY --from=builder --chown=node:node /app/package.json /app/package-lock.json ./
RUN chown -R node:node /app
USER node
COPY --from=builder --chown=node:node /app/bin ./bin
RUN PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci --omit=dev

COPY --from=builder --chown=node:node /app/dist/ ./dist/
COPY --from=builder --chown=node:node /app/plugin.ts ./
COPY --from=builder --chown=node:node /app/openclaw.plugin.json ./

# camofox-browser looks for the old name of the browser, and for the version
# that its own installer writes. The fonts of the macOS and Windows profiles,
# and those of Adobe and Microsoft in the Linux one, are left out: they are not
# free to share.
RUN cd "$CAMOUFOX_INSTALL_DIR" \
	&& curl -fsSL -o /tmp/browser.zip "https://github.com/daijro/camoucat/releases/download/v${CAMOUCAT_VERSION}/camoucat-${CAMOUCAT_VERSION}-lin.x86_64.zip" \
	&& echo "${CAMOUCAT_SHA256}  /tmp/browser.zip" | sha256sum -c \
	&& unzip -q /tmp/browser.zip -x 'fonts/M/*' 'fonts/MW/*' 'fonts/W/*' '*__Koz*Pr6N*' '*__MyriadPro*' '*__consola*' \
	&& rm /tmp/browser.zip \
	&& ln -s camoucat-bin camoufox-bin \
	&& printf '{"version":"%s","release":"%s"}\n' "${CAMOUCAT_VERSION%%-*}" "${CAMOUCAT_VERSION#*-}" > version.json \
	&& curl -fsSL -o GeoLite2-City.mmdb "https://github.com/P3TERX/GeoLite.mmdb/releases/download/${GEOLITE_RELEASE}/GeoLite2-City.mmdb" \
	&& echo "${GEOLITE_SHA256}  GeoLite2-City.mmdb" | sha256sum -c

HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 CMD curl -f http://localhost:9377/health || exit 1

EXPOSE 9377
EXPOSE 6080
ENV PORT=9377
ENV CAMOFOX_PORT=9377
ENV CAMOFOX_HOST=0.0.0.0
ENV NODE_ENV=production
ENV LIBGL_ALWAYS_SOFTWARE=1
ENV GALLIUM_DRIVER=llvmpipe
ENV MOZ_WEBGL_FORCE_EGL=1
ENV MOZ_X11_EGL=1
ENV PULSE_SERVER=unix:/tmp/pulse/native

VOLUME /home/node/.camofox

COPY start.sh /start.sh
ENTRYPOINT ["sh", "/start.sh"]
CMD ["node", "dist/src/server.js"]
