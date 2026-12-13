# 4. Код, реестр пакетов и сборки: Gitea, NORA Cache и CI/CD

## Где работает в нашем кластере

- **Gitea (`git-01`, `192.168.77.238:3000`, `https://git.lab.rm.se`):** корпоративный Git-сервер + приватный Container Registry (`git.lab.rm.se/rm-cloud/...`) + система сборок Gitea Actions. База данных — локальный PostgreSQL, саморегистрация отключена (`DISABLE_REGISTRATION = true`), работает вход через Keycloak.
- **NORA (`nora-01`, `192.168.77.237:4000`, `https://nora.lab.rm.se`):** локальный pull-through прокси-кэш для Docker Hub. Подключён ко всем нодам Kubernetes через `/etc/containerd/certs.d/docker.io/hosts.toml`.
- **Gitea Runner (`gitea-runner` namespace в K8s):** выполняет CI-пайплайны внутри кластера.

---

## Уровень Новичок (Junior)

- **Что делает Gitea:** хранит исходники, Docker-образы и запускает проверки при каждом `git push` (аналог GitHub/GitLab внутри своего контура).
- **Что делает NORA:** когда Kubernetes тянет образ с Docker Hub, он сначала спрашивает NORA. Если образ уже скачивали — отдаёт мгновенно по локальной сети без лимитов Docker Hub.
- **Проверка работы:**
  ```bash
  curl -fsS https://git.lab.rm.se/api/v1/version
  curl -fsSI https://nora.lab.rm.se/v2/library/alpine/manifests/latest
  ```

## Уровень Середнячок (Middle)

- **Ежедневные практики CI/CD:**
  - **Containerd Registry Mirrors:** в современном `containerd` (2.x/1.7+) зеркала настраиваются через `config_path = "/etc/containerd/certs.d"` и файл `hosts.toml`, а не старым deprecated блоком в `config.toml`.
  - **Multi-stage Dockerfiles + не-root пользователь:** образ Go-сервиса собирается в `golang` builder-стадии и копируется в минимальный `distroless`/`alpine`, без компилятора и утилит атаки внутри.
  - **Gitea vs GitLab CI:** у нас сейчас Gitea + Gitea Actions (очень лёгкий, ~300 МБ RAM). В крупных компаниях часто стоит GitLab (намного тяжелее — требует 8+ ГБ RAM, но даёт мощные группы/подгруппы, Merge Request approvals, Protected Environments и Auto DevOps).

## Уровень Сеньор (Senior)

- **Сложные сценарии и подводные камни CI/CD:**
  - **Air-Gapped автономность сборок:** стандартные экшены вроде `actions/setup-node` или `actions/setup-go` по умолчанию лезут в интернет на `github.com` / `nodejs.org` — при нестабильной сети раннер падает по `connection reset`. Решение для продакшна — предсобранные кастомные runner-образы со всеми SDK или локальные зеркала экшенов в самой Gitea.
  - **Безопасный путь обновления Gitea:** Gitea нельзя обновлять через минорные версии скачком; перед обновлением снимается дамп PostgreSQL + `/var/lib/gitea`, репетируется на стенде и прогоняется `gitea doctor check --all` / `gitea doctor convert`.
  - **Supply-Chain безопасность:** подпись образов, сканирование уязвимостей (Trivy), запрет `:latest` тегов в продакшн-чартах и разделение прав (разработчик пушит в `feature/*`, менять CI/CD-пайплайны или деплоить в `main` могут только мейнтейнеры).
