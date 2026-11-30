
#!/usr/bin/env bash

set -euo pipefail

# Project configuration
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLUSTER_NAME="${CLUSTER_NAME:-accuknox-lab}"
NAMESPACE="dvwa-lab"
CONTEXT="kind-${CLUSTER_NAME}"

echo "[INFO] Starting DVWA Kubernetes lab setup"

# Verify prerequisites
for cmd in docker kind kubectl openssl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "[ERROR] Missing prerequisite: $cmd"
        exit 1
    fi
done

docker info >/dev/null

# Create cluster if it does not already exist
if kind get clusters | grep -Fxq "$CLUSTER_NAME"; then
    echo "[INFO] Cluster already exists"
else
    kind create cluster \
        --name "$CLUSTER_NAME" \
        --image kindest/node:v1.37.0 \
        --config "$ROOT_DIR/cluster/kind-config.yaml" \
        --wait 5m
fi

# Verify Kubernetes connectivity
kubectl --context "$CONTEXT" get nodes

# Create namespace
kubectl --context "$CONTEXT" apply \
    -f "$ROOT_DIR/manifests/namespace.yaml"

# Create database credentials only if absent
if kubectl --context "$CONTEXT" \
    -n "$NAMESPACE" get secret mariadb-secret \
    >/dev/null 2>&1; then

    echo "[INFO] Existing database Secret preserved"

else
    DB_PASSWORD="$(openssl rand -hex 24)"

    kubectl --context "$CONTEXT" \
        -n "$NAMESPACE" create secret generic mariadb-secret \
        --from-literal=db-name=dvwa \
        --from-literal=db-user=dvwa \
        --from-literal=db-password="$DB_PASSWORD"

    unset DB_PASSWORD

    echo "[INFO] Database Secret created"
fi

# Deploy MariaDB
kubectl --context "$CONTEXT" apply \
    -f "$ROOT_DIR/manifests/database-service.yaml" \
    -f "$ROOT_DIR/manifests/database-deployment.yaml"

kubectl --context "$CONTEXT" \
    -n "$NAMESPACE" rollout status \
    deployment/mariadb --timeout=300s

# Deploy DVWA
kubectl --context "$CONTEXT" apply \
    -f "$ROOT_DIR/manifests/dvwa-service.yaml" \
    -f "$ROOT_DIR/manifests/dvwa-deployment.yaml"

kubectl --context "$CONTEXT" \
    -n "$NAMESPACE" rollout status \
    deployment/dvwa --timeout=300s

# Display deployed resources
kubectl --context "$CONTEXT" \
    -n "$NAMESPACE" get all

echo "[SUCCESS] Kubernetes deployment completed"
echo "[INFO] Application database initialization may still be required."
echo "[INFO] Access DVWA only through private port forwarding."
