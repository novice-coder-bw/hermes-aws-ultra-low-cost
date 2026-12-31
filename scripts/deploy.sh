#!/usr/bin/env bash
# Deploy Hermes Agent (balanced low-cost setup)
# Usage: ./scripts/deploy.sh [--auto-approve]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
AUTO_APPROVE="${1:-}"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

command -v terraform >/dev/null 2>&1 || error "Terraform not found. Install: https://developer.hashicorp.com/terraform/downloads"
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found."
command -v curl      >/dev/null 2>&1 || error "curl not found."

step "Checking AWS credentials..."
aws sts get-caller-identity --output table || error "Run 'aws configure' first."

step "Detecting your public IP..."
YOUR_IP=$(curl -sf https://checkip.amazonaws.com | tr -d '[:space:]')
[[ -z "$YOUR_IP" ]] && error "Could not detect public IP."
echo "$YOUR_IP" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || error "Unexpected IP format: $YOUR_IP"
YOUR_IP_CIDR="${YOUR_IP}/32"
info "Your IP: $YOUR_IP_CIDR"

if [[ ! -f "$TF_DIR/terraform.tfvars" ]]; then
  warn "terraform.tfvars missing — copying from example."
  cp "$TF_DIR/terraform.tfvars.example" "$TF_DIR/terraform.tfvars"
  info "Edit terraform/terraform.tfvars and set key_pair_name, then re-run."
  exit 1
fi

cd "$TF_DIR"

step "terraform init"
terraform init -upgrade

step "terraform validate"
terraform validate

step "terraform plan"
terraform plan -var="your_ip_cidr=${YOUR_IP_CIDR}" -out=tfplan

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  step "terraform apply (auto-approved)"
  terraform apply tfplan
else
  echo ""
  echo -e "${YELLOW}Review the plan. Press Enter to apply, or Ctrl-C to cancel.${NC}"
  read -r
  terraform apply tfplan
fi

rm -f tfplan

echo ""
info "Deploy finished. Useful outputs:"
echo ""
terraform output
echo ""
info "SSH with the Elastic IP shown above. The address stays the same after stop/start."
echo ""
