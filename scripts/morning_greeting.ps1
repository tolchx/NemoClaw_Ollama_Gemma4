# PowerShell script to handle Morning Greeting
$scriptPath = $PSScriptRoot
$pythonScript = Join-Path $scriptPath "morning_greeting.py"
$outputFile = Join-Path $scriptPath "last_greeting.txt"

# 1. Run Python script to get news
Write-Host "Fetching news and generating greeting..." -ForegroundColor Cyan
& python $pythonScript

if (Test-Path $outputFile) {
    $content = Get-Content $outputFile -Raw -Encoding UTF8
    
    # 2. Show Toast Notification (Native Windows)
    $AppId = "{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe"
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > $null
    $Template = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
    
    $TextNodes = $Template.GetElementsByTagName("text")
    $TextNodes.Item(0).AppendChild($Template.CreateTextNode("Noticias de la Mañana")) > $null
    # Clean content for toast (length limit)
    $Summary = $content.Split("`n")[0..5] -join "`n"
    $TextNodes.Item(1).AppendChild($Template.CreateTextNode($Summary)) > $null
    
    $Toast = [Windows.UI.Notifications.ToastNotification]::new($Template)
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($AppId).Show($Toast)
    
    # 3. Try to Speak (Qwen3-TTS)
    try {
        $ttsUrl = "http://localhost:8999/tts"
        $body = @{
            text     = $content
            language = "Spanish"
            speaker  = "Vivian"
            instruct = "Habla de forma amable y profesional."
        } | ConvertTo-Json
        
        Write-Host "Enviando a TTS..." -ForegroundColor Green
        # We don't want to block the script if TTS is down or slow
        $response = Invoke-RestMethod -Uri $ttsUrl -Method Post -Body $body -ContentType "application/json" -TimeoutSec 5
        
        # If we got audio data, we might need a way to play it. 
        # Usually the server returns a blob. Playing audio via PS is tricky without a helper.
        # But we've sent it! If OpenClaw is running, maybe it has its own audio player.
    }
    catch {
        Write-Host "Servidor TTS no disponible o error al hablar." -ForegroundColor Gray
    }
}
else {
    Write-Host "Error: No se pudo generar el saludo." -ForegroundColor Red
}
