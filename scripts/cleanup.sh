
#!/usr/bin/env bash

set -euo pipefail

CLUSTER_NAME="${CLUSTER_NAME:-accuknox-lab}"

# Verify prerequisite
if ! command -v kind >/dev/null 2>&1; then
    echo "[ERROR] Kind is not installed."
    exit 1
fi

# Retrieve existing clusters
CLUSTERS="$(kind get clusters)"

# Check whether the lab cluster exists
if ! grep -Fxq "$CLUSTER_NAME" <<< "$CLUSTERS"; then
    echo "[INFO] Lab cluster does not exist."
    echo "[INFO] No cleanup required."
    exit 0
fi

# Display explicit warning
echo "[WARNING] This operation will delete:"
echo "  - Kind cluster: $CLUSTER_NAME"
echo "  - All Kubernetes resources in this cluster"
echo "  - Database credentials stored in Kubernetes"
echo "  - Ephemeral MariaDB data"
echo
echo "[INFO] Repository files and saved evidence are not deleted."
echo

# Require explicit confirmation
read -r -p "Type '$CLUSTER_NAME' to confirm deletion: " CONFIRMATION

if [[ "$CONFIRMATION" != "$CLUSTER_NAME" ]]; then
    echo "[INFO] Cleanup cancelled."
    exit 0
fi

# Delete only the designated lab cluster
kind delete cluster --name "$CLUSTER_NAME"

# Verify deletion
CLUSTERS="$(kind get clusters)"

if grep -Fxq "$CLUSTER_NAME" <<< "$CLUSTERS"; then
    echo "[ERROR] Lab cluster still exists."
    exit 1
fi

echo "[SUCCESS] Lab cluster removed."
echo "[INFO] Repository files remain available."
