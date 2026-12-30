# camofox-browser with the latest build of its browser, and with paste in its
# screen. The browser is Camoucat, the new name of Camoufox.
FROM ghcr.io/jo-inc/camofox-browser:1.19.0@sha256:49f8e02f9fb0e191b406845482745efc72f835db06789e3a34e77a6ff1497046

# Renovate updates these two lines together: renovate.json.
ARG CAMOUCAT_VERSION=159.0-beta.54
ARG CAMOUCAT_SHA256=120c0be0073fb6918fd4af8b0c643cc43454146e39546c59b9b2ae41881e4336

RUN apt-get update \
  && apt-get install -y --no-install-recommends autocutsel tini \
  && rm -rf /var/lib/apt/lists/*

# camofox-browser looks for the old name of the browser, and for the version
# that its own installer writes. The fonts of the macOS and Windows profiles,
# and those of Adobe and Microsoft in the Linux one, are left out: they are not
# free to share.
RUN cd /root/.cache/camoufox && find . -mindepth 1 -delete \
  && curl -fsSL -o /tmp/browser.zip "https://github.com/daijro/camoucat/releases/download/v${CAMOUCAT_VERSION}/camoucat-${CAMOUCAT_VERSION}-lin.x86_64.zip" \
  && echo "${CAMOUCAT_SHA256}  /tmp/browser.zip" | sha256sum -c \
  && unzip -q /tmp/browser.zip -x 'fonts/M/*' 'fonts/MW/*' 'fonts/W/*' '*__Koz*Pr6N*' '*__MyriadPro*' '*__consola*' \
  && rm /tmp/browser.zip \
  && ln -s camoucat-bin camoufox-bin \
  && printf '{"version":"%s","release":"%s"}\n' "${CAMOUCAT_VERSION%%-*}" "${CAMOUCAT_VERSION#*-}" > version.json

# start.sh cuts the screen down to the window.
ENV VNC_RESOLUTION=3840x2160

COPY health-probe.js /app/lib/health-probe.js
COPY start.sh /start.sh
ENTRYPOINT ["sh", "/start.sh"]
CMD []
