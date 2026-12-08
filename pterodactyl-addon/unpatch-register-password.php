<?php

// =========================================================================
//  Arix Theme Password Registration Unpatcher
//  Restores original routes/auth.php, registration API, and RegisterContainer.tsx.
// =========================================================================

echo "[*] Removing Password Registration patches...\n";

if (!function_exists('arix_regpw_unpatch_content')) {
    function arix_regpw_unpatch_content(string $content): string
    {
        $content = preg_replace(
            '/[ \t]*\{\s*\/\*\s*>>>\s*ARIX REGISTER PASSWORD START\s*>>>\s*\*\/\s*\}[\s\S]*?\{\s*\/\*\s*<<<\s*ARIX REGISTER PASSWORD END\s*<<<\s*\*\/\s*\}[ \t]*\r?\n?/s',
            '',
            $content
        );
        $content = preg_replace(
            '/[ \t]*\/\*\s*>>>\s*ARIX REGISTER PASSWORD START\s*>>>\s*\*\/[\s\S]*?\/\*\s*<<<\s*ARIX REGISTER PASSWORD END\s*<<<\s*\*\/[ \t]*\r?\n?/s',
            '',
            $content
        );
        $content = preg_replace(
            '/\s*\/\*\s*>>>\s*ARIX REGISTER PASSWORD START\s*>>>\s*\*\/[\s\S]*?\/\*\s*<<<\s*ARIX REGISTER PASSWORD END\s*<<<\s*\*\//s',
            '',
            $content
        );
        $content = preg_replace('/^([ \t]*)\/\/ \[ARIX-REG-PW-DISABLED\] ?/m', '$1', $content);
        $content = preg_replace('/^([ \t]*)\/\/ \[ARIX-REG-PW-ORIG\] ?/m', '$1', $content);

        return $content;
    }
}

$targets = [];
foreach (glob('routes/*.php') ?: [] as $routeFile) {
    $targets[] = $routeFile;
}

$scriptsDir = 'resources/scripts';
if (is_dir($scriptsDir)) {
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($scriptsDir));
    foreach ($it as $file) {
        if ($file->isFile() && preg_match('/\.(ts|tsx)$/', $file->getFilename())) {
            $targets[] = $file->getPathname();
        }
    }
}

foreach ($targets as $fp) {
    if (!file_exists($fp)) {
        continue;
    }
    $c = file_get_contents($fp);
    if ($c === false) {
        continue;
    }
    if (
        strpos($c, 'ARIX REGISTER PASSWORD') === false
        && strpos($c, '[ARIX-REG-PW-DISABLED]') === false
        && strpos($c, '[ARIX-REG-PW-ORIG]') === false
    ) {
        continue;
    }
    $restored = arix_regpw_unpatch_content($c);
    if ($restored !== $c) {
        file_put_contents($fp, $restored);
        echo "[✓] Reverted password registration patches in {$fp}\n";
    }
}

echo "[✓] Password Registration unpatched cleanly.\n";
