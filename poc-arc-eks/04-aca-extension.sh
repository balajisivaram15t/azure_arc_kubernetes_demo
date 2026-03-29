#!/bin/bash
# ============================================================================
# Script 04: Install ACA Extension (Microsoft.App.Environment)
# ============================================================================
# Deploys the ACA extension into the Arc-enabled cluster.
# This creates the appenvk8s-ns namespace and deploys:
#   Envoy, KEDA, app-env-operator, logprocessor, etc. (~30 K8s objects)
# Requires a Log Analytics Workspace (created here if not exists).
# ============================================================================
set -euo pipefail

export MSYS_NO_PATHCONV=1

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " Phase 3: Deploy ACA Extension"
echo "================================================================"
echo ""
echo " Extension Name:  ${ACA_EXTENSION_NAME}"
echo " Namespace:        ${ACA_NAMESPACE}"
echo " Arc Cluster:      ${ARC_CLUSTER_NAME}"
echo " Resource Group:   ${AZURE_RESOURCE_GROUP}"
echo " LAW Name:         ${LAW_NAME}"
echo ""

# ── 1. Create Log Analytics Workspace ──
echo "[1/4] Creating Log Analytics Workspace..."
LAW_EXISTS=$(az monitor log-analytics workspace show \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --workspace-name "${LAW_NAME}" \
    --query "name" -o tsv 2>/dev/null || true)

if [ -n "${LAW_EXISTS}" ]; then
    echo "  ⚠️  LAW '${LAW_NAME}' already exists. Reusing."
else
    az monitor log-analytics workspace create \
        --resource-group "${AZURE_RESOURCE_GROUP}" \
        --workspace-name "${LAW_NAME}" \
        --location "${AZURE_REGION}" \
        --output table
    echo "  ✅ LAW created: ${LAW_NAME}"
fi

# Get LAW ID and Key
LAW_ID=$(az monitor log-analytics workspace show \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --workspace-name "${LAW_NAME}" \
    --query "customerId" -o tsv)

LAW_KEY=$(az monitor log-analytics workspace get-shared-keys \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --workspace-name "${LAW_NAME}" \
    --query "primarySharedKey" -o tsv)

echo "  LAW Customer ID: ${LAW_ID}"

# Write protected settings to a temp JSON file (avoids shell escaping issues with base64 keys)
PROTECTED_SETTINGS_FILE=$(mktemp)
cat > "${PROTECTED_SETTINGS_FILE}" <<EOF
{
    "logProcessor.appLogs.logAnalyticsConfig.customerId": "${LAW_ID}",
    "logProcessor.appLogs.logAnalyticsConfig.sharedKey": "${LAW_KEY}"
}
EOF

# ── 2. Get Connected Cluster ID ──
echo ""
echo "[2/4] Getting Connected Cluster resource ID..."
CONNECTED_CLUSTER_ID=$(az connectedk8s show \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "id" -o tsv)
echo "  Cluster ID: ${CONNECTED_CLUSTER_ID}"

# ── 3. Install ACA Extension ──
echo ""
echo "[3/4] Installing ACA extension..."
echo "  Extension type: Microsoft.App.Environment"
echo "  This deploys Envoy, KEDA, app-env-operator, logprocessor into '${ACA_NAMESPACE}'."
echo "  Takes 5-10 minutes..."
echo ""

az k8s-extension create \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --cluster-name "${ARC_CLUSTER_NAME}" \
    --cluster-type connectedClusters \
    --name "${ACA_EXTENSION_NAME}" \
    --extension-type "Microsoft.App.Environment" \
    --release-train stable \
    --auto-upgrade-minor-version true \
    --scope cluster \
    --release-namespace "${ACA_NAMESPACE}" \
    --configuration-settings \
        "Microsoft.CustomLocation.ServiceAccount=default" \
        "logProcessor.appLogs.destination=log-analytics" \
    --configuration-protected-settings-file "${PROTECTED_SETTINGS_FILE}"

# Clean up temp file
rm -f "${PROTECTED_SETTINGS_FILE}"

echo ""
echo "  ✅ ACA extension installed."

# ── 4. Verify ACA Extension ──
echo ""
echo "[4/4] Verifying ACA extension..."
echo ""

# Check extension status in Azure
echo "  Extension status:"
az k8s-extension show \
    --name "${ACA_EXTENSION_NAME}" \
    --cluster-name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --cluster-type connectedClusters \
    --query "{Name:name, ProvisioningState:provisioningState, InstallState:installState, Version:version}" \
    --output table

echo ""
echo "  Pods in ${ACA_NAMESPACE}:"
kubectl get pods -n "${ACA_NAMESPACE}" -o wide

echo ""
echo "  Expected pods: envoy, keda-operator, keda-metrics-apiserver,"
echo "                 app-env-operator, logprocessor (DaemonSet),"
echo "                 opentelemetry-operator, billing-operator"

echo ""
echo "================================================================"
echo " ✅ ACA extension '${ACA_EXTENSION_NAME}' deployed."
echo " Next: Run 05-custom-location.sh to create Custom Location"
echo "       and Connected Environment."
echo "================================================================"
