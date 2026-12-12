# RM Cloud Platform (`lab.rm.se`) — Umbrella Architecture Portal

Enterprise Open-Source Private Cloud Platform on Proxmox VE (`server5.rm.se` + `server6.rm.se`), built 100% via IaC & GitOps without proprietary licenses.

## Multi-Repo Architecture (`4 + 1`)

1. **`rm-cloud-platform`** *(this umbrella repository)* — Architecture docs, ADRs, Runbooks, IPAM/port matrix, unified orchestration.
2. **`rm-infra-bootstrap/`** *(Layer 0–1: IaaS & Core)* — Packer Golden Images, OpenTofu (`bpg/proxmox`), Ansible roles (`HAProxy + Keepalived`, `CoreDNS`, `Unbound DNS cleanup/delegation`, `OpenBao v2.7.3 CA`, `NORA v1.4.7`, `Gitea v28.4.0`, `Observability Core`).
3. **`rm-k8s-platform/`** *(Layer 2: Platform Engineering / GitOps)* — ArgoCD `v3.6.2` App-of-Apps managing `Cilium v1.20.5`, `Tetragon v1.8.0`, `Rook-Ceph v1.21.2`, `cert-manager`, `External Secrets Operator`, `Keycloak v26.8.2`, `Kyverno v1.20.0`, `Trivy Operator v0.36.1`, `ExternalDNS`, `CloudNativePG v1.26.1`, `Velero v1.18.4` (manual DR), `VictoriaMetrics Operator`, `Vector`, `OTel Collector + Grafana Tempo`, `gitea/runner`.
4. **`rm-telemetry-service/`** *(Layer 3: Product Workload)* — Go REST API microservice (`PostgreSQL CNPG` + `Valkey` + `OpenTelemetry` + Prometheus `/metrics` + JSON stdout logs), Helm chart, Gitea Actions CI/CD (`BuildKit` + `Cosign` + `Trivy` + GitOps PR).
5. **`rm-sre-toolkit/`** *(Layer 4: SRE & Chaos)* — Go CLI `labctl`, Python analytics scripts, `k6` load scenarios, `Chaos Mesh` drills, Grafana Dashboards-as-Code & `VMRule` alerts.

## Management Control Plane
- All CLI tooling runs inside dedicated control VM **`mgmt-01.lab.rm.se` (`192.168.77.231`)** — the operator workstation stays clean.
- Local non-committed secrets are isolated in `secrets/` (encrypted backup via `SOPS` + `age`).
