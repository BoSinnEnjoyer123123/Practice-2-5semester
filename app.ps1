$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$url = 'https://ufubnarxpveixfvdedyr.supabase.co/rest/v1/log_events?select=id,occurred_at,severity,source,message&order=occurred_at.asc'
$key = 'sb_publishable_1NLTT5fwLJ_gKUMiVFf1AA_oqs59k3N'

function Encode-Html($value) {
    [System.Net.WebUtility]::HtmlEncode([string]$value)
}
function New-Rows($events) {
    if ($events.Count -eq 0) { return '<tr><td colspan="4">Нет записей</td></tr>' }
    $rows = foreach ($event in $events) {
        $time = ([DateTimeOffset]::Parse([string]$event.occurred_at)).UtcDateTime.ToString('dd.MM.yyyy HH:mm:ss')
        '<tr><td>{0}</td><td>{1}</td><td>{2}</td><td>{3}</td></tr>' -f (Encode-Html $time), (Encode-Html $event.source), (Encode-Html $event.severity), (Encode-Html $event.message)
    }
    return ($rows -join [Environment]::NewLine)
}

try {
    $response = Invoke-RestMethod -Uri $url -Headers @{ apikey = $key } -Method Get -TimeoutSec 15
    $db = @($response | Where-Object { $null -ne $_ })
    $dbRows = New-Rows $db
    $dbStatus = 'Получено записей: ' + $db.Count
} catch {
    $dbRows = '<tr><td colspan="4">Не удалось получить данные из PostgreSQL</td></tr>'
    $dbStatus = 'Ошибка подключения: ' + $_.Exception.Message
}
try {
    $fileData = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'events.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $local = @($fileData | Where-Object { $null -ne $_ })
    $fileRows = New-Rows $local
    $fileStatus = 'Получено записей: ' + $local.Count
} catch {
    $fileRows = '<tr><td colspan="4">Не удалось прочитать JSON</td></tr>'
    $fileStatus = 'Ошибка чтения: ' + $_.Exception.Message
}
$template = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'template.html') -Raw -Encoding UTF8
$html = $template.Replace('%%DB_ROWS%%', $dbRows).Replace('%%FILE_ROWS%%', $fileRows).Replace('%%DB_STATUS%%', (Encode-Html $dbStatus)).Replace('%%FILE_STATUS%%', (Encode-Html $fileStatus)).Replace('%%TIME%%', (Encode-Html (Get-Date -Format 'dd.MM.yyyy HH:mm:ss')))
$result = Join-Path $PSScriptRoot 'results.html'
Set-Content -LiteralPath $result -Value $html -Encoding UTF8
Write-Host "PostgreSQL: $dbStatus"
Write-Host "JSON: $fileStatus"
Start-Process -FilePath $result
