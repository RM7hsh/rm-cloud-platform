# monitoring-ops / infra-monitoring

Декларативный репозиторий **Monitoring-as-Code** платформы RM Cloud.
Операторы и разработчики подключают новые хосты и сервисы к **VictoriaMetrics / Grafana** через **Pull Request** без правки Ansible-ролей или перезапуска контейнеров.

## Архитектура разделения ответственности (Enterprise RBAC)
- Базовая логика (`vmagent_target_sync`, `cadvisor_agent`) вынесена в защищённый репозиторий [`platform-ops/ansible-core-roles`](https://git.lab.rm.se/platform-ops/ansible-core-roles), который открыт для разработчиков **только на чтение**.
- Данный репозиторий содержит **только декларативные списки целей (`targets/hosts.yml`, `targets/services.yml`)** и CI/CD-проверку схемы.

## Быстрый старт: добавить новый сервис (5 строк YAML)
Откройте `targets/services.yml`, добавьте блок:
```yaml
  - service: billing-api
    env: prod
    team: fintech
    metrics_path: /metrics
    targets:
      - "10.0.25.41:8080"
```
После PR → автоматических проверок CI (`gitleaks`, schema check, `ansible-lint`) → Merge в `main`, `vmagent` подхватит цель через `file_sd_configs` за ≤ 15 секунд без рестарта.
