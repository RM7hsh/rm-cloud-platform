FROM python:3.12-slim

LABEL org.opencontainers.image.title="rm-base-python" \
      org.opencontainers.image.description="RM Cloud hardened Python 3.12 runtime wired to NORA PyPI and Internal Root CA" \
      org.opencontainers.image.source="https://git.lab.rm.se/base/python"

ARG DEBIAN_FRONTEND=noninteractive
ARG APT_PROXY=""
ARG NORA_HOST="http://192.168.77.237:4000"

RUN if [ -n "${APT_PROXY}" ]; then \
      echo "Acquire::http::Proxy \"${APT_PROXY}\"; Acquire::https::Proxy \"DIRECT\";" > /etc/apt/apt.conf.d/02proxy; \
    fi \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl tzdata \
    && rm -rf /var/lib/apt/lists/* /etc/apt/apt.conf.d/02proxy \
    && useradd -u 10001 -m -s /bin/bash app

COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    PIP_INDEX_URL="${NORA_HOST}/simple/" \
    PIP_TRUSTED_HOST="192.168.77.237" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

USER 10001
CMD ["python3"]
