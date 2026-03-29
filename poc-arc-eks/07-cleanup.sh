#!/bin/bash
# ============================================================================
# Script 07: Cleanup — Tear down all POC resources
# ============================================================================
# ⚠️  DESTRUCTIVE — Deletes all Azure and AWS resources created by the POC.
# Run only when you're done with the POC.
# ============================================================================
set -euo pipefail

export MSYS_NO_PATHCONV=1

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " ⚠️  POC Cleanup — This will DELETE all resources"
echo "================================================================"
echo ""
echo " The following will be deleted:"
echo "   Azure: Resource Group '${AZURE_RESOURCE_GROUP}' (and everything in it)"
echo "     - Connected Cluster:     ${ARC_CLUSTER_NAME}"
echo "     - ACA Extension:         ${ACA_EXTENSION_NAME}"
echo "     - Custom Location:       ${CUSTOM_LOCATION_NAME}"
echo "     - Connected Environment: ${CONNECTED_ENV_NAME}"
echo "     - Log Analytics:         ${LAW_NAME}"
echo "   AWS:   EKS Cluster '${EKS_CLUSTER_NAME}' in ${AWS_REGION}"
echo ""
read -p "Are you sure? Type 'yes' to confirm: " CONFIRM
if [ "${CONFIRM}" != "yes" ]; then
    echo "Aborted."
    exit 0
fi

echo ""
echo "Starting cleanup..."

# ── 1. Delete Connected Environment ──
echo ""
echo "[1/5] Deleting Connected Environment..."
az containerapp connected-env delete \
    --name "${CONNECTED_ENV_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --yes 2>/dev/null && echo "  ✅ Deleted" || echo "  ⚠️  Not found or already deleted"

# ── 2. Delete Custom Location ──
echo ""
echo "[2/5] Deleting Custom Location..."
az customlocation delete \
    --name "${CUSTOM_LOCATION_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --yes 2>/dev/null && echo "  ✅ Deleted" || echo "  ⚠️  Not found or already deleted"

# ── 3. Delete ACA Extension ──
echo ""
echo "[3/5] Deleting ACA Extension..."
az k8s-extension delete \
    --name "${ACA_EXTENSION_NAME}" \
    --cluster-name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --cluster-type connectedClusters \
    --yes 2>/dev/null && echo "  ✅ Deleted" || echo "  ⚠️  Not found or already deleted"

# ── 4. Delete Arc connection + Azure Resource Group ──
echo ""
echo "[4/5] Disconnecting Arc and deleting Resource Group..."
az connectedk8s delete \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --yes 2>/dev/null && echo "  ✅ Arc disconnected" || echo "  ⚠️  Arc disconnect skipped"

az group delete \
    --name "${AZURE_RESOURCE_GROUP}" \
    --yes --no-wait
echo "  ✅ Resource Group deletion initiated (async)"

# ── 5. Delete EKS Cluster ──
echo ""
echo "[5/5] Deleting EKS cluster (this takes ~10-15 minutes)..."
eksctl delete cluster \
    --name "${EKS_CLUSTER_NAME}" \
    --region "${AWS_REGION}" \
    --wait

echo "  ✅ EKS cluster deleted."

echo ""
echo "================================================================"
echo " ✅ Cleanup complete."
echo "   Azure: Resource Group '${AZURE_RESOURCE_GROUP}' is being deleted."
echo "   AWS:   EKS Cluster '${EKS_CLUSTER_NAME}' has been deleted."
echo "================================================================"
