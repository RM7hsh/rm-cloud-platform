# rm-infra-bootstrap (Layer 0–1: IaaS & Core Services)

- `packer/` — Automated Golden Image builds (`ubuntu-2404`, `apt-cacher-ng`, kernel/sysctl hardening)
- `tofu/` — OpenTofu `v1.13.10` (`bpg/proxmox`) multi-node VM provisioning on `server5` & `server6`
- `ansible/` — Idempotent roles for `mgmt-01`, `HAProxy+Keepalived`, `CoreDNS`, `Unbound 7705 cleanup/delegation`, `OpenBao v2.7.3 CA`, `NORA v1.4.7`, `Gitea v28.4.0`, `Observability Core`, and `Kubernetes v1.37` (`kubeadm`).
