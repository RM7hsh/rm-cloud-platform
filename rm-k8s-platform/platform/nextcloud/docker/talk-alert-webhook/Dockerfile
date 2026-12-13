FROM git.lab.rm.se/base/python:3.12

LABEL org.opencontainers.image.title="rm-talk-alert-webhook" \
      org.opencontainers.image.description="Alertmanager to Nextcloud Talk OCS Webhook Bridge"

WORKDIR /app
COPY app.py /app/app.py

EXPOSE 8080
USER 10001
CMD ["python3", "/app/app.py"]
