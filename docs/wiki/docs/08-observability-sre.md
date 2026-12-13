# 8. Мониторинг, логи, трейсы и SRE: Victoria, Grafana, Tempo, Go и k6

## Где работает в нашем кластере

- **VictoriaMetrics + `vmagent` + `vmalert` + Alertmanager (`obs-01`, `https://vm.lab.rm.se`, `https://alertmanager.lab.rm.se`):** хранение метрик, скрейп узлов (`node_exporter`, `cAdvisor`), HAProxy и K8s, оценка правил алертинга.
- **VictoriaLogs + Vector (`obs-01` + DaemonSet в K8s, `https://vlogs.lab.rm.se`):** сбор, VRL-парсинг и хранение структурированных JSON-логов.
- **Grafana (`obs-01`, `https://grafana.lab.rm.se`):** единая панель графиков, логов (VictoriaLogs datasource) и трассировок (Tempo).
- **OpenTelemetry Collector + Grafana Tempo (`observability` в K8s, `https://tempo.lab.rm.se`):** распределённая трассировка HTTP → PostgreSQL/Valkey.
- **Go (`telemetry-api` + CLI `labctl`) и `k6`:** прикладной сервис телеметрии, SRE CLI-инструмент и нагрузочное/хаос-тестирование.

---

## Уровень Новичок (Junior)

- **Три столпа Observability:**
  1. **Метрики** (VictoriaMetrics) — «сколько % CPU/RAM/ошибок сейчас».
  2. **Логи** (VictoriaLogs) — «что именно пошло не так в конкретном запросе».
  3. **Трейсы** (Tempo) — «на каком шаге (Valkey, SQL или API) запрос тормозил 400 мс».
- **Быстрые проверки:**
  ```bash
  labctl health
  labctl logs -q "event ingested" -limit 5
  k6 run ~/rm-cloud-platform/rm-sre-toolkit/load-chaos/k6-telemetry-load.js
  ```

## Уровень Середнячок (Middle)

- **Инженерная эксплуатация:**
  - **PromQL и LogsQL:** умение быстро проверить `rate(http_requests_total[5m])` и `histogram_quantile(0.95, ...)` в VictoriaMetrics; поиск по `level:error` в VictoriaLogs.
  - **Dashboards-as-Code и Alertmanager:** дашборды и правила алертов лежат в Git (`observability_core`), а не правятся мышкой без сохранения. На каждый критичный алерт написан runbook в `docs/runbooks/`.
  - **Нагрузка и Chaos (`k6` + pod-kill):** проверяем не просто «открылся ли сайт», а поведение `p95` задержки и отсутствие потерянных запросов (`/readyz` 200 OK) при убийстве пода.

## Уровень Сеньор (Senior)

- **Оптимизация, бюджет ошибок и диагностика ОС:**
  - **Тюнинг памяти коллекторов и экспортеров:** например, жесткий контроль `mem_limit` и отключение лишних cgroup-метрик ядра для предотвращения OOM-Killer на перегруженных узлах.
  - **Корреляция Signals (`trace_id`):** проброс `trace_id` из OpenTelemetry в JSON-логи Go-сервиса позволяет в Grafana прыгать в 1 клик из тормозящего SQL-спана в Tempo прямо к строке лога в VictoriaLogs и метрике диска Ceph.
  - **USE-метод для Linux (Utilization, Saturation, Errors):** разбор разницы между «ядро заняло RAM под `buff/cache`» (безопасно) и реальной деградацией (swap thrashing, OOM score, iowait на `iostat`, переполнение `ListenBacklog` сокетов на `ss`).
