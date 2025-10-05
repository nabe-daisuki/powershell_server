
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$port = 20000
$url = "http://localhost:$($port)/"

$isError = $false

$logQueue = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add($url)
$listener.Start()

Write-Host "サーバ起動: $($url)"
Write-Host "Enterキーでサーバ停止"

$notifyIcon = [System.Windows.Forms.NotifyIcon]::new()
$iconPath = "C:\Users\OPLO\Downloads\localserver.ico"
$notifyIcon.Icon = [System.Drawing.Icon]::new($iconPath)
$notifyIcon.Visible = $true
$notifyIcon.Text = "PowerShell Server : 20000"

$menu = [System.Windows.Forms.ContextMenuStrip]::new()
$exitItem = [System.Windows.Forms.ToolStripMenuItem]::new("停止")
$exitItem.Add_Click({
    $logQueue.Enqueue("サーバ停止要求 (コンテキストメニュー)")
    [System.Windows.Forms.Application]::Exit()
  })
$null = $menu.Items.Add($exitItem)
$notifyIcon.ContextMenuStrip = $menu

$rs = [RunspaceFactory]::CreateRunspace()
$rs.Open()
$rs.SessionStateProxy.SetVariable("listener", $listener)
$rs.SessionStateProxy.SetVariable("logQueue", $logQueue)
$rs.SessionStateProxy.SetVariable("responseFunc", {
    param([System.Net.HttpListenerResponse]$res)
    $resStr = "success"
    $logQueue.Enqueue("POST Response Text: $($resStr)")
    $buf = [System.Text.Encoding]::UTF8.GetBytes($resStr)
    $res.ContentLength64 = $buf.Length
    $res.OutputStream.Write($buf, 0, $buf.Length)
    $res.OutputStream.Close()
  })
$rs.SessionStateProxy.SetVariable("helloLocalServer", {
    param([System.Net.HttpListenerResponse]$res)
    $resStr = "ローカルサーバは正常に起動しています"
    $logQueue.Enqueue("POST Response Text: $($resStr)")
    $buf = [System.Text.Encoding]::UTF8.GetBytes($resStr)
    $res.ContentType = "text/plain; charset=utf-8"
    $res.ContentLength64 = $buf.Length
    $res.OutputStream.Write($buf, 0, $buf.Length)
    $res.OutputStream.Close()
  })

$rs.SessionStateProxy.SetVariable("crDownloading", {
    param([System.Net.HttpListenerResponse]$res)

    $result = [System.Windows.Forms.MessageBox]::Show(
      "Edgeを終了させますがよろしいですか？",
      "確認",
      [System.Windows.Forms.MessageBoxButtons]::OKCancel,
      [System.Windows.Forms.MessageBoxIcon]::Question
    )

    $resStr = ""
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
      $resStr = "情報ダウンロードのため、Edgeを終了します。"
      taskkill /F /IM msedge.exe

      $regFile = Join-Path $PSScriptRoot "reg\registerDownloadDest.reg"

      reg import "$regFile"

      Start-Process "C:\Users\OPLO\Documents\-training-\-share-Github\shin_meeting\index_r1.html"
    }
    else {
      $resStr = "処理を中断します。"
    }
    $logQueue.Enqueue("POST Response Text: $($resStr)")
    $buf = [System.Text.Encoding]::UTF8.GetBytes($resStr)
    $res.ContentType = "text/plain; charset=utf-8"
    $res.ContentLength64 = $buf.Length
    $res.OutputStream.Write($buf, 0, $buf.Length)
    $res.OutputStream.Close()
  })

$rs.SessionStateProxy.SetVariable("crDownloaded", {

  })

$ps = [PowerShell]::Create()
$ps.Runspace = $rs
$null = $ps.AddScript({
    try {
      while ($listener.IsListening) {
        $context = $listener.GetContext()
        $req = $context.Request
        $res = $context.Response
  
        if ($req.HttpMethod -eq "GET") {
          $helloLocalServer.Invoke($res)
        }
        if ($req.HttpMethod -ne "POST") { continue }

        $reader = [System.IO.StreamReader]::new($req.InputStream)
        $text = $reader.ReadToEnd()

        $logQueue.Enqueue("POST Recieved Text: $($text)")

        if ($text -eq "cr_downloading") {
          $crDownloading.Invoke($res)
        }
        elseif ($text -eq "cr_downloaded") {
          $crDownloaded.Invoke($res)
        }
        else {
          $responseFunc.Invoke($res)
        }
      }
    }
    catch [System.Net.HttpListenerException] {
      $logQueue.Enqueue("サーバ停止要求（エラー）")
    }
  })

$asyncResult = $ps.BeginInvoke()

$timer = [System.Windows.Forms.Timer]::new()
$timer.Interval = 100
$timer.Add_Tick({
    $msg = $null
    while ($logQueue.TryDequeue([ref]$msg)) {
      Write-Host $msg
    }

    if ([console]::KeyAvailable) {
      $key = [console]::ReadKey($true)
      if ($key.Key -eq "Enter") {
        $logQueue.Enqueue("サーバ停止要求 (キー入力)")
        [System.Windows.Forms.Application]::Exit()
      }
    }

    if (-not $listener.IsListening) {
      $isError = $true
      [System.Windows.Forms.Application]::Exit()
    }
  })
$timer.Start()

$notifyIcon.BalloonTipText = @"
サーバが開始されました。
（$($url)）
"@

$balloonTipClickedEvent = {
  Start-Process $url
}
$notifyIcon.BalloonTipTitle = "PowerShell サーバ通知"
$notifyIcon.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Info
$notifyIcon.Add_BalloonTipClicked($balloonTipClickedEvent)
$notifyIcon.ShowBalloonTip(3000)

[System.Windows.Forms.Application]::Run()

$msg = $null
while ($logQueue.TryDequeue([ref]$msg)) {
  Write-Host $msg
}

$listener.Stop()
$ps.EndInvoke($asyncResult)
$ps.Dispose()
$rs.Close()
$rs.Dispose()

Write-Host "サーバ停止完了"

if ($isError) {
  $notifyIcon.BalloonTipText = "サーバが内部エラーにより停止しました。"
}
else {
  $notifyIcon.BalloonTipText = "サーバが正常に停止しました。"
}

$notifyIcon.BalloonTipTitle = "PowerShell サーバ通知"
$notifyIcon.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Info
$notifyIcon.Remove_BalloonTipClicked($balloonTipClickedEvent)
$notifyIcon.ShowBalloonTip(3000)

$notifyIcon.Visible = $false
$notifyIcon.Dispose()