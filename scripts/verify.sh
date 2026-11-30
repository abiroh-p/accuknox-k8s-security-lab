
#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLUSTER_NAME="${CLUSTER_NAME:-accuknox-lab}"
CONTEXT="kind-${CLUSTER_NAME}"
NAMESPACE="dvwa-lab"

KUBE=(kubectl --context "$CONTEXT")
KUBE_NS=(kubectl --context "$CONTEXT" -n "$NAMESPACE")

echo "[INFO] Starting Kubernetes lab verification"

# Verify required tools
for cmd in kubectl kind; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "[ERROR] Missing prerequisite: $cmd"
        exit 1
    fi
done

# Verify cluster connectivity
echo
echo "[CHECK] Kubernetes nodes"
"${KUBE[@]}" get nodes

"${KUBE[@]}" wait \
    --for=condition=Ready \
    nodes --all --timeout=60s

# Verify namespace
echo
echo "[CHECK] Lab namespace"
"${KUBE[@]}" get namespace "$NAMESPACE"

# Verify Secret metadata
echo
echo "[CHECK] Database Secret"
"${KUBE_NS[@]}" get secret mariadb-secret

# Verify deployments
echo
echo "[CHECK] Deployment availability"

for deployment in mariadb dvwa; do
    "${KUBE_NS[@]}" rollout status \
        "deployment/$deployment" \
        --timeout=60s
done

# Verify running pods
echo
echo "[CHECK] Pods"
"${KUBE_NS[@]}" get pods -o wide

# Verify services
echo
echo "[CHECK] Services"
"${KUBE_NS[@]}" get services

# Verify service endpoints
echo
echo "[CHECK] EndpointSlices"
"${KUBE_NS[@]}" get endpointslices

# Record container image identities
echo
echo "[CHECK] Container images"
"${KUBE_NS[@]}" get pods \
    -o custom-columns='POD:.metadata.name,IMAGE:.spec.containers[0].image,IMAGE_ID:.status.containerStatuses[0].imageID'

# Inspect restart information
echo
echo "[CHECK] Container restart information"
"${KUBE_NS[@]}" get pods \
    -o custom-columns='POD:.metadata.name,RESTARTS:.status.containerStatuses[0].restartCount,LAST_REASON:.status.containerStatuses[0].lastState.terminated.reason,EXIT_CODE:.status.containerStatuses[0].lastState.terminated.exitCode'

# Verify database connectivity and schema
echo
echo "[CHECK] Database connectivity"

"${KUBE_NS[@]}" exec deployment/mariadb -- \
    sh -c 'mariadb \
    --protocol=TCP \
    -h mariadb \
    -u "$MARIADB_USER" \
    -p"$MARIADB_PASSWORD" \
    "$MARIADB_DATABASE" \
    -e "SELECT DATABASE(), VERSION(); SHOW TABLES;"'

echo

# Verify required application database tables
echo
echo "[CHECK] Required application tables"

TABLES="$("${KUBE_NS[@]}" exec deployment/mariadb -- \
    sh -c 'mariadb \
    --protocol=TCP \
    -h mariadb \
    -u "$MARIADB_USER" \
    -p"$MARIADB_PASSWORD" \
    "$MARIADB_DATABASE" \
    --batch \
    --skip-column-names \
    -e "SHOW TABLES;"')"

for table in access_log guestbook security_log users; do
    if grep -Fxq "$table" <<< "$TABLES"; then
        echo "[PASS] Required table: $table"
    else
        echo "[ERROR] Missing required table: $table"
        echo "[INFO] Initialize DVWA through setup.php"
        exit 1
    fi
done

echo
echo "[SUCCESS] Infrastructure verification commands completed."
echo "[INFO] Review endpoint and database output."
echo "[INFO] Browser-based application verification is separate."
