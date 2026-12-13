#!/usr/bin/env python3
import json
import os
import re
import urllib.error
import urllib.request
import html

WIKI_URL = os.environ.get("WIKI_URL", "http://192.168.77.240:8080")
TOKEN_ID = os.environ["BOOKSTACK_TOKEN_ID"]
TOKEN_SECRET = os.environ["BOOKSTACK_TOKEN_SECRET"]
AUTH = f"Token {TOKEN_ID}:{TOKEN_SECRET}"
DOCS_ROOT = os.environ.get("DOCS_ROOT", "/home/user/rm-cloud-platform/docs")


def api(method, path, payload=None):
    url = f"{WIKI_URL}/api{path}"
    data = json.dumps(payload).encode() if payload is not None else None
    headers = {"Authorization": AUTH, "Content-Type": "application/json", "Accept": "application/json"}
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        raise RuntimeError(f"HTTP {e.code} {method} {path}: {body}")


def md_to_simple_html(md_text):
    """Wrap markdown cleanly or use BookStack native markdown field when available."""
    return md_text


def ensure_book(name, description, slug_hint=""):
    books = api("GET", "/books?count=100").get("data", [])
    for b in books:
        if b["name"] == name:
            return b["id"]
    created = api("POST", "/books", {"name": name, "description": description})
    return created["id"]


def ensure_shelf(name, description, book_ids):
    shelves = api("GET", "/shelves?count=100").get("data", [])
    for s in shelves:
        if s["name"] == name:
            api("PUT", f"/shelves/{s['id']}", {"name": name, "description": description, "books": book_ids})
            return s["id"]
    created = api("POST", "/shelves", {"name": name, "description": description, "books": book_ids})
    return created["id"]


def upsert_page(book_id, name, markdown_content):
    book = api("GET", f"/books/{book_id}")
    for item in book.get("contents", []):
        if item.get("type") == "page" and item.get("name") == name:
            api("PUT", f"/pages/{item['id']}", {"name": name, "markdown": markdown_content})
            return item["id"]
    created = api("POST", "/pages", {"book_id": book_id, "name": name, "markdown": markdown_content})
    return created["id"]


def read_file(rel):
    p = os.path.join(DOCS_ROOT, rel)
    if os.path.exists(p):
        with open(p, "r", encoding="utf-8") as f:
            return f.read()
    return ""


def main():
    # Book 1: Platform Architecture & Operations
    b1 = ensure_book("RM Cloud Platform — Архитектура и Эксплуатация", "Полная документация стенда lab.rm.se: Proxmox, сеть, доступы, проверка и аварийные runbooks.")
    upsert_page(b1, "Главная: Обзор, URL, Пароли и DNS", read_file("wiki/docs/index.md"))
    upsert_page(b1, "Чеклист эксплуатации и проверки платформы", read_file("OPERATIONS_AND_VERIFICATION.md"))
    for rb, title in [
        ("runbooks/instance-down.md", "Runbook: InstanceDown"),
        ("runbooks/disk-exhaustion.md", "Runbook: DiskFillingUpFast"),
        ("runbooks/haproxy-backend.md", "Runbook: HAProxyBackendDown"),
    ]:
        txt = read_file(rb)
        if txt:
            upsert_page(b1, title, txt)

    # Book 2: Infrastructure, Network, PKI & Security (Junior -> Senior)
    b2 = ensure_book("Курс 1: Инфраструктура, Сеть и Безопасность", "Packer, OpenTofu, Ansible, CoreDNS, HAProxy, Keepalived, OpenBao PKI, cert-manager, Keycloak SSO.")
    for rel, title in [
        ("wiki/docs/01-infra-iac.md", "1. Proxmox, Packer, OpenTofu, Ansible"),
        ("wiki/docs/02-network-dns-edge.md", "2. CoreDNS, HAProxy и Keepalived (включая HTTP/2 coalescing)"),
        ("wiki/docs/03-security-pki-sso.md", "3. OpenBao PKI, cert-manager и Keycloak SSO"),
    ]:
        upsert_page(b2, title, read_file(rel))

    # Book 3: CI/CD, Kubernetes, GitOps & Storage
    b3 = ensure_book("Курс 2: CI/CD, Kubernetes, GitOps и Хранилища", "Gitea, NORA Proxy Cache, ci-pipelines, Cilium eBPF, Kyverno, Tetragon, ArgoCD, Rook-Ceph, CloudNativePG, Valkey, Velero.")
    for rel, title in [
        ("wiki/docs/04-cicd-registry.md", "4. Gitea, NORA Cache и CI/CD"),
        ("wiki/docs/05-kubernetes-cilium.md", "5. Kubernetes, Cilium eBPF, Kyverno и Tetragon"),
        ("wiki/docs/06-gitops-argocd.md", "6. GitOps и ArgoCD"),
        ("wiki/docs/07-storage-databases.md", "7. Rook-Ceph, CloudNativePG, Valkey и Velero"),
    ]:
        upsert_page(b3, title, read_file(rel))

    # Book 4: Observability, Dashboards, Logs & Next Labs
    b4 = ensure_book("Курс 3: Наблюдаемость, Дашборды, Логи и Роли", "VictoriaMetrics, VictoriaLogs, Grafana (CPU, Memory, cAdvisor, HAProxy HTTP 4xx/5xx), Tempo, DevSecOps CI/CD и матрица RBAC.")
    for rel, title in [
        ("wiki/docs/08-observability-sre.md", "8. Мониторинг, логи, трейсы и SRE (Go/k6)"),
        ("wiki/docs/09-next-labs.md", "9. Дорожная карта и следующие лабораторки"),
        ("wiki/docs/11-devsecops-scaling-ca.md", "11. DevSecOps CI/CD, Root CA (ca.lab.rm.se), cAdvisor и Масштабирование"),
    ]:
        upsert_page(b4, title, read_file(rel))

    logs_dash_md = """# Разбор дашбордов Grafana, ошибок в логах и матрицы ролей

## 1. Почему в дашборде раньше были пустые графики и ошибки в логах
1. **Панель `Telemetry API 5xx Error Ratio` (`rm-cloud-overview`):** при нулевом числе `5xx` выражение `rate(telemetry_http_requests_total{status=~"5.."}[...])` возвращало пустой вектор вместо `0`. Добавлен fallback `or vector(0)`.
2. **Таргеты `vmagent`:** на `mgmt-01` (`192.168.77.231:9100`) не стоял `prometheus-node-exporter`, а OpenBao (`:8200/v1/sys/metrics`) возвращал `403` без `listener.tcp.telemetry.unauthenticated_metrics_access = true`. Оба таргета исправлены.
3. **Шум в VictoriaLogs:**
   - **Tetragon `process_exec` / `process_exit`:** перехватывает каждый вызов readiness-пробы `rook-ceph-rgw`, в тексте bash-скрипта которой содержатся слова `error`, `FAIL`, `503` — это не ошибка, а код пробы. В запросах Grafana добавлен фильтр `-process_exec -process_exit`.
   - **Rook-Ceph CSI `Failed to watch *v1.VolumeSnapshotClass / VolumeSnapshotContent`:** отсутствовали CRD `snapshot.storage.k8s.io/v1`. CRD установлены в кластер.
   - **HAProxy `core_https_fe/<NOSRV> 503`:** браузер при HTTP/2 переиспользовал открытый TLS-сокет `grafana.lab.rm.se` для `auth.lab.rm.se` / `argocd.lab.rm.se`. Добавлен `default_backend be_k8s_gateway` с `sni var(txn.target_host)` и `check-sni`.

## 2. Новые дашборды Grafana
- **`RM Cloud Platform — Memory & Host Resources` (`rm-cloud-memory`):** общая и по-хостовая утилизация RAM (%), байты Active/Cache/Slab/Buffers, CPU + Load1 и сводная таблица всех 14 ВМ.
- **`RM Cloud Platform — HAProxy Edge & HTTP Traffic` (`rm-cloud-haproxy`):** зеркальный график Frontend (+) / Backend (-), разбивка `http_response` (`1xx/2xx/3xx/4xx/5xx`), `http_4xx_errors`, `http_5xx_errors`, время ответа бэкендов и трафик Go Telemetry API.

## 3. Матрица организаций, ролей и ограничений (RBAC)
| Уровень / Группа | Keycloak группа | Gitea организации и права | ArgoCD | Grafana | Wiki (BookStack) |
|---|---|---|---|---|---|
| **Инженеры (`rm-eng`, `rm7`, `rm-sre`)** | `engineers` / `platform-admins` | Владельцы `platform-ops`, `ci-pipelines`, `app-dev`, `juniors-sandbox` | `role:admin` | `Admin` | `Admin` / `Engineers` (полный доступ) |
| **Разработчики (`rm-dev`)** | `developers` | `app-dev`: Write через PR (`main` защищена от direct push); `ci-pipelines`: Read-only | `role:developer` (view + sync `telemetry-api`) | `Editor` | `Developers` (правка рабочих книг, без системных настроек) |
| **Младшие специалисты (`rm-jr`)** | `juniors` | `juniors-sandbox`: Write в учебные репо; `app-dev` и `ci-pipelines`: Read-only; нет доступа к `platform-ops` | `role:readonly` | `Viewer` | `Junior Specialists` (чтение всех книг, правка только в песочнице) |
"""
    upsert_page(b4, "10. Разбор ошибок логов, новые дашборды и матрица RBAC", logs_dash_md)

    b5 = ensure_book("Песочница для младших специалистов (Onboarding)", "Учебное пространство для Junior-специалистов: черновики, отчёты по лабораторным и первые PR.")
    upsert_page(b5, "Как работать в песочнице", "# Добро пожаловать в Песочницу!\n\nЗдесь младшие специалисты (`rm-jr`) могут создавать и редактировать учебные заметки, изучать курсы 1–3 и тренироваться с PR в репозитории `juniors-sandbox/training-labs`.\n\n- Прямой push в `main` репозиториев `app-dev` запрещён (только через Pull Request).\n- Доступ к `platform-ops` и секретам ограничен уровнем Engineers.")

    ensure_shelf("Полка 1: Платформа и Архитектура RM Cloud", "Главная документация, чеклисты проверки и аварийные регламенты.", [b1])
    ensure_shelf("Полка 2: Обучение от Новичка до Сеньора", "Структурированные курсы по всем слоям платформы lab.rm.se.", [b2, b3, b4])
    ensure_shelf("Полка 3: Onboarding & Песочница Junior", "Практические задания и рабочая зона для младших специалистов.", [b5])
    print("BOOKSTACK_SEED_OK")


if __name__ == "__main__":
    main()
