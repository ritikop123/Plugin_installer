#!/bin/bash
set -eo pipefail

# ================================================================
#   Arix Theme Standalone Password Registration Installer
#   Adds Password + Confirm Password fields to /auth/register
#   and logs users in directly without sending setup emails.
#   Repository: https://github.com/ritikop123/Plugin_installer
# ================================================================

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${CYAN}================================================================${NC}"
echo -e "${CYAN}  Arix Theme Password Registration Installer (/auth/register)   ${NC}"
echo -e "${CYAN}================================================================${NC}"

# 1. Root Check
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}[✗] Please run this script as root (sudo bash ...).${NC}"
  exit 1
fi

# 2. Locate Source Addon Directory & Pterodactyl Directory
ORIGIN_DIR="$(pwd)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
LOCAL_ADDON_DIR=""
if [ -n "$SCRIPT_DIR" ] && [ -d "${SCRIPT_DIR}/pterodactyl-addon" ]; then
  LOCAL_ADDON_DIR="${SCRIPT_DIR}/pterodactyl-addon"
elif [ -d "${ORIGIN_DIR}/pterodactyl-addon" ]; then
  LOCAL_ADDON_DIR="${ORIGIN_DIR}/pterodactyl-addon"
fi

PTERO_DIR="/var/www/pterodactyl"
if [ ! -d "$PTERO_DIR" ]; then
  if [ -f "artisan" ] && [ -d "resources/scripts" ]; then
    PTERO_DIR="$(pwd)"
  else
    echo -e "${RED}[✗] Cannot find Pterodactyl directory (/var/www/pterodactyl). Exiting.${NC}"
    exit 1
  fi
fi

cd "$PTERO_DIR"
echo -e "${GREEN}[✓] Working in Pterodactyl directory: ${PTERO_DIR}${NC}"
if [ -n "$LOCAL_ADDON_DIR" ]; then
  echo -e "${GREEN}[✓] Detected local addon directory: ${LOCAL_ADDON_DIR}${NC}"
fi

# 3. Create Safe Backup & Rollback Handler
BACKUP_DIR="/var/backups/arix-register-password/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
[ -f "routes/auth.php" ] && cp "routes/auth.php" "$BACKUP_DIR/auth.php" || true
[ -f "resources/scripts/components/auth/RegisterContainer.tsx" ] && cp "resources/scripts/components/auth/RegisterContainer.tsx" "$BACKUP_DIR/RegisterContainer.tsx" || true
[ -f "resources/scripts/api/auth/register.ts" ] && cp "resources/scripts/api/auth/register.ts" "$BACKUP_DIR/register.ts" || true
[ -f "resources/scripts/components/server/console/ServerDetailsBlock.tsx" ] && cp "resources/scripts/components/server/console/ServerDetailsBlock.tsx" "$BACKUP_DIR/ServerDetailsBlock.tsx" || true
echo -e "${GREEN}[✓] Backup created at: ${BACKUP_DIR}${NC}"

rollback() {
  local failed_line="$1"
  local failed_cmd="$2"
  local failed_code="$3"
  echo -e "\n${RED}[✗] Installation failed on line ${failed_line}! Command: '${failed_cmd}' exited with code ${failed_code}.${NC}"
  echo -e "${YELLOW}[*] Rolling back Password Registration changes...${NC}"
  [ -f "$BACKUP_DIR/auth.php" ] && cp "$BACKUP_DIR/auth.php" "routes/auth.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/RegisterContainer.tsx" ] && cp "$BACKUP_DIR/RegisterContainer.tsx" "resources/scripts/components/auth/RegisterContainer.tsx" 2>/dev/null || true
  [ -f "$BACKUP_DIR/register.ts" ] && cp "$BACKUP_DIR/register.ts" "resources/scripts/api/auth/register.ts" 2>/dev/null || true
  [ -f "$BACKUP_DIR/ServerDetailsBlock.tsx" ] && cp "$BACKUP_DIR/ServerDetailsBlock.tsx" "resources/scripts/components/server/console/ServerDetailsBlock.tsx" 2>/dev/null || true
  rm -f /tmp/ptero_patch_register_password.php /tmp/ptero_fix_server_details.php
  chmod -R 755 public 2>/dev/null || true
  chown -R www-data:www-data "$PTERO_DIR" 2>/dev/null || chown -R nginx:nginx "$PTERO_DIR" 2>/dev/null || true
  echo -e "${YELLOW}[!] Restored backup from ${BACKUP_DIR}.${NC}"
  exit 1
}

trap 'rollback "$LINENO" "$BASH_COMMAND" "$?"' ERR

CACHE_BUST="$(date +%s%N)"

fetch_addon_file() {
  local filename="$1"
  local target="$2"
  if [ -n "$LOCAL_ADDON_DIR" ] && [ -f "${LOCAL_ADDON_DIR}/${filename}" ]; then
    echo -e "    ${GREEN}[✓] Using local copy:${NC} ${filename}"
    cp -f "${LOCAL_ADDON_DIR}/${filename}" "$target"
  else
    curl -fsSL -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' \
      "https://raw.githubusercontent.com/ritikop123/Plugin_installer/main/pterodactyl-addon/${filename}?t=${CACHE_BUST}" \
      -o "$target"
  fi
}

# 4. Install PasswordRegisterController & Apply Auth Patches
echo -e "${CYAN}[*] Installing Password Registration (/auth/register direct password, no email)...${NC}"
mkdir -p "app/Http/Controllers/Auth"
fetch_addon_file "PasswordRegisterController.php" "app/Http/Controllers/Auth/PasswordRegisterController.php"

rm -f "/tmp/ptero_patch_register_password.php"
fetch_addon_file "patch-register-password.php" "/tmp/ptero_patch_register_password.php"
php /tmp/ptero_patch_register_password.php
rm -f /tmp/ptero_patch_register_password.php

[ -f "routes/auth.php" ] && php -l "routes/auth.php"
php -l "app/Http/Controllers/Auth/PasswordRegisterController.php"

# 5. Repair leftover broken usage={} in ServerDetailsBlock.tsx if an earlier suite patch left one
cat << 'PHP_FIX_DETAILS_EOF' > /tmp/ptero_fix_server_details.php
<?php
$candidates = [
    'resources/scripts/components/server/console/ServerDetailsBlock.tsx',
    'resources/scripts/components/server/ServerDetailsBlock.tsx',
];
foreach ($candidates as $fp) {
    if (!file_exists($fp)) {
        continue;
    }
    $c = file_get_contents($fp);
    if ($c === false || !preg_match('/usage=\{\s*\}/', $c)) {
        continue;
    }
    $orig = $c;
    // Remove any <StatsBlock ...> element whose props contain an empty usage={}
    // (using brace-depth tracking so nested JSX props like icon={<Icon />} are never split).
    $offset = 0;
    while (($pos = strpos($c, '<StatsBlock', $offset)) !== false) {
        $nextCh = $c[$pos + 11] ?? '';
        if ($nextCh !== '' && !ctype_space($nextCh) && $nextCh !== '>' && $nextCh !== '/') {
            $offset = $pos + 11;
            continue;
        }
        $lineStart = strrpos(substr($c, 0, $pos), "\n");
        $lineStart = ($lineStart === false) ? 0 : $lineStart + 1;
        $len = strlen($c);
        $braceDepth = 0;
        $inSingle = false;
        $inDouble = false;
        $inBacktick = false;
        $endPos = null;
        for ($i = $pos + 11; $i < $len; $i++) {
            $ch = $c[$i];
            $nxt = ($i + 1 < $len) ? $c[$i + 1] : '';
            if ($inSingle) {
                if ($ch === '\\') { $i++; continue; }
                if ($ch === "'") $inSingle = false;
                continue;
            }
            if ($inDouble) {
                if ($ch === '\\') { $i++; continue; }
                if ($ch === '"') $inDouble = false;
                continue;
            }
            if ($inBacktick) {
                if ($ch === '\\') { $i++; continue; }
                if ($ch === '`') $inBacktick = false;
                continue;
            }
            if ($ch === "'") { $inSingle = true; continue; }
            if ($ch === '"') { $inDouble = true; continue; }
            if ($ch === '`') { $inBacktick = true; continue; }
            if ($ch === '{') { $braceDepth++; continue; }
            if ($ch === '}') { $braceDepth = max(0, $braceDepth - 1); continue; }
            if ($braceDepth === 0 && $ch === '/' && $nxt === '>') {
                $endPos = $i + 2;
                break;
            }
            if ($braceDepth === 0 && $ch === '>') {
                $closeTagPos = stripos($c, '</StatsBlock>', $i + 1);
                if ($closeTagPos !== false) {
                    $endPos = $closeTagPos + strlen('</StatsBlock>');
                }
                break;
            }
        }
        if ($endPos === null) {
            $offset = $pos + 11;
            continue;
        }
        $block = substr($c, $lineStart, $endPos - $lineStart);
        if (preg_match('/\busage=\{\s*\}/', $block)) {
            $trailingNl = (substr($c, $endPos, 2) === "\r\n") ? 2 : ((substr($c, $endPos, 1) === "\n") ? 1 : 0);
            $c = substr($c, 0, $lineStart) . substr($c, $endPos + $trailingNl);
            $offset = $lineStart;
            continue;
        }
        $offset = $endPos;
    }
    // Safety fallback if usage={} remains outside a StatsBlock tag.
    if (preg_match('/\busage=\{\s*\}/', $c)) {
        $c = preg_replace('/\busage=\{\s*\}/', "usage={'—'}", $c);
    }
    if ($c !== $orig) {
        file_put_contents($fp, $c);
        echo "[✓] Repaired empty usage={} JSX attribute in {$fp}\n";
    }
}
PHP_FIX_DETAILS_EOF
php /tmp/ptero_fix_server_details.php
rm -f /tmp/ptero_fix_server_details.php

# 6. Rebuild Frontend Assets
echo -e "${CYAN}[*] Building production frontend assets (yarn build:production)...${NC}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=4096}"

if command -v yarn &> /dev/null; then
  if [ -d "node_modules" ]; then
    yarn build:production || (yarn --frozen-lockfile && yarn build:production) || (yarn && yarn build:production)
  else
    yarn --frozen-lockfile || yarn
    yarn build:production
  fi
elif command -v npm &> /dev/null; then
  [ -d "node_modules" ] || npm install
  npm run build:production
else
  echo -e "${RED}[✗] No package manager found (yarn or npm required).${NC}"
  false
fi

chmod -R 755 public 2>/dev/null || true

# 7. Clear Caches & Reload Web Services
echo -e "${CYAN}[*] Clearing application and view caches...${NC}"
php artisan optimize:clear 2>/dev/null || true
php artisan view:clear 2>/dev/null || true
php artisan config:clear 2>/dev/null || true
php artisan route:clear 2>/dev/null || true
php artisan cache:clear 2>/dev/null || true

systemctl reload php8.3-fpm 2>/dev/null || systemctl reload php8.2-fpm 2>/dev/null || systemctl reload php8.1-fpm 2>/dev/null || systemctl reload php-fpm 2>/dev/null || true
systemctl reload nginx 2>/dev/null || systemctl reload apache2 2>/dev/null || true

WRAPPER_FILE="resources/views/templates/wrapper.blade.php"
if [ -f "$WRAPPER_FILE" ]; then
  touch "$WRAPPER_FILE" 2>/dev/null || true
fi

chown -R www-data:www-data "$PTERO_DIR" 2>/dev/null || chown -R nginx:nginx "$PTERO_DIR" 2>/dev/null || true

trap - ERR

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}  ✓ PASSWORD REGISTRATION INSTALLED SUCCESSFULLY!               ${NC}"
echo -e "${GREEN}================================================================${NC}"
echo -e "• ${CYAN}Endpoint${NC}: ${BOLD}/auth/register${NC}"
echo -e "• Users choose ${BOLD}Password${NC} & ${BOLD}Confirm Password${NC} directly and log in immediately (no password-setup email sent)."
echo -e "${GREEN}================================================================${NC}"
