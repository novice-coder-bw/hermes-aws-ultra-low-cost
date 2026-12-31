#!/usr/bin/env bash
# deploy.sh — Ultra-low-cost Hermes Agent deploy
# Works on laptop and AWS CloudShell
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

command -v terraform >/dev/null 2>&1 || error "Terraform not found."
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found."
command -v curl      >/dev/null 2>&1 || error "curl not found."

step "Verifying AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not configured."

step "Detecting your public IP address..."
YOUR_IP=$(curl -sf https://checkip.amazonaws.com | tr -d '[:space:]')

if [[ -z "$YOUR_IP" ]]; then
  error "Could not detect your public IP."
fi

if ! echo "$YOUR_IP" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; then
  error "Unexpected IP format: '$YOUR_IP'"
fi

YOUR_IP_CIDR="${YOUR_IP}/32"
info "Your public IP: ${YOUR_IP_CIDR}"

if [[ ! -f "$TF_DIR/terraform.tfvars" ]]; then
  warn "terraform.tfvars not found — copying from example."
  cp "$TF_DIR/terraform.tfvars.example" "$TF_DIR/terraform.tfvars"
  info "Created terraform/terraform.tfvars. Edit key_pair_name if needed."
fi

cd "$TF_DIR"

step "Initialising Terraform..."
terraform init -upgrade

step "Validating configuration..."
terraform validate

step "Planning deployment (IP: ${YOUR_IP_CIDR})..."
terraform plan \
  -var="your_ip_cidr=${YOUR_IP_CIDR}" \
  -out=tfplan

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  step "Applying (auto-approved)..."
  terraform apply tfplan
else
  echo ""
  echo -e "${YELLOW}Review the plan above. Press Enter to apply or Ctrl-C to cancel.${NC}"
  read -r
  terraform apply tfplan
fi

rm -f tfplan

echo ""
echo -e "${GREEN}════════════════════════════════════════════════${NC}"
info "Deployment complete!"
echo ""
terraform output
echo -e "${GREEN}════════════════════════════════════════════════${NC}"
echo ""
info "No Elastic IP — public IP changes on every stop/start."
info "Update Termius after each start, or install Tailscale for a stable private IP."
echo ""
info "SSH:"
echo "  $(terraform output -raw ssh_command)"
echo ""
info "Hermes dashboard (after install):"
terraform output -raw hermes_dashboard_url
echo ""
