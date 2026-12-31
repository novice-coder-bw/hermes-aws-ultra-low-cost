# Hermes Agent on AWS — Ultra-Low-Cost

Minimal Terraform for a **single public EC2 instance** running [Hermes Agent](https://github.com/NousResearch/hermes-agent) with **external API keys** (Gemini, Nvidia, etc.).

Designed for **$100 AWS Free Plan / credit budgets**, laptop + mobile (Termius) workflows, and **AWS CloudShell**.

**Target runway: 5–6+ months** at ~$13–15/month (or ~$1.60/month when stopped).

---

## Architecture

```
Internet
    │
    ▼
Internet Gateway
    │
    ▼
Public Subnet (10.0.1.0/24)
    └── EC2 t4g.small (ARM, 2 GB)
            • Ephemeral public IPv4 (no Elastic IP)
            • Security Group: SSH 22 + 8080 from your IP only
            • No IAM role / instance profile
            • External API keys only
```

### Explicitly removed (cost killers)

| Removed | Approx. monthly savings |
|---------|-------------------------|
| NAT Gateway + EIP | ~$32–45 |
| VPC Interface Endpoints (SSM x3) | ~$22 |
| Private subnet + route tables | complexity |
| Bedrock IAM role + policies | not needed |
| Session Manager | not needed |
| Elastic IP | cost + against design |

### What remains

- VPC + single public subnet + Internet Gateway
- Security Group: ports **22** and **8080** from your current IP only
- EC2 `t4g.small` (ARM Graviton) + 20 GB gp3
- S3 remote backend (no DynamoDB lock)
- Lifecycle rule so Terraform does **not** recreate the instance when the public IP changes

---

## Prerequisites

1. AWS account
2. EC2 key pair in the target region (for SSH / Termius)
3. S3 bucket for Terraform state (create once)
4. Terraform + AWS CLI (available in CloudShell or on your laptop)

### One-time: create the S3 state bucket

```bash
BUCKET=hermes-agent-tfstate-$(aws sts get-caller-identity --query Account --output text)
aws s3 mb s3://$BUCKET --region us-east-1
aws s3api put-bucket-versioning --bucket $BUCKET --versioning-configuration Status=Enabled
echo "Use this bucket name in terraform/main.tf: $BUCKET"
```

Edit `terraform/main.tf` and set the `bucket` value inside the `backend "s3"` block.

---

## Quick Start

```bash
git clone https://github.com/novice-coder-bw/hermes-aws-ultra-low-cost.git
cd hermes-aws-ultra-low-cost

cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit key_pair_name, region, and availability_zone if needed

chmod +x scripts/*.sh
./scripts/deploy.sh
```

The script auto-detects your public IP and injects it into the security group.

---

## Mobile carrier IP changes (important)

Your phone's public IP changes frequently. Two good options:

### Option A — Quick refresh (keep current design)
Just re-run:
```bash
./scripts/deploy.sh
```
It updates the security group with your new IP.

### Option B — Recommended long-term: Tailscale (free)
1. On the EC2 instance after first boot:
   ```bash
   curl -fsSL https://tailscale.com/install.sh | sh
   sudo tailscale up
   ```
2. Install the Tailscale app on your phone/laptop and log in with the same account.
3. Connect via the stable Tailscale IP (or MagicDNS name) instead of the public IP.
4. Optionally remove the public 22/8080 rules later for better security.

Tailscale free plan is more than enough and eliminates the changing-IP problem completely.

---

## Connect (Termius / SSH)

```bash
ssh -i ~/.ssh/your-key.pem ubuntu@<public-ip>
```

**Remember**: public IP changes on every stop/start. Update Termius (or use Tailscale).

---

## Install Hermes + API keys

```bash
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash
source ~/.bashrc
hermes model          # choose your provider (Gemini, etc.)
hermes setup
hermes
```

Store API keys inside the instance (config file or environment variables). There is no IAM role.

Dashboard (if used): `http://<current-public-ip>:8080`

---

## Critical Terraform note

Without an Elastic IP the public IP changes on stop/start.  
`associate_public_ip_address` is a ForceNew attribute. The lifecycle block in `ec2.tf` prevents Terraform from destroying the instance:

```hcl
lifecycle {
  ignore_changes = [associate_public_ip_address]
}
```

---

## Cost estimate (us-east-1 on-demand)

| State | Approx. monthly |
|-------|-----------------|
| Running (`t4g.small` + 20 GB gp3) | ~$13–15 |
| Stopped (EBS only) | ~$1.60 |
| S3 state bucket | pennies |

**Tip**: Stop the instance when idle. Update your SSH host after each start (or use Tailscale).

---

## Destroy

```bash
./scripts/destroy.sh
```

Removes every resource. Zero residual charges (except the empty S3 bucket if you leave it).

---

## Folder structure

```
.
├── README.md
├── .gitignore
├── scripts/
│   ├── deploy.sh
│   └── destroy.sh
└── terraform/
    ├── main.tf                  # provider + S3 backend + ARM64 AMI
    ├── variables.tf
    ├── vpc.tf                   # VPC + public subnet + IGW only
    ├── security_group.tf        # 22 + 8080 from My IP
    ├── ec2.tf                   # t4g.small + lifecycle ignore
    ├── outputs.tf
    └── terraform.tfvars.example
```

---

## Troubleshooting

**Terraform wants to recreate the instance after stop/start**  
→ Confirm the `lifecycle { ignore_changes = [associate_public_ip_address] }` block is present.

**Cannot SSH**  
→ Public IP changed → update Termius or re-run `./scripts/deploy.sh`.  
→ Prefer Tailscale for a stable private IP.

**Backend init fails**  
→ The S3 bucket named in `main.tf` must already exist.

**ARM / t4g issue**  
→ Change `instance_type = "t3.small"` and switch the AMI filter in `main.tf` to `amd64`.
