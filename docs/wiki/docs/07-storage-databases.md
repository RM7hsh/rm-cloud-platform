# 7. Хранилище и базы данных: Rook-Ceph, CloudNativePG, Valkey и Velero

## Где работает в нашем кластере

- **Rook-Ceph (`rook-ceph` namespace):** распределённое хранилище на базе 3-х дисков `scsi1` (по 120 ГБ на каждом воркере `k8s-w-01..03`). Отдаёт:
  - блочные тома `StorageClass/rook-ceph-block` (RBD, для PostgreSQL и Valkey),
  - объектное хранилище **S3 RGW** (`https://s3.lab.rm.se`, для бэкапов Velero и трейсов Tempo).
- **CloudNativePG (`telemetry` namespace, кластер `telemetry-pg`):** 3 реплики HA PostgreSQL (1 Primary + 2 Sync/Async Standby) поверх `rook-ceph-block`.
- **Valkey (`telemetry` namespace):** открытый форк Redis для быстрого кэширования API.
- **Velero (`velero` namespace):** резервное копирование и восстановление Kubernetes-ресурсов + снимков PV в бакет S3 Rook-Ceph.

---

## Уровень Новичок (Junior)

- **Почему в кластере нужен Ceph:** если под с базой данных упал на воркере `k8s-w-01`, Kubernetes перенесёт его на `k8s-w-02`, и диск «переедет» за подом по сети без потери данных.
- **Базовые команды:**
  ```bash
  kubectl -n rook-ceph get cephcluster
  kubectl get pvc -A
  kubectl -n telemetry get cluster   # статус CloudNativePG (должно быть 3/3 Healthy)
  velero backup get
  ```

## Уровень Середнячок (Middle)

- **Управление и DR:**
  - **Создание ручного бэкапа и проверка восстановления:**
    ```bash
    labctl backup manual-check-01
    velero backup describe manual-check-01 --details
    ```
  - **CloudNativePG vs обычный StatefulSet:** оператор CNPG сам управляет переключением Primary при отказе (failover), создаёт два сервиса `telemetry-pg-rw` (запись) и `telemetry-pg-ro` (чтение с реплик) и ротирует сертификаты.
  - **CSI и CPU-требования:** современные образы Ceph (`v19+`) и CSI-драйверов используют инструкции `AVX2` (`x86-64-v3`) — на старых эмуляциях CPU `v2` поды падают или работают с ошибками.

## Уровень Сеньор (Senior)

- **Подводные камни дисков и распределённых систем:**
  - **Ceph `HEALTH_WARN` и slow ops:** на HDD/SAS дисках при высокой записи (например, нагрузочный тест `k6`) растут задержки (`slow ops`), что поднимает `p95` latency в PostgreSQL. Лечится выделением NVMe под WAL/DB OSD, отдельными пулами IOPS и контролем глубины очередей.
  - **Провал одновременного рестарта всех OSD:** в Ceph с `size=3, min_size=2` остановка 1 воркера штатна, остановка сразу 2-х замораживает запись на все PVC до возвращения кворума placement groups (`PGs`).
  - **CSI ServiceAccount и RBAC в Rook:** при деплое через Helm/Kustomize важно строгое совпадение `csiServiceAccountPrefix` и секретов в `StorageClass`, иначе `PVC` застревают в состоянии `Pending`.
