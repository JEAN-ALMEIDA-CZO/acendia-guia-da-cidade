<?php
/*
 * Exporta do site (AcendiaShop) os desenhos que o app usa, para o gerar.py transformar em Dart.
 *
 *   php design/cenas/exportar.php /caminho/do/AcendiaShop
 *   python3 design/cenas/gerar.py
 *
 * Saída: design/cenas/fontes/ax-*.svg (telas de entrar do site), cz-*.svg (Central do cliente) e icones.json
 * (traços de includes/icones.php). Roda na linha de comando, sem sessão e sem banco de produção: use uma cópia local.
 */
if (PHP_SAPI !== 'cli' || empty($argv[1])) { fwrite(STDERR, "uso: php exportar.php /caminho/do/AcendiaShop\n"); exit(1); }
$site = rtrim(realpath($argv[1]) ?: '', '/');
if ($site === '' || !is_file("$site/central/_boot.php")) { fwrite(STDERR, "não achei central/_boot.php em {$argv[1]}\n"); exit(1); }
$out = __DIR__ . '/fontes';
if (!is_dir($out)) mkdir($out, 0775, true);

const NO_SESSION = true;
$_SERVER['REQUEST_URI'] = '/central/guia-api';
$_SERVER['HTTP_HOST'] = '127.0.0.1';
$_SERVER['SCRIPT_NAME'] = '/central/guia-api.php';
chdir("$site/central");
require "$site/central/_boot.php";
require_once "$site/includes/acesso_cena.php";
require_once "$site/central/_conta_cenas.php";

foreach (['comprador', 'criar', 'esqueci', 'codigo', 'nova'] as $k) {
    file_put_contents("$out/ax-$k.svg", ax_scene($k, true, 'comprador'));
}
foreach (['notif', 'dados', 'lojas', 'anuncios', 'cancelar'] as $k) {
    file_put_contents("$out/cz-$k.svg", cz_scene($k, []));
}

$names = ['home', 'store', 'tag', 'cupom', 'percent', 'map', 'pin', 'route', 'heart', 'user', 'bell', 'search', 'clock', 'chat',
    'share', 'star', 'logout', 'lock', 'mail', 'key', 'trash', 'info', 'idcard', 'external', 'gift', 'sparkle', 'bag', 'truck',
    'pickup', 'phone', 'shield', 'calendar', 'eye', 'eyeoff', 'edit', 'sync', 'check', 'close', 'chev', 'back', 'arrow', 'plus',
    'sliders', 'badge', 'headset', 'doc', 'flag', 'pix'];
$icons = [];
foreach ($names as $n) {
    $s = icon_svg($n, 24, 'ic');
    $s = preg_replace('~ (class|aria-hidden)="[^"]*"~', '', $s);
    $s = str_replace(['var(--im,currentColor)', 'currentColor'], ['{{m}}', '{{c}}'], $s);
    $s = preg_replace('~ width="24" height="24"~', '', $s);
    $s = str_replace('<svg ', '<svg xmlns="http://www.w3.org/2000/svg" ', $s);
    $icons[$n] = $s;
}
file_put_contents("$out/icones.json", json_encode($icons, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT));
echo "ok: " . count($icons) . " ícones e 10 cenas em $out\n";
