# RM Cloud Platform — Enterprise DevSecOps Gitea Actions Runner Image
# Target registry: git.lab.rm.se/ci-pipelines/devsecops-runner:1.0.0
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG APT_PROXY=""
ARG NORA_HOST="http://192.168.77.237:4000"
ARG NODE_VERSION=v22.22.2
ARG GO_VERSION=1.27.5
ARG HELM_VERSION=v3.22.1
ARG KUBECTL_VERSION=v1.37.4
ARG TOFU_VERSION=1.13.11
ARG TRIVY_VERSION=0.77.0
ARG GITLEAKS_VERSION=8.30.1
ARG GOSEC_VERSION=2.30.0
ARG SYFT_VERSION=1.57.2
ARG COSIGN_VERSION=v3.1.6
ARG KO_VERSION=0.19.1
ARG HADOLINT_VERSION=v2.16.1
ARG YQ_VERSION=v4.55.1
ARG CRANE_VERSION=0.22.1

RUN if [ -n "${APT_PROXY}" ]; then \
      echo "Acquire::http::Proxy \"${APT_PROXY}\"; Acquire::https::Proxy \"${APT_PROXY}\";" > /etc/apt/apt.conf.d/02proxy; \
    fi \
    && apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    wget \
    git \
    jq \
    unzip \
    xz-utils \
    gnupg \
    openssh-client \
    python3 \
    python3-pip \
    python3-venv \
    build-essential \
    && rm -rf /var/lib/apt/lists/* /etc/apt/apt.conf.d/02proxy

# Trust RM Cloud internal Root CA across OpenSSL, Node.js, Python, Go, and container registries
COPY rm-cloud-root-ca.crt /usr/local/share/ca-certificates/rm-cloud-root-ca.crt
RUN update-ca-certificates

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt \
    GOPROXY="${NORA_HOST}/go,direct" \
    PIP_INDEX_URL="${NORA_HOST}/simple/" \
    PIP_TRUSTED_HOST="192.168.77.237" \
    NPM_CONFIG_REGISTRY="${NORA_HOST}/npm" \
    GOPATH=/go \
    GOMODCACHE=/go/pkg/mod \
    GOCACHE=/tmp/gocache \
    PATH="/usr/local/go/bin:/go/bin:/opt/ansible-venv/bin:${PATH}"

# Node.js 20 LTS (required for Gitea/GitHub JS Actions like actions/checkout, setup-go)
RUN curl -fsSL "https://nodejs.org/dist/${NODE_VERSION}/node-${NODE_VERSION}-linux-x64.tar.xz" \
    | tar -xJ --strip-components=1 -C /usr/local \
    && mkdir -p /tmp/npm-new \
    && npm install --prefix /tmp/npm-new --no-audit --no-fund --no-save npm@latest \
    && rm -rf /usr/local/lib/node_modules/npm \
    && mv /tmp/npm-new/node_modules/npm /usr/local/lib/node_modules/npm \
    && rm -rf /tmp/npm-new /root/.npm

# Go toolchain + govulncheck
RUN curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz" \
    | tar -xz -C /usr/local \
    && mkdir -p /go/bin /go/pkg/mod /tmp/gocache \
    && chmod -R 0777 /go /tmp/gocache \
    && go install golang.org/x/vuln/cmd/govulncheck@latest \
    && mv /go/bin/govulncheck /usr/local/bin/govulncheck \
    && rm -rf /go/pkg/mod/* /tmp/gocache/*

# Ansible Core + Ansible Lint (isolated venv, exposed globally on PATH)
RUN python3 -m venv /opt/ansible-venv \
    && /opt/ansible-venv/bin/pip install --no-cache-dir --upgrade pip \
    && /opt/ansible-venv/bin/pip install --no-cache-dir ansible-core ansible-lint jmespath pyyaml

# Kubernetes, Helm, OpenTofu, yq, crane
RUN curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" -o /usr/local/bin/kubectl \
    && chmod +x /usr/local/bin/kubectl \
    && curl -fsSL "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" \
       | tar -xz -O linux-amd64/helm > /usr/local/bin/helm && chmod +x /usr/local/bin/helm \
    && curl -fsSL "https://github.com/opentofu/opentofu/releases/download/v${TOFU_VERSION}/tofu_${TOFU_VERSION}_linux_amd64.tar.gz" \
       | tar -xz -C /usr/local/bin tofu \
    && curl -fsSL "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64" -o /usr/local/bin/yq \
    && chmod +x /usr/local/bin/yq \
    && curl -fsSL "https://github.com/google/go-containerregistry/releases/download/v${CRANE_VERSION}/go-containerregistry_Linux_x86_64.tar.gz" \
       | tar -xz -C /usr/local/bin crane

# DevSecOps Toolchain: Gitleaks, Gosec, Hadolint, Trivy, Syft, Cosign, Ko
RUN go install "github.com/zricethezav/gitleaks/v8@v${GITLEAKS_VERSION}" \
    && mv /go/bin/gitleaks /usr/local/bin/gitleaks \
    && rm -rf /go/pkg/mod/* /tmp/gocache/* \
    && curl -fsSL "https://github.com/securego/gosec/releases/download/v${GOSEC_VERSION}/gosec_${GOSEC_VERSION}_linux_amd64.tar.gz" \
       | tar -xz -C /usr/local/bin gosec \
    && curl -fsSL "https://github.com/hadolint/hadolint/releases/download/${HADOLINT_VERSION}/hadolint-linux-x86_64" -o /usr/local/bin/hadolint \
       && chmod +x /usr/local/bin/hadolint \
    && curl -fsSL "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz" \
       | tar -xz -C /usr/local/bin trivy \
    && curl -fsSL "https://github.com/anchore/syft/releases/download/v${SYFT_VERSION}/syft_${SYFT_VERSION}_linux_amd64.tar.gz" \
       | tar -xz -C /usr/local/bin syft \
    && curl -fsSL "https://github.com/sigstore/cosign/releases/download/${COSIGN_VERSION}/cosign-linux-amd64" -o /usr/local/bin/cosign \
       && chmod +x /usr/local/bin/cosign \
    && curl -fsSL "https://github.com/ko-build/ko/releases/download/v${KO_VERSION}/ko_${KO_VERSION}_Linux_x86_64.tar.gz" \
       | tar -xz -C /usr/local/bin ko

RUN git --version && node --version && go version && helm version --short \
    && tofu version && ansible --version | head -n1 \
    && gitleaks version && gosec --version && govulncheck -version || true \
    && trivy --version && syft version && cosign version && ko version && hadolint --version

WORKDIR /workspace
