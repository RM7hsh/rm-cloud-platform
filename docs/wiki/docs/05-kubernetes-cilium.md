# 5. Кластер и сеть ядра: Kubernetes, Cilium eBPF, Kyverno и Tetragon

## Где работает в нашем кластере

- **Kubernetes HA (`kubeadm`):** 3 Control Plane (`k8s-cp-01..03`, VIP API `192.168.77.232:6443`) + 3 Workers (`k8s-w-01..03`).
- **Cilium eBPF (`kube-system`):** CNI + полная замена `kube-proxy` + **Gateway API** (`rm-gateway` на L2 LoadBalancer VIP `192.168.77.190`) + **Hubble UI** (`https://hubble.lab.rm.se`).
- **Kyverno:** Policy-as-Code admission controller (блокирует опасные поды и небезопасные образы до запуска).
- **Tetragon:** eBPF runtime security (видит системные вызовы ядра, запуск бинарников и сетевые коннекты из подов в реальном времени).

---

## Уровень Новичок (Junior)

- **Что делает Kubernetes:** распределяет контейнеры по серверам и сам перезапускает их при сбое ноды или процесса.
- **Основные команды:**
  ```bash
  kubectl get nodes -o wide
  kubectl get pods -A
  kubectl -n telemetry logs deploy/telemetry-api --tail=50
  kubectl -n telemetry describe pod <pod-name>
  ```
- **Hubble UI (`https://hubble.lab.rm.se`):** живая карта того, какой под с каким подом разговаривает и где отбрасываются пакеты.

## Уровень Середнячок (Middle)

- **Понимание сети и политик:**
  - **Gateway API вместо Ingress:** современный стандарт K8s (`GatewayClass` -> `Gateway` -> `HTTPRoute`). Позволяет разделять зоны ответственности: админ держит `Gateway` + TLS в `gateway-system`, а команды разработчиков создают свои `HTTPRoute` в своих namespace.
  - **Пробы здоровья и ресурсы:** всегда настраивайте `readinessProbe`, `livenessProbe`, `requests` и `limits`. Если `kube-apiserver` на CP-узлах съедает 1.7 ГБ RAM, контрол-плейну нужно минимум 6 ГБ RAM.
  - **Остановка CP-нод:** если временно погасить control plane, **уже запущенные на воркерах поды продолжат работать**, но перестанут обновляться сервисы, не пройдут деплои, скейлинг и монтирование новых томов Ceph CSI.

## Уровень Сеньор (Senior)

- **eBPF, кворум и безопасность ядра:**
  - **Почему Cilium без `kube-proxy` быстрее `iptables`:** при тысячах сервисов цепочки `iptables` деградируют линейно ($O(N)$), а eBPF hash-maps делают маршрутизацию за константное время ($O(1)$) прямо на уровне сокета ядра.
  - **Кворум `etcd`:** для 3-х control-plane нод допустим отказ **только 1 ноды** ($N/2 + 1 = 2$). При падении 2-х CP-нод кластер уходит в read-only до восстановления кворума.
  - **Kyverno vs Tetragon (Shift-Left vs Runtime):** Kyverno не пускает `privileged: true` или запрещённый реестр на уровне API Server, а Tetragon через eBPF kprobes ловит атаку уже в запущенном контейнере (например, чтение `/etc/shadow` или shell spawn).
