# 3. Безопасность и единый вход: OpenBao PKI, cert-manager и Keycloak SSO

## Где работает в нашем кластере

- **OpenBao (`core-01`, `192.168.77.236:8200`, UI `https://vault.lab.rm.se`):** открытый форк HashiCorp Vault. У нас выступает главным **центром сертификации (PKI Root + Intermediate CA)** и хранилищем секретов.
- **cert-manager (K8s namespace `cert-manager`):** по Kubernetes Auth аутентифицируется в OpenBao и автоматически выпускает wildcard TLS-сертификат `*.lab.rm.se` для Gateway API (`gateway-system/wildcard-lab-rm-se-tls`).
- **Keycloak (`identity` namespace, `https://auth.lab.rm.se`):** единая точка входа (OIDC/OAuth2 IdP). Realm `rm-cloud` управляет входом в **ArgoCD**, **Grafana** и **Gitea**. Саморегистрация отключена.

---

## Уровень Новичок (Junior)

- **Зачем нужен свой CA и SSO:** чтобы не видеть «Соединение не защищено» с кривыми самоподписными сертификатами и не заводить по 10 разных паролей на каждого нового инженера — увольняешь человека в Keycloak, и он теряет доступ сразу ко всему.
- **Как проверить статус:**
  ```bash
  curl -fsS https://vault.lab.rm.se/v1/sys/health | jq '{initialized, sealed, version}'
  kubectl -n gateway-system get certificate
  ```
- **Где заводить пользователей:** в Keycloak (`https://auth.lab.rm.se` → realm `rm-cloud` → Users → добавить в группу `platform-admins` для прав админа или `sre-readonly` только для чтения).

## Уровень Середнячок (Middle)

- **Что обязательно понимать:**
  - **Seal/Unseal в OpenBao:** после перезагрузки `core-01` хранилище запечатано (`sealed: true`), пока не введут порог из 2 из 3 ключей (`secrets/openbao_init.json`). Автовыпуск новых сертификатов до распечатывания не сработает.
  - **OIDC Scopes и маппинг групп:** чтобы ArgoCD и Grafana давали права `Admin`, в Keycloak должен быть создан Client Scope `groups` с `oidc-group-membership-mapper` (`full.path: false`), подключённый к клиентам как Default Scope. Иначе Keycloak вернёт `invalid_scope` при входе!
  - **Доверие корневому CA:** все ноды, `mgmt-01` и контейнеры (`argocd-tls-certs-cm`) должны доверять `rm-cloud-root-ca.crt`, иначе внутренние HTTPS-вызовы (Gitea → Keycloak, ArgoCD → Gitea) упадут с `x509: certificate signed by unknown authority`.

## Уровень Сеньор (Senior)

- **Продвинутая эксплуатация и безопасность:**
  - **Двухуровневый PKI (Root CA → Intermediate CA):** корневой ключ живёт изолированно и имеет длинный TTL, а рабочий Intermediate CA подписывает короткоживущие сертификаты (24h–90d) через `cert-manager` — компрометация рабочего выпускателя позволяет перевыпустить только Intermediate, не меняя Root CA на всех клиентах.
  - **Zero-Trust Auth в K8s:** ServiceAccount `cert-manager` ходит в OpenBao через `TokenReview` JWT без статических токенов в манифестах (`auth/kubernetes/role/cert-manager`).
  - **Разделение прав (`platform-admins` vs `sre-readonly`):** следующая ступень — запретить интерактивные логины локальных админов (оставить как break-glass) и управлять всем RBAC в ArgoCD/Grafana/Gitea через группы Keycloak.
