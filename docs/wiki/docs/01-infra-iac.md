# 1. Виртуализация и IaC: Proxmox VE, Packer, OpenTofu и Ansible

## Где работает в нашем кластере

- **Гипервизоры:** Proxmox VE `server5` (`192.168.7.5:8006`) и `server6` (`192.168.7.6:8006`) на процессорах Intel Xeon Silver 4216.
- **Золотой образ:** Packer (`rm-infra-bootstrap/packer/ubuntu-2404.pkr.hcl`) собирает шаблон Ubuntu 24.04 с отключённым шумом и установленным `qemu-guest-agent`.
- **Инфраструктура ВМ:** OpenTofu (`tofu/01-core-infra` и `tofu/02-k8s-cluster`) поднимает 12 ВМ (`lb-01..02`, `core-01`, `nora-01`, `git-01`, `obs-01`, `k8s-cp-01..03`, `k8s-w-01..03`) и автоматически генерирует `ansible/inventory/hosts.yml`.
- **Конфигурация ОС и сервисов:** Ansible (`playbooks/01-core-infra.yml` ... `06-oidc-and-gitops-wiring.yml`).

---

## Уровень Новичок (Junior)

- **Что делает:** позволяет не кликать мышкой в веб-интерфейсе 13 раз. Код описывает «сколько CPU/RAM нужно каждой ВМ» и «какие сервисы поставить внутрь».
- **Базовые действия:**
  - Посмотреть статус всех ВМ в Proxmox: `qm list` (по SSH на `server5`/`server6`).
  - Проверить, какие изменения сделает OpenTofu, ничего не ломая:
    ```bash
    source ~/rm-cloud-platform/secrets/proxmox.env
    cd ~/rm-cloud-platform/rm-infra-bootstrap/tofu/02-k8s-cluster
    tofu plan -input=false
    ```
  - Проверить доступность всех ВМ через Ansible: `ansible all -i inventory/hosts.yml -m ping`.
- **Тренажёр:** попробуйте добавить 1 тестовый пакет в роль `common` и прогнать `ansible-playbook ... --check --diff`.

## Уровень Середнячок (Middle)

- **Что важно знать:**
  - **CPU `x86-64-v3` vs `v2`:** современные образы (Mongo/Vector/Ceph/Go с AVX2) требуют минимум `x86-64-v3`. На Xeon Silver 4216 это даёт совместимость и производительность без привязки к точному CPU stepping (`host`).
  - **Почему Proxmox показывает «104% RAM», когда Linux внутри пустой:** если выключен `balloon=0` (`floating=0` в Tofu), Proxmox не видит статистику `virtio-balloon` и показывает весь RSS процесса QEMU (память с дисковым кэшем ОС + накладные расходы KVM). Фикс — выставить `floating = dedicated` (включает телеметрию `virtio-balloon` без урезания памяти ВМ!).
  - **Идемпотентность Ansible:** повторный запуск плейбука при неизменном состоянии должен давать `changed=0` и не перезапускать боевые сервисы.
- **Типовая задача:** поменять `memory_mb` в `02-k8s-cluster/main.tf`, прогнать `tofu apply`, выключить/включить ВМ через `qm shutdown && qm start` (горячий `reboot` изнутри ОС не обновляет параметры QEMU!).

## Уровень Сеньор (Senior)

- **Архитектура и подводные камни:**
  - **Тонкая граница ответственности Tofu vs Ansible:** OpenTofu управляет только жизненным циклом и железом ВМ (`lifecycle { ignore_changes }` на cloud-init ключах, чтобы не пересоздавать живую ВМ при правке SSH-ключа). Всё внутри ОС — строго Ansible и GitOps.
  - **Чистка фонового мусора ОС:** отключение `fwupd`, `ModemManager`, `multipathd`, `udisks2` и `update-notifier` (`check-new-relea`) в Packer + роли `common` убирает паразитные всплески CPU и экономит память на десятках ВМ.
  - **State locking & Blast radius:** разделение `01-core-infra` и `02-k8s-cluster` на два независимых `tfstate` защищает DNS/Vault/Git от случайной ошибки при изменении воркеров Kubernetes.
