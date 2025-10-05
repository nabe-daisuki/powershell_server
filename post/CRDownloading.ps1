$url = "http://localhost:20000/"
$data = "cr_downloading"

$res = Invoke-WebRequest -Uri $url -Method POST -Body $data -ContentType "text/plain; charset=utf-8"

Write-Host "サーバからの応答:" $res.Content -ForegroundColor Yellow -BackgroundColor Black
Write-Host @"

この青画面は閉じても大丈夫です。
×を押して閉じてください。
"@ -ForegroundColo Yellow -BackgroundColor Black