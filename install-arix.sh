#!/bin/bash
set -eo pipefail

# ================================================================
#    Arix Theme Unified Addon Suite (Clean Native Build)
#    Plugins, Mods, Modpacks, Software, & Options for Pterodactyl Panel
#    Repository: https://github.com/ritikop123/Plugin_installer
# ================================================================

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${CYAN}================================================================${NC}"
echo -e "${CYAN}    Arix Theme Unified Addon Suite (Plugins, Mods, Modpacks, Software, Options) ${NC}"
echo -e "${CYAN}           https://github.com/ritikop123/Plugin_installer       ${NC}"
echo -e "${CYAN}================================================================${NC}"

# 1. Root Check
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}[✗] Please run this script as root (sudo bash ...).${NC}"
  exit 1
fi

# 2. Locate Pterodactyl Installation & Source Addon Directory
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
  echo -e "${YELLOW}[!] Default /var/www/pterodactyl not found. Checking current directory...${NC}"
  if [ -f "artisan" ] && [ -d "resources/scripts" ]; then
    PTERO_DIR="$(pwd)"
  else
    echo -e "${RED}[✗] Cannot find Pterodactyl directory. Exiting.${NC}"
    exit 1
  fi
fi

cd "$PTERO_DIR"
echo -e "${GREEN}[✓] Working in Pterodactyl directory: ${PTERO_DIR}${NC}"
if [ -n "$LOCAL_ADDON_DIR" ]; then
  echo -e "${GREEN}[✓] Detected local addon directory: ${LOCAL_ADDON_DIR}${NC}"
fi

# 3. Check Required Files
ROUTES_TS="resources/scripts/routers/routes.ts"
ROUTES_PHP="routes/api-client.php"
SERVER_ROUTER="resources/scripts/routers/ServerRouter.tsx"

if [ ! -f "$ROUTES_TS" ] || [ ! -f "$ROUTES_PHP" ]; then
  echo -e "${RED}[✗] Required Pterodactyl files ($ROUTES_TS or $ROUTES_PHP) missing.${NC}"
  exit 1
fi

# Check what is currently installed
HAS_EXISTING_PLUGINS=false
[ -f "app/Http/Controllers/Api/Client/Servers/PluginInstallerController.php" ] && HAS_EXISTING_PLUGINS=true

HAS_EXISTING_MODS=false
[ -f "app/Http/Controllers/Api/Client/Servers/ModInstallerController.php" ] && HAS_EXISTING_MODS=true

HAS_EXISTING_MODPACKS=false
[ -f "app/Http/Controllers/Api/Client/Servers/ModpackInstallerController.php" ] && HAS_EXISTING_MODPACKS=true

HAS_EXISTING_SOFTWARE=false
[ -f "app/Http/Controllers/Api/Client/Servers/SoftwareInstallerController.php" ] && HAS_EXISTING_SOFTWARE=true

HAS_EXISTING_OPTIONS=false
[ -f "app/Http/Controllers/Api/Client/Servers/OptionsController.php" ] && HAS_EXISTING_OPTIONS=true

HAS_EXISTING_PLAYERS=false
[ -f "app/Http/Controllers/Api/Client/Servers/PlayerManagerController.php" ] && HAS_EXISTING_PLAYERS=true

HAS_EXISTING_WORLDS=false
[ -f "app/Http/Controllers/Api/Client/Servers/WorldManagerController.php" ] && HAS_EXISTING_WORLDS=true

HAS_EXISTING_DEMO=false
[ -f "app/Services/Demo/DemoPanelService.php" ] && HAS_EXISTING_DEMO=true

HAS_EXISTING_REGISTER_PASSWORD=false
[ -f "app/Http/Controllers/Auth/PasswordRegisterController.php" ] && HAS_EXISTING_REGISTER_PASSWORD=true

# 4. Determine What to Install
CHOICE="${1:-}"

if [ -z "$CHOICE" ]; then
  if [ -t 0 ]; then
    echo -e "\n${BOLD}Select an installation option:${NC}"
    echo -e "  ${CYAN}1)${NC} ${BOLD}All: Plugins + Mods + Modpacks + Software + Options + Players + Worlds + Demo Preview + Password Register${NC} ${GREEN}(Recommended)${NC}"
    echo -e "  ${CYAN}2)${NC} Plugin Installer only (/plugins)"
    echo -e "  ${CYAN}3)${NC} Mods Installer only (/mods)"
    echo -e "  ${CYAN}4)${NC} Modpacks Installer only (/modpacks)"
    echo -e "  ${CYAN}5)${NC} Software Installer only (/software)"
    echo -e "  ${CYAN}6)${NC} Server Options & Properties only (/options)"
    echo -e "  ${CYAN}7)${NC} Player Manager only (/players)"
    echo -e "  ${CYAN}8)${NC} World Manager only (/worlds & /world)"
    echo -e "  ${CYAN}9)${NC} Demo Account & Dummy Server Preview (demo@gmail.com / demo)"
    echo -e "  ${CYAN}10)${NC} Password Registration only (/auth/register direct password, no setup email)"
    echo -e "  ${CYAN}11)${NC} Uninstall All"
    read -r -p "Enter choice [1-11] (Default: 1): " USER_INPUT
    USER_INPUT="${USER_INPUT:-1}"
    case "$USER_INPUT" in
      1) CHOICE="all" ;;
      2) CHOICE="plugins" ;;
      3) CHOICE="mods" ;;
      4) CHOICE="modpacks" ;;
      5) CHOICE="software" ;;
      6) CHOICE="options" ;;
      7) CHOICE="players" ;;
      8) CHOICE="worlds" ;;
      9) CHOICE="demo" ;;
      10) CHOICE="register-password" ;;
      11) CHOICE="uninstall" ;;
      *) CHOICE="all" ;;
    esac
  else
    # Piped via curl (non-interactive): default to installing all
    CHOICE="all"
  fi
fi

INSTALL_DEMO=false
INSTALL_REGISTER_PASSWORD=false
case "$CHOICE" in
  all|both)
    INSTALL_PLUGINS=true
    INSTALL_MODS=true
    INSTALL_MODPACKS=true
    INSTALL_SOFTWARE=true
    INSTALL_OPTIONS=true
    INSTALL_PLAYERS=true
    INSTALL_WORLDS=true
    INSTALL_DEMO=true
    INSTALL_REGISTER_PASSWORD=true
    echo -e "${GREEN}[*] Selected mode: Installing ALL addons (Plugins + Mods + Modpacks + Software + Options + Players + Worlds + Demo Preview + Password Register)...${NC}"
    ;;
  plugins|plugin)
    INSTALL_PLUGINS=true
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    echo -e "${GREEN}[*] Selected mode: Installing Plugin Installer only...${NC}"
    ;;
  mods|mod)
    INSTALL_PLUGINS=false
    INSTALL_MODS=true
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    echo -e "${GREEN}[*] Selected mode: Installing Mods Installer only...${NC}"
    ;;
  modpacks|modpack)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=true
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    echo -e "${GREEN}[*] Selected mode: Installing Modpacks Installer only...${NC}"
    ;;
  software)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=true
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    echo -e "${GREEN}[*] Selected mode: Installing Software Installer only...${NC}"
    ;;
  options|option|properties)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=true
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    echo -e "${GREEN}[*] Selected mode: Installing Server Options & Properties only...${NC}"
    ;;
  players|player)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=true
    INSTALL_WORLDS=false
    echo -e "${GREEN}[*] Selected mode: Installing Player Manager only...${NC}"
    ;;
  worlds|world)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=true
    echo -e "${GREEN}[*] Selected mode: Installing World Manager only...${NC}"
    ;;
  demo|preview)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    INSTALL_DEMO=true
    echo -e "${GREEN}[*] Selected mode: Installing Demo Account & Dummy Server Preview...${NC}"
    ;;
  register|register-password|auth-register)
    INSTALL_PLUGINS=false
    INSTALL_MODS=false
    INSTALL_MODPACKS=false
    INSTALL_SOFTWARE=false
    INSTALL_OPTIONS=false
    INSTALL_PLAYERS=false
    INSTALL_WORLDS=false
    INSTALL_REGISTER_PASSWORD=true
    echo -e "${GREEN}[*] Selected mode: Installing Password Registration (/auth/register direct password, no email)...${NC}"
    ;;
  uninstall)
    echo -e "${YELLOW}[*] Selected mode: Uninstalling addons...${NC}"
    bash <(curl -sH 'Cache-Control: no-cache' "https://raw.githubusercontent.com/ritikop123/Plugin_installer/main/uninstall-arix.sh?$(date +%s)")
    exit 0
    ;;
  *)
    INSTALL_PLUGINS=true
    INSTALL_MODS=true
    INSTALL_MODPACKS=true
    INSTALL_SOFTWARE=true
    INSTALL_OPTIONS=true
    INSTALL_PLAYERS=true
    INSTALL_WORLDS=true
    INSTALL_DEMO=true
    INSTALL_REGISTER_PASSWORD=true
    echo -e "${GREEN}[*] Defaulting to: Installing ALL addons...${NC}"
    ;;
esac

# Retain existing addons if user installs one individually
ENABLE_PLUGINS=false
if [ "$INSTALL_PLUGINS" = true ] || [ "$HAS_EXISTING_PLUGINS" = true ]; then
  ENABLE_PLUGINS=true
fi

ENABLE_MODS=false
if [ "$INSTALL_MODS" = true ] || [ "$HAS_EXISTING_MODS" = true ]; then
  ENABLE_MODS=true
fi

ENABLE_MODPACKS=false
if [ "$INSTALL_MODPACKS" = true ] || [ "$HAS_EXISTING_MODPACKS" = true ]; then
  ENABLE_MODPACKS=true
fi

ENABLE_SOFTWARE=false
if [ "$INSTALL_SOFTWARE" = true ] || [ "$HAS_EXISTING_SOFTWARE" = true ]; then
  ENABLE_SOFTWARE=true
fi

ENABLE_OPTIONS=false
if [ "$INSTALL_OPTIONS" = true ] || [ "$HAS_EXISTING_OPTIONS" = true ]; then
  ENABLE_OPTIONS=true
fi

ENABLE_PLAYERS=false
if [ "$INSTALL_PLAYERS" = true ] || [ "$HAS_EXISTING_PLAYERS" = true ]; then
  ENABLE_PLAYERS=true
fi

ENABLE_WORLDS=false
if [ "$INSTALL_WORLDS" = true ] || [ "$HAS_EXISTING_WORLDS" = true ]; then
  ENABLE_WORLDS=true
fi

ENABLE_DEMO=false
if [ "$INSTALL_DEMO" = true ] || [ "$HAS_EXISTING_DEMO" = true ]; then
  ENABLE_DEMO=true
fi

ENABLE_REGISTER_PASSWORD=false
if [ "$INSTALL_REGISTER_PASSWORD" = true ] || [ "$HAS_EXISTING_REGISTER_PASSWORD" = true ]; then
  ENABLE_REGISTER_PASSWORD=true
fi

# 5. Create Safe Backup
BACKUP_DIR="/var/backups/arix-addon-installer/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
cp "$ROUTES_TS" "$BACKUP_DIR/routes.ts"
cp "$ROUTES_PHP" "$BACKUP_DIR/api-client.php"
[ -f "$SERVER_ROUTER" ] && cp "$SERVER_ROUTER" "$BACKUP_DIR/ServerRouter.tsx" || true
[ -f "resources/views/admin/servers/new.blade.php" ] && cp "resources/views/admin/servers/new.blade.php" "$BACKUP_DIR/new.blade.php" || true
[ -f "resources/views/admin/servers/view/details.blade.php" ] && cp "resources/views/admin/servers/view/details.blade.php" "$BACKUP_DIR/details.blade.php" || true
[ -f "resources/views/admin/servers/view/build.blade.php" ] && cp "resources/views/admin/servers/view/build.blade.php" "$BACKUP_DIR/build.blade.php" || true
[ -f "app/Http/Controllers/Admin/Servers/CreateServerController.php" ] && cp "app/Http/Controllers/Admin/Servers/CreateServerController.php" "$BACKUP_DIR/CreateServerController.php" || true
[ -f "app/Http/Controllers/Admin/ServersController.php" ] && cp "app/Http/Controllers/Admin/ServersController.php" "$BACKUP_DIR/ServersController.php" || true
[ -f "app/Console/Kernel.php" ] && cp "app/Console/Kernel.php" "$BACKUP_DIR/Kernel.php" || true
[ -f "app/Models/Server.php" ] && cp "app/Models/Server.php" "$BACKUP_DIR/Server.php" || true
[ -f "app/Services/Servers/ServerConfigurationStructureService.php" ] && cp "app/Services/Servers/ServerConfigurationStructureService.php" "$BACKUP_DIR/ServerConfigurationStructureService.php" || true
[ -f "app/Http/Kernel.php" ] && cp "app/Http/Kernel.php" "$BACKUP_DIR/HttpKernel.php" || true
[ -f "app/Models/User.php" ] && cp "app/Models/User.php" "$BACKUP_DIR/User.php" || true
[ -f "app/Transformers/Api/Client/AccountTransformer.php" ] && cp "app/Transformers/Api/Client/AccountTransformer.php" "$BACKUP_DIR/AccountTransformer.php" || true
[ -f "app/Transformers/Api/Client/ServerTransformer.php" ] && cp "app/Transformers/Api/Client/ServerTransformer.php" "$BACKUP_DIR/ClientServerTransformer.php" || true
[ -f "resources/scripts/api/server/getServer.ts" ] && cp "resources/scripts/api/server/getServer.ts" "$BACKUP_DIR/getServer.ts" || true
[ -f "resources/scripts/api/getServers.ts" ] && cp "resources/scripts/api/getServers.ts" "$BACKUP_DIR/getServers.ts" || true
[ -f "resources/scripts/plugins/Websocket.ts" ] && cp "resources/scripts/plugins/Websocket.ts" "$BACKUP_DIR/Websocket.ts" || true
[ -f "resources/scripts/components/App.tsx" ] && cp "resources/scripts/components/App.tsx" "$BACKUP_DIR/App.tsx" || true
[ -f "routes/auth.php" ] && cp "routes/auth.php" "$BACKUP_DIR/auth.php" || true
[ -f "resources/scripts/components/auth/RegisterContainer.tsx" ] && cp "resources/scripts/components/auth/RegisterContainer.tsx" "$BACKUP_DIR/RegisterContainer.tsx" || true
[ -f "resources/scripts/api/auth/register.ts" ] && cp "resources/scripts/api/auth/register.ts" "$BACKUP_DIR/register.ts" || true

echo -e "${GREEN}[✓] Backup created at: ${BACKUP_DIR}${NC}"

# Setup Automatic Rollback on Failure
rollback() {
  local failed_line="$1"
  local failed_cmd="$2"
  local failed_code="$3"
  echo -e "\n${RED}[✗] Installation failed on line ${failed_line}! Command: '${failed_cmd}' exited with code ${failed_code}.${NC}"
  echo -e "${YELLOW}[*] Rolling back to original state...${NC}"
  cp "$BACKUP_DIR/routes.ts" "$ROUTES_TS" 2>/dev/null || true
  cp "$BACKUP_DIR/api-client.php" "$ROUTES_PHP" 2>/dev/null || true
  [ -f "$BACKUP_DIR/ServerRouter.tsx" ] && cp "$BACKUP_DIR/ServerRouter.tsx" "$SERVER_ROUTER" 2>/dev/null || true
  [ -f "$BACKUP_DIR/new.blade.php" ] && cp "$BACKUP_DIR/new.blade.php" "resources/views/admin/servers/new.blade.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/details.blade.php" ] && cp "$BACKUP_DIR/details.blade.php" "resources/views/admin/servers/view/details.blade.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/build.blade.php" ] && cp "$BACKUP_DIR/build.blade.php" "resources/views/admin/servers/view/build.blade.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/CreateServerController.php" ] && cp "$BACKUP_DIR/CreateServerController.php" "app/Http/Controllers/Admin/Servers/CreateServerController.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/ServersController.php" ] && cp "$BACKUP_DIR/ServersController.php" "app/Http/Controllers/Admin/ServersController.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/Kernel.php" ] && cp "$BACKUP_DIR/Kernel.php" "app/Console/Kernel.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/Server.php" ] && cp "$BACKUP_DIR/Server.php" "app/Models/Server.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/ServerConfigurationStructureService.php" ] && cp "$BACKUP_DIR/ServerConfigurationStructureService.php" "app/Services/Servers/ServerConfigurationStructureService.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/HttpKernel.php" ] && cp "$BACKUP_DIR/HttpKernel.php" "app/Http/Kernel.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/User.php" ] && cp "$BACKUP_DIR/User.php" "app/Models/User.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/AccountTransformer.php" ] && cp "$BACKUP_DIR/AccountTransformer.php" "app/Transformers/Api/Client/AccountTransformer.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/ClientServerTransformer.php" ] && cp "$BACKUP_DIR/ClientServerTransformer.php" "app/Transformers/Api/Client/ServerTransformer.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/getServer.ts" ] && cp "$BACKUP_DIR/getServer.ts" "resources/scripts/api/server/getServer.ts" 2>/dev/null || true
  [ -f "$BACKUP_DIR/getServers.ts" ] && cp "$BACKUP_DIR/getServers.ts" "resources/scripts/api/getServers.ts" 2>/dev/null || true
  [ -f "$BACKUP_DIR/Websocket.ts" ] && cp "$BACKUP_DIR/Websocket.ts" "resources/scripts/plugins/Websocket.ts" 2>/dev/null || true
  [ -f "$BACKUP_DIR/App.tsx" ] && cp "$BACKUP_DIR/App.tsx" "resources/scripts/components/App.tsx" 2>/dev/null || true
  [ -f "$BACKUP_DIR/auth.php" ] && cp "$BACKUP_DIR/auth.php" "routes/auth.php" 2>/dev/null || true
  [ -f "$BACKUP_DIR/RegisterContainer.tsx" ] && cp "$BACKUP_DIR/RegisterContainer.tsx" "resources/scripts/components/auth/RegisterContainer.tsx" 2>/dev/null || true
  [ -f "$BACKUP_DIR/register.ts" ] && cp "$BACKUP_DIR/register.ts" "resources/scripts/api/auth/register.ts" 2>/dev/null || true
  rm -f /tmp/ptero_clean_api.php /tmp/ptero_reg_api.php /tmp/ptero_reg_routes.php /tmp/ptero_patch_auto_suspend.php /tmp/ptero_patch_demo.php /tmp/ptero_patch_register_password.php
  chmod -R 755 public 2>/dev/null || true
  chown -R www-data:www-data "$PTERO_DIR" 2>/dev/null || chown -R nginx:nginx "$PTERO_DIR" 2>/dev/null || true
  echo -e "${YELLOW}[!] Original files restored from ${BACKUP_DIR}.${NC}"
  exit 1
}

trap 'rollback "$LINENO" "$BASH_COMMAND" "$?"' ERR

# 6. Clean Prior Configurations & Reinstalled Files
echo -e "${CYAN}[*] Cleaning old configurations...${NC}"

if [ "$INSTALL_PLUGINS" = true ]; then
  rm -rf "resources/scripts/components/server/plugin-installer" 2>/dev/null || true
  rm -f "app/Http/Controllers/Api/Client/Servers/PluginInstallerController.php" 2>/dev/null || true
fi

if [ "$INSTALL_MODS" = true ]; then
  rm -rf "resources/scripts/components/server/mod-installer" 2>/dev/null || true
  rm -f "app/Http/Controllers/Api/Client/Servers/ModInstallerController.php" 2>/dev/null || true
fi

if [ "$INSTALL_MODPACKS" = true ]; then
  rm -rf "resources/scripts/components/server/modpack-installer" 2>/dev/null || true
  rm -f "app/Http/Controllers/Api/Client/Servers/ModpackInstallerController.php" 2>/dev/null || true
fi

if [ "$INSTALL_SOFTWARE" = true ]; then
  rm -rf "resources/scripts/components/server/software-installer" 2>/dev/null || true
  rm -f "app/Http/Controllers/Api/Client/Servers/SoftwareInstallerController.php" 2>/dev/null || true
fi

if [ "$INSTALL_OPTIONS" = true ]; then
  rm -rf "resources/scripts/components/server/options" 2>/dev/null || true
  rm -f "app/Http/Controllers/Api/Client/Servers/OptionsController.php" 2>/dev/null || true
fi

if [ "$INSTALL_PLAYERS" = true ]; then
  rm -rf "resources/scripts/components/server/player-manager" 2>/dev/null || true
  rm -f "app/Http/Controllers/Api/Client/Servers/PlayerManagerController.php" 2>/dev/null || true
fi

sed -i '/PluginInstallerContainer/d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '/ModInstallerContainer/d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '/ModpackInstallerContainer/d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '/SoftwareInstallerContainer/d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '/OptionsContainer/d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '/PlayerManagerContainer/d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/plugins#d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/mods#d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/modpacks#d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/software#d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/options#d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/players#d' "$SERVER_ROUTER" 2>/dev/null || true
sed -i '\#/mcplugins#d' "$SERVER_ROUTER" 2>/dev/null || true

rm -f "resources/scripts/routers/ServerRouter.tsx.bak" 2>/dev/null || true
rm -f "routes/api-client.php.bak" 2>/dev/null || true
rm -f "resources/scripts/routers/routes.ts.bak" 2>/dev/null || true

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

# 7. Download Plugin Installer (if installing plugins)
if [ "$INSTALL_PLUGINS" = true ]; then
  echo -e "${CYAN}[*] Obtaining Plugin Installer files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "PluginInstallerController.php" "app/Http/Controllers/Api/Client/Servers/PluginInstallerController.php"

  mkdir -p "resources/scripts/components/server/plugin-installer"
  fetch_addon_file "PluginInstallerContainer.tsx" "resources/scripts/components/server/plugin-installer/PluginInstallerContainer.tsx"
fi

# 8. Download Mods Installer (if installing mods)
if [ "$INSTALL_MODS" = true ]; then
  echo -e "${CYAN}[*] Obtaining Mods Installer files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "ModInstallerController.php" "app/Http/Controllers/Api/Client/Servers/ModInstallerController.php"

  mkdir -p "resources/scripts/components/server/mod-installer"
  fetch_addon_file "ModInstallerContainer.tsx" "resources/scripts/components/server/mod-installer/ModInstallerContainer.tsx"
fi

# 9. Download Modpacks Installer (if installing modpacks)
if [ "$INSTALL_MODPACKS" = true ]; then
  echo -e "${CYAN}[*] Obtaining Modpacks Installer files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "ModpackInstallerController.php" "app/Http/Controllers/Api/Client/Servers/ModpackInstallerController.php"

  mkdir -p "resources/scripts/components/server/modpack-installer"
  fetch_addon_file "ModpackInstallerContainer.tsx" "resources/scripts/components/server/modpack-installer/ModpackInstallerContainer.tsx"
fi

# 10. Download Software Installer (if installing software)
if [ "$INSTALL_SOFTWARE" = true ]; then
  echo -e "${CYAN}[*] Obtaining Software Installer files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "SoftwareInstallerController.php" "app/Http/Controllers/Api/Client/Servers/SoftwareInstallerController.php"

  mkdir -p "resources/scripts/components/server/software-installer"
  fetch_addon_file "SoftwareInstallerContainer.tsx" "resources/scripts/components/server/software-installer/SoftwareInstallerContainer.tsx"
fi

# 11. Download Server Options & Properties (if installing options)
if [ "$INSTALL_OPTIONS" = true ]; then
  echo -e "${CYAN}[*] Obtaining Server Options & Properties files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "OptionsController.php" "app/Http/Controllers/Api/Client/Servers/OptionsController.php"

  mkdir -p "resources/scripts/components/server/options"
  fetch_addon_file "OptionsContainer.tsx" "resources/scripts/components/server/options/OptionsContainer.tsx"

  # Download Sagarmatha default server logos & ensure public/resourcepacks directory exists
  mkdir -p "public/images"
  fetch_addon_file "logo_highqualtiy.png" "public/images/sagarmatha_logo.png" 2>/dev/null || true
  fetch_addon_file "logo_minecraft.png" "public/images/sagarmatha_mc_logo.png" 2>/dev/null || true

  mkdir -p "public/resourcepacks"
  chmod 755 "public/resourcepacks" 2>/dev/null || true
  chown -R www-data:www-data "public/resourcepacks" 2>/dev/null || chown -R nginx:nginx "public/resourcepacks" 2>/dev/null || true
fi

# 12. Download Player Manager (if installing players)
if [ "$INSTALL_PLAYERS" = true ]; then
  echo -e "${CYAN}[*] Obtaining Player Manager files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "PlayerManagerController.php" "app/Http/Controllers/Api/Client/Servers/PlayerManagerController.php"

  mkdir -p "resources/scripts/components/server/player-manager"
  fetch_addon_file "PlayerManagerContainer.tsx" "resources/scripts/components/server/player-manager/PlayerManagerContainer.tsx"
fi

# 13. Download World Manager (if installing worlds)
if [ "$INSTALL_WORLDS" = true ]; then
  echo -e "${CYAN}[*] Obtaining World Manager files...${NC}"
  mkdir -p "app/Http/Controllers/Api/Client/Servers"
  fetch_addon_file "WorldManagerController.php" "app/Http/Controllers/Api/Client/Servers/WorldManagerController.php"

  mkdir -p "resources/scripts/components/server/world-manager"
  fetch_addon_file "WorldManagerContainer.tsx" "resources/scripts/components/server/world-manager/WorldManagerContainer.tsx"
fi

# 11. Register API Routes in routes/api-client.php
echo -e "${CYAN}[*] Registering API routes in routes/api-client.php...${NC}"

cat << 'PHP_REG_API_EOF' > /tmp/ptero_reg_api.php
<?php
$file = $argv[1];
$enablePlugins = ($argv[2] === 'true');
$enableMods = ($argv[3] === 'true');
$enableModpacks = ($argv[4] === 'true');
$enableSoftware = ($argv[5] === 'true');
$enableOptions = (isset($argv[6]) && $argv[6] === 'true');
$enablePlayers = (isset($argv[7]) && $argv[7] === 'true');
$enableWorlds = (isset($argv[8]) && $argv[8] === 'true');

if (!file_exists($file)) {
    exit(0);
}

$c = file_get_contents($file);

// Clean old routes
$c = preg_replace('/\/\*\s*>>>\s*ARIX PLUGIN INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX PLUGIN INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/\/\*\s*>>>\s*ARIX MOD INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX MOD INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/\/\*\s*>>>\s*ARIX MODPACK INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX MODPACK INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/\/\*\s*>>>\s*ARIX SOFTWARE INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX SOFTWARE INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/\/\*\s*>>>\s*ARIX OPTIONS MANAGER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX OPTIONS MANAGER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/\/\*\s*>>>\s*ARIX PLAYER MANAGER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX PLAYER MANAGER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/\/\*\s*>>>\s*ARIX WORLD MANAGER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX WORLD MANAGER END\s*<<<\s*\*\/\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/plugins[\x27\x22]\],.*?\}\);\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/mods[\x27\x22]\],.*?\}\);\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/modpacks[\x27\x22]\],.*?\}\);\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/software[\x27\x22]\],.*?\}\);\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/options[\x27\x22]\],.*?\}\);\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/players[\x27\x22]\],.*?\}\);\s*/s', '', $c);
$c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/worlds?[\x27\x22]\],.*?\}\);\s*/s', '', $c);

// Ensure Pterodactyl\Http\Controllers\Api\Client namespace is imported
if (strpos($c, 'use Pterodactyl\Http\Controllers\Api\Client;') === false) {
    $c = preg_replace('/<\?php\s*/', "<?php\n\nuse Pterodactyl\\Http\\Controllers\\Api\\Client;\n", $c, 1);
}

$append = '';

if ($enablePlugins) {
    $append .= "\n/* >>> ARIX PLUGIN INSTALLER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/plugins'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\PluginInstallerController::class, 'index']);\n";
    $append .= "    Route::get('/versions', [Client\\Servers\\PluginInstallerController::class, 'versions']);\n";
    $append .= "    Route::get('/tags', [Client\\Servers\\PluginInstallerController::class, 'tags']);\n";
    $append .= "    Route::get('/installed', [Client\\Servers\\PluginInstallerController::class, 'installed']);\n";
    $append .= "    Route::post('/install', [Client\\Servers\\PluginInstallerController::class, 'install']);\n";
    $append .= "    Route::post('/delete', [Client\\Servers\\PluginInstallerController::class, 'delete']);\n";
    $append .= "});\n/* <<< ARIX PLUGIN INSTALLER END <<< */\n";
}

if ($enableMods) {
    $append .= "\n/* >>> ARIX MOD INSTALLER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/mods'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\ModInstallerController::class, 'index']);\n";
    $append .= "    Route::get('/versions', [Client\\Servers\\ModInstallerController::class, 'versions']);\n";
    $append .= "    Route::get('/tags', [Client\\Servers\\ModInstallerController::class, 'tags']);\n";
    $append .= "    Route::get('/installed', [Client\\Servers\\ModInstallerController::class, 'installed']);\n";
    $append .= "    Route::post('/install', [Client\\Servers\\ModInstallerController::class, 'install']);\n";
    $append .= "    Route::post('/delete', [Client\\Servers\\ModInstallerController::class, 'delete']);\n";
    $append .= "});\n/* <<< ARIX MOD INSTALLER END <<< */\n";
}

if ($enableModpacks) {
    $append .= "\n/* >>> ARIX MODPACK INSTALLER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/modpacks'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\ModpackInstallerController::class, 'index']);\n";
    $append .= "    Route::get('/versions', [Client\\Servers\\ModpackInstallerController::class, 'versions']);\n";
    $append .= "    Route::get('/categories', [Client\\Servers\\ModpackInstallerController::class, 'categories']);\n";
    $append .= "    Route::get('/installed', [Client\\Servers\\ModpackInstallerController::class, 'installed']);\n";
    $append .= "    Route::post('/prepare', [Client\\Servers\\ModpackInstallerController::class, 'prepare']);\n";
    $append .= "    Route::post('/install-batch', [Client\\Servers\\ModpackInstallerController::class, 'installBatch']);\n";
    $append .= "    Route::post('/finalize', [Client\\Servers\\ModpackInstallerController::class, 'finalize']);\n";
    $append .= "    Route::post('/uninstall', [Client\\Servers\\ModpackInstallerController::class, 'uninstall']);\n";
    $append .= "});\n/* <<< ARIX MODPACK INSTALLER END <<< */\n";
}

if ($enableSoftware) {
    $append .= "\n/* >>> ARIX SOFTWARE INSTALLER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/software'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\SoftwareInstallerController::class, 'index']);\n";
    $append .= "    Route::get('/current', [Client\\Servers\\SoftwareInstallerController::class, 'current']);\n";
    $append .= "    Route::get('/versions', [Client\\Servers\\SoftwareInstallerController::class, 'versions']);\n";
    $append .= "    Route::get('/builds', [Client\\Servers\\SoftwareInstallerController::class, 'builds']);\n";
    $append .= "    Route::post('/install', [Client\\Servers\\SoftwareInstallerController::class, 'install']);\n";
    $append .= "});\n/* <<< ARIX SOFTWARE INSTALLER END <<< */\n";
}

if ($enableOptions) {
    $append .= "\n/* >>> ARIX OPTIONS MANAGER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/options'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\OptionsController::class, 'index']);\n";
    $append .= "    Route::post('/', [Client\\Servers\\OptionsController::class, 'update']);\n";
    $append .= "    Route::post('/icon', [Client\\Servers\\OptionsController::class, 'uploadIcon']);\n";
    $append .= "    Route::delete('/icon', [Client\\Servers\\OptionsController::class, 'deleteIcon']);\n";
    $append .= "    Route::post('/resourcepack', [Client\\Servers\\OptionsController::class, 'uploadResourcePack']);\n";
    $append .= "    Route::delete('/resourcepack', [Client\\Servers\\OptionsController::class, 'deleteResourcePack']);\n";
    $append .= "});\n/* <<< ARIX OPTIONS MANAGER END <<< */\n";
}

if ($enablePlayers) {
    $append .= "\n/* >>> ARIX PLAYER MANAGER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/players'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\PlayerManagerController::class, 'index']);\n";
    $append .= "    Route::get('/detail', [Client\\Servers\\PlayerManagerController::class, 'detail']);\n";
    $append .= "    Route::post('/action', [Client\\Servers\\PlayerManagerController::class, 'action']);\n";
    $append .= "});\n/* <<< ARIX PLAYER MANAGER END <<< */\n";
}

if ($enableWorlds) {
    $append .= "\n/* >>> ARIX WORLD MANAGER START >>> */\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/worlds'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\WorldManagerController::class, 'index']);\n";
    $append .= "    Route::get('/options', [Client\\Servers\\WorldManagerController::class, 'options']);\n";
    $append .= "    Route::post('/options', [Client\\Servers\\WorldManagerController::class, 'updateOptions']);\n";
    $append .= "    Route::post('/gamerule', [Client\\Servers\\WorldManagerController::class, 'updateGamerule']);\n";
    $append .= "    Route::post('/optimize', [Client\\Servers\\WorldManagerController::class, 'optimize']);\n";
    $append .= "    Route::post('/force-upgrade', [Client\\Servers\\WorldManagerController::class, 'forceUpgrade']);\n";
    $append .= "    Route::post('/download', [Client\\Servers\\WorldManagerController::class, 'download']);\n";
    $append .= "    Route::post('/upload', [Client\\Servers\\WorldManagerController::class, 'upload']);\n";
    $append .= "    Route::post('/active', [Client\\Servers\\WorldManagerController::class, 'setActive']);\n";
    $append .= "    Route::post('/create', [Client\\Servers\\WorldManagerController::class, 'create']);\n";
    $append .= "    Route::post('/reset-dimension', [Client\\Servers\\WorldManagerController::class, 'resetDimension']);\n";
    $append .= "    Route::post('/delete', [Client\\Servers\\WorldManagerController::class, 'delete']);\n";
    $append .= "    Route::post('/backup', [Client\\Servers\\WorldManagerController::class, 'backup']);\n";
    $append .= "});\n";
    $append .= "Route::group(['prefix' => '/servers/{server}/world'], function () {\n";
    $append .= "    Route::get('/', [Client\\Servers\\WorldManagerController::class, 'index']);\n";
    $append .= "    Route::get('/options', [Client\\Servers\\WorldManagerController::class, 'options']);\n";
    $append .= "    Route::post('/options', [Client\\Servers\\WorldManagerController::class, 'updateOptions']);\n";
    $append .= "    Route::post('/gamerule', [Client\\Servers\\WorldManagerController::class, 'updateGamerule']);\n";
    $append .= "    Route::post('/optimize', [Client\\Servers\\WorldManagerController::class, 'optimize']);\n";
    $append .= "    Route::post('/force-upgrade', [Client\\Servers\\WorldManagerController::class, 'forceUpgrade']);\n";
    $append .= "    Route::post('/download', [Client\\Servers\\WorldManagerController::class, 'download']);\n";
    $append .= "    Route::post('/upload', [Client\\Servers\\WorldManagerController::class, 'upload']);\n";
    $append .= "    Route::post('/active', [Client\\Servers\\WorldManagerController::class, 'setActive']);\n";
    $append .= "    Route::post('/create', [Client\\Servers\\WorldManagerController::class, 'create']);\n";
    $append .= "    Route::post('/reset-dimension', [Client\\Servers\\WorldManagerController::class, 'resetDimension']);\n";
    $append .= "    Route::post('/delete', [Client\\Servers\\WorldManagerController::class, 'delete']);\n";
    $append .= "    Route::post('/backup', [Client\\Servers\\WorldManagerController::class, 'backup']);\n";
    $append .= "});\n/* <<< ARIX WORLD MANAGER END <<< */\n";
}

$c = rtrim($c) . "\n" . $append;
file_put_contents($file, $c);
PHP_REG_API_EOF

php /tmp/ptero_reg_api.php "$ROUTES_PHP" "$ENABLE_PLUGINS" "$ENABLE_MODS" "$ENABLE_MODPACKS" "$ENABLE_SOFTWARE" "$ENABLE_OPTIONS" "$ENABLE_PLAYERS" "$ENABLE_WORLDS"
rm -f /tmp/ptero_reg_api.php

# Verify PHP syntax of routes/api-client.php
php -l "$ROUTES_PHP" || {
  echo -e "${RED}[✗] Syntax error detected in $ROUTES_PHP!${NC}"
  false
}

# 12. Register Frontend Routes in resources/scripts/routers/routes.ts
echo -e "${CYAN}[*] Registering frontend routes in resources/scripts/routers/routes.ts...${NC}"

cat << 'PHP_REG_EOF' > /tmp/ptero_reg_routes.php
<?php
$routesTs = $argv[1];
$enablePlugins = ($argv[2] === 'true');
$enableMods = ($argv[3] === 'true');
$enableModpacks = ($argv[4] === 'true');
$enableSoftware = ($argv[5] === 'true');
$enableOptions = (isset($argv[6]) && $argv[6] === 'true');
$enablePlayers = (isset($argv[7]) && $argv[7] === 'true');
$enableWorlds = (isset($argv[8]) && $argv[8] === 'true');

$c = file_get_contents($routesTs);

// Clean old imports & routes
$c = preg_replace('/import\s+PluginInstallerContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/import\s+ModInstallerContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/import\s+ModpackInstallerContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/import\s+SoftwareInstallerContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/import\s+OptionsContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/import\s+PlayerManagerContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/import\s+WorldManagerContainer[^\n]*\n?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/plugins[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/mods[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/modpacks[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/software[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/options[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/players[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/worlds?[\x27\x22][^\}]*\},?/s', '', $c);
$c = preg_replace('/[^\n]*PluginInstallerContainer[^\n]*\n?/', '', $c);
$c = preg_replace('/[^\n]*ModInstallerContainer[^\n]*\n?/', '', $c);
$c = preg_replace('/[^\n]*ModpackInstallerContainer[^\n]*\n?/', '', $c);
$c = preg_replace('/[^\n]*SoftwareInstallerContainer[^\n]*\n?/', '', $c);
$c = preg_replace('/[^\n]*OptionsContainer[^\n]*\n?/', '', $c);
$c = preg_replace('/[^\n]*PlayerManagerContainer[^\n]*\n?/', '', $c);
$c = preg_replace('/[^\n]*WorldManagerContainer[^\n]*\n?/', '', $c);

$imports = '';
$routes = '';

if ($enablePlugins) {
    $imports .= "import PluginInstallerContainer from '@/components/server/plugin-installer/PluginInstallerContainer';\n";
    $routes .= "\n        { path: '/plugins', permission: 'file.*', name: 'Plugins', component: PluginInstallerContainer, exact: true },";
}

if ($enableMods) {
    $imports .= "import ModInstallerContainer from '@/components/server/mod-installer/ModInstallerContainer';\n";
    $routes .= "\n        { path: '/mods', permission: 'file.*', name: 'Mods', component: ModInstallerContainer, exact: true },";
}

if ($enableModpacks) {
    $imports .= "import ModpackInstallerContainer from '@/components/server/modpack-installer/ModpackInstallerContainer';\n";
    $routes .= "\n        { path: '/modpacks', permission: 'file.*', name: 'Modpacks', component: ModpackInstallerContainer, exact: true },";
}

if ($enableSoftware) {
    $imports .= "import SoftwareInstallerContainer from '@/components/server/software-installer/SoftwareInstallerContainer';\n";
    $routes .= "\n        { path: '/software', permission: 'file.*', name: 'Software', component: SoftwareInstallerContainer, exact: true },";
}

if ($enableOptions) {
    $imports .= "import OptionsContainer from '@/components/server/options/OptionsContainer';\n";
    $routes .= "\n        { path: '/options', permission: 'file.*', name: 'Options', component: OptionsContainer, exact: true },";
}

if ($enablePlayers) {
    $imports .= "import PlayerManagerContainer from '@/components/server/player-manager/PlayerManagerContainer';\n";
    $routes .= "\n        { path: '/players', permission: 'file.*', name: 'Players', component: PlayerManagerContainer, exact: true },";
}

if ($enableWorlds) {
    $imports .= "import WorldManagerContainer from '@/components/server/world-manager/WorldManagerContainer';\n";
    $routes .= "\n        { path: '/worlds', permission: 'file.*', name: 'World', component: WorldManagerContainer, exact: true },";
    $routes .= "\n        { path: '/world', permission: 'file.*', component: WorldManagerContainer, exact: true },";
}

$c = $imports . $c;
$c = preg_replace('/(server:\s*\[)/', '$1' . $routes, $c, 1);

file_put_contents($routesTs, $c);
echo "Registered routes successfully in routes.ts\n";
PHP_REG_EOF

php /tmp/ptero_reg_routes.php "$ROUTES_TS" "$ENABLE_PLUGINS" "$ENABLE_MODS" "$ENABLE_MODPACKS" "$ENABLE_SOFTWARE" "$ENABLE_OPTIONS" "$ENABLE_PLAYERS" "$ENABLE_WORLDS"
rm -f /tmp/ptero_reg_routes.php

# Verify registrations
if [ "$ENABLE_PLUGINS" = true ]; then
  if ! grep -q "/plugins" "$ROUTES_TS" || ! grep -q "PluginInstallerContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /plugins in routes.ts.${NC}"
    false
  fi
fi

if [ "$ENABLE_MODS" = true ]; then
  if ! grep -q "/mods" "$ROUTES_TS" || ! grep -q "ModInstallerContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /mods in routes.ts.${NC}"
    false
  fi
fi

if [ "$ENABLE_MODPACKS" = true ]; then
  if ! grep -q "/modpacks" "$ROUTES_TS" || ! grep -q "ModpackInstallerContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /modpacks in routes.ts.${NC}"
    false
  fi
fi

if [ "$ENABLE_SOFTWARE" = true ]; then
  if ! grep -q "/software" "$ROUTES_TS" || ! grep -q "SoftwareInstallerContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /software in routes.ts.${NC}"
    false
  fi
fi

if [ "$ENABLE_OPTIONS" = true ]; then
  if ! grep -q "/options" "$ROUTES_TS" || ! grep -q "OptionsContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /options in routes.ts.${NC}"
    false
  fi
fi

if [ "$ENABLE_PLAYERS" = true ]; then
  if ! grep -q "/players" "$ROUTES_TS" || ! grep -q "PlayerManagerContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /players in routes.ts.${NC}"
    false
  fi
fi

if [ "$ENABLE_WORLDS" = true ]; then
  if ! grep -q "/world" "$ROUTES_TS" || ! grep -q "WorldManagerContainer" "$ROUTES_TS"; then
    echo -e "${RED}[✗] Failed to verify /world in routes.ts.${NC}"
    false
  fi
fi


# 12. Install Auto Suspension, Expiration & Plan Details System
echo -e "${CYAN}[*] Setting up Server Auto-Suspension, Expiration & Plan Details system...${NC}"

# Write migration for persistent, searchable server support IDs.
fetch_addon_file "migrations/2026_10_09_000002_add_support_id_to_servers_table.php" "database/migrations/2026_10_09_000002_add_support_id_to_servers_table.php"

# Write migration 1: auto suspension & plan details
cat << 'MIGRATE_0_EOF' > "database/migrations/2026_09_07_000000_add_auto_suspension_to_servers_table.php"
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('servers', function (Blueprint $table) {
            if (!Schema::hasColumn('servers', 'expire_at')) {
                $table->timestamp('expire_at')->nullable()->after('status')->index();
            }
            if (!Schema::hasColumn('servers', 'expiration_warning_sent_at')) {
                $table->timestamp('expiration_warning_sent_at')->nullable()->after('expire_at');
            }
            if (!Schema::hasColumn('servers', 'plan_name')) {
                $table->string('plan_name', 191)->nullable()->after('expiration_warning_sent_at');
            }
            if (!Schema::hasColumn('servers', 'plan_price')) {
                $table->string('plan_price', 191)->nullable()->after('plan_name');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('servers', function (Blueprint $table) {
            if (Schema::hasColumn('servers', 'expire_at')) {
                $table->dropColumn('expire_at');
            }
            if (Schema::hasColumn('servers', 'expiration_warning_sent_at')) {
                $table->dropColumn('expiration_warning_sent_at');
            }
            if (Schema::hasColumn('servers', 'plan_name')) {
                $table->dropColumn('plan_name');
            }
            if (Schema::hasColumn('servers', 'plan_price')) {
                $table->dropColumn('plan_price');
            }
        });
    }
};
MIGRATE_0_EOF

# Write migration 2: plan details (for existing auto suspension setups)
cat << 'MIGRATE_1_EOF' > "database/migrations/2026_09_07_000001_add_plan_details_to_servers_table.php"
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('servers', function (Blueprint $table) {
            if (!Schema::hasColumn('servers', 'plan_name')) {
                $table->string('plan_name', 191)->nullable()->after('expire_at');
            }
            if (!Schema::hasColumn('servers', 'plan_price')) {
                $table->string('plan_price', 191)->nullable()->after('plan_name');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('servers', function (Blueprint $table) {
            if (Schema::hasColumn('servers', 'plan_name')) {
                $table->dropColumn('plan_name');
            }
            if (Schema::hasColumn('servers', 'plan_price')) {
                $table->dropColumn('plan_price');
            }
        });
    }
};
MIGRATE_1_EOF

# Ensure all namespaces in migrations are properly formatted
sed -i 's/IlluminateDatabaseMigrationsMigration/Illuminate\\Database\\Migrations\\Migration/g' database/migrations/*.php 2>/dev/null || true
sed -i 's/IlluminateDatabaseSchemaBlueprint/Illuminate\\Database\\Schema\\Blueprint/g' database/migrations/*.php 2>/dev/null || true
sed -i 's/IlluminateSupportFacadesSchema/Illuminate\\Support\\Facades\\Schema/g' database/migrations/*.php 2>/dev/null || true

# Download Artisan command
mkdir -p "app/Console/Commands"
fetch_addon_file "AutoSuspendServersCommand.php" "app/Console/Commands/AutoSuspendServersCommand.php"
fetch_addon_file "CpuBurstGovernorCommand.php" "app/Console/Commands/CpuBurstGovernorCommand.php"
fetch_addon_file "migrations/2026_11_08_000000_add_burst_cpu_to_servers_table.php" "database/migrations/2026_11_08_000000_add_burst_cpu_to_servers_table.php"

# Download Owner Notification
mkdir -p "app/Notifications"
fetch_addon_file "ServerSuspensionWarningNotification.php" "app/Notifications/ServerSuspensionWarningNotification.php"

# Download Server Expiry & Plan Card component
mkdir -p "resources/scripts/components/server"
mkdir -p "resources/scripts/components/server/backups"
fetch_addon_file "ServerExpiryCard.tsx" "resources/scripts/components/server/ServerExpiryCard.tsx"

# Download Automated Backup & Google Drive Addon components
fetch_addon_file "CreateBackupButton.tsx" "resources/scripts/components/server/backups/CreateBackupButton.tsx"
fetch_addon_file "BackupContainer.tsx" "resources/scripts/components/server/backups/BackupContainer.tsx"
fetch_addon_file "AutoBackupButton.tsx" "resources/scripts/components/server/backups/AutoBackupButton.tsx"
fetch_addon_file "AutoBackupModal.tsx" "resources/scripts/components/server/backups/AutoBackupModal.tsx"
fetch_addon_file "AutoBackupHeaderBadge.tsx" "resources/scripts/components/server/backups/AutoBackupHeaderBadge.tsx"
fetch_addon_file "GoogleDriveBackupButton.tsx" "resources/scripts/components/server/backups/GoogleDriveBackupButton.tsx"
fetch_addon_file "GoogleDriveBackupModal.tsx" "resources/scripts/components/server/backups/GoogleDriveBackupModal.tsx"

# Copy for root server component references
cp -f "resources/scripts/components/server/backups/AutoBackupHeaderBadge.tsx" "resources/scripts/components/server/AutoBackupHeaderBadge.tsx" 2>/dev/null || true
cp -f "resources/scripts/components/server/backups/AutoBackupButton.tsx" "resources/scripts/components/server/AutoBackupButton.tsx" 2>/dev/null || true
cp -f "resources/scripts/components/server/backups/AutoBackupModal.tsx" "resources/scripts/components/server/AutoBackupModal.tsx" 2>/dev/null || true

# Download AutoBackup Controller and Console Command
mkdir -p "app/Console/Commands"
fetch_addon_file "AutoBackupController.php" "app/Http/Controllers/Api/Client/Servers/AutoBackupController.php"
fetch_addon_file "AutoBackupRunCommand.php" "app/Console/Commands/AutoBackupRunCommand.php"

# Download AutoBackup migration
mkdir -p "database/migrations"
fetch_addon_file "migrations/2026_11_05_000000_create_server_backup_settings_table.php" "database/migrations/2026_11_05_000000_create_server_backup_settings_table.php"

# Download Server Expiry Badge & Uptime components for Dashboard & Server Header
mkdir -p "resources/scripts/components/dashboard"
mkdir -p "resources/scripts/components/server"
fetch_addon_file "ServerExpiryBadge.tsx" "resources/scripts/components/dashboard/ServerExpiryBadge.tsx"
fetch_addon_file "ServerExpiryBadge.tsx" "resources/scripts/components/server/ServerExpiryBadge.tsx"
fetch_addon_file "ServerUptime.tsx" "resources/scripts/components/dashboard/ServerUptime.tsx"
fetch_addon_file "ServerUptime.tsx" "resources/scripts/components/server/ServerUptime.tsx"
fetch_addon_file "ServerSupportId.tsx" "resources/scripts/components/server/ServerSupportId.tsx"
fetch_addon_file "AdminSupportIdSearch.tsx" "resources/scripts/components/dashboard/AdminSupportIdSearch.tsx"
mkdir -p "resources/scripts/components/dashboard/dashboard"
cp "resources/scripts/components/dashboard/AdminSupportIdSearch.tsx" "resources/scripts/components/dashboard/dashboard/AdminSupportIdSearch.tsx" 2>/dev/null || true


# Ensure OptionsController.php and SupportLookupController.php are downloaded
mkdir -p "app/Http/Controllers/Api/Client/Servers"
mkdir -p "app/Http/Controllers/Api/Client"
fetch_addon_file "OptionsController.php" "app/Http/Controllers/Api/Client/Servers/OptionsController.php"
fetch_addon_file "SupportLookupController.php" "app/Http/Controllers/Api/Client/SupportLookupController.php"


# Run database migration
echo -e "${CYAN}[*] Running database migrations for auto-suspension, plan details, and server support IDs...${NC}"
php artisan migrate --force

# Apply support ID generation, API mapping, and Admin search/display patches.
echo -e "${CYAN}[*] Applying persistent server support ID patches...${NC}"
rm -f "/tmp/ptero_patch_support_id.php"
fetch_addon_file "patch-support-id.php" "/tmp/ptero_patch_support_id.php"

php /tmp/ptero_patch_support_id.php
rm -f /tmp/ptero_patch_support_id.php

# Apply patches for Admin views & controllers
echo -e "${CYAN}[*] Applying auto-suspension & plan detail patches to Admin panel...${NC}"
rm -f "/tmp/ptero_patch_auto_suspend.php"
fetch_addon_file "patch-auto-suspend.php" "/tmp/ptero_patch_auto_suspend.php"

php /tmp/ptero_patch_auto_suspend.php
rm -f /tmp/ptero_patch_auto_suspend.php

# Apply patch to Server Dashboard to inject ServerExpiryCard below stat cards
echo -e "${CYAN}[*] Injecting Server Expiry & Plan Card into Server Dashboard...${NC}"
rm -f "/tmp/ptero_patch_dashboard_card.php"
fetch_addon_file "patch-dashboard-card.php" "/tmp/ptero_patch_dashboard_card.php"

php /tmp/ptero_patch_dashboard_card.php
rm -f /tmp/ptero_patch_dashboard_card.php

# Apply patch for Automated Backups & Google Drive integration
echo -e "${CYAN}[*] Injecting Automated Backup & Google Drive Addon buttons...${NC}"
rm -f "/tmp/ptero_patch_auto_backup.php"
fetch_addon_file "patch-auto-backup.php" "/tmp/ptero_patch_auto_backup.php"

php /tmp/ptero_patch_auto_backup.php
rm -f /tmp/ptero_patch_auto_backup.php

if [ "$ENABLE_DEMO" = true ]; then
  echo -e "${CYAN}[*] Installing Demo Account & Isolated Dummy Server Preview system...${NC}"
  mkdir -p "app/Services/Demo"
  mkdir -p "app/Http/Middleware"
  mkdir -p "app/Console/Commands"
  mkdir -p "resources/scripts/components/elements"
  mkdir -p "database/migrations"

  fetch_addon_file "DemoPanelService.php" "app/Services/Demo/DemoPanelService.php"
  fetch_addon_file "DemoModeMiddleware.php" "app/Http/Middleware/DemoModeMiddleware.php"
  fetch_addon_file "DemoAccountSetupCommand.php" "app/Console/Commands/DemoAccountSetupCommand.php"
  fetch_addon_file "DemoBanner.tsx" "resources/scripts/components/elements/DemoBanner.tsx"
  fetch_addon_file "migrations/2026_11_17_000000_add_demo_flags_to_users_and_servers.php" "database/migrations/2026_11_17_000000_add_demo_flags_to_users_and_servers.php"

  echo -e "${CYAN}[*] Running Demo Mode migration...${NC}"
  php artisan migrate --force

  echo -e "${CYAN}[*] Applying Demo Mode security & simulator patches...${NC}"
  rm -f "/tmp/ptero_patch_demo.php"
  fetch_addon_file "patch-demo-mode.php" "/tmp/ptero_patch_demo.php"
  php /tmp/ptero_patch_demo.php
  rm -f /tmp/ptero_patch_demo.php

  for demo_php in \
    "app/Services/Demo/DemoPanelService.php" \
    "app/Http/Middleware/DemoModeMiddleware.php" \
    "app/Console/Commands/DemoAccountSetupCommand.php" \
    "app/Http/Kernel.php" \
    "app/Models/User.php" \
    "app/Models/Server.php" \
    "app/Transformers/Api/Client/AccountTransformer.php" \
    "app/Transformers/Api/Client/ServerTransformer.php"; do
    [ -f "$demo_php" ] && php -l "$demo_php" >/dev/null
  done

  echo -e "${CYAN}[*] Provisioning Demo Account (${DEMO_ACCOUNT_EMAIL:-demo@gmail.com} / ${DEMO_ACCOUNT_PASSWORD:-demo}) & Dummy Server...${NC}"
  DEMO_CMD_ARGS=()
  [ -n "${DEMO_ACCOUNT_EMAIL:-}" ] && DEMO_CMD_ARGS+=("--email=${DEMO_ACCOUNT_EMAIL}")
  [ -n "${DEMO_ACCOUNT_PASSWORD:-}" ] && DEMO_CMD_ARGS+=("--password=${DEMO_ACCOUNT_PASSWORD}")
  for arg in "$@"; do
    case "$arg" in
      --email=*|--password=*|--username=*|--name=*|--reset)
        DEMO_CMD_ARGS+=("$arg")
        ;;
    esac
  done
  php artisan ptero:demo-setup "${DEMO_CMD_ARGS[@]}"
fi

if [ "$ENABLE_REGISTER_PASSWORD" = true ]; then
  echo -e "${CYAN}[*] Installing Password Registration (/auth/register direct password, no email)...${NC}"
  mkdir -p "app/Http/Controllers/Auth"
  fetch_addon_file "PasswordRegisterController.php" "app/Http/Controllers/Auth/PasswordRegisterController.php"

  rm -f "/tmp/ptero_patch_register_password.php"
  fetch_addon_file "patch-register-password.php" "/tmp/ptero_patch_register_password.php"
  php /tmp/ptero_patch_register_password.php
  rm -f /tmp/ptero_patch_register_password.php

  [ -f "routes/auth.php" ] && php -l "routes/auth.php"
  php -l "app/Http/Controllers/Auth/PasswordRegisterController.php"
fi

# 13. Rebuild Frontend Assets
echo -e "${CYAN}[*] Building production frontend assets (yarn build:production)...${NC}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=4096}"

if command -v yarn &> /dev/null; then
  yarn --frozen-lockfile || yarn
  yarn build:production
elif command -v npm &> /dev/null; then
  npm install
  npm run build:production
else
  echo -e "${RED}[✗] No package manager found (yarn or npm required).${NC}"
  false
fi

# Ensure web server has read/execute permissions to all built assets
chmod -R 755 public

# 14. Comprehensive Cache Clearing & Cache Busting
echo -e "${CYAN}[*] Clearing all application and view caches...${NC}"
php artisan optimize:clear 2>/dev/null || true
php artisan view:clear 2>/dev/null || true
php artisan config:clear 2>/dev/null || true
php artisan route:clear 2>/dev/null || true
php artisan cache:clear 2>/dev/null || true

# Flush PHP OPcache so PHP-FPM immediately serves updated ServerTransformer.php
echo -e "${CYAN}[*] Flushing PHP OPcache & reloading web servers...${NC}"
systemctl reload php8.3-fpm 2>/dev/null || systemctl reload php8.2-fpm 2>/dev/null || systemctl reload php8.1-fpm 2>/dev/null || systemctl reload php-fpm 2>/dev/null || true
systemctl reload nginx 2>/dev/null || systemctl reload apache2 2>/dev/null || true

# Touch wrapper.blade.php to bust Blade view compiler cache
WRAPPER_FILE="resources/views/templates/wrapper.blade.php"
if [ -f "$WRAPPER_FILE" ]; then
  touch "$WRAPPER_FILE" 2>/dev/null || true
fi

# Configure cron jobs for schedule:run, auto-suspend, and cpu-burst checks (running every minute and logged)
echo -e "${CYAN}[*] Configuring cron jobs for automated tasks, auto-suspension, and CPU Burst Governor...${NC}"
touch /var/log/pterodactyl-auto-suspend.log 2>/dev/null || true
chown www-data:www-data /var/log/pterodactyl-auto-suspend.log 2>/dev/null || true
chmod 664 /var/log/pterodactyl-auto-suspend.log 2>/dev/null || true
touch /var/log/pterodactyl-cpu-burst.log 2>/dev/null || true
chown www-data:www-data /var/log/pterodactyl-cpu-burst.log 2>/dev/null || true
chmod 664 /var/log/pterodactyl-cpu-burst.log 2>/dev/null || true

setup_panel_cron() {
  local target_user="$1"
  local cmd_prefix=""
  [ -n "$target_user" ] && cmd_prefix="crontab -u $target_user" || cmd_prefix="crontab"

  local current_cron
  current_cron=$($cmd_prefix -l 2>/dev/null || true)
  local filtered_cron
  filtered_cron=$(echo "$current_cron" | grep -v 'schedule:run' | grep -v 'ptero:auto-suspend' | grep -v 'ptero:cpu-burst' || true)

  {
    [ -n "$filtered_cron" ] && echo "$filtered_cron"
    echo "* * * * * cd $PTERO_DIR && php artisan schedule:run >> /dev/null 2>&1"
    echo "* * * * * cd $PTERO_DIR && php artisan ptero:auto-suspend >> /var/log/pterodactyl-auto-suspend.log 2>&1"
    echo "* * * * * cd $PTERO_DIR && php artisan ptero:cpu-burst >> /var/log/pterodactyl-cpu-burst.log 2>&1"
  } | $cmd_prefix - 2>/dev/null || true
}

setup_panel_cron ""
if id "www-data" >/dev/null 2>&1; then
  setup_panel_cron "www-data"
fi

chown -R www-data:www-data "$PTERO_DIR" 2>/dev/null || chown -R nginx:nginx "$PTERO_DIR" 2>/dev/null || true

# Turn off rollback trap on success
trap - ERR

echo ""
echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}  ✓ ARIX ADDON SUITE INSTALLED SUCCESSFULLY!                    ${NC}"
echo -e "${GREEN}================================================================${NC}"
echo ""

if [ "$ENABLE_PLUGINS" = true ]; then
  echo -e "• ${CYAN}Plugin Installer${NC}: Accessible at ${BOLD}/server/<server-id>/plugins${NC}"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/plugins${NC}, Name=${CYAN}Plugin Installer${NC}, Icon=${CYAN}HiOutlinePuzzle${NC}"
fi

if [ "$ENABLE_MODS" = true ]; then
  echo -e "• ${CYAN}Mods Installer${NC}: Accessible at ${BOLD}/server/<server-id>/mods${NC}"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/mods${NC}, Name=${CYAN}Mods Installer${NC}, Icon=${CYAN}HiOutlineCubeTransparent${NC}"
fi

if [ "$ENABLE_MODPACKS" = true ]; then
  echo -e "• ${CYAN}Modpacks Installer${NC}: Accessible at ${BOLD}/server/<server-id>/modpacks${NC}"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/modpacks${NC}, Name=${CYAN}Modpacks Installer${NC}, Icon=${CYAN}HiOutlineCollection${NC}"
fi

if [ "$ENABLE_SOFTWARE" = true ]; then
  echo -e "• ${CYAN}Software Installer${NC}: Accessible at ${BOLD}/server/<server-id>/software${NC}"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/software${NC}, Name=${CYAN}Software Installer${NC}, Icon=${CYAN}HiOutlineServer${NC}"
fi

if [ "$ENABLE_OPTIONS" = true ]; then
  echo -e "• ${CYAN}Server Options${NC}: Accessible at ${BOLD}/server/<server-id>/options${NC}"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/options${NC}, Name=${CYAN}Server Options${NC}, Icon=${CYAN}HiOutlineAdjustments${NC}"
fi

if [ "$ENABLE_PLAYERS" = true ]; then
  echo -e "• ${CYAN}Player Manager${NC}: Accessible at ${BOLD}/server/<server-id>/players${NC}"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/players${NC}, Name=${CYAN}Player Manager${NC}, Icon=${CYAN}HiOutlineUsers${NC}"
fi

if [ "$ENABLE_WORLDS" = true ]; then
  echo -e "• ${CYAN}World Manager${NC}: Accessible at ${BOLD}/server/<server-id>/worlds${NC} (or ${BOLD}/server/<server-id>/world${NC})"
  echo -e "  Arix Server Tools Link: URL=${CYAN}/worlds${NC}, Name=${CYAN}World Manager${NC}, Icon=${CYAN}HiOutlineGlobe${NC}"
fi

echo -e "• ${CYAN}Auto Suspension & Expiry System${NC}: Active via scheduled command (${BOLD}ptero:auto-suspend${NC})"
echo -e "  Admin Server Creation & Edit pages now feature ${CYAN}Expiration Date${NC}, ${CYAN}Plan Name${NC}, and ${CYAN}Plan Price${NC}."
echo -e "  Servers approaching expiration receive a courteous notice 3 days prior."
echo -e "• ${CYAN}Server Expiry & Plan Card${NC}: Displayed directly beneath stat cards on the dashboard."
echo -e "  Color-coded: ${YELLOW}Yellow${NC} when ≤ 3 days, ${RED}Red${NC} when ≤ 24 hours / expired."
echo -e "• ${CYAN}Admin Sales & Revenue Overview${NC}: Live card showing Total Sales, 7-day & 30-day sales, and Best Selling Plans."
echo -e "• ${CYAN}Real CPU + Burst CPU Governor${NC}: Active via scheduled command (${BOLD}ptero:cpu-burst${NC})"
echo -e "  Admin Server Creation & Build pages now feature ${CYAN}Real CPU Limit${NC} and ${CYAN}Burst CPU Limit${NC}."

if [ "$ENABLE_DEMO" = true ]; then
  echo -e "• ${CYAN}Demo Preview Account${NC}: Email=${BOLD}${DEMO_ACCOUNT_EMAIL:-demo@gmail.com}${NC}, Password=${BOLD}${DEMO_ACCOUNT_PASSWORD:-demo}${NC}"
  echo -e "  Opens an isolated dummy server (cannot be started), allows full feature preview & logout, and locks name/email/password/2FA."
  echo -e "  Manage anytime with: ${CYAN}php artisan ptero:demo-setup [--reset|--remove]${NC}"
fi

if [ "$ENABLE_REGISTER_PASSWORD" = true ]; then
  echo -e "• ${CYAN}Password Registration${NC}: Active on ${BOLD}/auth/register${NC}"
  echo -e "  Users choose Password & Confirm Password directly on sign-up and log in immediately (no password-setup email sent)."
fi

echo ""
echo -e "${GREEN}================================================================${NC}"
