# `rm-k8s-platform` — Layer 2 (GitOps Platform & Add-ons)

Декларативные манифесты платформы Kubernetes `v1.37.3`, синхронизируемые через **ArgoCD** (`App-of-Apps`):

- `bootstrap/` — корневое приложение `root-app.yaml` (`Application/rm-platform-root` следит за каталогом `apps/` в Gitea) и `argocd-values.yaml`.
- `apps/` — декларативные ArgoCD `Application` (включая `telemetry-api.yaml` -> Helm-чарт `rm-telemetry-service/charts/telemetry-api`).
- `platform/cilium-config/` — `CiliumLoadBalancerIPPool` (`192.168.77.190–199`), L2 announcement policy и `Gateway/rm-gateway` (`:443`).
- `platform/cert-manager/` — `ClusterIssuer/openbao-issuer` и wildcard-сертификат `gateway-wildcard-cert.yaml` (`*.lab.rm.se`).
- `platform/rook-ceph/` — `OperatorConfig`, `Driver` (RBD + CephFS), `CephCluster` (3 MON / 3 OSD / 2 MGR / 2 RGW), `StorageClass/rook-ceph-block` (с CSI-секретами) и LoadBalancer `192.168.77.191` для S3 RGW.
- `platform/cnpg/` — CloudNativePG кластер `telemetry-pg` (3 реплики, 20Gi PVC на `rook-ceph-block`) и Valkey cache.
- `platform/kyverno-policies/` — `ValidatingPolicy` (запрет `latest` тегов, обязательные limits) с `failurePolicy: Ignore`.
- `platform/observability-k8s/` — `vmagent-k8s` (`remoteWrite` -> VictoriaMetrics `.239`), `Vector` DaemonSet (с VRL JSON парсером -> VictoriaLogs `.239`), `tempo-httproute.yaml` (`tempo.lab.rm.se`).
- `platform/velero/` — `BackupStorageLocation/default` (`velero-backups` на S3 RGW `192.168.77.191`, только ручной запуск без `Schedule`).
- `platform/gitea-runner/` — Deployment раннера Gitea (`cicd/gitea-runner`).
