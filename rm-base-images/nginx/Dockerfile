FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="rm-base-nginx" \
      org.opencontainers.image.description="RM Cloud hardened non-root Nginx 1.27 base image with Internal Root CA" \
      org.opencontainers.image.source="https://git.lab.rm.se/base/nginx"

ARG APT_PROXY=""

RUN if [ -n "${APT_PROXY}" ]; then export http_proxy="${APT_PROXY}" HTTP_PROXY="${APT_PROXY}"; fi \
    && sed -i 's|https://|http://|g' /etc/apk/repositories \
    && apk upgrade --no-cache \
    && apk add --no-cache ca-certificates tzdata \
    && sed -i 's/listen\s*80;/listen 8080;/g' /etc/nginx/conf.d/default.conf \
    && sed -i 's|/run/nginx.pid|/tmp/nginx.pid|g' /etc/nginx/nginx.conf \
    && sed -i '/^user\s/d' /etc/nginx/nginx.conf \
    && chown -R 101:101 /var/cache/nginx /var/log/nginx /etc/nginx/conf.d /usr/share/nginx/html

COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
EXPOSE 8080
USER 101
CMD ["nginx", "-g", "daemon off;"]
