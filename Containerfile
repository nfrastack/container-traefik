# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="Traefik" \
        org.opencontainers.image.description="Reverse proxy and ingress controller" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/traefik" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-traefik/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-traefik.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"
ARG \
    TRAEFIK_VERSION="v3.8.3" \
    TRAEFIK_CERT_DUMPER_VERSION="v2.11.4" \
    TRAEFIK_REPO_URL="https://github.com/traefik/traefik" \
    TRAEFIK_CERT_DUMPER_REPO_URL="https://github.com/ldez/traefik-certs-dumper" \
    TRAEFIK_UID="8080" \
    TRAEFIK_GID="8080" \
 \
    GIT_SHA
ENV \
    CONTAINER_ENABLE_SCHEDULING=TRUE \
    CONTAINER_ENABLE_LOGROTATE=TRUE \
    IMAGE_NAME="nfrastack/traefik" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-traefik/"

COPY CHANGELOG.md /usr/src/container/CHANGELOG.md
COPY LICENSE /usr/src/container/LICENSE
COPY README.md /usr/src/container/README.md
COPY plugins /usr/src/plugins

RUN echo "" && \
    set -a && \
    eval "$(nfx info)" && \
    BUILD_ENV=" \
                container/CONTAINER_ENABLE_SCHEDULING=TRUE \
                10-traefik/CONTAINER_USER_TRAEFIK=${TRAEFIK_UID} \
                10-traefik/CONTAINER_GROUP_TRAEFIK=${TRAEFIK_GID} \
            " \
            && \
    nfx build log image && \
    TRAEFIKCERTDDUMPER_BUILD_DEPS_ALPINE=" \
                                            binutils \
                                            make \
                                            g++ \
                                            linux-headers \
                                            python3 \
                                        " \
                                        && \
    TRAEFIK_RUN_DEPS_ALPINE=" \

                            libstdc++ \
                            libgcc \
                            " \
                            && \
    \


    nfx user add --uid ${TRAEFIK_UID} --gid ${TRAEFIK_GID} --group traefik --home /dev/null --shell /sbin/nologin traefik && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                        TRAEFIKCERTDDUMPER_BUILD_DEPS \
                        TRAEFIK_RUN_DEPS \
                        && \
    nfx package build go buildtime && \
    mkdir -p /container/nfx/plugins/traefik && \
    cd /usr/src/plugins/traefik-snippet-cleanup && \
    CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /container/nfx/plugins/traefik/snippet-cleanup . && \
    cd / && \
    nfx package build node nodepkg buildtime && \
    \
    rm -rf /usr/src/traefik && \
    nfx build repo clone "${TRAEFIK_REPO_URL}" "${TRAEFIK_VERSION}" /usr/src/traefik && \
    cd /usr/src/traefik/webui && \
    yarn install && \
    yarn build && \
    cd /usr/src/traefik && \
    rm -rf webui/node_modules && \
    CGO_ENABLED=0 go build -buildvcs=false -trimpath -ldflags "-s -w -X github.com/traefik/traefik/v3/pkg/version.Version=${TRAEFIK_VERSION} -X github.com/traefik/traefik/v3/pkg/version.Codename=cheddar -X github.com/traefik/traefik/v3/pkg/version.BuildDate=$(date -u '+%Y-%m-%d_%I:%M:%S%p')" -o /usr/local/bin/traefik ./cmd/traefik && \
    strip /usr/local/bin/traefik && \
    echo "traefik binary after strip: $(stat -c %s /usr/local/bin/traefik) bytes" && \
    nfx package install libcap && \
    setcap cap_net_bind_service+ep /usr/local/bin/traefik && \
    nfx package remove libcap && \
    rm -rf /usr/src/traefik && \
    \
    nfx build log add "Traefik" "${TRAEFIK_VERSION}" "${TRAEFIK_REPO_URL}" && \
    nfx build repo clone "${TRAEFIK_CERT_DUMPER_REPO_URL}" "${TRAEFIK_CERT_DUMPER_VERSION}" && \
    cd /usr/src/traefik_certs_dumper && \
    make build && \
    strip traefik-certs-dumper && \
    cp traefik-certs-dumper /usr/local/bin/ && \
    nfx build log add "Traefik Cert Dumper" "${TRAEFIK_CERT_DUMPER_VERSION}" "${TRAEFIK_CERT_DUMPER_REPO_URL}" && \
    \
    nfx package remove \
                    TRAEFIKCERTDDUMPER_BUILD_DEPS \
                    && \
    nfx package cleanup && \
    nfx build sbom snapshot

EXPOSE 80 443

COPY rootfs /
