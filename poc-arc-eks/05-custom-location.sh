#!/bin/bash
# ============================================================================
# Script 05: Create Custom Location + Connected Environment
# ============================================================================
# Creates the Custom Location (ARM projection of the K8s namespace)
# and the Connected Environment (ACA's scheduling target).
# ============================================================================
set -euo pipefail

# Prevent Git Bash (MSYS) from converting /subscriptions/... paths to Windows paths
export MSYS_NO_PATHCONV=1

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " Phase 4: Custom Location + Connected Environment"
echo "================================================================"
echo ""
echo " Custom Location:      ${CUSTOM_LOCATION_NAME}"
echo " Connected Environment: ${CONNECTED_ENV_NAME}"
echo " Arc Cluster:           ${ARC_CLUSTER_NAME}"
echo " Resource Group:        ${AZURE_RESOURCE_GROUP}"
echo ""

# ── 1. Enable Custom Locations on the cluster ──
echo "[1/5] Enabling Custom Locations feature on Arc cluster..."
az connectedk8s enable-features \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --features cluster-connect custom-locations

echo "  ✅ Custom Locations feature enabled."

# ── 2. Get Connected Cluster ID ──
echo ""
echo "[2/5] Getting Connected Cluster ID..."
CONNECTED_CLUSTER_ID=$(az connectedk8s show \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "id" -o tsv)
echo "  Cluster ID: ${CONNECTED_CLUSTER_ID}"

# ── 3. Get ACA Extension ID ──
echo ""
echo "[3/5] Getting ACA Extension ID..."
ACA_EXTENSION_ID=$(az k8s-extension show \
    --name "${ACA_EXTENSION_NAME}" \
    --cluster-name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --cluster-type connectedClusters \
    --query "id" -o tsv)
echo "  Extension ID: ${ACA_EXTENSION_ID}"

# ── 4. Create Custom Location ──
echo ""
echo "[4/5] Creating Custom Location..."
az customlocation create \
    --name "${CUSTOM_LOCATION_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --location "${AZURE_REGION}" \
    --host-resource-id "${CONNECTED_CLUSTER_ID}" \
    --namespace "${ACA_NAMESPACE}" \
    --cluster-extension-ids "${ACA_EXTENSION_ID}"

echo "  ✅ Custom Location created: ${CUSTOM_LOCATION_NAME}"

# Verify Custom Location
echo ""
echo "  Custom Location status:"
az customlocation show \
    --name "${CUSTOM_LOCATION_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "{Name:name, ProvisioningState:provisioningState, Location:location, Namespace:namespace}" \
    --output table

# ── 5. Create Connected Environment ──
echo ""
echo "[5/5] Creating Connected Environment..."
CUSTOM_LOCATION_ID=$(az customlocation show \
    --name "${CUSTOM_LOCATION_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "id" -o tsv)

az containerapp connected-env create \
    --name "${CONNECTED_ENV_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --location "${AZURE_REGION}" \
    --custom-location "${CUSTOM_LOCATION_ID}"

echo "  ✅ Connected Environment created: ${CONNECTED_ENV_NAME}"

# Verify Connected Environment
echo ""
echo "  Connected Environment status:"
az containerapp connected-env show \
    --name "${CONNECTED_ENV_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "{Name:name, ProvisioningState:provisioningState, Location:location}" \
    --output table

echo ""
echo "================================================================"
echo " ✅ Custom Location + Connected Environment created."
echo ""
echo " Summary of Azure Resources:"
echo "   1. Resource Group:        ${AZURE_RESOURCE_GROUP}"
echo "   2. Connected Cluster:     ${ARC_CLUSTER_NAME}"
echo "   3. ACA Extension:         ${ACA_EXTENSION_NAME}"
echo "   4. Custom Location:       ${CUSTOM_LOCATION_NAME}"
echo "   5. Connected Environment: ${CONNECTED_ENV_NAME}"
echo "   6. Log Analytics:         ${LAW_NAME}"
echo ""
echo " Next: Run 06-validate.sh for a full validation sweep."
echo "================================================================"
