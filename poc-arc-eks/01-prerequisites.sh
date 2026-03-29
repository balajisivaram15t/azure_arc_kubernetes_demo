#!/bin/bash
# ============================================================================
# Script 01: Prerequisites — Install tools + Register Azure providers
# ============================================================================
# Run this ONCE before starting the POC.
# Ensures all CLI tools are installed and Azure resource providers are registered.
# ============================================================================
set -euo pipefail

source "$(dirname "$0")/00-variables.sh"

echo ""
echo "================================================================"
echo " Phase 0: Prerequisites Check"
echo "================================================================"

# ── 1. Check AWS CLI ──
echo ""
echo "[1/7] Checking AWS CLI..."
if command -v aws &>/dev/null; then
    echo "  ✅ AWS CLI found: $(aws --version 2>&1 | head -1)"
else
    echo "  ❌ AWS CLI not found."
    echo "     Install: https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html"
    exit 1
fi

# ── 2. Check eksctl ──
echo ""
echo "[2/7] Checking eksctl..."
if command -v eksctl &>/dev/null; then
    echo "  ✅ eksctl found: $(eksctl version)"
else
    echo "  ❌ eksctl not found."
    echo "     Install: https://eksctl.io/installation/"
    echo "     Quick: curl -sLO https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz"
    exit 1
fi

# ── 3. Check kubectl ──
echo ""
echo "[3/7] Checking kubectl..."
if command -v kubectl &>/dev/null; then
    echo "  ✅ kubectl found: $(kubectl version --client --short 2>/dev/null || kubectl version --client 2>/dev/null | head -1)"
else
    echo "  ❌ kubectl not found."
    echo "     Install: https://kubernetes.io/docs/tasks/tools/"
    exit 1
fi

# ── 4. Check Azure CLI ──
echo ""
echo "[4/7] Checking Azure CLI..."
if command -v az &>/dev/null; then
    AZ_VERSION=$(az version --query '"azure-cli"' -o tsv 2>/dev/null)
    echo "  ✅ Azure CLI found: ${AZ_VERSION}"
else
    echo "  ❌ Azure CLI not found."
    echo "     Install: https://learn.microsoft.com/en-us/cli/azure/install-azure-cli"
    exit 1
fi

# ── 5. Check Helm (optional, embedded in az connectedk8s but useful for debugging) ──
echo ""
echo "[5/7] Checking Helm (optional)..."
if command -v helm &>/dev/null; then
    echo "  ✅ Helm found: $(helm version --short 2>/dev/null)"
else
    echo "  ⚠️  Helm not found (optional — az connectedk8s embeds Helm v3.6.3)"
fi

# ── 6. Install / Update Azure CLI extensions ──
echo ""
echo "[6/7] Installing/updating Azure CLI extensions..."
EXTENSIONS=(connectedk8s k8s-configuration k8s-extension customlocation containerapp logic)
for ext in "${EXTENSIONS[@]}"; do
    echo "  Installing: ${ext}..."
    az extension add --name "${ext}" --upgrade --yes 2>/dev/null || \
    az extension add --name "${ext}" --yes 2>/dev/null
    echo "  ✅ ${ext} installed"
done

# ── 7. Register Azure Resource Providers ──
echo ""
echo "[7/7] Registering Azure Resource Providers..."
echo "  Setting subscription: ${AZURE_SUBSCRIPTION_ID}"
az account set --subscription "${AZURE_SUBSCRIPTION_ID}"

PROVIDERS=(
    "Microsoft.Kubernetes"
    "Microsoft.KubernetesConfiguration"
    "Microsoft.ExtendedLocation"
    "Microsoft.App"
    "Microsoft.Web"
    "Microsoft.OperationalInsights"
    "Microsoft.OperationsManagement"
)

for provider in "${PROVIDERS[@]}"; do
    STATUS=$(az provider show -n "${provider}" --query "registrationState" -o tsv 2>/dev/null)
    if [ "${STATUS}" = "Registered" ]; then
        echo "  ✅ ${provider} — already registered"
    else
        echo "  ⏳ ${provider} — registering..."
        az provider register --namespace "${provider}" --wait
        echo "  ✅ ${provider} — registered"
    fi
done

# ── 8. Verify AWS credentials ──
echo ""
echo "Verifying AWS credentials..."
AWS_IDENTITY=$(aws sts get-caller-identity --query "Arn" --output text 2>/dev/null)
if [ -n "${AWS_IDENTITY}" ]; then
    echo "  ✅ AWS authenticated as: ${AWS_IDENTITY}"
else
    echo "  ❌ AWS credentials not configured. Run: aws configure"
    exit 1
fi

# ── 9. Verify Azure login ──
echo ""
echo "Verifying Azure login..."
AZ_ACCOUNT=$(az account show --query "name" -o tsv 2>/dev/null)
if [ -n "${AZ_ACCOUNT}" ]; then
    echo "  ✅ Azure authenticated: ${AZ_ACCOUNT}"
    echo "  Subscription: ${AZURE_SUBSCRIPTION_ID}"
else
    echo "  ❌ Not logged into Azure. Run: az login"
    exit 1
fi

echo ""
echo "================================================================"
echo " ✅ All prerequisites met. Ready to proceed."
echo "================================================================"
