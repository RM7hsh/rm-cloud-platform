FROM python:3.12-alpine AS builder
WORKDIR /src
RUN pip install --no-cache-dir mkdocs-material
COPY mkdocs.yml .
COPY docs ./docs
RUN mkdocs build --strict -d /site

FROM nginxinc/nginx-unprivileged:alpine
COPY --from=builder /site /usr/share/nginx/html
EXPOSE 8080
