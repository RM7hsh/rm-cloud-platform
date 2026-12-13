FROM ubuntu:24.04

LABEL org.opencontainers.image.title="rm-base-ubuntu" \
      org.opencontainers.image.description="RM Cloud hardened Ubuntu 24.04 base image with Internal Root CA" \
      org.opencontainers.image.source="https://git.lab.rm.se/base/ubuntu"

ARG DEBIAN_FRONTEND=noninteractive
ARG APT_PROXY=""

RUN if [ -n "${APT_PROXY}" ]; then \
      echo "Acquire::http::Proxy \"${APT_PROXY}\"; Acquire::https::Proxy \"DIRECT\";" > /etc/apt/apt.conf.d/02proxy; \
    fi \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl jq tzdata tini \
    && rm -rf /var/lib/apt/lists/* /etc/apt/apt.conf.d/02proxy \
    && useradd -u 10001 -m -s /bin/bash app

COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
USER 10001
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/bin/bash"]
