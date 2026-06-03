# EKS Cluster with VPC — Terraform Hands-On Lab

This lab walks you through provisioning a production-style Amazon EKS cluster on AWS using Terraform. You will create a remote S3 backend, a custom VPC, and a managed EKS cluster with worker nodes.

---

## Architecture Overview

```
AWS Region: ap-south-1 (Mumbai)
│
├── S3 Bucket (satyam-eks-tf-state-2026)     ← Terraform remote state
├── DynamoDB Table (satyam-eks-lock-table)   ← State locking
│
└── VPC (10.0.0.0/16)
    ├── Public Subnets  : 10.0.11.0/24 | 10.0.12.0/24 | 10.0.13.0/24
    ├── Private Subnets : 10.0.1.0/24  | 10.0.2.0/24  | 10.0.3.0/24
    ├── NAT Gateway (single)
    │
    └── EKS Cluster (satyam-eks-cluster, v1.30)
        ├── Managed Node Group: 2x t3.medium (ON_DEMAND)
        └── Add-ons: CoreDNS, kube-proxy, VPC CNI
```

---

## Prerequisites

| Tool | Version | Install |
|------|---------|---------|
| Terraform | >= 1.3.0 | https://developer.hashicorp.com/terraform/install |
| AWS CLI | >= 2.x | https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html |
| kubectl | >= 1.30 | https://kubernetes.io/docs/tasks/tools/ |

### Configure AWS credentials

```bash
aws configure
```

Enter your **Access Key ID**, **Secret Access Key**, default region (`ap-south-1`), and output format (`json`).

Verify:

```bash
aws sts get-caller-identity
```

---

## Project Structure

```
eks-vpc-02-06-2026/
├── backend-bootstrap/       # Step 1 — creates S3 bucket + DynamoDB for remote state
│   ├── main.tf
│   └── terraform.tf
└── eks-cluster/             # Step 2 — creates VPC + EKS cluster
    ├── terraform.tf         # Backend config + provider requirements
    ├── provider.tf
    ├── variables.tf
    ├── vpc.tf
    ├── eks.tf
    └── outputs.tf
```

---

## Step 1 — Bootstrap the Remote Backend

This step creates the S3 bucket and DynamoDB table that Terraform will use to store state remotely.

```bash
cd backend-bootstrap
```

```bash
terraform init
```

```bash
terraform plan
```

```bash
terraform apply
```

Type `yes` when prompted.

> **What gets created:**
> - S3 bucket `satyam-eks-tf-state-2026` with versioning and AES256 encryption
> - DynamoDB table `satyam-eks-lock-table` for state locking

---

## Step 2 — Provision the VPC and EKS Cluster

Move to the eks-cluster directory:

```bash
cd ../eks-cluster
```

Initialize Terraform (this connects to the S3 backend created in Step 1):

```bash
terraform init
```

Preview what will be created:

```bash
terraform plan
```

Apply the configuration:

```bash
terraform apply
```

Type `yes` when prompted.

> **What gets created:**
> - VPC with 3 public and 3 private subnets across 3 Availability Zones
> - NAT Gateway for outbound internet from private subnets
> - EKS cluster `satyam-eks-cluster` (Kubernetes v1.30)
> - Managed node group with 2 × `t3.medium` worker nodes
> - EKS add-ons: CoreDNS, kube-proxy, VPC CNI
>
> **Note:** This step takes approximately **15–20 minutes** to complete.

---

## Step 3 — Configure kubectl

After `apply` completes, run the output command to configure your local kubeconfig:

```bash
aws eks update-kubeconfig --region ap-south-1 --name satyam-eks-cluster
```

Or retrieve it from Terraform outputs:

```bash
terraform output kubeconfig_command
```

---

## Step 4 — Verify the Cluster

Check that kubectl is connected:

```bash
kubectl get nodes
```

You should see 2 worker nodes in `Ready` state.

```bash
kubectl get pods -A
```

You should see system pods for CoreDNS, kube-proxy, and VPC CNI running in the `kube-system` namespace.

View all Terraform outputs:

```bash
terraform output
```

---

## Cleanup — Destroy All Resources

> **Important:** Destroy in reverse order to avoid dependency errors.

### Destroy the EKS cluster and VPC first:

```bash
cd eks-cluster
terraform destroy
```

Type `yes` when prompted. Wait for completion (~10 minutes).

### Then destroy the backend resources:

```bash
cd ../backend-bootstrap
terraform destroy
```

Type `yes` when prompted.

> **Note:** If the S3 bucket has versioned objects, you may need to empty it manually from the AWS Console before `terraform destroy` can delete it.

---

## Variables Reference

All variables are in [eks-cluster/variables.tf](eks-cluster/variables.tf) and have defaults — no changes are required to run the lab.

| Variable | Default | Description |
|----------|---------|-------------|
| `region` | `ap-south-1` | AWS region |
| `cluster_name` | `satyam-eks-cluster` | EKS cluster name |
| `vpc_name` | `satyam-eks-vpc` | VPC name |
| `cluster_version` | `1.30` | Kubernetes version |
| `node_group.instance_type` | `t3.medium` | Worker node instance type |
| `node_group.desired_size` | `2` | Desired number of nodes |
| `node_group.min_size` | `2` | Minimum nodes |
| `node_group.max_size` | `3` | Maximum nodes |
| `node_group.capacity_type` | `ON_DEMAND` | Pricing model |

---

## Troubleshooting

**`terraform init` fails on eks-cluster** — Make sure you completed Step 1 and the S3 bucket exists.

**`terraform apply` times out on EKS** — EKS provisioning can take up to 20 minutes. Do not interrupt the process.

**`kubectl get nodes` returns an error** — Re-run the `aws eks update-kubeconfig` command and check that your AWS CLI credentials have EKS permissions.

**Destroy fails due to non-empty S3 bucket** — Go to the AWS Console → S3 → `satyam-eks-tf-state-2026` → Empty bucket, then re-run `terraform destroy`.
