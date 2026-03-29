#!/bin/bash
# ============================================================================
# Script 02: Create EKS Cluster
# ============================================================================
# Creates an AWS EKS cluster using eksctl with parameterized values.
# Typically takes 15-20 minutes.
# ============================================================================
set -euo pipefail

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " Phase 1: Create EKS Cluster"
echo "================================================================"
echo ""
echo " Cluster Name:  ${EKS_CLUSTER_NAME}"
echo " Region:        ${AWS_REGION}"
echo " Node Type:     ${EKS_NODE_TYPE}"
echo " Node Count:    ${EKS_NODE_COUNT}"
echo " K8s Version:   ${EKS_K8S_VERSION}"
echo ""

# ── 1. Check if cluster already exists ──
echo "[1/3] Checking if cluster already exists..."
EXISTING=$(eksctl get cluster --name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" 2>/dev/null || true)
if echo "${EXISTING}" | grep -q "${EKS_CLUSTER_NAME}"; then
    echo "  ⚠️  Cluster '${EKS_CLUSTER_NAME}' already exists in ${AWS_REGION}."
    echo "  Updating kubeconfig..."
    aws eks update-kubeconfig \
        --name "${EKS_CLUSTER_NAME}" \
        --region "${AWS_REGION}"
    echo "  ✅ kubeconfig updated."
    echo ""
    kubectl get nodes
    exit 0
fi

# ── 2. Create EKS cluster ──
echo "[2/3] Creating EKS cluster (this will take ~15-20 minutes)..."
eksctl create cluster \
    --name "${EKS_CLUSTER_NAME}" \
    --region "${AWS_REGION}" \
    --version "${EKS_K8S_VERSION}" \
    --node-type "${EKS_NODE_TYPE}" \
    --nodes "${EKS_NODE_COUNT}" \
    --managed

echo "  ✅ EKS cluster created."

# ── 3. Verify cluster ──
echo ""
echo "[3/3] Verifying cluster..."
echo ""
echo "  Cluster info:"
kubectl cluster-info
echo ""
echo "  Nodes:"
kubectl get nodes -o wide
echo ""
echo "  System pods:"
kubectl get pods -n kube-system

echo ""
echo "================================================================"
echo " ✅ EKS cluster '${EKS_CLUSTER_NAME}' is ready."
echo " Next: Run 03-arc-connect.sh to connect to Azure Arc."
echo "================================================================"
