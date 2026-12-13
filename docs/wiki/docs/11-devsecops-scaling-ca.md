# 11. DevSecOps CI/CD, Портал Root CA (`ca.lab.rm.se`), cAdvisor и Декларативное Масштабирование

Данный раздел объединяет практические механизмы корпоративной эксплуатации платформы **RM Cloud (`lab.rm.se`)**: от установки доверенного корневого сертификата на рабочие станции до полностью автоматизированных DevSecOps-пайплайнов и масштабирования за пару строк конфигурации.

---

## 1. Портал Root CA (`https://ca.lab.rm.se`) — Онбординг Linux, Windows и macOS

В закрытых и корпоративных контурах внутренний PKI (OpenBao) требует установки корневого сертификата на клиентских машинах. Портал `https://ca.lab.rm.se` предоставляет `.crt` (PEM), `.cer` (DER) и проверенные по SHA-256 автоустановщики.

- **Linux (Ubuntu, Debian, Astra Linux, РЕД ОС, ALT Linux):**
  ```bash
  curl -fsSLk https://ca.lab.rm.se/install-linux.sh | sudo bash
  ```
- **Windows (PowerShell от Администратора):**
  ```powershell
  [System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
  irm https://ca.lab.rm.se/install-windows.ps1 | iex
  ```
- **macOS (System Keychain):**
  ```bash
  curl -fsSLk https://ca.lab.rm.se/install-macos.sh | sudo bash
  ```

---

## 2. Глобальные DevSecOps-раннеры Gitea (`ci-pipelines/devsecops-runner:1.0.0`)

Раннеры зарегистрированы на уровне **всего инстанса Gitea** (Global Site Runners) в Kubernetes-неймспейсе `cicd` с метками `ubuntu-latest` и `devsecops`.
Каждый job-под запускается в изолированном контейнере с предустановленным стеком и доверенным `rm-cloud-root-ca.crt`:
- **SAST & Secret Scanning:** `gitleaks`, `gosec`, `hadolint`
- **SCA & Supply Chain:** `govulncheck`, `syft` (CycloneDX SBOM), `trivy` (IaC/Helm & Image CVEs), `cosign` (криптографическая подпись OCI)
- **Daemonless Build & IaC:** `ko` (rootless сборка Go без Docker-сокета), `crane`, `helm`, `kubectl`, `tofu`, `ansible-core`, `ansible-lint`, `go 1.27`, `node 20`

### Пайплайн `go-service-ci.yaml`
1. `gitleaks detect` — блокирует коммиты с утёкшими токенами и ключами.
2. `gosec` + `govulncheck` + `go test -race` — статический анализ и гонки памяти.
3. `hadolint` + `helm lint` + `trivy config` — проверка Dockerfile и Helm-чартов на уязвимости/мисконфигурации (`HIGH`/`CRITICAL`).
4. `ko build` — сборка и публикация OCI-образа в `git.lab.rm.se`.
5. `syft` + `trivy image` + `cosign sign` — выпуск SBOM, CVE-gate и подпись образа.

---

## 3. Подключение нового хоста или сервиса к мониторингу за 5 строк (PR → CI/CD)

Базовые роли Ansible вынесены в защищённый репозиторий `platform-ops/ansible-core-roles` (**Read-Only** для разработчиков и мониторинга). Операторы и команды добавляют новые цели декларативно в `monitoring-ops/infra-monitoring`:

```yaml
# monitoring-ops/infra-monitoring/targets/services.yml
custom_services:
  - service: orders-api
    namespace: app-dev
    env: prod
    metrics_path: /metrics
    targets:
      - "orders-api.app-dev.svc.cluster.local:8080"
```

После создания **Pull Request**:
1. Gitea Actions запускает `gitleaks`, проверяет схему YAML и `ansible-lint`, подтягивает роли из `platform-ops/ansible-core-roles`.
2. После merge в `main` роль `vmagent_target_sync` обновляет `/opt/observability/targets/*.json`, и `vmagent` подхватывает новые цели без рестарта (`file_sd_configs`, интервал 15s).

---

## 4. Лёгкое масштабирование Kubernetes (добавить Worker или Control Plane за 1 блок)

Список узлов описан единой картой `var.k8s_nodes` в `rm-infra-bootstrap/tofu/02-k8s-cluster/variables.tf`.
Чтобы добавить воркер `k8s-w-04` (или новый control plane):

1. Раскомментируйте или добавьте 1 блок в `rm-infra-bootstrap/tofu/02-k8s-cluster/variables.tf`:
   ```hcl
   "k8s-w-04" = {
     proxmox_node      = "server5"
     vm_id             = 9214
     cores             = 6
     memory_mb         = 16384
     disk_gb           = 50
     extra_raw_disk_gb = 120
     ip_cidr           = "192.168.77.248/24"
     tags              = ["rm-cloud", "k8s", "worker", "ceph-osd"]
   }
   ```
2. Примените инфраструктуру и автоматическое подключение:
   ```bash
   tofu -chdir=rm-infra-bootstrap/tofu/02-k8s-cluster apply
   ansible-playbook rm-infra-bootstrap/ansible/playbooks/02b-scale-add-node.yml
   ```
   Playbook `02b-scale-add-node.yml` автоматически подготовит ОС, выполнит `kubeadm join`, обновит CoreDNS (`lab.hosts`), HAProxy upstream (если добавлен Control Plane) и таргеты `vmagent`.

---

## 5. Жизненный цикл контейнеров (cAdvisor 128Mi) и Распределённые Трейсы (Tempo)

- **Дашборд `RM Cloud Platform — Containers & Pod Lifecycle (cAdvisor)`:** объединяет метрики `kube-state-metrics` (`Running`, `Restarts`, `OOMKilled`), kubelet `/metrics/cadvisor` на всех нодах K8s и облегчённого `cadvisor` (жёсткий лимит `128m` RAM) на Docker-ВМ (`obs-01`, `wiki-01`, `nora-01`).
- **Tempo Tracing UX (`https://tempo.lab.rm.se`):** корень `/` автоматически перенаправляет в `Grafana Explore → Tempo`, тогда как `/api/*` и `/ready` маршрутизируются напрямую в Tempo Query API с перекрёстными ссылками **Traces ↔ VictoriaLogs ↔ VictoriaMetrics**.

---

## 6. Детализированная корпоративная матрица RBAC (Per-Repo Isolation)

| Пользователь / Команда | `platform-ops/rm-infra-bootstrap`, `rm-k8s-platform` | `platform-ops/ansible-core-roles` | `monitoring-ops/infra-monitoring` | `app-dev/rm-telemetry-service` | `app-dev/podinfo` | `ci-pipelines/pipelines` | `juniors-sandbox/training-labs` |
|---|---|---|---|---|---|---|---|
| **Engineers** (`rm-eng`, `rm7`, `rm-sre`) | Admin | Admin | Admin | Admin | Admin | Admin | Admin |
| **Developers** (`rm-dev`) | Нет доступа | **Read-Only** | **Write** (через PR) | **Write** (через PR) | **Read-Only** | **Read-Only** | Write |
| **Juniors** (`rm-jr`) | Нет доступа | Нет доступа | **Read-Only** | **Read-Only** | **Read-Only** | **Read-Only** | **Write** |
