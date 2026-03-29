# Azure Arc on AWS EKS — POC Scripts

End-to-end scripts to Arc-enable an AWS EKS cluster and deploy the ACA extension with Custom Location + Connected Environment.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│ AWS (us-east-1)                                                 │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │ EKS Cluster (arc-poc-eks)                                 │  │
│  │                                                           │  │
│  │  ┌──────────────┐  ┌──────────────────────────────────┐   │  │
│  │  │ azure-arc ns │  │ appenvk8s-ns                     │   │  │
│  │  │              │  │                                  │   │  │
│  │  │ 12 Arc agent │  │ Envoy, KEDA, app-env-operator,  │   │  │
│  │  │ pods         │  │ logprocessor, billing-operator   │   │  │
│  │  └──────┬───────┘  └──────────────┬───────────────────┘   │  │
│  │         │ outbound HTTPS 443      │                       │  │
│  └─────────┼─────────────────────────┼───────────────────────┘  │
└────────────┼─────────────────────────┼──────────────────────────┘
             │                         │
             ▼                         ▼
┌─────────────────────────────────────────────────────────────────┐
│ Azure (eastus)                                                  │
│                                                                 │
│  Connected Cluster ─→ ACA Extension ─→ Custom Location          │
│                                          ↓                      │
│                                    Connected Environment        │
│                                                                 │
│  Log Analytics Workspace (telemetry sink)                       │
└─────────────────────────────────────────────────────────────────┘
```

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| AWS CLI | v2+ | Manage AWS resources |
| eksctl | Latest | Create/delete EKS clusters |
| kubectl | 1.28+ | Kubernetes operations |
| Azure CLI | 2.60+ | Azure resource management |
| Helm | v3.6+ | Optional (embedded in az connectedk8s) |

## Scripts

| # | Script | Purpose | Duration |
|---|--------|---------|----------|
| 00 | `00-variables.sh` | Centralized variables (sourced by all scripts) | — |
| 01 | `01-prerequisites.sh` | Check tools, install az extensions, register providers | ~2 min |
| 02 | `02-create-eks-cluster.sh` | Create EKS cluster with eksctl | ~15-20 min |
| 03 | `03-arc-connect.sh` | Connect EKS to Azure Arc | ~3-5 min |
| 04 | `04-aca-extension.sh` | Deploy ACA extension + Log Analytics Workspace | ~5-10 min |
| 05 | `05-custom-location.sh` | Create Custom Location + Connected Environment | ~3-5 min |
| 06 | `06-validate.sh` | Full validation sweep (all resources) | ~1 min |
| 07 | `07-cleanup.sh` | **Destructive** — tear down all resources | ~15 min |

**Total provisioning time: ~30-45 minutes**

## Quick Start

### 1. Set your required variables

```bash
# Mandatory — replace with your values
export AZURE_SUBSCRIPTION_ID="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
export AZURE_TENANT_ID="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# Optional — defaults are fine for POC
export AWS_REGION="us-east-1"
export AZURE_REGION="eastus"
```

### 2. Run scripts in order

```bash
cd poc-arc-eks

# Prerequisites
chmod +x *.sh
./01-prerequisites.sh

# Create EKS cluster
./02-create-eks-cluster.sh

# Arc-connect
./03-arc-connect.sh

# ACA extension
./04-aca-extension.sh

# Custom Location + Connected Environment
./05-custom-location.sh

# Validate everything
./06-validate.sh
```

### 3. Cleanup when done

```bash
# ⚠️ Deletes EVERYTHING — EKS cluster + all Azure resources
./07-cleanup.sh
```

## Variable Reference

All variables use the `${VAR:-default}` pattern. Override at runtime:

```bash
AZURE_SUBSCRIPTION_ID="my-sub" EKS_NODE_COUNT=3 ./02-create-eks-cluster.sh
```

| Variable | Default | Description |
|----------|---------|-------------|
| `AWS_REGION` | `us-east-1` | AWS region for EKS |
| `EKS_CLUSTER_NAME` | `arc-poc-eks` | EKS cluster name |
| `EKS_NODE_TYPE` | `m5.xlarge` | EC2 instance type (4 vCPU, 16 GB) |
| `EKS_NODE_COUNT` | `2` | Number of worker nodes |
| `EKS_K8S_VERSION` | `1.30` | Kubernetes version |
| `AZURE_SUBSCRIPTION_ID` | *(required)* | Azure subscription ID |
| `AZURE_REGION` | `eastus` | Azure region |
| `AZURE_RESOURCE_GROUP` | `rg-arc-poc` | Azure resource group |
| `AZURE_TENANT_ID` | *(required)* | Azure AD tenant ID |
| `ARC_CLUSTER_NAME` | `arc-poc-eks` | Arc connected cluster name |
| `ACA_EXTENSION_NAME` | `appenvk8s` | ACA extension name |
| `ACA_NAMESPACE` | `appenvk8s-ns` | K8s namespace for ACA |
| `CUSTOM_LOCATION_NAME` | `cl-poc-eks` | Custom Location name |
| `CONNECTED_ENV_NAME` | `cenv-poc-eks` | Connected Environment name |
| `LAW_NAME` | `law-arc-poc` | Log Analytics Workspace name |

## Azure Resources Created

After running scripts 01-05, the following resources exist in `rg-arc-poc`:

| # | Resource | Type | Purpose |
|---|----------|------|---------|
| 1 | `rg-arc-poc` | Resource Group | Container for all resources |
| 2 | `arc-poc-eks` | Connected Cluster | ARM projection of EKS cluster |
| 3 | `appenvk8s` | K8s Extension | ACA runtime (Envoy, KEDA, etc.) |
| 4 | `cl-poc-eks` | Custom Location | Maps ARM to K8s namespace |
| 5 | `cenv-poc-eks` | Connected Environment | ACA scheduling target |
| 6 | `law-arc-poc` | Log Analytics Workspace | Telemetry sink |

## Cost Estimate (POC)

| Component | Approx. Cost |
|-----------|-------------|
| EKS control plane | ~$0.10/hr ($2.40/day) |
| 2× m5.xlarge nodes | ~$0.384/hr ($9.22/day) |
| Azure Arc | Free |
| ACA Extension | Free |
| Log Analytics | Minimal (< $1/day at POC scale) |
| **Total** | **~$12-13/day** |

> **Tip**: Run `07-cleanup.sh` after each session to avoid unnecessary charges.

## What's Next (Phase 2)

After validating the base infrastructure, the next phase adds:

1. **Logic Apps Hybrid** — Deploy a Logic App (Standard) to the Connected Environment
2. **SQL Server + SMB** — Configure on-prem storage backend
3. **HashiCorp Vault** — Secrets management via Vault Secrets Operator

These are separate scripts (not included in this set) and build on top of the resources created here.
