#!/usr/bin/env bash
# ============================================
#  MSFG Email Viewer Deploy Script
#  Publishes index.html to https://email.msfginfo.com/
#  Target: s3://msfginfo-emails/viewer/  +  CloudFront invalidation
# ============================================
set -euo pipefail

# ── Ensure aws CLI is in PATH (Homebrew on macOS) ──
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# ── Config (email.msfginfo.com) ──
BUCKET="msfginfo-emails"        # origin bucket (also holds email data under info_emails/)
PREFIX="viewer"                 # CloudFront OriginPath is /viewer, so the page lives here
CF_DISTRIBUTION="E3S27TB4ZLLKDW"
FILE="index.html"

# ── Colors ──
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; RED='\033[0;31m'; NC='\033[0m'

echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  MSFG Email Viewer Deploy${NC}"
echo -e "${CYAN}========================================${NC}"

# ── Preflight ──
command -v aws >/dev/null 2>&1 || { echo -e "${RED}aws CLI not found in PATH${NC}"; exit 1; }
[ -f "$FILE" ] || { echo -e "${RED}$FILE not found — run this from the repo root${NC}"; exit 1; }
if ! grep -q "listAllObjects" "$FILE"; then
  echo -e "${YELLOW}Warning: $FILE does not contain the paginated listAllObjects() code.${NC}"
  printf "${YELLOW}Deploy anyway? [y/N] ${NC}"; read -r ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || { echo "Aborted."; exit 1; }
fi

# ── Upload ──
echo -e "${CYAN}Uploading ${FILE} -> s3://${BUCKET}/${PREFIX}/${FILE}${NC}"
aws s3 cp "$FILE" "s3://${BUCKET}/${PREFIX}/${FILE}" --content-type "text/html"

# ── Invalidate CloudFront ──
echo -e "${CYAN}Invalidating CloudFront (${CF_DISTRIBUTION})...${NC}"
aws cloudfront create-invalidation --distribution-id "$CF_DISTRIBUTION" --paths "/" "/index.html" >/dev/null

echo -e "${GREEN}✓ Deployed. Live at https://email.msfginfo.com/ in ~30-60s.${NC}"
echo -e "${CYAN}Verify:${NC} curl -s \"https://email.msfginfo.com/?\$(date +%s)\" | grep -c listAllObjects   # expect 1"
