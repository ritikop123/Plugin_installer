#!/bin/bash
set -o pipefail

echo -e "\033[0;36m================================================================\033[0m"
echo -e "\033[0;36m  Pterodactyl Addon Suite - All-in-One Comprehensive Updater    \033[0m"
echo -e "\033[0;36m  (World Manager, Plugins, Mods, Modpacks, Software, Analytics) \033[0m"
echo -e "\033[0;36m================================================================\033[0m"

# 1. Root Check
if [ "$EUID" -ne 0 ]; then
  echo -e "\033[0;31m[✗] Please run this script as root (sudo bash ...).\033[0m"
  exit 1
fi

PTERO_DIR="/var/www/pterodactyl"
if [ ! -d "$PTERO_DIR" ]; then
  if [ -f "artisan" ] && [ -d "resources/scripts" ]; then
    PTERO_DIR="$(pwd)"
  else
    echo -e "\033[0;31m[✗] Cannot find Pterodactyl directory (/var/www/pterodactyl).\033[0m"
    exit 1
  fi
fi

cd "$PTERO_DIR"
rm -f bootstrap/cache/*.php 2>/dev/null || true
rm -rf storage/framework/cache/data/* 2>/dev/null || true
CACHE_BUST=$(date +%s%N)
BASE_URL="https://raw.githubusercontent.com/ritikop123/Plugin_installer/main/pterodactyl-addon"

echo -e "\033[0;32m[+] 1/9 Downloading updated backend controllers...\033[0m"
mkdir -p app/Http/Controllers/Api/Client/Servers
mkdir -p app/Http/Controllers/Api/Client
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/PluginInstallerController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/PluginInstallerController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ModInstallerController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/ModInstallerController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ModpackInstallerController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/ModpackInstallerController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/OptionsController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/OptionsController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/SoftwareInstallerController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/SoftwareInstallerController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/PlayerManagerController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/PlayerManagerController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/WorldManagerController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/WorldManagerController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AiAssistantController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/AiAssistantController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/SupportLookupController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/SupportLookupController.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AutoBackupController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Api/Client/Servers/AutoBackupController.php
mkdir -p app/Console/Commands
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AutoBackupRunCommand.php?t=${CACHE_BUST}" -o app/Console/Commands/AutoBackupRunCommand.php

echo -e "\033[0;32m[+] 2/9 Downloading updated React frontend components...\033[0m"
mkdir -p resources/scripts/components/server/plugin-installer
mkdir -p resources/scripts/components/server/mod-installer
mkdir -p resources/scripts/components/server/modpack-installer
mkdir -p resources/scripts/components/server/software-installer
mkdir -p resources/scripts/components/server/player-manager
mkdir -p resources/scripts/components/server/options
mkdir -p resources/scripts/components/server/world-manager
mkdir -p resources/scripts/components/dashboard
mkdir -p resources/scripts/components/dashboard/dashboard

curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/PluginInstallerContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/plugin-installer/PluginInstallerContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ModInstallerContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/mod-installer/ModInstallerContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ModpackInstallerContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/modpack-installer/ModpackInstallerContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/SoftwareInstallerContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/software-installer/SoftwareInstallerContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/PlayerManagerContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/player-manager/PlayerManagerContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/OptionsContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/options/OptionsContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/WorldManagerContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/world-manager/WorldManagerContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AiAssistantContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/AiAssistantContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AiConsoleModal.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/AiConsoleModal.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AiConsoleButton.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/AiConsoleButton.tsx

curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ServerExpiryCard.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/ServerExpiryCard.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ServerExpiryBadge.tsx?t=${CACHE_BUST}" -o resources/scripts/components/dashboard/ServerExpiryBadge.tsx
cp resources/scripts/components/dashboard/ServerExpiryBadge.tsx resources/scripts/components/server/ServerExpiryBadge.tsx 2>/dev/null || true
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ServerUptime.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/ServerUptime.tsx
cp resources/scripts/components/server/ServerUptime.tsx resources/scripts/components/dashboard/ServerUptime.tsx 2>/dev/null || true
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ServerSupportId.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/ServerSupportId.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AdminSupportIdSearch.tsx?t=${CACHE_BUST}" -o resources/scripts/components/dashboard/AdminSupportIdSearch.tsx
cp resources/scripts/components/dashboard/AdminSupportIdSearch.tsx resources/scripts/components/dashboard/dashboard/AdminSupportIdSearch.tsx 2>/dev/null || true

mkdir -p resources/scripts/components/server/backups
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/CreateBackupButton.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/CreateBackupButton.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/BackupContainer.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/BackupContainer.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AutoBackupButton.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/AutoBackupButton.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AutoBackupModal.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/AutoBackupModal.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AutoBackupHeaderBadge.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/AutoBackupHeaderBadge.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/GoogleDriveBackupButton.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/GoogleDriveBackupButton.tsx
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/GoogleDriveBackupModal.tsx?t=${CACHE_BUST}" -o resources/scripts/components/server/backups/GoogleDriveBackupModal.tsx

cp resources/scripts/components/server/backups/AutoBackupHeaderBadge.tsx resources/scripts/components/server/AutoBackupHeaderBadge.tsx 2>/dev/null || true
cp resources/scripts/components/server/backups/AutoBackupButton.tsx resources/scripts/components/server/AutoBackupButton.tsx 2>/dev/null || true
cp resources/scripts/components/server/backups/AutoBackupModal.tsx resources/scripts/components/server/AutoBackupModal.tsx 2>/dev/null || true

mkdir -p database/migrations
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/migrations/2026_11_05_000000_create_server_backup_settings_table.php?t=${CACHE_BUST}" -o database/migrations/2026_11_05_000000_create_server_backup_settings_table.php 2>/dev/null || true
php artisan migrate --force 2>/dev/null || true

echo -e "\033[0;32m[+] 3/9 Registering API and Frontend routes for all installed addons...\033[0m"
cat << 'PHP_ROUTER_PATCH_EOF' > /tmp/ptero_sync_routes.php
<?php
$routesPhp = 'routes/api-client.php';
$routesTs = 'resources/scripts/routers/routes.ts';

if (file_exists($routesPhp)) {
    $c = file_get_contents($routesPhp);

    if (strpos($c, 'use Pterodactyl\Http\Controllers\Api\Client;') === false) {
        $c = preg_replace('/<\?php\s*/', "<?php\n\nuse Pterodactyl\\Http\\Controllers\\Api\\Client;\n", $c, 1);
    }

    // Clean old route blocks
    $c = preg_replace('/\/\*\s*>>>\s*ARIX PLUGIN INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX PLUGIN INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX MOD INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX MOD INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX MODPACK INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX MODPACK INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX SOFTWARE INSTALLER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX SOFTWARE INSTALLER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX OPTIONS MANAGER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX OPTIONS MANAGER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX PLAYER MANAGER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX PLAYER MANAGER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX WORLD MANAGER START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX WORLD MANAGER END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX AI ASSISTANT START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX AI ASSISTANT END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/plugins[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/mods[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/modpacks[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/software[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/options[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/players[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/worlds?[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/ai[\x27\x22]\],.*?\}\);\s*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX AUTO BACKUP START\s*>>>\s*\*\/.*?\/\*\s*<<<\s*ARIX AUTO BACKUP END\s*<<<\s*\*\/\s*/s', '', $c);
    $c = preg_replace('/Route::group\(\[\x27prefix\x27\s*=>\s*[\x27\x22]\/servers\/\{server\}\/auto-backup[\x27\x22]\],.*?\}\);\s*/s', '', $c);

    $append = '';

    if (file_exists('app/Http/Controllers/Api/Client/Servers/AutoBackupController.php')) {
        $append .= "\n/* >>> ARIX AUTO BACKUP START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/auto-backup'], function () {\n" .
                   "    Route::get('/', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'index']);\n" .
                   "    Route::post('/', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'update']);\n" .
                   "    Route::post('/run', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'runNow']);\n" .
                   "    Route::get('/gdrive-auth', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'gdriveAuth']);\n" .
                   "    Route::post('/gdrive-connect', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'gdriveConnect']);\n" .
                   "    Route::post('/gdrive-upload', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'gdriveUpload']);\n" .
                   "    Route::post('/gdrive-disconnect', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'gdriveDisconnect']);\n" .
                   "});\n" .
                   "Route::get('/auto-backup/gdrive-callback', [\\Pterodactyl\\Http\\Controllers\\Api\\Client\\Servers\\AutoBackupController::class, 'gdriveCallback']);\n" .
                   "/* <<< ARIX AUTO BACKUP END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/PluginInstallerController.php')) {
        $append .= "\n/* >>> ARIX PLUGIN INSTALLER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/plugins'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\PluginInstallerController::class, 'index']);\n" .
                   "    Route::get('/versions', [Client\\Servers\\PluginInstallerController::class, 'versions']);\n" .
                   "    Route::get('/tags', [Client\\Servers\\PluginInstallerController::class, 'tags']);\n" .
                   "    Route::get('/installed', [Client\\Servers\\PluginInstallerController::class, 'installed']);\n" .
                   "    Route::post('/install', [Client\\Servers\\PluginInstallerController::class, 'install']);\n" .
                   "    Route::post('/delete', [Client\\Servers\\PluginInstallerController::class, 'delete']);\n" .
                   "});\n/* <<< ARIX PLUGIN INSTALLER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/ModInstallerController.php')) {
        $append .= "\n/* >>> ARIX MOD INSTALLER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/mods'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\ModInstallerController::class, 'index']);\n" .
                   "    Route::get('/versions', [Client\\Servers\\ModInstallerController::class, 'versions']);\n" .
                   "    Route::get('/tags', [Client\\Servers\\ModInstallerController::class, 'tags']);\n" .
                   "    Route::get('/installed', [Client\\Servers\\ModInstallerController::class, 'installed']);\n" .
                   "    Route::post('/install', [Client\\Servers\\ModInstallerController::class, 'install']);\n" .
                   "    Route::post('/delete', [Client\\Servers\\ModInstallerController::class, 'delete']);\n" .
                   "});\n/* <<< ARIX MOD INSTALLER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/ModpackInstallerController.php')) {
        $append .= "\n/* >>> ARIX MODPACK INSTALLER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/modpacks'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\ModpackInstallerController::class, 'index']);\n" .
                   "    Route::get('/versions', [Client\\Servers\\ModpackInstallerController::class, 'versions']);\n" .
                   "    Route::get('/categories', [Client\\Servers\\ModpackInstallerController::class, 'categories']);\n" .
                   "    Route::get('/installed', [Client\\Servers\\ModpackInstallerController::class, 'installed']);\n" .
                   "    Route::post('/prepare', [Client\\Servers\\ModpackInstallerController::class, 'prepare']);\n" .
                   "    Route::post('/install-batch', [Client\\Servers\\ModpackInstallerController::class, 'installBatch']);\n" .
                   "    Route::post('/finalize', [Client\\Servers\\ModpackInstallerController::class, 'finalize']);\n" .
                   "    Route::post('/uninstall', [Client\\Servers\\ModpackInstallerController::class, 'uninstall']);\n" .
                   "});\n/* <<< ARIX MODPACK INSTALLER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/SoftwareInstallerController.php')) {
        $append .= "\n/* >>> ARIX SOFTWARE INSTALLER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/software'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\SoftwareInstallerController::class, 'index']);\n" .
                   "    Route::get('/current', [Client\\Servers\\SoftwareInstallerController::class, 'current']);\n" .
                   "    Route::get('/versions', [Client\\Servers\\SoftwareInstallerController::class, 'versions']);\n" .
                   "    Route::get('/builds', [Client\\Servers\\SoftwareInstallerController::class, 'builds']);\n" .
                   "    Route::post('/install', [Client\\Servers\\SoftwareInstallerController::class, 'install']);\n" .
                   "});\n/* <<< ARIX SOFTWARE INSTALLER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/OptionsController.php')) {
        $append .= "\n/* >>> ARIX OPTIONS MANAGER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/options'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\OptionsController::class, 'index']);\n" .
                   "    Route::post('/', [Client\\Servers\\OptionsController::class, 'update']);\n" .
                   "    Route::post('/icon', [Client\\Servers\\OptionsController::class, 'uploadIcon']);\n" .
                   "    Route::delete('/icon', [Client\\Servers\\OptionsController::class, 'deleteIcon']);\n" .
                   "    Route::post('/resourcepack', [Client\\Servers\\OptionsController::class, 'uploadResourcePack']);\n" .
                   "    Route::delete('/resourcepack', [Client\\Servers\\OptionsController::class, 'deleteResourcePack']);\n" .
                   "});\n/* <<< ARIX OPTIONS MANAGER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/PlayerManagerController.php')) {
        $append .= "\n/* >>> ARIX PLAYER MANAGER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/players'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\PlayerManagerController::class, 'index']);\n" .
                   "    Route::get('/detail', [Client\\Servers\\PlayerManagerController::class, 'detail']);\n" .
                   "    Route::post('/action', [Client\\Servers\\PlayerManagerController::class, 'action']);\n" .
                   "});\n/* <<< ARIX PLAYER MANAGER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/WorldManagerController.php')) {
        $append .= "\n/* >>> ARIX WORLD MANAGER START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/worlds'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\WorldManagerController::class, 'index']);\n" .
                   "    Route::get('/options', [Client\\Servers\\WorldManagerController::class, 'options']);\n" .
                   "    Route::post('/options', [Client\\Servers\\WorldManagerController::class, 'updateOptions']);\n" .
                   "    Route::post('/gamerule', [Client\\Servers\\WorldManagerController::class, 'updateGamerule']);\n" .
                   "    Route::post('/optimize', [Client\\Servers\\WorldManagerController::class, 'optimize']);\n" .
                   "    Route::post('/force-upgrade', [Client\\Servers\\WorldManagerController::class, 'forceUpgrade']);\n" .
                   "    Route::post('/download', [Client\\Servers\\WorldManagerController::class, 'download']);\n" .
                   "    Route::post('/upload', [Client\\Servers\\WorldManagerController::class, 'upload']);\n" .
                   "    Route::post('/active', [Client\\Servers\\WorldManagerController::class, 'setActive']);\n" .
                   "    Route::post('/create', [Client\\Servers\\WorldManagerController::class, 'create']);\n" .
                   "    Route::post('/reset-dimension', [Client\\Servers\\WorldManagerController::class, 'resetDimension']);\n" .
                   "    Route::post('/delete', [Client\\Servers\\WorldManagerController::class, 'delete']);\n" .
                   "    Route::post('/backup', [Client\\Servers\\WorldManagerController::class, 'backup']);\n" .
                   "});\n" .
                   "Route::group(['prefix' => '/servers/{server}/world'], function () {\n" .
                   "    Route::get('/', [Client\\Servers\\WorldManagerController::class, 'index']);\n" .
                   "    Route::get('/options', [Client\\Servers\\WorldManagerController::class, 'options']);\n" .
                   "    Route::post('/options', [Client\\Servers\\WorldManagerController::class, 'updateOptions']);\n" .
                   "    Route::post('/gamerule', [Client\\Servers\\WorldManagerController::class, 'updateGamerule']);\n" .
                   "    Route::post('/optimize', [Client\\Servers\\WorldManagerController::class, 'optimize']);\n" .
                   "    Route::post('/force-upgrade', [Client\\Servers\\WorldManagerController::class, 'forceUpgrade']);\n" .
                   "    Route::post('/download', [Client\\Servers\\WorldManagerController::class, 'download']);\n" .
                   "    Route::post('/upload', [Client\\Servers\\WorldManagerController::class, 'upload']);\n" .
                   "    Route::post('/active', [Client\\Servers\\WorldManagerController::class, 'setActive']);\n" .
                   "    Route::post('/create', [Client\\Servers\\WorldManagerController::class, 'create']);\n" .
                   "    Route::post('/reset-dimension', [Client\\Servers\\WorldManagerController::class, 'resetDimension']);\n" .
                   "    Route::post('/delete', [Client\\Servers\\WorldManagerController::class, 'delete']);\n" .
                   "    Route::post('/backup', [Client\\Servers\\WorldManagerController::class, 'backup']);\n" .
                   "});\n/* <<< ARIX WORLD MANAGER END <<< */\n";
    }

    if (file_exists('app/Http/Controllers/Api/Client/Servers/AiAssistantController.php')) {
        $append .= "\n/* >>> ARIX AI ASSISTANT START >>> */\n" .
                   "Route::group(['prefix' => '/servers/{server}/ai'], function () {\n" .
                   "    Route::get('/info', [Client\\Servers\\AiAssistantController::class, 'info']);\n" .
                   "    Route::post('/diagnose', [Client\\Servers\\AiAssistantController::class, 'diagnose']);\n" .
                   "    Route::post('/autofix', [Client\\Servers\\AiAssistantController::class, 'autofix']);\n" .
                   "    Route::post('/chat', [Client\\Servers\\AiAssistantController::class, 'chat']);\n" .
                   "});\n/* <<< ARIX AI ASSISTANT END <<< */\n";
    }

    $c = rtrim($c) . "\n" . $append;
    file_put_contents($routesPhp, $c);
}

if (file_exists($routesTs)) {
    // Attempt git checkout to reset any prior syntax corruption in routes.ts
    exec('git checkout HEAD -- resources/scripts/routers/routes.ts 2>/dev/null');
    $c = file_get_contents($routesTs);

    // Clean previous marked addon blocks
    $c = preg_replace('/\/\*\s*>>>\s*ARIX ADDONS IMPORTS START[\s\S]*?ARIX ADDONS IMPORTS END\s*<<<\s*\*\/[\s\r\n]*/s', '', $c);
    $c = preg_replace('/\/\*\s*>>>\s*ARIX ADDONS ROUTES START[\s\S]*?ARIX ADDONS ROUTES END\s*<<<\s*\*\/[\s\r\n]*/s', '', $c);

    // Clean any legacy loose imports & route blocks
    $addonNames = [
        'PluginInstallerContainer',
        'ModInstallerContainer',
        'ModpackInstallerContainer',
        'SoftwareInstallerContainer',
        'OptionsContainer',
        'PlayerManagerContainer',
        'WorldManagerContainer',
        'AiAssistantContainer',
    ];
    foreach ($addonNames as $name) {
        $c = preg_replace('/import\s+' . $name . '[^\n]*\n?/s', '', $c);
        $c = preg_replace('/\s*\{\s*path:\s*[\x27\x22]\/[^\x27\x22]+[\x27\x22][^}]*' . $name . '[^}]*\},?/s', '', $c);
        $c = preg_replace('/[^\n]*' . $name . '[^\n]*\n?/', '', $c);
    }

    $imports = "/* >>> ARIX ADDONS IMPORTS START >>> */\n";
    $routes = "\n        /* >>> ARIX ADDONS ROUTES START >>> */";

    if (file_exists('resources/scripts/components/server/plugin-installer/PluginInstallerContainer.tsx')) {
        $imports .= "import PluginInstallerContainer from '@/components/server/plugin-installer/PluginInstallerContainer';\n";
        $routes .= "\n        { path: '/plugins', permission: 'file.*', name: 'Plugins', component: PluginInstallerContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/mod-installer/ModInstallerContainer.tsx')) {
        $imports .= "import ModInstallerContainer from '@/components/server/mod-installer/ModInstallerContainer';\n";
        $routes .= "\n        { path: '/mods', permission: 'file.*', name: 'Mods', component: ModInstallerContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/modpack-installer/ModpackInstallerContainer.tsx')) {
        $imports .= "import ModpackInstallerContainer from '@/components/server/modpack-installer/ModpackInstallerContainer';\n";
        $routes .= "\n        { path: '/modpacks', permission: 'file.*', name: 'Modpacks', component: ModpackInstallerContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/software-installer/SoftwareInstallerContainer.tsx')) {
        $imports .= "import SoftwareInstallerContainer from '@/components/server/software-installer/SoftwareInstallerContainer';\n";
        $routes .= "\n        { path: '/software', permission: 'file.*', name: 'Software', component: SoftwareInstallerContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/options/OptionsContainer.tsx')) {
        $imports .= "import OptionsContainer from '@/components/server/options/OptionsContainer';\n";
        $routes .= "\n        { path: '/options', permission: 'file.*', name: 'Options', component: OptionsContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/player-manager/PlayerManagerContainer.tsx')) {
        $imports .= "import PlayerManagerContainer from '@/components/server/player-manager/PlayerManagerContainer';\n";
        $routes .= "\n        { path: '/players', permission: 'file.*', name: 'Players', component: PlayerManagerContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/world-manager/WorldManagerContainer.tsx')) {
        $imports .= "import WorldManagerContainer from '@/components/server/world-manager/WorldManagerContainer';\n";
        $routes .= "\n        { path: '/worlds', permission: 'file.*', name: 'World', component: WorldManagerContainer, exact: true }," .
                    "\n        { path: '/world', permission: 'file.*', component: WorldManagerContainer, exact: true },";
    }

    if (file_exists('resources/scripts/components/server/AiAssistantContainer.tsx')) {
        $imports .= "import AiAssistantContainer from '@/components/server/AiAssistantContainer';\n";
        $routes .= "\n        { path: '/ai', permission: 'file.*', name: 'AI Assistant', component: AiAssistantContainer, exact: true },";
    }

    $imports .= "/* <<< ARIX ADDONS IMPORTS END <<< */\n";
    $routes .= "\n        /* <<< ARIX ADDONS ROUTES END <<< */";

    $c = $imports . $c;
    $c = preg_replace('/(server:\s*\[)/', '$1' . $routes, $c, 1);
    file_put_contents($routesTs, $c);
}
echo "[✓] All addon routes synced successfully in routes/api-client.php and routes.ts\n";
PHP_ROUTER_PATCH_EOF

php /tmp/ptero_sync_routes.php || true
rm -f /tmp/ptero_sync_routes.php

echo -e "\033[0;32m[+] 4/9 Downloading database migrations and running migrate...\033[0m"
mkdir -p database/migrations
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/migrations/2026_09_07_000000_add_auto_suspension_to_servers_table.php?t=${CACHE_BUST}" -o database/migrations/2026_09_07_000000_add_auto_suspension_to_servers_table.php 2>/dev/null || true
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/migrations/2026_09_07_000001_add_plan_details_to_servers_table.php?t=${CACHE_BUST}" -o database/migrations/2026_09_07_000001_add_plan_details_to_servers_table.php 2>/dev/null || true
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/migrations/2026_10_09_000002_add_support_id_to_servers_table.php?t=${CACHE_BUST}" -o database/migrations/2026_10_09_000002_add_support_id_to_servers_table.php 2>/dev/null || true
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/migrations/2026_11_08_000000_add_burst_cpu_to_servers_table.php?t=${CACHE_BUST}" -o database/migrations/2026_11_08_000000_add_burst_cpu_to_servers_table.php 2>/dev/null || true
php artisan migrate --force || true

echo -e "\033[0;32m[+] 5/9 Applying Admin Sales Analytics, CPU Burst Governor & Dashboard Patches...\033[0m"
mkdir -p app/Console/Commands
mkdir -p app/Notifications
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/AutoSuspendServersCommand.php?t=${CACHE_BUST}" -o app/Console/Commands/AutoSuspendServersCommand.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/CpuBurstGovernorCommand.php?t=${CACHE_BUST}" -o app/Console/Commands/CpuBurstGovernorCommand.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/ServerSuspensionWarningNotification.php?t=${CACHE_BUST}" -o app/Notifications/ServerSuspensionWarningNotification.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-auto-suspend.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_auto_suspend.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-support-id.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_support_id.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-dashboard-card.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_dashboard_card.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-ai-assistant.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_ai.php
curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-auto-backup.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_auto_backup.php

php /tmp/ptero_patch_auto_suspend.php || true
php /tmp/ptero_patch_support_id.php || true
php /tmp/ptero_patch_dashboard_card.php || true
php /tmp/ptero_patch_ai.php || true
php /tmp/ptero_patch_auto_backup.php || true
rm -f /tmp/ptero_patch_auto_suspend.php /tmp/ptero_patch_support_id.php /tmp/ptero_patch_dashboard_card.php /tmp/ptero_patch_ai.php /tmp/ptero_patch_auto_backup.php

if [ -f "app/Services/Demo/DemoPanelService.php" ]; then
  echo -e "\033[0;32m[+] Updating Demo Mode account & dummy server preview...\033[0m"
  mkdir -p app/Services/Demo app/Http/Middleware app/Console/Commands resources/scripts/components/elements database/migrations
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/DemoPanelService.php?t=${CACHE_BUST}" -o app/Services/Demo/DemoPanelService.php
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/DemoModeMiddleware.php?t=${CACHE_BUST}" -o app/Http/Middleware/DemoModeMiddleware.php
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/DemoAccountSetupCommand.php?t=${CACHE_BUST}" -o app/Console/Commands/DemoAccountSetupCommand.php
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/DemoBanner.tsx?t=${CACHE_BUST}" -o resources/scripts/components/elements/DemoBanner.tsx
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/migrations/2026_11_17_000000_add_demo_flags_to_users_and_servers.php?t=${CACHE_BUST}" -o database/migrations/2026_11_17_000000_add_demo_flags_to_users_and_servers.php
  php artisan migrate --force 2>/dev/null || true
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-demo-mode.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_demo_mode.php
  php /tmp/ptero_patch_demo_mode.php || true
  rm -f /tmp/ptero_patch_demo_mode.php
  php artisan ptero:demo-setup || true
fi

if [ -f "app/Http/Controllers/Auth/PasswordRegisterController.php" ]; then
  echo -e "\033[0;32m[+] Updating Password Registration (/auth/register)...\033[0m"
  mkdir -p app/Http/Controllers/Auth
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/PasswordRegisterController.php?t=${CACHE_BUST}" -o app/Http/Controllers/Auth/PasswordRegisterController.php
  curl -fsSL -H 'Cache-Control: no-cache' "${BASE_URL}/patch-register-password.php?t=${CACHE_BUST}" -o /tmp/ptero_patch_register_password.php
  php /tmp/ptero_patch_register_password.php || true
  rm -f /tmp/ptero_patch_register_password.php
fi

echo -e "\033[0;32m[+] 6/9 Setting up Auto-Suspend, CPU Burst Governor & Artisan Cron Job...\033[0m"
touch /var/log/pterodactyl-auto-suspend.log
chown www-data:www-data /var/log/pterodactyl-auto-suspend.log 2>/dev/null || true
chmod 664 /var/log/pterodactyl-auto-suspend.log
touch /var/log/pterodactyl-cpu-burst.log
chown www-data:www-data /var/log/pterodactyl-cpu-burst.log 2>/dev/null || true
chmod 664 /var/log/pterodactyl-cpu-burst.log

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

# Run an immediate auto-suspend check to initialize log file
php artisan ptero:auto-suspend >> /var/log/pterodactyl-auto-suspend.log 2>&1 || true

echo -e "\033[0;32m[+] 7/9 Updating server support IDs...\033[0m"
php artisan tinker --execute="
try {
  \Illuminate\Support\Facades\DB::table('servers')->get()->each(function(\$s) {
      \$code = 'SUP-' . strtoupper(substr(str_replace('-', '', \$s->uuid), 0, 6));
      \Illuminate\Support\Facades\DB::table('servers')->where('id', \$s->id)->update(['support_id' => \$code]);
  });
} catch (\Throwable \$e) {}
" || true

echo -e "\033[0;32m[+] 8/9 Clearing caches and building production frontend assets...\033[0m"
rm -f bootstrap/cache/*.php 2>/dev/null || true
php artisan optimize:clear 2>/dev/null || true
php artisan view:clear 2>/dev/null || true
php artisan config:clear 2>/dev/null || true
php artisan route:clear 2>/dev/null || true
php artisan cache:clear 2>/dev/null || true

export NODE_OPTIONS="--max-old-space-size=4096"
yarn build:production --progress || yarn build:production || npm run build:production

echo -e "\033[0;32m[+] 9/9 Reloading web server, PHP-FPM and setting permissions...\033[0m"
systemctl reload php8.3-fpm 2>/dev/null || systemctl reload php8.2-fpm 2>/dev/null || systemctl reload php8.1-fpm 2>/dev/null || systemctl reload php-fpm 2>/dev/null || true
systemctl reload nginx 2>/dev/null || systemctl reload apache2 2>/dev/null || true

chown -R www-data:www-data "$PTERO_DIR"/* 2>/dev/null || chown -R nginx:nginx "$PTERO_DIR"/* 2>/dev/null || true
chmod -R 755 public 2>/dev/null || true

# Grant web server read access to Wings backup directory
chmod 755 /var/lib/pterodactyl 2>/dev/null || true
chmod 755 /var/lib/pterodactyl/backups 2>/dev/null || true
chmod 644 /var/lib/pterodactyl/backups/*.tar.gz 2>/dev/null || true
setfacl -R -m u:www-data:rX /var/lib/pterodactyl/backups 2>/dev/null || true

echo -e "\033[0;32m================================================================\033[0m"
echo -e "\033[0;32m[✓] All addons, updates & /world route updated successfully!    \033[0m"
echo -e "\033[0;32m================================================================\033[0m"
