FROM alpine:3.21 AS certs

ARG APT_PROXY=""
RUN if [ -n "${APT_PROXY}" ]; then export http_proxy="${APT_PROXY}" HTTP_PROXY="${APT_PROXY}"; fi \
    && sed -i 's|https://|http://|g' /etc/apk/repositories \
    && apk add --no-cache ca-certificates tzdata
COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

FROM nora.lab.rm.se/gcr/distroless/static-debian12:nonroot

LABEL org.opencontainers.image.title="rm-base-distroless-static" \
      org.opencontainers.image.description="RM Cloud hardened Distroless nonroot base image for Go services with Internal Root CA" \
      org.opencontainers.image.source="https://git.lab.rm.se/base/distroless-static"

COPY --from=certs /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=certs /usr/share/zoneinfo /usr/share/zoneinfo

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
USER 65532:65532
