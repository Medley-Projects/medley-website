<?php
/**
 * Local dev router for PHP's built-in server:
 *
 *   php -S 127.0.0.1:8099 router.php
 *
 * PHP's built-in server does not implement SSI, so on its own it renders
 * `<!--#include virtual="/partials/nav.html" -->` as a plain HTML comment
 * and the shared nav/footer never appear. This router resolves those
 * includes so the pages look like they do on the server.
 *
 * On IIS/Plesk this file does nothing: it exits immediately unless it is
 * running under the CLI server.
 */

if (PHP_SAPI !== 'cli-server') {
    exit;
}

$root = __DIR__;
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '/';
$path = '/' . ltrim(rawurldecode($path), '/');
$target = $root . $path;

// Let the built-in server execute .php files as-is.
if (preg_match('/\.php$/i', $path)) {
    return false;
}

// Let the built-in server serve real static assets (css, js, images, fonts).
// .html is excluded because it may contain SSI include directives.
if ($path !== '/' && is_file($target) && !preg_match('/\.html?$/i', $path)) {
    return false;
}

$doc = is_file($target) ? $target : $root . '/index.html';
if (!is_file($doc)) {
    http_response_code(404);
    header('Content-Type: text/plain');
    echo "Not found: {$path}\n";
    return true;
}

// Resolve SSI include directives.
$html = file_get_contents($doc);
$html = preg_replace_callback(
    '/<!--#include\s+virtual="([^"]+)"\s*-->/i',
    static function (array $m) use ($root): string {
        $inc = $root . $m[1];
        if (is_file($inc)) {
            return file_get_contents($inc);
        }
        return '<!-- SSI include not found: ' . htmlspecialchars($m[1]) . ' -->';
    },
    $html
);

header('Content-Type: text/html; charset=UTF-8');
echo $html;
return true;
