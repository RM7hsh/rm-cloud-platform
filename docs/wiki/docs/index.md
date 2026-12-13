# RM Cloud Platform (`lab.rm.se`) — Внутренняя Wiki и курс

Эта база знаний описывает **каждый сервис**, который крутится в нашем кластере, как он настроен, куда заходить, и главное — **полную лестницу развития по каждой технологии от Новичка до Сеньора**, чтобы понять, как устроена эксплуатация и интересно ли вам развиваться в конкретном направлении.

---

## Быстрая карта входов и DNS

- **Основной DNS платформы:** `192.168.77.236` (`core-01`, CoreDNS для `*.lab.rm.se` и `*.rm.se`, форвард наружу `8.8.8.8 / 1.1.1.1`).
- **VIP Ingress (HTTPS):** `192.168.77.235` (Keepalived VRRP на `lb-01` / `lb-02`).
- **VIP Kubernetes API:** `192.168.77.232:6443`.
- **Управляющая ВМ:** `mgmt-01` (`ssh user@192.168.77.231`), секреты лежат в `~/rm-cloud-platform/secrets/`.

| Сервис | Адрес | Логин админа | Единый вход (SSO) |
|---|---|---|---|
| **Wiki (эта документация)** | `https://wiki.lab.rm.se` | — | Открыт внутри сети |
| **Keycloak (SSO)** | `https://auth.lab.rm.se` | `admin` или `rm7` | Мастер-панель управления аккаунтами |
| **ArgoCD (GitOps)** | `https://argocd.lab.rm.se` | `admin` | **Log in via Keycloak** (`rm7` / `rm-sre`) |
| **Grafana** | `https://grafana.lab.rm.se` | `admin` или `rm7` | **Sign in with Keycloak** (`rm7` / `rm-sre`) |
| **Gitea (Git & Registry)** | `https://git.lab.rm.se` | `rm-admin` или `rm7` | **Sign in with Keycloak** (`rm7` / `rm-sre`) |
| **OpenBao (Vault/CA)** | `https://vault.lab.rm.se` | Root Token | `secrets/openbao_init.json` |
| **VictoriaMetrics / Logs / Alerts** | `https://vm.lab.rm.se`, `https://vlogs.lab.rm.se`, `https://alertmanager.lab.rm.se` | — | Внутренний доступ |
| **Hubble / Tempo / NORA** | `https://hubble.lab.rm.se`, `https://tempo.lab.rm.se`, `https://nora.lab.rm.se` | — | Внутренний доступ |
| **Telemetry API** | `https://api.lab.rm.se` | — | `/healthz`, `/readyz`, `/metrics`, `/api/v1/events` |

> Саморегистрация пользователей отключена в Keycloak, Gitea и Grafana: новых пользователей заводят только администраторы (`admin` / `rm7`).

---

## Быстрая проверка здоровья кластера с `mgmt-01`

```bash
export KUBECONFIG=~/rm-cloud-platform/secrets/kubeconfig
labctl health
kubectl get nodes -o wide
kubectl get applications -n argocd
kubectl -n rook-ceph get cephcluster
```

---

## Как пользоваться разделами курса

В каждом разделе меню слева разобран конкретный стек:

1. **Что это и где у нас работает** — роль в кластере, узлы, порты, конфиги.
2. **Новичок (Junior)** — базовые понятия, как смотреть статус и ничего не сломать.
3. **Середнячок (Middle)** — уверенное администрирование, бэкапы, интеграция с остальной платформой и диагностика сбоев.
4. **Сеньор (Senior)** — архитектура под капотом, лимиты, тонкий тюнинг, сложные аварии и компромиссы.
