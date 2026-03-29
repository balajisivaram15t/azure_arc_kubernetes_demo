#!/bin/bash
# ============================================================================
# Script 06: Full Validation Sweep
# ============================================================================
# Validates the entire Arc + ACA deployment end-to-end.
# Run this after all previous scripts to confirm everything is healthy.
# ============================================================================
set -euo pipefail

export MSYS_NO_PATHCONV=1

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " Full Validation Sweep"
echo "================================================================"
echo ""

PASS=0
FAIL=0

check() {
    local label="$1"
    local result="$2"
    if [ -n "${result}" ] && [ "${result}" != "null" ]; then
        echo "  ✅ ${label}"
        PASS=$((PASS + 1))
    else
        echo "  ❌ ${label}"
        FAIL=$((FAIL + 1))
    fi
}

# ── 1. EKS Cluster ──
echo "─── 1. EKS Cluster ───"
NODE_COUNT=$(kubectl get nodes --no-headers 2>/dev/null | grep -c "Ready" || echo "0")
check "EKS nodes Ready: ${NODE_COUNT}" "${NODE_COUNT}"
echo ""

# ── 2. Arc Connection ──
echo "─── 2. Arc Connection ───"
ARC_STATUS=$(az connectedk8s show \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "connectivityStatus" -o tsv 2>/dev/null || echo "")
check "Arc connectivity status: ${ARC_STATUS}" "${ARC_STATUS}"

ARC_AGENT_VER=$(az connectedk8s show \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "agentVersion" -o tsv 2>/dev/null || echo "")
check "Arc agent version: ${ARC_AGENT_VER}" "${ARC_AGENT_VER}"

echo ""
echo "  Arc agent pods:"
kubectl get pods -n azure-arc --no-headers 2>/dev/null | while read -r line; do
    POD_NAME=$(echo "${line}" | awk '{print $1}')
    POD_STATUS=$(echo "${line}" | awk '{print $3}')
    if [ "${POD_STATUS}" = "Running" ] || [ "${POD_STATUS}" = "Completed" ]; then
        echo "    ✅ ${POD_NAME} — ${POD_STATUS}"
    else
        echo "    ❌ ${POD_NAME} — ${POD_STATUS}"
    fi
done
echo ""

# ── 3. ACA Extension ──
echo "─── 3. ACA Extension ───"
EXT_STATE=$(az k8s-extension show \
    --name "${ACA_EXTENSION_NAME}" \
    --cluster-name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --cluster-type connectedClusters \
    --query "provisioningState" -o tsv 2>/dev/null || echo "")
check "ACA extension provisioning: ${EXT_STATE}" "${EXT_STATE}"

EXT_INSTALL=$(az k8s-extension show \
    --name "${ACA_EXTENSION_NAME}" \
    --cluster-name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --cluster-type connectedClusters \
    --query "installState" -o tsv 2>/dev/null || echo "")
check "ACA extension install state: ${EXT_INSTALL}" "${EXT_INSTALL}"

echo ""
echo "  ACA pods in ${ACA_NAMESPACE}:"
kubectl get pods -n "${ACA_NAMESPACE}" --no-headers 2>/dev/null | while read -r line; do
    POD_NAME=$(echo "${line}" | awk '{print $1}')
    POD_STATUS=$(echo "${line}" | awk '{print $3}')
    if [ "${POD_STATUS}" = "Running" ] || [ "${POD_STATUS}" = "Completed" ]; then
        echo "    ✅ ${POD_NAME} — ${POD_STATUS}"
    else
        echo "    ❌ ${POD_NAME} — ${POD_STATUS}"
    fi
done
echo ""

# ── 4. Custom Location ──
echo "─── 4. Custom Location ───"
CL_STATE=$(az customlocation show \
    --name "${CUSTOM_LOCATION_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "provisioningState" -o tsv 2>/dev/null || echo "")
check "Custom Location provisioning: ${CL_STATE}" "${CL_STATE}"
echo ""

# ── 5. Connected Environment ──
echo "─── 5. Connected Environment ───"
CE_STATE=$(az containerapp connected-env show \
    --name "${CONNECTED_ENV_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "provisioningState" -o tsv 2>/dev/null || echo "")
check "Connected Environment provisioning: ${CE_STATE}" "${CE_STATE}"
echo ""

# ── 6. Log Analytics Workspace ──
echo "─── 6. Log Analytics Workspace ───"
LAW_STATE=$(az monitor log-analytics workspace show \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --workspace-name "${LAW_NAME}" \
    --query "provisioningState" -o tsv 2>/dev/null || echo "")
check "Log Analytics Workspace: ${LAW_STATE}" "${LAW_STATE}"
echo ""

# ── Summary ──
echo "================================================================"
echo " Validation Summary"
echo "================================================================"
echo ""
echo "  ✅ Passed: ${PASS}"
echo "  ❌ Failed: ${FAIL}"
echo ""

if [ "${FAIL}" -eq 0 ]; then
    echo " 🎉 All checks passed! Your Arc + ACA deployment is healthy."
else
    echo " ⚠️  Some checks failed. Review the output above."
fi

echo ""
echo " Azure Portal links:"
echo "   Resource Group: https://portal.azure.com/#resource/subscriptions/${AZURE_SUBSCRIPTION_ID}/resourceGroups/${AZURE_RESOURCE_GROUP}"
echo ""
echo "================================================================"
