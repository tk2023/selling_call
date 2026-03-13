#!/bin/bash
set -e

# Configuration
IMAGE_NAME="selling-call"
IMAGE_TAG="${IMAGE_TAG:-latest}"
RELEASE_NAME="${RELEASE_NAME:-selling-call}"
NAMESPACE="${NAMESPACE:-default}"
CHART_PATH="./helm/selling-call"
HELM_REPO_PATH="${HELM_REPO_PATH:-/Users/terencek/src/helm/tk2023.github.io/helm}"
HELM_REPO_URL="https://tk2023.github.io/helm"

usage() {
  echo "Usage: $0 [build|publish|deploy|upgrade|uninstall]"
  echo ""
  echo "  build     Build the Docker image"
  echo "  publish   Package chart and push to GitHub Pages helm repo"
  echo "  deploy    Install the Helm chart (first time)"
  echo "  upgrade   Upgrade an existing Helm release"
  echo "  uninstall Remove the Helm release"
  echo ""
  echo "Environment variables:"
  echo "  IMAGE_NAME     Docker image name (default: selling-call)"
  echo "  IMAGE_TAG      Docker image tag (default: latest)"
  echo "  RELEASE_NAME   Helm release name (default: selling-call)"
  echo "  NAMESPACE      Kubernetes namespace (default: default)"
  echo "  HELM_REPO_PATH Path to local helm repo (default: /Users/terencek/src/helm/tk2023.github.io/helm)"
  exit 1
}

build() {
  echo "Building Docker image ${IMAGE_NAME}:${IMAGE_TAG}..."
  docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" .
  echo "Build complete."
}

deploy() {
  echo "Deploying ${RELEASE_NAME} to namespace ${NAMESPACE}..."
  kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -
  helm install "${RELEASE_NAME}" "${CHART_PATH}" \
    --namespace "${NAMESPACE}" \
    --set image.repository="${IMAGE_NAME}" \
    --set image.tag="${IMAGE_TAG}"
  echo "Deployed. Run: kubectl get pods -n ${NAMESPACE}"
}

upgrade() {
  echo "Upgrading ${RELEASE_NAME} in namespace ${NAMESPACE}..."
  helm upgrade "${RELEASE_NAME}" "${CHART_PATH}" \
    --namespace "${NAMESPACE}" \
    --set image.repository="${IMAGE_NAME}" \
    --set image.tag="${IMAGE_TAG}"
  echo "Upgrade complete."
}

uninstall() {
  echo "Uninstalling ${RELEASE_NAME} from namespace ${NAMESPACE}..."
  helm uninstall "${RELEASE_NAME}" --namespace "${NAMESPACE}"
  echo "Uninstalled."
}

publish() {
  if [ ! -d "${HELM_REPO_PATH}" ]; then
    echo "Error: Helm repo path not found: ${HELM_REPO_PATH}"
    exit 1
  fi

  echo "Packaging chart..."
  helm package "${CHART_PATH}" --destination "${HELM_REPO_PATH}"

  echo "Updating index.yaml..."
  helm repo index "${HELM_REPO_PATH}" \
    --url "${HELM_REPO_URL}" \
    --merge "${HELM_REPO_PATH}/index.yaml"

  echo "Committing and pushing to GitHub..."
  cd "${HELM_REPO_PATH}/.."
  git add helm/
  git commit -m "Add selling-call chart $(helm show chart ${CHART_PATH} | grep '^version:' | awk '{print $2}')"
  git push origin main
  echo "Published to ${HELM_REPO_URL}"
}

case "${1}" in
  build)     build ;;
  publish)   publish ;;
  deploy)    deploy ;;
  upgrade)   upgrade ;;
  uninstall) uninstall ;;
  *)         usage ;;
esac
