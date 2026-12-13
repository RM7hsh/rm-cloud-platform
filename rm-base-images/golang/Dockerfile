FROM golang:1.24-alpine

LABEL org.opencontainers.image.title="rm-base-golang" \
      org.opencontainers.image.description="RM Cloud Go 1.24 builder image wired to NORA Go proxy and Internal Root CA" \
      org.opencontainers.image.source="https://git.lab.rm.se/base/golang"

ARG APT_PROXY=""
ARG NORA_HOST="http://192.168.77.237:4000"

RUN if [ -n "${APT_PROXY}" ]; then export http_proxy="${APT_PROXY}" HTTP_PROXY="${APT_PROXY}"; fi \
    && sed -i 's|https://|http://|g' /etc/apk/repositories \
    && apk add --no-cache --upgrade libcrypto3 libssl3 ca-certificates git tzdata

COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    GOPROXY="${NORA_HOST}/go,direct"
