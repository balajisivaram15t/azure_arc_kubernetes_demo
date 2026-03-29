#!/bin/bash
# ============================================================================
# Script 03: Arc-Connect the EKS cluster
# ============================================================================
# Connects the EKS cluster to Azure Arc. Creates the Resource Group first.
# Deploys azure-arc agents into the azure-arc namespace.
# ============================================================================
set -euo pipefail

export MSYS_NO_PATHCONV=1

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " Phase 2: Connect EKS to Azure Arc"
echo "================================================================"
echo ""
echo " Arc Cluster Name:  ${ARC_CLUSTER_NAME}"
echo " Resource Group:    ${AZURE_RESOURCE_GROUP}"
echo " Azure Region:      ${AZURE_REGION}"
echo " Distribution:      ${ARC_DISTRIBUTION}"
echo " Infrastructure:    ${ARC_INFRASTRUCTURE}"
echo ""

# ── 1. Set subscription ──
echo "[1/5] Setting Azure subscription..."
az account set --subscription "${AZURE_SUBSCRIPTION_ID}"
echo "  ✅ Subscription set: ${AZURE_SUBSCRIPTION_ID}"

# ── 2. Create Resource Group ──
echo ""
echo "[2/5] Creating Resource Group..."
az group create \
    --name "${AZURE_RESOURCE_GROUP}" \
    --location "${AZURE_REGION}" \
    --output table
echo "  ✅ Resource Group: ${AZURE_RESOURCE_GROUP}"

# ── 3. Verify kubeconfig ──
echo ""
echo "[3/5] Verifying kubeconfig points to EKS cluster..."
CURRENT_CONTEXT=$(kubectl config current-context)
echo "  Current context: ${CURRENT_CONTEXT}"
NODE_COUNT=$(kubectl get nodes --no-headers 2>/dev/null | wc -l)
echo "  Nodes found: ${NODE_COUNT}"
if [ "${NODE_COUNT}" -eq 0 ]; then
    echo "  ❌ No nodes found. Ensure kubeconfig is set correctly."
    echo "  Run: aws eks update-kubeconfig --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}"
    exit 1
fi

# ── 4. Arc-connect the cluster ──
echo ""
echo "[4/5] Connecting cluster to Azure Arc..."
echo "  This deploys the azure-arc agents (12 pods) into the 'azure-arc' namespace."
echo "  Takes 2-5 minutes..."
echo ""

az connectedk8s connect \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --location "${AZURE_REGION}" \
    --distribution "${ARC_DISTRIBUTION}" \
    --infrastructure "${ARC_INFRASTRUCTURE}" \
    --correlation-id "poc-arc-eks-$(date +%s)"

echo ""
echo "  ✅ Arc-connect completed."

# ── 5. Verify Arc connection ──
echo ""
echo "[5/5] Verifying Arc connection..."
echo ""

# Check Azure-side status
echo "  Azure resource status:"
az connectedk8s show \
    --name "${ARC_CLUSTER_NAME}" \
    --resource-group "${AZURE_RESOURCE_GROUP}" \
    --query "{Name:name, Status:connectivityStatus, Distribution:distribution, Infrastructure:infrastructure, K8sVersion:kubernetesVersion, AgentVersion:agentVersion}" \
    --output table

echo ""
echo "  Arc agent pods:"
kubectl get pods -n azure-arc -o wide

echo ""
echo "  Expected: 12 pods (all Running/Completed)"
echo "  Key pods: clusterconnect-agent, clusteridentityoperator,"
echo "            config-agent, controller-manager, extension-manager,"
echo "            flux-logs-agent, guard, kube-aad-proxy,"
echo "            metrics-agent, resource-sync-agent"

echo ""
echo "================================================================"
echo " ✅ EKS cluster '${ARC_CLUSTER_NAME}' is now Arc-enabled."
echo " Next: Run 04-aca-extension.sh to deploy the ACA extension."
echo "================================================================"
