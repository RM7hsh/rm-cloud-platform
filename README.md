# RM Cloud Platform (`lab.rm.se`)

Полностью открытая (100% Open-Source / без платных лицензий) частная облачная платформа на **Proxmox VE** (`server5.rm.se` + `server6.rm.se`), развёрнутая и управляемая по принципам **Infrastructure as Code (Packer + OpenTofu + Ansible)** и **GitOps (ArgoCD + Gitea)**.

Управление выполняется исключительно с выделенной управляющей ВМ **`mgmt-01.lab.rm.se` (`192.168.77.231`)**, не нагружая рабочую станцию инженера. Секреты, токены, kubeconfig и ключи PKI изолированы локально в каталоге `secrets/` (исключён из Git).

---

## Архитектура (`4 + 1` репозиториев)

| Репозиторий | Слой | Назначение |
|---|---|---|
| [`rm-cloud-platform`](.) | Umbrella | Единая архитектура, документация, курс [Wiki (`docs/wiki/`)](./docs/wiki/docs/index.md), runbooks, матрица сетей/портов и оркестрация |
| [`rm-infra-bootstrap`](./rm-infra-bootstrap/README.md) | Layer 0–1 (IaaS & Core) | Packer-образы (`x86-64-v3`), OpenTofu (`bpg/proxmox`, `virtio-balloon`), Ansible-роли (`HAProxy + Keepalived`, `CoreDNS + etcd`, `Unbound cleanup`, `OpenBao PKI`, `NORA Proxy Cache`, `Gitea`, `Observability Core`, `kubeadm` K8s `v1.37.3`) |
| [`rm-k8s-platform`](./rm-k8s-platform/README.md) | Layer 2 (GitOps Platform) | ArgoCD App-of-Apps, `Cilium v1.20.5` (eBPF + Gateway API + Hubble), `Tetragon`, `Rook-Ceph v1.21.3` (RBD + CephFS + S3 RGW), `CloudNativePG`, `Valkey`, `cert-manager`, `External Secrets`, `Keycloak` (HA `keycloak-pg`), `rm-wiki` (MkDocs), `Kyverno`, `Trivy Operator`, `ExternalDNS`, `Velero` (ручной DR), `VictoriaMetrics Operator`, `Vector`, `OTel Collector + Tempo`, `gitea/runner` |
| [`rm-telemetry-service`](./rm-telemetry-service/README.md) | Layer 3 (Workload) | Go REST API микросервис телеметрии (`PostgreSQL CNPG` + `Valkey` + `OpenTelemetry` + Prometheus `/metrics` + JSON stdout), Helm-чарт и Gitea Actions CI/CD |
| [`rm-sre-toolkit`](./rm-sre-toolkit/README.md) | Layer 4 (SRE & Chaos) | Go CLI `labctl`, Python-скрипты аудита, `k6` нагрузочный профиль, `PodChaos`-сценарии, Grafana Dashboards-as-Code и `vmalert` правила |

```mermaid
flowchart LR
  User["Operator / Browser / curl"] --> VIP_Edge["Keepalived Edge VIP 192.168.77.235:443 (HAProxy lb-01/lb-02)"]
  K8sAdmin["mgmt-01 / kubectl"] --> VIP_API["Keepalived K8s VIP 192.168.77.232:6443 (HAProxy -> /readyz)"]

  VIP_Edge -->|Core VM SNI| CoreVMs["OpenBao (.236) / NORA (.237) / Gitea (.238) / Obs Core (.239)"]
  VIP_Edge -->|K8s SNI Passthrough| CiliumGW["Cilium Gateway rm-gateway 192.168.77.190:443"]

  CiliumGW --> ArgoCD["argocd.lab.rm.se"]
  CiliumGW --> Keycloak["auth.lab.rm.se (OIDC IdP)"]
  CiliumGW --> Wiki["wiki.lab.rm.se (MkDocs Курс)"]
  CiliumGW --> Telemetry["api.lab.rm.se (Go REST API)"]
  CiliumGW --> Tempo["tempo.lab.rm.se"]
  CiliumGW --> Hubble["hubble.lab.rm.se"]

  Telemetry --> PG["CNPG PostgreSQL (3x HA on Rook-Ceph RBD)"]
  Telemetry --> Valkey["Valkey Cache"]
  Telemetry -->|OTLP HTTP| OTel["OTel Collector -> Tempo"]
  Vector["Vector DaemonSet"] -->|Logs| VLogs["VictoriaLogs (.239:9428)"]
  VMAgent["vmagent (K8s + Obs)"] -->|Remote Write| VM["VictoriaMetrics (.239:8428)"]
  Grafana["grafana.lab.rm.se (.239:3000)"] --> VM
  Grafana --> VLogs
  Grafana --> Tempo
  Velero["Velero (Manual DR)"] --> RGW["Rook-Ceph S3 RGW 192.168.77.191:80"]
```

---

## Топология ВМ, VIP и DNS (`192.168.77.0/24`)

| Узел / VIP | VM ID (PVE Host) | IP | Роль |
|---|---|---|---|
| `mgmt-01.lab.rm.se` | `9100` (`server5`) | `192.168.77.231` | Управляющая ВМ (`tofu`, `ansible`, `kubectl`, `helm`, `velero`, `k6`, `go`, `labctl`, `packer`) |
| **VIP K8s API** | Keepalived VRRP | `192.168.77.232` | Балансировка `:6443` на `k8s-cp-01..03` (`/readyz?exclude=etcd&exclude=etcd-readiness`) |
| `lb-01.lab.rm.se` | `9101` (`server5`) | `192.168.77.233` | HAProxy + Keepalived (MASTER) |
| `lb-02.lab.rm.se` | `9102` (`server6`) | `192.168.77.234` | HAProxy + Keepalived (BACKUP) |
| **VIP Edge Ingress** | Keepalived VRRP | `192.168.77.235` | TLS/SNI-терминация и роутинг для всех `*.lab.rm.se` |
| `core-01.lab.rm.se` | `9103` (`server6`) | `192.168.77.236` | CoreDNS (`lab.rm.se.` + `rm.se.`), `etcd` (`:2379`), OpenBao PKI CA (`:8200`), LAN `chrony` NTP |
| `nora-01.lab.rm.se` | `9104` (`server5`) | `192.168.77.237` | NORA v1.4.7 pull-through OCI mirror (`containerd` Docker Hub cache) |
| `git-01.lab.rm.se` | `9105` (`server5`) | `192.168.77.238` | Gitea v28.4.0 Git + OCI Package Registry (`:3000`) |
| `obs-01.lab.rm.se` | `9106` (`server6`) | `192.168.77.239` | Observability Core (Docker Compose: VictoriaMetrics, VictoriaLogs, vmalert, Alertmanager, Grafana) |
| `wiki-01.lab.rm.se` | `9107` (`server6`) | `192.168.77.240` | BookStack Wiki + MariaDB (`https://wiki.lab.rm.se`, Keycloak OIDC RBAC, вне K8s) |
| `k8s-cp-01..03.lab.rm.se` | `9201/9203` (`server5`), `9202` (`server6`) | `192.168.77.241..243` | Kubernetes `v1.37.3` Control Plane (etcd + kube-apiserver) |
| `k8s-w-01..03.lab.rm.se` | `9211` (`server5`), `9212/9213` (`server6`) | `192.168.77.245..247` | Kubernetes Workers (`x86-64-v3`, Rook-Ceph OSDs, Cilium eBPF) |
| **Cilium Gateway VIP** | Cilium L2 Pool | `192.168.77.190` | Входной адрес `Gateway/rm-gateway` (`:443`) |
| **Rook-Ceph S3 RGW** | Cilium L2 Pool | `192.168.77.191` | Object Store S3 (`velero-backups`, `cnpg-backups`) |
| `dns2` (legacy Unbound) | `7705` (`server5`) | `192.168.77.7` | Очищен от мёртвых зон; делегирует `lab.rm.se.` -> `192.168.77.236` |

---

## Быстрый старт и порядок развёртывания

Все команды выполняются с `mgmt-01` (`ssh user@192.168.77.231`) в каталоге `~/rm-cloud-platform`:

1. **Layer 0 (Packer & OpenTofu):** подготовка Golden Image (`rm-infra-bootstrap/packer/`) и создание ВМ через `tofu apply` в `tofu/01-core-infra` и `tofu/02-k8s-cluster`.
2. **Layer 1 (Core & K8s Bootstrap):**
   - `01-core-infra.yml` — базовые пакеты, CoreDNS, OpenBao, NORA, Gitea, Observability Core, HAProxy + Keepalived.
   - `01b-openbao-pki-init.yml` — инициализация OpenBao, Root/Intermediate CA и wildcard-сертификат `*.lab.rm.se`.
   - `01c-legacy-dns-cleanup.yml` — очистка legacy Unbound (`192.168.77.7`) и делегирование `lab.rm.se`.
   - `02-k8s-cluster.yml` — `containerd` (+ зеркало NORA), `kubeadm` HA кластер и тюнинг `etcd`/`apiserver`.
3. **Layer 2 (Platform & GitOps):**
   - `03-cilium-argocd.yml` — Gateway API v1.5.1 CRDs, Cilium + Hubble, CoreDNS split-horizon, ArgoCD.
   - `04-platform-bootstrap.yml` — сидирование Gitea-репозиториев, cert-manager, External Secrets, Rook-Ceph + CSI, CNPG, Kyverno, Trivy, Tetragon, ExternalDNS, Velero, vmagent, Vector.
   - `05-keycloak-tempo-velero-runner.yml` — бакеты S3, PostgreSQL HA + Valkey, Tempo + OTel Collector, Keycloak, Gitea Runner.
   - `06-oidc-and-gitops-wiring.yml` — Keycloak realm `rm-cloud`, SSO для ArgoCD/Gitea/Grafana, HTTPRoute для Tempo.

---

## Проверка работы, логины и Runbooks

- Подробная инструкция по **проверке каждого компонента, тестам нагрузки/отказоустойчивости и управлению учётными данными/секретами** находится в [docs/OPERATIONS_AND_VERIFICATION.md](./docs/OPERATIONS_AND_VERIFICATION.md).
- Аварийные регламенты (`vmalert` `runbook_url`):
  - [InstanceDown](./docs/runbooks/instance-down.md)
  - [DiskFillingUpFast](./docs/runbooks/disk-exhaustion.md)
  - [HAProxyBackendDown](./docs/runbooks/haproxy-backend.md)
