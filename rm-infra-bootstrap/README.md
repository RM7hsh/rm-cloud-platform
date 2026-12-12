# `rm-infra-bootstrap` — Layer 0–1 (IaaS, Core Services & Kubernetes Cluster)

Репозиторий содержит весь IaC-стек для развёртывания базовой инфраструктуры на **Proxmox VE** (`server5.rm.se`, `server6.rm.se`) с управляющей ВМ `mgmt-01`:

- `packer/ubuntu-2404.pkr.hcl` — автоматическая сборка Golden Image Ubuntu 24.04 (`cloud-init`, `qemu-guest-agent`). Проверка: `packer validate -syntax-only ubuntu-2404.pkr.hcl`.
- `tofu/` — OpenTofu-конфигурации (`bpg/proxmox`) и общий модуль `modules/proxmox-vm` (`x86-64-v3`, `virtio-scsi-single`, `vlan 777`):
  - `01-core-infra/` — `mgmt-01`, `lb-01`, `lb-02`, `core-01`, `nora-01`, `git-01`, `obs-01`.
  - `02-k8s-cluster/` — 3 Control Plane (`k8s-cp-01..03`) + 3 Worker (`k8s-w-01..03` с дополнительными OSD-дисками `scsi1` для Ceph).
- `ansible/` — идемпотентные роли и последовательные плейбуки:
  - `01-core-infra.yml` — `common`, `coredns`, `openbao`, `nora`, `gitea`, `observability_core`, `haproxy_keepalived`.
  - `01b-openbao-pki-init.yml` — инициализация OpenBao, Root/Intermediate CA и выпуск wildcard-сертификата `*.lab.rm.se`.
  - `01c-legacy-dns-cleanup.yml` — очистка устаревших записей на legacy Unbound (`192.168.77.7`) и делегирование `lab.rm.se.` -> `192.168.77.236`.
  - `02-k8s-cluster.yml` — `k8s_nodes` (`containerd` + зеркало NORA, `kubeadm` v1.37), HA `kubeadm init/join`, тюнинг `etcd` и `kube-apiserver` под shared storage.
  - `03-cilium-argocd.yml` — Gateway API `v1.5.1` experimental CRDs, Cilium eBPF + Hubble + L2 LB, split-horizon `kube-system/coredns`, ArgoCD.
  - `04-platform-bootstrap.yml` — синхронизация Gitea и развёртывание Platform Operator стека (`cert-manager`, `external-secrets`, `rook-ceph` v1.21.3 + CSI, `cnpg`, `kyverno`, `trivy`, `tetragon`, `external-dns`, `velero`, `vm-operator`, `vector`).
  - `05-keycloak-tempo-velero-runner.yml` — Rook-Ceph S3 бакеты (`velero-backups`, `cnpg-backups`), PostgreSQL HA + Valkey, Tempo + OTel Collector (`otlp_grpc/tempo`), Keycloak, Gitea Runner.
  - `06-oidc-and-gitops-wiring.yml` — HAProxy `/readyz` check, Keycloak realm `rm-cloud`, SSO для ArgoCD/Gitea/Grafana, HTTPRoute Tempo и обновление зоны `rm.hosts` в CoreDNS.

> [!NOTE]
> Пароли и токены при запуске плейбуков считываются через переменные (`gitea_admin_password`, `keycloak_admin_password`, `grafana_admin_password`, `gitea_db_password`, `vrrp_auth_pass`) или `secrets/` и не хранятся в открытом виде в репозитории.
