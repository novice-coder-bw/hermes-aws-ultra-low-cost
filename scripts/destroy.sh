#!/usr/bin/env bash
# destroy.sh — Tear down all resources
# Usage: ./scripts/destroy.sh [--auto-approve]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
AUTO_APPROVE="${1:-}"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

command -v terraform >/dev/null 2>&1 || error "Terraform not found."
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found."

step "Verifying AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not configured."

cd "$TF_DIR"

YOUR_IP=$(curl -sf https://checkip.amazonaws.com | tr -d '[:space:]' || echo "0.0.0.0")
YOUR_IP_CIDR="${YOUR_IP}/32"

step "Planning destroy..."
terraform plan -destroy \
  -var="your_ip_cidr=${YOUR_IP_CIDR}" \
  -out=tfplan

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  step "Destroying (auto-approved)..."
  terraform apply tfplan
else
  echo ""
  echo -e "${YELLOW}This will permanently delete the EC2 instance and all related resources.${NC}"
  echo -e "${YELLOW}Press Enter to destroy or Ctrl-C to cancel.${NC}"
  read -r
  terraform apply tfplan
fi

rm -f tfplan

echo ""
info "All resources destroyed. No ongoing charges remain."
echo ""
