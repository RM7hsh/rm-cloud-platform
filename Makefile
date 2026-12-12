.PHONY: help tofu-core tofu-k8s ansible-core ansible-k8s sync-up

SHELL := /usr/bin/env bash
SECRETS_ENV := secrets/proxmox.env

help:
	@echo "RM Cloud Platform Orchestrator (run inside mgmt-01)"
	@echo "  make tofu-core     - Plan & apply Layer 1 Core/Edge VMs (server5 + server6)"
	@echo "  make tofu-k8s      - Plan & apply Layer 2 K8s nodes + generate Ansible inventory"
	@echo "  make ansible-core  - Configure DNS, OpenBao CA, HAProxy/VIP, NORA, Gitea, Observability"
	@echo "  make ansible-k8s   - Bootstrap Kubernetes v1.37 + Cilium v1.20.5"

tofu-core:
	set -a && source $(SECRETS_ENV) && set +a && \
	export TF_VAR_ssh_public_keys="[\"$$(cat rm-infra-bootstrap/tofu/keys/macbook.pub)\",\"$$(cat ~/.ssh/id_ed25519.pub)\"]" && \
	cd rm-infra-bootstrap/tofu/01-core-infra && tofu init -upgrade && tofu apply -parallelism=2 -auto-approve

tofu-k8s:
	set -a && source $(SECRETS_ENV) && set +a && \
	export TF_VAR_ssh_public_keys="[\"$$(cat rm-infra-bootstrap/tofu/keys/macbook.pub)\",\"$$(cat ~/.ssh/id_ed25519.pub)\"]" && \
	cd rm-infra-bootstrap/tofu/02-k8s-cluster && tofu init -upgrade && tofu apply -parallelism=2 -auto-approve

ansible-core:
	cd rm-infra-bootstrap/ansible && ansible-playbook playbooks/01-core-infra.yml && ansible-playbook playbooks/01b-openbao-pki-init.yml

ansible-k8s:
	cd rm-infra-bootstrap/ansible && ansible-playbook playbooks/02-k8s-cluster.yml

ansible-cilium:
	cd rm-infra-bootstrap/ansible && ansible-playbook playbooks/03-cilium-argocd.yml

ansible-platform:
	cd rm-infra-bootstrap/ansible && ansible-playbook playbooks/04-platform-bootstrap.yml && ansible-playbook playbooks/05-keycloak-tempo-velero-runner.yml
