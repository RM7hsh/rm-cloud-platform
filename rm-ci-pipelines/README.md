# RM Cloud — Dedicated CI/CD Pipelines Repository (`ci-pipelines/pipelines`)

Централизованный репозиторий переиспользуемых пайплайнов (Reusable Workflows) для платформы `lab.rm.se`.

## Зачем вынесен в отдельный репозиторий
- **Изоляция секретов:** разработчики в `app-dev/*` и младшие специалисты в `juniors-sandbox/*` **не имеют прав** менять логику сборки, сканирования и подписи образов, а секреты (`COSIGN_KEY`, `COSIGN_PASSWORD`, `DEPLOY_TOKEN`) хранятся только на уровне организации `ci-pipelines` / `platform-ops`.
- **Единый стандарт (DRY):** сервисные репозитории содержат лишь тонкий `.gitea/workflows/ci-cd.yaml`, вызывающий `workflow_call` из `ci-pipelines/pipelines`.
- **Автоматический кэш NORA:** все сборки и тесты по умолчанию проксируются через `http://192.168.77.237:4000` (`nora-01`).

## Доступные Workflows
1. `.gitea/workflows/go-service-ci.yaml` — `go test -race`, `go vet`, `helm lint`, сборка Kaniko, скан Trivy и подпись Cosign.
2. `.gitea/workflows/iac-verify-ci.yaml` — проверка синтаксиса OpenTofu, Ansible и JSON-моделей дашбордов Grafana.
3. `.gitea/workflows/e2e-platform-tests.yaml` — сквозной прогон API/OIDC/RBAC/HTTP2 E2E-тестов из `rm-sre-toolkit/tests/`.
