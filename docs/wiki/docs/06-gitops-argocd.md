# 6. Непрерывная доставка: GitOps и ArgoCD

## Где работает в нашем кластере

- **ArgoCD (`argocd` namespace, `https://argocd.lab.rm.se`):** забирает манифесты и Helm-чарты из `https://git.lab.rm.se/rm-cloud/rm-k8s-platform.git` и приводит кластер к состоянию, описанному в Git.
- **Паттерн App-of-Apps:** корневое приложение `rm-platform-root` следит за папкой `apps/` и автоматически создаёт дочерние приложения (`telemetry-api`, `rm-wiki` и системные компоненты).

---

## Уровень Новичок (Junior)

- **Зачем нужен ArgoCD:** вместо ручного `kubectl apply -f ...` с ноутбука единственным источником правды становится Git. Удалили ресурс руками — ArgoCD вернёт его обратно (`selfHeal: true`).
- **Как зайти и проверить:**
  - В интерфейсе `https://argocd.lab.rm.se` → кнопка **Log in via Keycloak** (логин `rm7` или `rm-sre`) или локальный `admin`.
  - В CLI: `kubectl get applications -n argocd` (должно быть `Synced` и `Healthy`).

## Уровень Середнячок (Middle)

- **Ключевые практики:**
  - **Helm + ArgoCD:** в `Application` можно передавать values из Git без хранения секретов (секреты инжектируются через OpenBao / External Secrets или создаются до деплоя).
  - **Sync Waves (`argocd.argoproj.io/sync-wave`):** управляют порядком выкатки (например, сначала Namespace и CRDs в волне `-1`, затем БД, затем API в волне `2`).
  - **Drift Detection & Rollback:** в UI ArgoCD сразу виден diff между Git и живым кластером; откат релиза — это обычный `git revert` в репозитории.

## Уровень Сеньор (Senior)

- **Сложные кейсы эксплуатации GitOps:**
  - **Доверие к внутреннему Git/OIDC по HTTPS:** `argocd-repo-server` (для `git.lab.rm.se`) и `argocd-server` (для OIDC `auth.lab.rm.se`) должны получать приватный Root CA через `argocd-tls-certs-cm` и блок `rootCA:` в `argocd-cm`, иначе sync и SSO падают.
  - **OIDC RBAC (`argocd-rbac-cm`):** маппинг групп Keycloak (`g, platform-admins, role:admin` и `g, sre-readonly, role:readonly`) с `scopes: '[groups]'` — при входе через SSO права выдаются автоматически без локальных паролей.
  - **Проблема `Degraded` / зависших финальных удалений:** знание `finalizers: resources-finalizer.argocd.argoproj.io` и отладка конфликтов Helm CRDs (как с Gateway API experimental CRDs для Cilium).
