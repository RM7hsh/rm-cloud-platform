FROM alpine:3.21

LABEL org.opencontainers.image.title="rm-base-alpine" \
      org.opencontainers.image.description="RM Cloud hardened Alpine 3.21 base image with Internal Root CA" \
      org.opencontainers.image.source="https://git.lab.rm.se/base/alpine"

ARG APT_PROXY=""

RUN if [ -n "${APT_PROXY}" ]; then export http_proxy="${APT_PROXY}" HTTP_PROXY="${APT_PROXY}"; fi \
    && sed -i 's|https://|http://|g' /etc/apk/repositories \
    && apk add --no-cache ca-certificates tzdata curl jq tini \
    && addgroup -g 10001 -S app \
    && adduser -u 10001 -S -G app app

COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
USER 10001
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["/bin/sh"]
