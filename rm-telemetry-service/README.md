# rm-telemetry-service (Layer 3: Go Product Microservice & CI/CD)

Production-grade Go microservice (`REST API` + `CloudNativePG` + `Valkey` + `OpenTelemetry` + Prometheus `/metrics` + JSON stdout logs), packaged as a Helm chart and built via **Gitea Actions** (`gitea/runner` Kubernetes mode + rootless `BuildKit` + `Cosign` + `Trivy` + GitOps PR to `rm-k8s-platform`).
