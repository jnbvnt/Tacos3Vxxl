#!/usr/bin/env bash
# Installs a single-node K3s cluster and helm.
# Usage: ./scripts/install-k3s.sh   (asks for sudo)
set -euo pipefail

K3S_VERSION="v1.37.3+k3s1"
HELM_VERSION="v4.3.3"

cd "$(dirname "$0")/.."

# 1. Traefik config. K3s applies every file in this folder at startup.
sudo mkdir -p /var/lib/rancher/k3s/server/manifests
sudo cp platform/traefik-config.yaml /var/lib/rancher/k3s/server/manifests/

# 2. K3s system images (CoreDNS, Traefik...) from GitHub, not Docker Hub.
#    Avoids the Docker Hub rate limit (429). K3s imports this folder at startup.
sudo mkdir -p /var/lib/rancher/k3s/agent/images
sudo curl -fL -o /var/lib/rancher/k3s/agent/images/k3s-airgap-images-amd64.tar.zst \
  "https://github.com/k3s-io/k3s/releases/download/${K3S_VERSION/+/%2B}/k3s-airgap-images-amd64.tar.zst"

# 3. K3s. servicelb is disabled so that K3s does not take ports 80/443.
curl -sfL https://get.k3s.io \
  | INSTALL_K3S_VERSION="$K3S_VERSION" sh -s - server --disable=servicelb

# 4. kubeconfig for the current user.
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown "$(id -u):$(id -g)" ~/.kube/config
chmod 600 ~/.kube/config
# The K3s kubectl reads /etc/rancher/k3s/k3s.yaml (root only) when KUBECONFIG is not set.
export KUBECONFIG="$HOME/.kube/config"

# 5. helm
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4 \
  | bash -s -- --version "$HELM_VERSION"

# 6. Wait for the node.
kubectl wait --for=condition=Ready node --all --timeout=120s
kubectl get nodes
echo "K3s is ready."
echo "Add this line to your ~/.zshrc: export KUBECONFIG=\$HOME/.kube/config"
