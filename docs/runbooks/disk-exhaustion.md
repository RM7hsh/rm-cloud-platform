# Runbook: `DiskFillingUpFast`

**Alert (`alerts.yml.j2`):** `predict_linear(node_filesystem_free_bytes{mountpoint="/"}[4h], 86400) < 0` and free ratio `< 20%` for `30m` (`severity: warning`).

## 1. Triage
```bash
ssh user@<target-ip> 'df -h /; sudo du -xhd1 /var /opt 2>/dev/null | sort -h'
```

## 2. Safe Cleanup Actions
- **Kubernetes nodes (`containerd` images/logs):**
  - Check `crictl images` and old exited containers.
  - Check `/var/log/pods` retention (`kubelet` log rotation).
- **Observability Core (`obs-01`):**
  - Inspect `/var/lib/docker/volumes` (`victoriametrics`, `victorialogs` retention policies).
- **NORA (`nora-01`) / Gitea (`git-01`):**
  - Check `/data/storage` on `nora-01` and `/var/lib/gitea/data` on `git-01`.
- **etcd (`k8s-cp-01..03`):**
  - Check `/var/lib/etcd/member/snap/db` size and run compaction + defragmentation if bloated.
