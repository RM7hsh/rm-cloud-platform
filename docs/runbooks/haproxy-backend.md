# Runbook: `HAProxyBackendDown`

**Alert (`alerts.yml.j2`):** `haproxy_backend_active_servers == 0` for `30s` (`severity: critical`).

## 1. Triage
1. Check HAProxy CSV stats on active/standby load balancers (`lb-01` `192.168.77.233`, `lb-02` `192.168.77.234`):
   ```bash
   ssh user@192.168.77.233 'curl -fsS "http://127.0.0.1:8404/stats;csv" | grep -E "BACKEND|DOWN"'
   ssh user@192.168.77.233 'sudo tail -n 30 /var/log/haproxy.log'
   ```
2. Check Keepalived VIP ownership (`.232` and `.235`):
   ```bash
   ssh user@192.168.77.233 'ip -4 addr show | grep -E "232|235"'
   ```

## 2. Common Causes & Remediation
- **`k8s_apiserver_be` DOWN (`L7STS` / `L7TOUT`):** check `/readyz?verbose` directly on `192.168.77.241..243:6443`, `etcd` health, and disk I/O saturation on `server5` (`iostat -xz 1 3`).
- **`k8s_cilium_gateway_be` DOWN (`192.168.77.190:443`):** verify `kubectl -n gateway-system get gateway rm-gateway` (`Programmed: True`) and `kubectl -n kube-system logs -l app.kubernetes.io/name=cilium-operator`.
- **`be_*` core VM backends DOWN (`obs-01`, `git-01`, `core-01`, `nora-01`):** verify service port on target VM and reload/restart the unit or container.
