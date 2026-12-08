<?php

// =========================================================================
//  Arix Theme Password Registration Patcher
//  Adds Password + Confirm Password fields to /auth/register and creates
//  users directly without sending a password-setup email.
// =========================================================================

echo "[*] Applying Password Registration patches...\n";

if (!function_exists('arix_regpw_strip_markers')) {
    function arix_regpw_strip_markers(string $content): string
    {
        // Strip JSX comment markers first, then JS/PHP comment markers.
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
        // Inline marker form without trailing newline (e.g. inside destructuring params).
        $content = preg_replace(
            '/\s*\/\*\s*>>>\s*ARIX REGISTER PASSWORD START\s*>>>\s*\*\/[\s\S]*?\/\*\s*<<<\s*ARIX REGISTER PASSWORD END\s*<<<\s*\*\//s',
            '',
            $content
        );

        // Restore any lines disabled/replaced during patching.
        $content = preg_replace('/^([ \t]*)\/\/ \[ARIX-REG-PW-DISABLED\] ?/m', '$1', $content);
        $content = preg_replace('/^([ \t]*)\/\/ \[ARIX-REG-PW-ORIG\] ?/m', '$1', $content);

        return $content;
    }

    function arix_regpw_find_statement_end(string $code, int $startPos): ?int
    {
        $len = strlen($code);
        $parenDepth = 0;
        $braceDepth = 0;
        $bracketDepth = 0;
        $inSingle = false;
        $inDouble = false;
        $inLineComment = false;
        $inBlockComment = false;

        for ($i = $startPos; $i < $len; $i++) {
            $ch = $code[$i];
            $next = ($i + 1 < $len) ? $code[$i + 1] : '';

            if ($inLineComment) {
                if ($ch === "\n") {
                    $inLineComment = false;
                }
                continue;
            }
            if ($inBlockComment) {
                if ($ch === '*' && $next === '/') {
                    $inBlockComment = false;
                    $i++;
                }
                continue;
            }
            if ($inSingle) {
                if ($ch === '\\') {
                    $i++;
                    continue;
                }
                if ($ch === "'") {
                    $inSingle = false;
                }
                continue;
            }
            if ($inDouble) {
                if ($ch === '\\') {
                    $i++;
                    continue;
                }
                if ($ch === '"') {
                    $inDouble = false;
                }
                continue;
            }

            if ($ch === '/' && $next === '/') {
                $inLineComment = true;
                $i++;
                continue;
            }
            if ($ch === '#') {
                $inLineComment = true;
                continue;
            }
            if ($ch === '/' && $next === '*') {
                $inBlockComment = true;
                $i++;
                continue;
            }
            if ($ch === "'") {
                $inSingle = true;
                continue;
            }
            if ($ch === '"') {
                $inDouble = true;
                continue;
            }

            if ($ch === '(') {
                $parenDepth++;
            } elseif ($ch === ')') {
                $parenDepth = max(0, $parenDepth - 1);
            } elseif ($ch === '{') {
                $braceDepth++;
            } elseif ($ch === '}') {
                $braceDepth = max(0, $braceDepth - 1);
            } elseif ($ch === '[') {
                $bracketDepth++;
            } elseif ($ch === ']') {
                $bracketDepth = max(0, $bracketDepth - 1);
            } elseif ($ch === ';' && $parenDepth === 0 && $braceDepth === 0 && $bracketDepth === 0) {
                return $i;
            }
        }

        return null;
    }

    function arix_regpw_find_matching_delimiter(string $code, int $openPos, string $openChar = '{', string $closeChar = '}'): ?int
    {
        $len = strlen($code);
        $depth = 0;
        $inSingle = false;
        $inDouble = false;
        $inBacktick = false;
        $inLineComment = false;
        $inBlockComment = false;

        for ($i = $openPos; $i < $len; $i++) {
            $ch = $code[$i];
            $next = ($i + 1 < $len) ? $code[$i + 1] : '';

            if ($inLineComment) {
                if ($ch === "\n") {
                    $inLineComment = false;
                }
                continue;
            }
            if ($inBlockComment) {
                if ($ch === '*' && $next === '/') {
                    $inBlockComment = false;
                    $i++;
                }
                continue;
            }
            if ($inSingle) {
                if ($ch === '\\') {
                    $i++;
                    continue;
                }
                if ($ch === "'") {
                    $inSingle = false;
                }
                continue;
            }
            if ($inDouble) {
                if ($ch === '\\') {
                    $i++;
                    continue;
                }
                if ($ch === '"') {
                    $inDouble = false;
                }
                continue;
            }
            if ($inBacktick) {
                if ($ch === '\\') {
                    $i++;
                    continue;
                }
                if ($ch === '`') {
                    $inBacktick = false;
                }
                continue;
            }

            if ($ch === '/' && $next === '/') {
                $inLineComment = true;
                $i++;
                continue;
            }
            if ($ch === '/' && $next === '*') {
                $inBlockComment = true;
                $i++;
                continue;
            }
            if ($ch === "'") {
                $inSingle = true;
                continue;
            }
            if ($ch === '"') {
                $inDouble = true;
                continue;
            }
            if ($ch === '`') {
                $inBacktick = true;
                continue;
            }

            if ($ch === $openChar) {
                $depth++;
            } elseif ($ch === $closeChar) {
                $depth--;
                if ($depth === 0) {
                    return $i;
                }
            }
        }

        return null;
    }

    function arix_regpw_comment_block_lines(string $block): string
    {
        $lines = preg_split('/\r?\n/', $block);
        $out = [];
        foreach ($lines as $line) {
            if (preg_match('/^([ \t]*)(.*)$/', $line, $m)) {
                $out[] = $m[1] . '// [ARIX-REG-PW-DISABLED] ' . $m[2];
            } else {
                $out[] = '// [ARIX-REG-PW-DISABLED] ' . $line;
            }
        }
        return implode("\n", $out);
    }

    function arix_regpw_extract_middlewares(string $statement, array &$middlewares): void
    {
        if (preg_match_all('/->middleware\(\s*(\[[^\]]+\]|[\x27\x22][^\x27\x22]+[\x27\x22])\s*\)/', $statement, $matches)) {
            foreach ($matches[1] as $raw) {
                if (preg_match_all('/[\x27\x22]([^\x27\x22]+)[\x27\x22]/', $raw, $items)) {
                    foreach ($items[1] as $mw) {
                        if (!in_array($mw, $middlewares, true)) {
                            $middlewares[] = $mw;
                        }
                    }
                }
            }
        }
    }

    function arix_regpw_disable_existing_register_routes(string $content, string $uriRegex, array &$extractedMiddlewares): string
    {
        $pattern = '/^[ \t]*(?:\\\\?Illuminate\\\\Support\\\\Facades\\\\)?Route::(?:get|post|any|match)\s*\(\s*[^\r\n;]*' . $uriRegex . '/mi';
        $offset = 0;

        while (preg_match($pattern, $content, $m, PREG_OFFSET_CAPTURE, $offset)) {
            $matchStart = $m[0][1];
            $lineStart = strrpos(substr($content, 0, $matchStart), "\n");
            $lineStart = ($lineStart === false) ? 0 : $lineStart + 1;

            // Skip if already commented.
            $linePrefix = substr($content, $lineStart, $matchStart - $lineStart);
            if (preg_match('/^\s*(\/\/|\*|#)/', $linePrefix)) {
                $offset = $matchStart + strlen($m[0][0]);
                continue;
            }

            $endSemi = arix_regpw_find_statement_end($content, $matchStart);
            if ($endSemi === null) {
                $offset = $matchStart + strlen($m[0][0]);
                continue;
            }

            $stmt = substr($content, $lineStart, ($endSemi - $lineStart) + 1);
            if (stripos($stmt, 'PasswordRegisterController') !== false) {
                $offset = $endSemi + 1;
                continue;
            }

            if (stripos($stmt, 'Route::post') !== false || stripos($stmt, 'Route::any') !== false) {
                arix_regpw_extract_middlewares($stmt, $extractedMiddlewares);
            }

            $commented = arix_regpw_comment_block_lines($stmt);
            $content = substr($content, 0, $lineStart) . $commented . substr($content, $endSemi + 1);
            $offset = $lineStart + strlen($commented);
        }

        return $content;
    }
}

// -------------------------------------------------------------------------
// PART 1: Patch routes/auth.php (and disable conflicting /auth/register routes)
// -------------------------------------------------------------------------
$authRoutesFile = 'routes/auth.php';
if (file_exists($authRoutesFile)) {
    $c = file_get_contents($authRoutesFile);
    $c = arix_regpw_strip_markers($c);

    $postMiddlewares = ['guest', 'recaptcha'];
    if (strpos($c, 'throttle:authentication') !== false) {
        $postMiddlewares[] = 'throttle:authentication';
    }

    // Preserve any extra middleware (e.g. turnstile alias) from an existing register POST route.
    $discoveredMiddlewares = [];
    $c = arix_regpw_disable_existing_register_routes($c, '[\x27\x22]\/?register[\x27\x22]', $discoveredMiddlewares);
    foreach ($discoveredMiddlewares as $mw) {
        if (!in_array($mw, $postMiddlewares, true)) {
            $postMiddlewares[] = $mw;
        }
    }

    $mwPhp = "['" . implode("', '", array_map(fn ($m) => addslashes($m), $postMiddlewares)) . "']";

    $routePatch = "/* >>> ARIX REGISTER PASSWORD START >>> */\n"
        . "\\Illuminate\\Support\\Facades\\Route::get('/register', [\\Pterodactyl\\Http\\Controllers\\Auth\\PasswordRegisterController::class, 'index'])\n"
        . "    ->name('auth.register')\n"
        . "    ->middleware('guest');\n"
        . "\\Illuminate\\Support\\Facades\\Route::post('/register', [\\Pterodactyl\\Http\\Controllers\\Auth\\PasswordRegisterController::class, 'register'])\n"
        . "    ->name('auth.register.submit')\n"
        . "    ->middleware({$mwPhp});\n"
        . "/* <<< ARIX REGISTER PASSWORD END <<< */\n";

    // Insert before the first active Route:: statement so /register precedes any catch-all.
    if (preg_match('/^(?!\s*(?:\/\/|\/\*|\*|#))([ \t]*(?:\\\\?Illuminate\\\\Support\\\\Facades\\\\)?Route::)/m', $c, $m, PREG_OFFSET_CAPTURE)) {
        $pos = $m[0][1];
        $c = substr($c, 0, $pos) . $routePatch . "\n" . substr($c, $pos);
    } else {
        $c = rtrim($c) . "\n\n" . $routePatch;
    }

    file_put_contents($authRoutesFile, $c);
    echo "[✓] Registered GET & POST /auth/register in {$authRoutesFile}\n";
} else {
    fwrite(STDERR, "[!] Warning: {$authRoutesFile} not found.\n");
}

// Disable any conflicting /auth/register routes in other non-API route files.
foreach (glob('routes/*.php') ?: [] as $routeFile) {
    $norm = str_replace('\\', '/', $routeFile);
    if (in_array($norm, ['routes/auth.php', 'routes/api-client.php', 'routes/api-application.php', 'routes/api-remote.php', 'routes/console.php', 'routes/channels.php'], true)) {
        continue;
    }
    $rc = file_get_contents($routeFile);
    if ($rc === false) {
        continue;
    }
    $rc = arix_regpw_strip_markers($rc);
    $dummy = [];
    $updated = arix_regpw_disable_existing_register_routes($rc, '[\x27\x22]\/?(?:auth\/)?register[\x27\x22]', $dummy);
    if ($updated !== $rc) {
        file_put_contents($routeFile, $updated);
        echo "[✓] Disabled conflicting /auth/register route in {$routeFile}\n";
    }
}

// -------------------------------------------------------------------------
// PART 2: Patch frontend registration API helper (e.g. api/auth/register.ts)
// -------------------------------------------------------------------------
$apiPatchedCount = 0;
$scriptsDir = 'resources/scripts';
if (is_dir($scriptsDir)) {
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($scriptsDir));
    foreach ($it as $file) {
        if (!$file->isFile() || !preg_match('/\.(ts|tsx)$/', $file->getFilename())) {
            continue;
        }
        $fp = str_replace('\\', '/', $file->getPathname());
        $origRaw = file_get_contents($fp);
        if ($origRaw === false || strpos($origRaw, '/auth/register') === false) {
            continue;
        }
        if (strpos($origRaw, 'http.post') === false && strpos($origRaw, '.post(') === false) {
            continue;
        }

        $c = arix_regpw_strip_markers($origRaw);

        // 1. Add password & passwordConfirmation to interface/type if present.
        $c = preg_replace(
            '/((?:export\s+)?interface\s+\w*Register\w*\s*\{)/',
            "$1\n    /* >>> ARIX REGISTER PASSWORD START >>> */\n    password?: string;\n    passwordConfirmation?: string;\n    /* <<< ARIX REGISTER PASSWORD END <<< */",
            $c,
            1
        );
        $c = preg_replace(
            '/((?:export\s+)?type\s+\w*Register\w*\s*=\s*\{)/',
            "$1\n    /* >>> ARIX REGISTER PASSWORD START >>> */\n    password?: string;\n    passwordConfirmation?: string;\n    /* <<< ARIX REGISTER PASSWORD END <<< */",
            $c,
            1
        );

        // 2. Bind password & passwordConfirmation in whichever parameter/destructuring form is used.
        $boundMode = null; // 'destructured' or 'param:<name>'
        $destructureInject = function (array $m) use (&$boundMode): string {
            if (strpos($m[2], 'password') !== false) {
                $boundMode = 'destructured';
                return $m[0];
            }
            $inner = rtrim($m[2]);
            $needsComma = ($inner !== '' && substr($inner, -1) !== ',');
            $inject = ($needsComma ? ', ' : ' ')
                . '/* >>> ARIX REGISTER PASSWORD START >>> */ password, passwordConfirmation /* <<< ARIX REGISTER PASSWORD END <<< */';
            $boundMode = 'destructured';
            return $m[1] . $inner . $inject . ' ' . $m[3];
        };

        // Form A/B: ({ email, ..., firstname, ... }: ...): Promise<...> => or function ({ ... }) {
        $c = preg_replace_callback(
            '/(\(\s*\{)([^}]*\bfirstname\b[^}]*)(\}\s*[^)]*\)\s*(?::(?:(?!=>|[{;]).)*)?\s*(?:=>|\{))/s',
            $destructureInject,
            $c,
            1
        );

        // Form C: const { email, ..., firstname, ... } = data;
        if ($boundMode === null) {
            $c = preg_replace_callback(
                '/((?:const|let|var)\s*\{)([^}]*\bfirstname\b[^}]*)(\}\s*=)/s',
                $destructureInject,
                $c,
                1
            );
        }

        // Form D: Non-destructured object parameter e.g. (data: RegisterData): Promise<...> => ...
        $paramName = null;
        if ($boundMode === null) {
            if (preg_match('/\(\s*([A-Za-z_$][A-Za-z0-9_$]*)\s*(?::\s*[^)=]+)?\)\s*(?::(?:(?!=>|[{;]).)*)?\s*(?:=>|\{)/s', $c, $pm)) {
                $paramName = $pm[1];
                $boundMode = 'param';
            } elseif (preg_match('/\b([A-Za-z_$][A-Za-z0-9_$]*)\s*=>\s*[\{\(]/', $c, $pm)) {
                $paramName = $pm[1];
                $boundMode = 'param';
            }
        }

        if ($boundMode === null) {
            fwrite(STDERR, "[✗] Could not determine register parameter binding in {$fp}; keeping original file.\n");
            continue;
        }

        // 3. Inject password & password_confirmation into the POST /auth/register payload.
        $payloadInject = ($boundMode === 'param' && $paramName !== null)
            ? "\n        /* >>> ARIX REGISTER PASSWORD START >>> */\n        password: {$paramName}.password,\n        password_confirmation: {$paramName}.passwordConfirmation ?? {$paramName}.password,\n        /* <<< ARIX REGISTER PASSWORD END <<< */"
            : "\n        /* >>> ARIX REGISTER PASSWORD START >>> */\n        password,\n        password_confirmation: passwordConfirmation ?? password,\n        /* <<< ARIX REGISTER PASSWORD END <<< */";

        $postCount = 0;
        $c = preg_replace(
            '/(\.post(?:\s*<[^>]+>)?\s*\(\s*[\x27\x22]\/auth\/register[\x27\x22]\s*,\s*\{)/',
            '$1' . $payloadInject,
            $c,
            1,
            $postCount
        );

        if ($postCount === 1) {
            file_put_contents($fp, $c);
            echo "[✓] Patched registration API payload in {$fp}\n";
            $apiPatchedCount++;
        } else {
            fwrite(STDERR, "[!] Could not locate /auth/register POST payload in {$fp}; keeping original file.\n");
        }
    }
}

if ($apiPatchedCount === 0) {
    echo "[!] Warning: No frontend /auth/register API call found to patch.\n";
}

// -------------------------------------------------------------------------
// PART 3: Locate and patch RegisterContainer.tsx
// -------------------------------------------------------------------------
$registerComponentFile = null;
$preferredComponent = 'resources/scripts/components/auth/RegisterContainer.tsx';
if (file_exists($preferredComponent)) {
    $registerComponentFile = $preferredComponent;
} elseif (is_dir($scriptsDir)) {
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($scriptsDir));
    foreach ($it as $file) {
        if (!$file->isFile() || !preg_match('/\.tsx$/', $file->getFilename())) {
            continue;
        }
        $content = file_get_contents($file->getPathname());
        if (
            $content !== false &&
            (strpos($content, 'register.firstname') !== false || strpos($content, 'register.already-have-account') !== false)
        ) {
            $registerComponentFile = str_replace('\\', '/', $file->getPathname());
            break;
        }
    }
}

if (!$registerComponentFile || !file_exists($registerComponentFile)) {
    echo "[!] RegisterContainer.tsx not found; skipped frontend component patch.\n";
    exit(0);
}

$rawComponent = file_get_contents($registerComponentFile);
$cleanComponent = arix_regpw_strip_markers($rawComponent);
$c = $cleanComponent;

$errors = [];

// 3a. Inject alias imports at top of RegisterContainer.tsx to avoid identifier collisions.
$heroVariant = 'outline';
if (preg_match('/@heroicons\/react\/(outline|solid)/', $c, $hm)) {
    $heroVariant = $hm[1];
}
$importBlock = "/* >>> ARIX REGISTER PASSWORD START >>> */\n"
    . "import { useState as arixUseState } from 'react';\n"
    . "import { ref as arixYupRef, string as arixYupString } from 'yup';\n"
    . "import { KeyIcon as ArixKeyIcon, EyeIcon as ArixEyeIcon, EyeOffIcon as ArixEyeOffIcon } from '@heroicons/react/{$heroVariant}';\n"
    . "/* <<< ARIX REGISTER PASSWORD END <<< */\n";
$c = $importBlock . $c;

// 3b. Inject showPassword & showConfirmPassword state hooks inside component.
$stateHookBlock = "\n    /* >>> ARIX REGISTER PASSWORD START >>> */\n"
    . "    const [showPassword, setShowPassword] = arixUseState(false);\n"
    . "    const [showConfirmPassword, setShowConfirmPassword] = arixUseState(false);\n"
    . "    /* <<< ARIX REGISTER PASSWORD END <<< */";
$stateCount = 0;
$c = preg_replace('/(useState(?:<[^>]+>)?\s*\(\s*[\x27\x22][\x27\x22]\s*\)\s*;)/', '$1' . $stateHookBlock, $c, 1, $stateCount);
if ($stateCount !== 1) {
    $c = preg_replace('/(useTranslation\s*\(\s*[\x27\x22]arix\/auth[\x27\x22]\s*\)\s*;)/', '$1' . $stateHookBlock, $c, 1, $stateCount);
}
if ($stateCount !== 1) {
    $errors[] = 'Could not locate component hook insertion point';
}

// 3c. Inject password & passwordConfirmation into Formik initialValues.
$initCount = 0;
$c = preg_replace(
    '/(initialValues\s*=\s*\{\s*\{)/',
    "$1\n                    /* >>> ARIX REGISTER PASSWORD START >>> */\n                    password: '',\n                    passwordConfirmation: '',\n                    /* <<< ARIX REGISTER PASSWORD END <<< */",
    $c,
    1,
    $initCount
);
if ($initCount !== 1) {
    $errors[] = 'Could not locate Formik initialValues';
}

// 3d. Inject password & passwordConfirmation rules into Yup validationSchema.
$valCount = 0;
$c = preg_replace(
    '/(validationSchema\s*=\s*\{[\s\S]*?\.shape\s*\(\s*\{)/',
    "$1\n                    /* >>> ARIX REGISTER PASSWORD START >>> */\n"
    . "                    password: arixYupString()\n"
    . "                        .required('A password is required.')\n"
    . "                        .min(8, 'Your password must be at least 8 characters in length.'),\n"
    . "                    passwordConfirmation: arixYupString()\n"
    . "                        .required('Please confirm your password.')\n"
    . "                        .oneOf([arixYupRef('password')], 'Your passwords do not match.'),\n"
    . "                    /* <<< ARIX REGISTER PASSWORD END <<< */",
    $c,
    1,
    $valCount
);
if ($valCount !== 1) {
    $errors[] = 'Could not locate Yup validationSchema.shape';
}

// 3e. Ensure explicit register({...}) calls also forward password fields if not using object spread.
if (!preg_match('/register\s*\(\s*\{\s*\.\.\./', $c)) {
    $valuesVar = 'values';
    if (preg_match('/register\s*\(\s*\{[^}]*email\s*:\s*([A-Za-z0-9_]+)\.email/', $c, $vm)) {
        $valuesVar = $vm[1];
    }
    $c = preg_replace(
        '/(register\s*\(\s*\{)/',
        "$1\n            /* >>> ARIX REGISTER PASSWORD START >>> */\n            password: {$valuesVar}.password,\n            passwordConfirmation: {$valuesVar}.passwordConfirmation,\n            /* <<< ARIX REGISTER PASSWORD END <<< */",
        $c,
        1
    );
}

// 3f. Redirect into panel upon registration instead of showing "check email for password setup" flash.
$thenPatched = false;
$searchOffset = 0;
while (preg_match('/\.then\s*\(\s*(?:\(\s*([A-Za-z0-9_]+)\s*(?::[^)]*)?\)|([A-Za-z0-9_]+))\s*=>\s*(\{)/', $c, $tm, PREG_OFFSET_CAPTURE, $searchOffset)) {
    $param = $tm[1][0] !== '' ? $tm[1][0] : $tm[2][0];
    $braceOpenPos = $tm[3][1];
    $braceClosePos = arix_regpw_find_matching_delimiter($c, $braceOpenPos, '{', '}');
    if ($braceClosePos === null) {
        break;
    }
    $innerBody = substr($c, $braceOpenPos + 1, $braceClosePos - $braceOpenPos - 1);
    if (strpos($innerBody, 'register.success-message') !== false) {
        $commentedOrigLines = [];
        foreach (preg_split('/\r?\n/', trim($innerBody, "\r\n")) as $line) {
            if (preg_match('/^([ \t]*)(.*)$/', $line, $lm)) {
                $commentedOrigLines[] = $lm[1] . '// [ARIX-REG-PW-ORIG] ' . $lm[2];
            } else {
                $commentedOrigLines[] = '// [ARIX-REG-PW-ORIG] ' . $line;
            }
        }
        $replacementBody = "\n"
            . implode("\n", $commentedOrigLines) . "\n"
            . "                /* >>> ARIX REGISTER PASSWORD START >>> */\n"
            . "                if ({$param}.complete) {\n"
            . "                    addFlash({\n"
            . "                        type: 'success',\n"
            . "                        title: 'Success',\n"
            . "                        message: 'Account created successfully! Redirecting...',\n"
            . "                    });\n"
            . "                    window.location.href = {$param}.intended || '/';\n"
            . "                    return;\n"
            . "                }\n"
            . "                setSubmitting(false);\n"
            . "                /* <<< ARIX REGISTER PASSWORD END <<< */\n"
            . "            ";
        $c = substr($c, 0, $braceOpenPos + 1) . $replacementBody . substr($c, $braceClosePos);
        $thenPatched = true;
        break;
    }
    $searchOffset = $braceClosePos + 1;
}
if (!$thenPatched) {
    $errors[] = 'Could not locate registration .then() handler with register.success-message';
}

// 3f-2. Guard JSON.parse(error.config.data) in .catch() so non-HTTP errors never freeze setSubmitting.
$c = preg_replace_callback(
    '/([ \t]*)((?:const|let|var)\s+([A-Za-z0-9_]+)\s*=\s*JSON\.parse\(\s*([A-Za-z0-9_]+)\.config\.data\s*\)\s*;)/',
    function ($m) {
        $indent = $m[1];
        $origLine = $m[2];
        $varName = $m[3];
        $errName = $m[4];
        return $indent . '// [ARIX-REG-PW-ORIG] ' . $origLine . "\n"
            . $indent . "/* >>> ARIX REGISTER PASSWORD START >>> */\n"
            . $indent . "const {$varName} = (() => { try { return JSON.parse({$errName}?.config?.data || ''); } catch { return { username: 'aa', email: 'a@a.a' }; } })();\n"
            . $indent . '/* <<< ARIX REGISTER PASSWORD END <<< */';
    },
    $c,
    1
);

// 3g. Inject Password and Confirm Password JSX inputs right after the Email field block.
$fieldInjected = false;
$passwordFieldsJsx = <<<'JSX'

                        {/* >>> ARIX REGISTER PASSWORD START >>> */}
                        <div className={'mt-6'}>
                            <label htmlFor={'register-password'} className={'block text-sm text-gray-300 mb-1'}>
                                {t('login.password') === 'login.password' ? 'Password' : t('login.password')}
                            </label>
                            <div className={'relative'}>
                                <Field
                                    id={'register-password'}
                                    type={showPassword ? 'text' : 'password'}
                                    placeholder={t('login.password') === 'login.password' ? 'Password' : t('login.password')}
                                    name={'password'}
                                    disabled={isSubmitting}
                                    icon={ArixKeyIcon}
                                    className={'!pr-10'}
                                />
                                <button
                                    type={'button'}
                                    tabIndex={-1}
                                    aria-label={showPassword ? 'Hide password' : 'Show password'}
                                    className={'absolute top-2.5 right-2.5 p-1 text-gray-400 hover:text-gray-200 transition-colors'}
                                    onClick={() => setShowPassword((prev) => !prev)}
                                >
                                    {showPassword ? <ArixEyeIcon className={'w-5'} /> : <ArixEyeOffIcon className={'w-5'} />}
                                </button>
                            </div>
                        </div>
                        <div className={'mt-6 mb-3'}>
                            <label htmlFor={'register-password-confirmation'} className={'block text-sm text-gray-300 mb-1'}>
                                {t('reset.confirm-password') === 'reset.confirm-password' ? 'Confirm Password' : t('reset.confirm-password')}
                            </label>
                            <div className={'relative'}>
                                <Field
                                    id={'register-password-confirmation'}
                                    type={showConfirmPassword ? 'text' : 'password'}
                                    placeholder={t('reset.confirm-password') === 'reset.confirm-password' ? 'Confirm Password' : t('reset.confirm-password')}
                                    name={'passwordConfirmation'}
                                    disabled={isSubmitting}
                                    icon={ArixKeyIcon}
                                    className={'!pr-10'}
                                />
                                <button
                                    type={'button'}
                                    tabIndex={-1}
                                    aria-label={showConfirmPassword ? 'Hide confirm password' : 'Show confirm password'}
                                    className={'absolute top-2.5 right-2.5 p-1 text-gray-400 hover:text-gray-200 transition-colors'}
                                    onClick={() => setShowConfirmPassword((prev) => !prev)}
                                >
                                    {showConfirmPassword ? <ArixEyeIcon className={'w-5'} /> : <ArixEyeOffIcon className={'w-5'} />}
                                </button>
                            </div>
                        </div>
                        {/* <<< ARIX REGISTER PASSWORD END <<< */}
JSX;

if (preg_match('/<Field\b[^>]*\bname\s*=\s*(?:\{\s*[\x27\x22]email[\x27\x22]\s*\}|[\x27\x22]email[\x27\x22])[\s\S]*?\/>/i', $c, $fm, PREG_OFFSET_CAPTURE)) {
    $insertPos = $fm[0][1] + strlen($fm[0][0]);
    $after = substr($c, $insertPos);
    if (preg_match('/^\s*<\/([A-Za-z0-9_.-]+)>/', $after, $cm)) {
        $tagName = $cm[1];
        if (!in_array($tagName, ['Form', 'RegisterFormContainer', 'LoginFormContainer', 'Formik'], true)) {
            $insertPos += strlen($cm[0]);
        }
    }
    $c = substr($c, 0, $insertPos) . $passwordFieldsJsx . substr($c, $insertPos);
    $fieldInjected = true;
}
if (!$fieldInjected) {
    $errors[] = 'Could not locate email <Field> in RegisterContainer.tsx';
}

if (!empty($errors)) {
    // Never leave a partially patched TSX file that breaks yarn build:production.
    file_put_contents($registerComponentFile, $cleanComponent);
    fwrite(STDERR, "[✗] Aborted RegisterContainer.tsx patch safely (restored original): " . implode('; ', $errors) . "\n");
    exit(1);
}

file_put_contents($registerComponentFile, $c);
echo "[✓] Patched Password & Confirm Password fields in {$registerComponentFile}\n";
echo "[✓] Password Registration patching completed!\n";
