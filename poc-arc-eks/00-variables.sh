#!/bin/bash
# ============================================================================
# Azure Arc on AWS EKS — POC Variables
# ============================================================================
# Usage: source this file before running any script
#   source ./00-variables.sh
#
# Override any variable at runtime:
#   AZURE_SUBSCRIPTION_ID="xxx" source ./00-variables.sh
# ============================================================================

# ── AWS Configuration ──
export AWS_REGION="${AWS_REGION:-us-east-1}"
export EKS_CLUSTER_NAME="${EKS_CLUSTER_NAME:-arc-poc-eks}"
export EKS_NODE_TYPE="${EKS_NODE_TYPE:-t3.small}"        # 2 vCPU, 2 GB RAM (Free Tier eligible)
export EKS_NODE_COUNT="${EKS_NODE_COUNT:-2}"
export EKS_K8S_VERSION="${EKS_K8S_VERSION:-1.33}"

# ── Azure Configuration ──
export AZURE_SUBSCRIPTION_ID="${AZURE_SUBSCRIPTION_ID:-75347d85-a20c-4d20-9198-4e8b5d19e8c2}"
export AZURE_REGION="${AZURE_REGION:-eastus}"
export AZURE_RESOURCE_GROUP="${AZURE_RESOURCE_GROUP:-rg-arc-poc}"
export AZURE_TENANT_ID="${AZURE_TENANT_ID:-16b3c013-d300-468d-ac64-7eda0820b6d3}"

# ── Arc Configuration ──
export ARC_CLUSTER_NAME="${ARC_CLUSTER_NAME:-arc-poc-eks}"
export ARC_DISTRIBUTION="${ARC_DISTRIBUTION:-eks}"
export ARC_INFRASTRUCTURE="${ARC_INFRASTRUCTURE:-aws}"

# ── ACA Extension ──
export ACA_EXTENSION_NAME="${ACA_EXTENSION_NAME:-appenvk8s}"
export ACA_NAMESPACE="${ACA_NAMESPACE:-appenvk8s-ns}"

# ── Custom Location + Connected Environment ──
export CUSTOM_LOCATION_NAME="${CUSTOM_LOCATION_NAME:-cl-poc-eks}"
export CONNECTED_ENV_NAME="${CONNECTED_ENV_NAME:-cenv-poc-eks}"

# ── Log Analytics Workspace ──
export LAW_NAME="${LAW_NAME:-law-arc-poc}"

# ── Display current configuration ──
echo "============================================"
echo " Azure Arc on EKS — POC Configuration"
echo "============================================"
echo " AWS_REGION:             ${AWS_REGION}"
echo " EKS_CLUSTER_NAME:       ${EKS_CLUSTER_NAME}"
echo " EKS_NODE_TYPE:          ${EKS_NODE_TYPE}"
echo " EKS_NODE_COUNT:         ${EKS_NODE_COUNT}"
echo " EKS_K8S_VERSION:        ${EKS_K8S_VERSION}"
echo "--------------------------------------------"
echo " AZURE_SUBSCRIPTION_ID:  ${AZURE_SUBSCRIPTION_ID}"
echo " AZURE_REGION:           ${AZURE_REGION}"
echo " AZURE_RESOURCE_GROUP:   ${AZURE_RESOURCE_GROUP}"
echo " AZURE_TENANT_ID:        ${AZURE_TENANT_ID}"
echo "--------------------------------------------"
echo " ARC_CLUSTER_NAME:       ${ARC_CLUSTER_NAME}"
echo " ACA_NAMESPACE:          ${ACA_NAMESPACE}"
echo " CUSTOM_LOCATION_NAME:   ${CUSTOM_LOCATION_NAME}"
echo " CONNECTED_ENV_NAME:     ${CONNECTED_ENV_NAME}"
echo " LAW_NAME:               ${LAW_NAME}"
echo "============================================"
