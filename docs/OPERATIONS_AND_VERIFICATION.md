# Эксплуатация, проверка платформы и учётные данные (`lab.rm.se`)

Все команды проверки запускаются с управляющей ВМ **`mgmt-01`** (`ssh user@192.168.77.231`), где настроены `KUBECONFIG=~/rm-cloud-platform/secrets/kubeconfig`, `labctl`, `k6`, `velero`, `tofu`, `ansible` и установлен корневой сертификат OpenBao (`rm-cloud-root-ca.crt`).

---

## 1. Где лежат секреты и логины (и как их посмотреть)

> [!IMPORTANT]
> Реальные пароли, токены, приватные ключи PKI и `kubeconfig` **никогда не коммитятся в Git**. Они хранятся локально в защищённом каталоге `secrets/` (`chmod 600`) на `mgmt-01` (`~/rm-cloud-platform/secrets/`) и в локальной рабочей копии оператора.

### Таблица сервисов, URL и учётных записей

| Сервис | URL / Адрес | Логин / Пользователь | Где хранится пароль / токен / способ входа |
|---|---|---|---|
| **RM Wiki (BookStack на `wiki-01`)** | `https://wiki.lab.rm.se` | `rm7@lab.rm.se` / **Keycloak OIDC** (`rm7`, `rm-eng`, `rm-dev`, `rm-jr`) | Внешняя ВМ `wiki-01` (`.240`), MariaDB + BookStack (`WIKI_DB_PASSWORD`, `WIKI_APP_KEY` в `secrets/platform_creds.env`), ролевая матрица `Admin`/`Editor`/`Viewer` из групп Keycloak |
| **Keycloak SSO (IdP)** | `https://auth.lab.rm.se` | `admin` / `rm7` (`master`), `rm-sre` / `rm7` (`rm-cloud`) | HA PostgreSQL (`keycloak-pg`). Пароли в `secrets/platform_creds.env` (`KEYCLOAK_ADMIN_PASSWORD`, `RM7_PASSWORD`) и `secrets/oidc.env` (`SRE_USER`, `SRE_PASSWORD`). Саморегистрация отключена |
| **ArgoCD** | `https://argocd.lab.rm.se` | `admin` / кнопка **Log in via Keycloak** (`rm7`, `rm-sre`) | Локальный `admin`: `ARGOCD_ADMIN_PASSWORD` в `secrets/platform_creds.env`. SSO: через Keycloak (`rm7` / `rm-sre`) |
| **Grafana** | `https://grafana.lab.rm.se` | `admin` / `rm7` / **Sign in with Keycloak** | `GRAFANA_ADMIN_PASSWORD` и `RM7_PASSWORD` в `secrets/platform_creds.env`; OIDC через Keycloak (`GF_USERS_ALLOW_SIGN_UP=false`) |
| **Gitea (Git + OCI Registry)** | `https://git.lab.rm.se` | `rm-admin` / `rm7` / **Keycloak OAuth2** | `GITEA_USER`, `GITEA_PASSWORD`, `GITEA_TOKEN` в `secrets/gitea.env`; `RM7_PASSWORD` в `secrets/platform_creds.env` (`DISABLE_REGISTRATION=true`) |
| **OpenBao (Vault / PKI CA)** | `https://vault.lab.rm.se` | Token / Root Token | `root_token` и ключи `unseal_keys_b64` в `secrets/openbao_init.json` |
| **Telemetry Go API** | `https://api.lab.rm.se` | Публичный lab API | Проверка: `/healthz`, `/readyz`, `/metrics`, `/api/v1/events` |
| **VictoriaMetrics / Alertmanager** | `https://vm.lab.rm.se`, `https://alertmanager.lab.rm.se` | Внутренний доступ | Метрики кластера и нод, правила `vmalert` |
| **VictoriaLogs** | `https://vlogs.lab.rm.se` | Внутренний доступ | UI LogsQL `/select/vmui/` + CLI `labctl logs` |
| **Grafana Tempo** | `https://tempo.lab.rm.se` | Внутренний доступ | API `/ready`, `/api/search` (интегрирован как datasource в Grafana) |
| **Hubble UI (Cilium eBPF)** | `https://hubble.lab.rm.se` | Внутренний доступ | Карта сетевых потоков L3/L4/L7 Kubernetes |
| **NORA OCI Pull-Through Cache** | `https://nora.lab.rm.se` (`http://192.168.77.237:4000`) | Анонимный read (`anonymous_read = true`) | Используется `containerd` на нодах (`/etc/containerd/certs.d/docker.io/hosts.toml`) |
| **Kubernetes API VIP** | `https://192.168.77.232:6443` | `kubernetes-admin` | `secrets/kubeconfig` |
| **Proxmox VE** | `https://192.168.7.5:8006`, `https://192.168.7.6:8006` | `root@pam` / OpenTofu API token | Токен OpenTofu в `secrets/proxmox.env` |
| **SSH на все ВМ (`192.168.77.231..247`)** | `ssh user@192.168.77.<IP>` | `user` | SSH-ключ (`tofu/keys/macbook.pub`), `sudo NOPASSWD: ALL` |

### Быстрый просмотр локальных учётных данных на `mgmt-01`

```bash
# 1. Пароли платформы и персонального админа rm7
cat ~/rm-cloud-platform/secrets/platform_creds.env

# 2. Gitea admin логин/пароль/API токен
cat ~/rm-cloud-platform/secrets/gitea.env

# 3. Keycloak SRE пользователь и OIDC Client Secrets
cat ~/rm-cloud-platform/secrets/oidc.env

# 4. OpenBao Root Token & Unseal Keys
jq '{root_token, unseal_keys_b64}' ~/rm-cloud-platform/secrets/openbao_init.json

# 5. (Legacy) Initial secret ArgoCD (после запуска playbook 06 пароль admin задаётся из platform_creds.env)
KUBECONFIG=~/rm-cloud-platform/secrets/kubeconfig \
  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
```

---

## 2. Пошаговый чеклист полной проверки платформы

### Шаг 1. Базовая диагностика через `labctl` и OpenBao

```bash
# Проверка всех 9 ключевых точек (VIP API, VIP Ingress, CoreDNS, OpenBao, NORA, Gitea, VM, VLogs, Grafana)
labctl health

# Статус OpenBao (должно быть initialized: true, sealed: false)
curl -fsS https://vault.lab.rm.se/v1/sys/health | jq '{initialized, sealed, version}'
```

### Шаг 2. Проверка Kubernetes, Cilium Gateway, Ceph и ArgoCD

```bash
export KUBECONFIG=~/rm-cloud-platform/secrets/kubeconfig

# Ноды (все Ready) и системные поды
kubectl get nodes -o wide
kubectl get gatewayclass cilium
kubectl -n gateway-system get gateway,cert

# ArgoCD GitOps (rm-platform-root и telemetry-api должны быть Synced / Healthy)
kubectl get applications -n argocd

# Rook-Ceph, CSI и CloudNativePG PostgreSQL (3 инстанса) + Valkey
kubectl -n rook-ceph get cephcluster,cephblockpool
kubectl get pvc -A
kubectl get deploy,cluster,pods -n telemetry
```

### Шаг 3. Сквозная проверка API -> PostgreSQL/Valkey -> Tempo/VictoriaLogs/VictoriaMetrics

```bash
# Проверка health/ready (PostgreSQL + Valkey)
curl -fsS https://api.lab.rm.se/healthz
curl -fsS https://api.lab.rm.se/readyz

# Отправка тестового события
curl -fsS -X POST https://api.lab.rm.se/api/v1/events \
  -H "Content-Type: application/json" \
  -d '{"device_id":"verify-01","event_type":"smoke_test","payload":"{\"ok\":true}"}'

# Чтение событий (повторный GET отдаётся через кэш Valkey)
curl -fsS https://api.lab.rm.se/api/v1/events | jq '.[0:3]'

# Проверка логов в VictoriaLogs (через Vector DaemonSet)
labctl logs -q 'event ingested' -limit 3

# Проверка метрик в VictoriaMetrics (через vmagent-k8s)
curl -fsS 'https://vm.lab.rm.se/api/v1/query?query=telemetry_events_ingested_total' | jq '.data.result'

# Проверка распределённых трассировок в Tempo (через OTel Collector)
curl -fsS 'https://tempo.lab.rm.se/api/search?limit=5' | jq '.traces[:2]'
```

### Шаг 4. Нагрузочное тестирование, отказ пода, HAProxy VIP и ручной DR-бэкап

```bash
# 1. Нагрузка k6 (до 30 VUs)
k6 run ~/rm-cloud-platform/rm-sre-toolkit/load-chaos/k6-telemetry-load.js

# 2. Ручной DR-бэкап Velero в Rook-Ceph S3 (без расписаний по дизайну)
labctl backup manual-verify-$(date +%Y%m%d-%H%M)
velero backup get

# 3. Тест отказоустойчивости при удалении 1 реплики telemetry-api
POD=$(kubectl -n telemetry get pods -l app.kubernetes.io/name=telemetry-api -o jsonpath='{.items[0].metadata.name}')
kubectl -n telemetry delete pod "$POD"
kubectl -n telemetry rollout status deploy/telemetry-api --timeout=90s

# 4. Проверка DNS (CoreDNS .236 и делегирование на legacy Unbound .7)
dig +short @192.168.77.236 git.lab.rm.se wiki.lab.rm.se auth.lab.rm.se server5.rm.se

# 5. Проверка внутреннего Wiki-портала и Keycloak
curl -fsSI https://wiki.lab.rm.se/login | head -n 5
curl -fsS https://auth.lab.rm.se/realms/rm-cloud/.well-known/openid-configuration | jq '{issuer, end_session_endpoint}'
python3 ~/rm-cloud-platform/rm-sre-toolkit/tests/test_platform_e2e.py
```

### Шаг 5. Юнит-тесты Go-сервиса и валидация IaC

```bash
cd ~/rm-cloud-platform/rm-telemetry-service && go test -count=1 -race -v ./...
cd ~/rm-cloud-platform/rm-infra-bootstrap/packer && packer validate -syntax-only ubuntu-2404.pkr.hcl
cd ~/rm-cloud-platform/rm-infra-bootstrap/ansible && \
  for f in playbooks/*.yml; do ansible-playbook -i inventory/hosts.yml --syntax-check "$f"; done
```
