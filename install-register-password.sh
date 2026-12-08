#!/bin/bash
set -eo pipefail

# ================================================================
#   Arix Theme Password Registration Setup (/auth/register)
#   Adds Password + Confirm Password fields and skips setup emails
#   Repository: https://github.com/ritikop123/Plugin_installer
# ================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
if [ -n "$SCRIPT_DIR" ] && [ -f "${SCRIPT_DIR}/install-arix.sh" ]; then
  exec bash "${SCRIPT_DIR}/install-arix.sh" register-password "$@"
fi

exec bash <(curl -sH "Cache-Control: no-cache" "https://raw.githubusercontent.com/ritikop123/Plugin_installer/main/install-arix.sh?$(date +%s)") register-password "$@"
