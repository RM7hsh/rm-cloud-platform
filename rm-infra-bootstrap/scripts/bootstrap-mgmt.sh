#!/usr/bin/env bash
set -euo pipefail

# Bootstrap script executed ON mgmt-01.lab.rm.se (Ubuntu 24.04)
# Uses local apt-cacher-ng at 192.168.77.61:3142 and Yandex Terraform mirror.

export DEBIAN_FRONTEND=noninteractive

echo "==> [1/6] Configuring apt-cacher-ng proxy (if reachable) & Yandex mirror..."
if nc -z -w 2 192.168.77.61 3142 2>/dev/null; then
  echo 'Acquire::http::Proxy "http://192.168.77.61:3142";' | sudo tee /etc/apt/apt.conf.d/02proxy >/dev/null
  echo 'Acquire::https::Proxy "DIRECT";' | sudo tee -a /etc/apt/apt.conf.d/02proxy >/dev/null
else
  echo "apt-cacher-ng (192.168.77.61:3142) unreachable, using direct mirror.yandex.ru"
  sudo rm -f /etc/apt/apt.conf.d/02proxy
fi
sudo sed -i 's|http://archive.ubuntu.com/ubuntu|http://mirror.yandex.ru/ubuntu|g; s|http://security.ubuntu.com/ubuntu|http://mirror.yandex.ru/ubuntu|g' /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true

# Wait for initial cloud-init apt lock and disable unattended-upgrades
sudo systemctl stop unattended-upgrades apt-daily.timer apt-daily-upgrade.timer 2>/dev/null || true
sudo systemctl disable unattended-upgrades apt-daily.timer apt-daily-upgrade.timer 2>/dev/null || true
echo "Waiting for any running cloud-init/apt process to release locks..."
while sudo fuser /var/lib/apt/lists/lock /var/lib/dpkg/lock /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
  sleep 3
done
sudo apt-get -o DPkg::Lock::Timeout=120 update -y
sudo apt-get -o DPkg::Lock::Timeout=120 install -y \
  curl wget git jq unzip tar xz-utils ca-certificates gnupg lsb-release \
  python3 python3-pip python3-venv python3-kubernetes python3-yaml \
  sshpass rsync make age apt-transport-https

echo "==> [2/6] Configuring SSH key & .terraformrc on mgmt-01..."
mkdir -p ~/.ssh ~/.terraform.d
chmod 700 ~/.ssh
if [ ! -f ~/.ssh/id_ed25519 ]; then
  ssh-keygen -t ed25519 -N "" -C "user@mgmt-01.lab.rm.se" -f ~/.ssh/id_ed25519
fi

cat > ~/.terraformrc <<'EOF'
provider_installation {
  network_mirror {
    url     = "https://terraform-mirror.yandexcloud.net/"
    include = ["registry.opentofu.org/*/*", "registry.terraform.io/*/*"]
  }
  direct {
    exclude = ["registry.opentofu.org/*/*", "registry.terraform.io/*/*"]
  }
}
EOF

echo "==> [3/6] Installing Ansible, OpenTofu, Packer..."
# Ansible via pipx / apt
sudo apt-get -o DPkg::Lock::Timeout=120 install -y ansible ansible-lint || sudo pip3 install --break-system-packages ansible ansible-lint

# OpenTofu (latest stable 1.x)
if ! command -v tofu >/dev/null 2>&1; then
  TOFU_VER=$(curl -fsSL https://api.github.com/repos/opentofu/opentofu/releases/latest | jq -r '.tag_name' | sed 's/^v//')
  curl -fsSL -o /tmp/tofu.tar.gz "https://github.com/opentofu/opentofu/releases/download/v${TOFU_VER}/tofu_${TOFU_VER}_linux_amd64.tar.gz"
  sudo tar -C /usr/local/bin -xzf /tmp/tofu.tar.gz tofu
  rm -f /tmp/tofu.tar.gz
fi

# Packer (via Yandex Cloud HashiCorp mirror)
if ! command -v packer >/dev/null 2>&1; then
  PACKER_VER="1.11.2"
  curl -fsSL -o /tmp/packer.zip "https://hashicorp-releases.yandexcloud.net/packer/${PACKER_VER}/packer_${PACKER_VER}_linux_amd64.zip"
  sudo unzip -oq /tmp/packer.zip -d /usr/local/bin/
  rm -f /tmp/packer.zip
fi

echo "==> [4/6] Installing Kubernetes CLIs (kubectl, helm, cilium, velero)..."
if ! command -v kubectl >/dev/null 2>&1; then
  K8S_VER=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
  curl -fsSL -o /tmp/kubectl "https://dl.k8s.io/release/${K8S_VER}/bin/linux/amd64/kubectl"
  sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
  rm -f /tmp/kubectl
fi

if ! command -v helm >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

if ! command -v cilium >/dev/null 2>&1; then
  CILIUM_CLI_VER=$(curl -fsSL https://raw.githubusercontent.com/cilium/cilium-cli/main/stable.txt)
  curl -fsSL -o /tmp/cilium.tar.gz "https://github.com/cilium/cilium-cli/releases/download/${CILIUM_CLI_VER}/cilium-linux-amd64.tar.gz"
  sudo tar -C /usr/local/bin -xzf /tmp/cilium.tar.gz
  rm -f /tmp/cilium.tar.gz
fi

if ! command -v velero >/dev/null 2>&1; then
  VELERO_VER=$(curl -fsSL https://api.github.com/repos/vmware-tanzu/velero/releases/latest | jq -r '.tag_name')
  curl -fsSL -o /tmp/velero.tar.gz "https://github.com/vmware-tanzu/velero/releases/download/${VELERO_VER}/velero-${VELERO_VER}-linux-amd64.tar.gz"
  tar -xzf /tmp/velero.tar.gz -C /tmp
  sudo install -m 0755 "/tmp/velero-${VELERO_VER}-linux-amd64/velero" /usr/local/bin/velero
  rm -rf /tmp/velero.tar.gz "/tmp/velero-${VELERO_VER}-linux-amd64"
fi

echo "==> [5/6] Installing Security & Secrets CLIs (bao, sops, trivy, cosign)..."
if ! command -v bao >/dev/null 2>&1; then
  BAO_DEB_URL=$(curl -fsSL https://api.github.com/repos/openbao/openbao/releases/latest | jq -r '.assets[].browser_download_url' | grep -E 'openbao_.*_linux_amd64\.deb$' | head -n1)
  curl -fsSL -o /tmp/openbao.deb "$BAO_DEB_URL"
  sudo dpkg -i /tmp/openbao.deb
  rm -f /tmp/openbao.deb
fi

if ! command -v sops >/dev/null 2>&1; then
  SOPS_URL=$(curl -fsSL https://api.github.com/repos/getsops/sops/releases/latest | jq -r '.assets[].browser_download_url' | grep -E 'sops-v.*\.linux\.amd64$' | head -n1)
  curl -fsSL -o /tmp/sops "$SOPS_URL"
  sudo install -m 0755 /tmp/sops /usr/local/bin/sops
  rm -f /tmp/sops
fi

if ! command -v trivy >/dev/null 2>&1; then
  TRIVY_URL=$(curl -fsSL https://api.github.com/repos/aquasecurity/trivy/releases/latest | jq -r '.assets[].browser_download_url' | grep -E 'trivy_.*_Linux-64bit\.tar\.gz$' | head -n1)
  curl -fsSL -o /tmp/trivy.tar.gz "$TRIVY_URL"
  sudo tar -C /usr/local/bin -xzf /tmp/trivy.tar.gz trivy
  rm -f /tmp/trivy.tar.gz
fi

if ! command -v cosign >/dev/null 2>&1; then
  COSIGN_URL=$(curl -fsSL https://api.github.com/repos/sigstore/cosign/releases/latest | jq -r '.assets[].browser_download_url' | grep -E 'cosign-linux-amd64$' | head -n1)
  curl -fsSL -o /tmp/cosign "$COSIGN_URL"
  sudo install -m 0755 /tmp/cosign /usr/local/bin/cosign
  rm -f /tmp/cosign
fi

echo "==> [6/6] Installing Go & k6..."
if ! command -v go >/dev/null 2>&1; then
  GO_VER=$(curl -fsSL https://go.dev/VERSION?m=text | head -n1)
  curl -fsSL -o /tmp/go.tar.gz "https://go.dev/dl/${GO_VER}.linux-amd64.tar.gz"
  sudo rm -rf /usr/local/go
  sudo tar -C /usr/local -xzf /tmp/go.tar.gz
  rm -f /tmp/go.tar.gz
  if ! grep -q '/usr/local/go/bin' ~/.bashrc; then
    echo 'export PATH=$PATH:/usr/local/go/bin:~/go/bin' >> ~/.bashrc
  fi
fi

if ! command -v k6 >/dev/null 2>&1; then
  K6_VER=$(curl -fsSL https://api.github.com/repos/grafana/k6/releases/latest | jq -r '.tag_name')
  curl -fsSL -o /tmp/k6.tar.gz "https://github.com/grafana/k6/releases/download/${K6_VER}/k6-${K6_VER}-linux-amd64.tar.gz"
  tar -xzf /tmp/k6.tar.gz -C /tmp
  sudo install -m 0755 "/tmp/k6-${K6_VER}-linux-amd64/k6" /usr/local/bin/k6
  rm -rf /tmp/k6.tar.gz "/tmp/k6-${K6_VER}-linux-amd64"
fi

echo "==> Verification:"
export PATH=$PATH:/usr/local/go/bin
tofu version | head -n1
packer version
ansible --version | head -n1
kubectl version --client
helm version --short
cilium version --client
bao version
sops --version
age --version
go version
trivy --version | head -n1
cosign version 2>&1 | head -n3
k6 version
velero version --client-only
