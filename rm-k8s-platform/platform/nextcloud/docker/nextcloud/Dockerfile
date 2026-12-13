FROM nextcloud:31-apache

LABEL org.opencontainers.image.title="rm-cloud-nextcloud" \
      org.opencontainers.image.description="Nextcloud 31 Hub hardened with RM Cloud Internal Root CA for Keycloak OIDC"

COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates \
    && printf 'curl.cainfo = "/etc/ssl/certs/ca-certificates.crt"\nopenssl.cafile = "/etc/ssl/certs/ca-certificates.crt"\n' \
       > /usr/local/etc/php/conf.d/99-rm-ca.ini

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
