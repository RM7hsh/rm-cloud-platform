# platform-ops / ansible-core-roles

Корпоративный базовый репозиторий Ansible-ролей платформы **RM Cloud**.

## Политика доступа (RBAC)
- **Engineers (`platform-ops/engineers`):** `admin / write` (изменение и релиз ролей через PR)
- **Monitoring / Developers:** **`read-only`** — запрещено изменять базовую логику ролей напрямую.

## Как использовать
Подключайте этот репозиторий как зависимость в `requirements.yml` из репозитория [`monitoring-ops/infra-monitoring`](https://git.lab.rm.se/monitoring-ops/infra-monitoring):

```yaml
roles:
  - name: vmagent_target_sync
    src: git+https://git.lab.rm.se/platform-ops/ansible-core-roles.git
    version: main
```
