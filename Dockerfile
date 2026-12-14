FROM eclipse-temurin:25-jre

RUN apt-get update \
 && apt-get install -y --no-install-recommends curl zip ca-certificates qrencode \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    echo "**** find latest signal-cli version ****"; \
    VERSION="$(curl -Ls -o /dev/null -w '%{url_effective}' https://github.com/AsamK/signal-cli/releases/latest | sed -e 's/^.*\/v//')"; \
    echo "$VERSION" | grep -Eq '^[0-9]+(\.[0-9]+)+$'; \
    echo "$VERSION" > /signal-cli-version; \
    echo "**** download and unpack signal-cli ****"; \
    curl -fsSL -o /tmp/signal-cli.tar.gz \
      "https://github.com/AsamK/signal-cli/releases/download/v${VERSION}/signal-cli-${VERSION}.tar.gz"; \
    tar xf /tmp/signal-cli.tar.gz -C /opt; \
    ln -sfn "/opt/signal-cli-${VERSION}" /opt/signal-cli; \
    ln -sf /opt/signal-cli/bin/signal-cli /usr/local/bin/signal-cli; \
    echo "**** find bundled libsignal version ****"; \
    JAR="$(ls /opt/signal-cli/lib/libsignal-client-*.jar)"; \
    LIBSIGNAL_VERSION="$(basename "$JAR" .jar | sed 's/^libsignal-client-//')"; \
    echo "libsignal ${LIBSIGNAL_VERSION}"; \
    echo "**** swap in aarch64 libsignal ****"; \
    curl -fsSL -o /tmp/libsignal.tar.gz \
      "https://github.com/exquo/signal-libs-build/releases/download/libsignal_v${LIBSIGNAL_VERSION}/libsignal_jni.so-v${LIBSIGNAL_VERSION}-aarch64-unknown-linux-gnu.tar.gz"; \
    tar -xzf /tmp/libsignal.tar.gz -C /tmp; \
    zip -d "$JAR" '*signal_jni*'; \
    zip -uj "$JAR" /tmp/libsignal_jni.so; \
    rm -f /tmp/signal-cli.tar.gz /tmp/libsignal.tar.gz /tmp/libsignal_jni.so

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

VOLUME /root/.local/share/signal-cli
EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["daemon", "--http", "0.0.0.0:8080"]

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s \
  CMD curl -fs http://localhost:8080/api/v1/check || exit 1
