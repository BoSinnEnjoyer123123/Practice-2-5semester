<?php
header('Content-Type: text/html; charset=UTF-8');
header('Cache-Control: no-store, max-age=0');
date_default_timezone_set('UTC');

$url = 'https://ufubnarxpveixfvdedyr.supabase.co/rest/v1/log_events?select=id,occurred_at,severity,source,message&order=occurred_at.asc';
$key = 'sb_publishable_1NLTT5fwLJ_gKUMiVFf1AA_oqs59k3N';
$root = dirname(__DIR__);

function h($value) {
    return htmlspecialchars((string)$value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}
function readEvents($json) {
    $rows = json_decode($json, true, 512, JSON_THROW_ON_ERROR);
    if (!is_array($rows)) throw new RuntimeException('Некорректный JSON');
    foreach ($rows as $row) {
        if (!is_array($row) || !isset($row['occurred_at'], $row['source'], $row['severity'], $row['message'])) {
            throw new RuntimeException('Некорректная запись');
        }
    }
    return $rows;
}
function rowsHtml($rows) {
    if (!$rows) return '<tr><td colspan="4">Нет записей</td></tr>';
    $html = '';
    foreach ($rows as $row) {
        $time = (new DateTimeImmutable($row['occurred_at']))->setTimezone(new DateTimeZone('UTC'))->format('d.m.Y H:i:s');
        $html .= '<tr><td>'.h($time).'</td><td>'.h($row['source']).'</td><td>'.h($row['severity']).'</td><td>'.h($row['message']).'</td></tr>';
    }
    return $html;
}
try {
    if (function_exists('curl_init')) {
        $ch = curl_init($url);
        curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_HTTPHEADER => ['apikey: '.$key, 'Accept: application/json'], CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 10]);
        $json = curl_exec($ch);
        $code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        if ($json === false || $code !== 200) throw new RuntimeException('Ошибка HTTP или соединения');
    } else {
        $context = stream_context_create(['http' => ['header' => "apikey: $key\r\nAccept: application/json\r\n", 'timeout' => 10, 'follow_location' => 0]]);
        $json = @file_get_contents($url, false, $context);
        if ($json === false) throw new RuntimeException('Ошибка HTTP или соединения');
    }
    $db = readEvents($json);
    $dbRows = rowsHtml($db);
    $dbStatus = 'Получено записей: '.count($db);
} catch (Throwable $e) {
    $dbRows = '<tr><td colspan="4">Не удалось получить данные из PostgreSQL</td></tr>';
    $dbStatus = 'Ошибка подключения';
}
try {
    $json = @file_get_contents($root.'/events.json');
    if ($json === false) throw new RuntimeException('Файл недоступен');
    $local = readEvents($json);
    $fileRows = rowsHtml($local);
    $fileStatus = 'Получено записей: '.count($local);
} catch (Throwable $e) {
    $fileRows = '<tr><td colspan="4">Не удалось прочитать JSON</td></tr>';
    $fileStatus = 'Ошибка чтения';
}
$template = file_get_contents($root.'/template.html');
$template = str_replace('</head>', '<meta http-equiv="refresh" content="5"></head>', $template);
echo strtr($template, [
    '%%DB_ROWS%%' => $dbRows, '%%FILE_ROWS%%' => $fileRows,
    '%%DB_STATUS%%' => h($dbStatus), '%%FILE_STATUS%%' => h($fileStatus),
    '%%TIME%%' => h(date('d.m.Y H:i:s').' UTC · автообновление каждые 5 секунд')
]);
