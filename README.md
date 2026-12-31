# Hermes Agent on AWS — Balanced Low-Cost Setup

Terraform for a single public EC2 instance running [Hermes Agent](https://github.com/NousResearch/hermes-agent) with external API keys (Gemini, Nvidia, etc.).

This is the **balanced** version: still cost-conscious, but practical for everyday laptop use.

**Target cost:** ~$15–18/month running (or ~$1.60/month when stopped).

---

## What this design is

```
Internet
    │
    ▼
Internet Gateway
    │
    ▼
Public Subnet
    └── EC2 t4g.small (ARM)
            • Elastic IP (stable public address)
            • Security Group: SSH (22) + Hermes UI (8080) from your IP
            • No IAM role (external API keys only)
```

### Intentionally kept simple

| Decision | Reason |
|----------|--------|
| No NAT Gateway | Expensive (~$32–45/mo). Not needed for a single public instance. |
| No private subnet | Adds complexity with no benefit for this workload. |
| No VPC Interface Endpoints | Cost ~$22/mo. Only useful for Session Manager / private access. |
| No Bedrock IAM | You are using external API keys, not Amazon Bedrock. |
| No Session Manager | Normal SSH from a laptop is simpler and sufficient. |
| Elastic IP **included** | Stable address so you never have to update SSH config after stop/start. |

---

## Prerequisites

- AWS account
- AWS CLI configured on your laptop (`aws configure`)
- Terraform >= 1.3
- An EC2 key pair already created in the target region

### One-time: S3 bucket for Terraform state

```bash
BUCKET=hermes-tfstate-$(aws sts get-caller-identity --query Account --output text)
aws s3 mb s3://$BUCKET --region us-east-1
aws s3api put-bucket-versioning --bucket $BUCKET --versioning-configuration Status=Enabled
echo "Set this bucket name in terraform/main.tf → backend.bucket = \"$BUCKET\""
```

---

## Quick Start (Laptop)

```bash
git clone https://github.com/novice-coder-bw/hermes-aws-ultra-low-cost.git
cd hermes-aws-ultra-low-cost

cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit key_pair_name (required) and region/AZ if needed

chmod +x scripts/*.sh
./scripts/deploy.sh
```

The script detects your current public IP and opens SSH + port 8080 only to that IP.

After deploy, note the **Elastic IP** from the outputs. This address stays the same even if you stop and start the instance.

---

## Connect

```bash
ssh -i ~/.ssh/your-key.pem ubuntu@<elastic-ip>
```

You can put this permanently in `~/.ssh/config`:

```
Host hermes
  HostName <elastic-ip>
  User ubuntu
  IdentityFile ~/.ssh/your-key.pem
```

Then simply: `ssh hermes`

---

## Install Hermes

```bash
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash
source ~/.bashrc
hermes model          # select your provider
hermes setup
hermes
```

API keys live on the instance (config file or environment variables). There is no instance IAM role.

Hermes UI (if used): `http://<elastic-ip>:8080`

---

## Cost estimate (us-east-1)

| Resource              | Approx. monthly |
|-----------------------|-----------------|
| EC2 t4g.small         | ~$12            |
| Elastic IP (attached) | free while running |
| EBS 20 GB gp3         | ~$1.60          |
| Data transfer         | usually negligible |
| **Total running**     | **~$14–18**     |
| **Stopped**           | **~$1.60** (EBS only) |

Stop the instance when you are not using it. The Elastic IP remains associated and the address does not change.

---

## Day-to-day operations

```bash
# Stop (saves money)
aws ec2 stop-instances --instance-ids <instance-id>

# Start
aws ec2 start-instances --instance-ids <instance-id>

# Full teardown
./scripts/destroy.sh
```

---

## Project structure (cleaner layout)

```
.
├── README.md
├── .gitignore
├── scripts/
│   ├── deploy.sh          # detect IP → plan → apply
│   └── destroy.sh
└── terraform/
    ├── main.tf            # providers, backend, AMI data source
    ├── variables.tf       # all inputs with clear descriptions
    ├── vpc.tf             # VPC, public subnet, IGW, route table
    ├── security_group.tf  # least-privilege SG
    ├── ec2.tf             # instance + Elastic IP
    ├── outputs.tf         # useful values (Elastic IP, SSH command, etc.)
    └── terraform.tfvars.example
```

**What “cleaner structure” means here:**

- One concern per file (networking, compute, security, outputs)
- Consistent naming and tagging (`Project` + `Name`)
- Variables have clear descriptions and sensible defaults
- Scripts are thin wrappers around Terraform (no hidden magic)
- README is written for laptop workflows, not mobile workarounds
- No dead code (no leftover Bedrock, SSM, private subnet, or NAT references)

---

## Troubleshooting

**SSH permission denied**  
→ Confirm you are using the correct key pair name and the private key file.

**Cannot reach port 8080**  
→ Your public IP may have changed. Re-run `./scripts/deploy.sh` to refresh the security group.

**Backend init error**  
→ The S3 bucket in `main.tf` must exist and you must have write access.

**Want a bigger instance**  
→ Change `instance_type` in `terraform.tfvars` (e.g. `t4g.medium`).

**ARM compatibility issue**  
→ Switch to `t3.small` and change the AMI filter in `main.tf` from `arm64` to `amd64`.

---

## Destroy

```bash
./scripts/destroy.sh
```

This removes the instance, Elastic IP, VPC, and all related resources.
