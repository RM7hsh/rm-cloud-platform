# Runbook: `InstanceDown`

**Alert (`alerts.yml.j2`):** `up == 0` for `1m` (`severity: critical`).

## 1. Triage
1. Check failing target and instance in Alertmanager (`https://alertmanager.lab.rm.se`) or VictoriaMetrics:
   ```bash
   curl -fsS 'https://vm.lab.rm.se/api/v1/query?query=up==0' | jq '.data.result'
   ```
2. Run quick platform probe from `mgmt-01`:
   ```bash
   labctl health
   ```
3. Check SSH / systemd status on the target VM (`192.168.77.231..247`) or Proxmox state (`server5`/`server6`):
   ```bash
   ssh user@<target-ip> 'systemctl --failed; uptime'
   ```

## 2. Common Causes & Remediation
- **Service crashed (`haproxy`, `coredns`, `openbao`, `nora`, `gitea`):** inspect `journalctl -u <service> -n 100` and restart cleanly (`sudo systemctl restart <service>`).
- **VM detached from Proxmox bridge `vmbr0` after host `networking.service` reload:** verify `bridge vlan show dev tap<vmid>i0` on `server5`/`server6`; attach to `vmbr0` VLAN `777` untagged PVID if detached.
- **K8s pod/endpoint down:** inspect `kubectl -n <ns> get pods,events`.
