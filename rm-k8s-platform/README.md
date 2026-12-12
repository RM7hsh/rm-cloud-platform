# rm-k8s-platform (Layer 2: Platform Engineering / GitOps)

Managed via **ArgoCD `v3.6.2`** (`App-of-Apps`):
- CNI & eBPF Security: `Cilium v1.20.5` (Gateway API, L2 VIP `.190–.199`, Hubble) + `Tetragon v1.8.0`
- Storage & DB: `Rook-Ceph v1.21.2` (RBD, CephFS, S3 RGW) + `CloudNativePG v1.26.1` + `Valkey`
- PKI, Identity & Policy: `cert-manager` + `External Secrets` (OpenBao) + `Keycloak v26.8.2` + `Kyverno v1.20.0` + `Trivy Operator v0.36.1` + `ExternalDNS`
- Observability & CI/CD & DR: `VictoriaMetrics Operator`, `Vector`, `OTel Collector`, `Grafana Tempo`, `gitea/runner` (`kubernetes://`), `Velero v1.18.4` (manual DR).
