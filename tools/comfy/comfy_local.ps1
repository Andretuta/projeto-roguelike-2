# Liga, desliga ou confere o ComfyUI que ja existe em G:\comfy-studio, sem janela.
# Uso:  powershell -NoProfile -File tools\comfy\comfy_local.ps1 ligar|desligar|estado
# Regras (production/FERRAMENTAS.md, secao 6):
# - entrada, saida e temporarios ficam em E:\roguelike2-comfy (o G: esta quase cheio);
# - nunca mexer em G:\comfy-studio\ComfyUI\output nem em outros arquivos do G: (sao de outro projeto do usuario);
# - desligar ao terminar, para liberar a placa de video;
# - nada de navegador nem janela na tela do usuario.
param([Parameter(Mandatory = $true)][ValidateSet('ligar', 'desligar', 'estado')][string]$acao)

$comfy = 'G:\comfy-studio\ComfyUI'
$base = 'E:\roguelike2-comfy'
$pidFile = Join-Path $base 'server.pid'
$url = 'http://127.0.0.1:8188/system_stats'

function Test-Comfy {
    try { Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 $url | Out-Null; return $true } catch { return $false }
}

switch ($acao) {
    'estado' {
        if (Test-Comfy) { 'ligado em http://127.0.0.1:8188' } else { 'desligado' }
    }
    'ligar' {
        if (Test-Comfy) { 'ja estava ligado'; break }
        foreach ($d in 'input', 'output', 'tmp') { New-Item -ItemType Directory -Force -Path (Join-Path $base $d) | Out-Null }
        $env:TEMP = "$base\tmp"; $env:TMP = "$base\tmp"
        $env:TRITON_CACHE_DIR = 'G:\comfy-studio\cache\triton'
        $env:HF_HOME = 'G:\brasil-z-work\hf-home'
        $argList = @('main.py', '--use-sage-attention', '--fast', 'fp16_accumulation', '--listen', '127.0.0.1', '--port', '8188',
            '--output-directory', "$base\output", '--input-directory', "$base\input", '--temp-directory', "$base\tmp",
            '--disable-auto-launch')
        $p = Start-Process -FilePath "$comfy\.venv\Scripts\python.exe" -ArgumentList $argList -WorkingDirectory $comfy `
            -WindowStyle Hidden -RedirectStandardOutput "$base\server.out.log" -RedirectStandardError "$base\server.err.log" -PassThru
        Set-Content -Path $pidFile -Value $p.Id -Encoding ascii
        for ($i = 0; $i -lt 60; $i++) { if (Test-Comfy) { "ligado (PID $($p.Id))"; return }; Start-Sleep -Seconds 3 }
        "nao respondeu em 3 minutos; veja $base\server.err.log"
    }
    'desligar' {
        if (Test-Path $pidFile) {
            $id = [int](Get-Content $pidFile)
            Stop-Process -Id $id -Force -ErrorAction SilentlyContinue
            Remove-Item $pidFile -Force
            "desligado (PID $id)"
        } elseif (Test-Comfy) {
            'ligado, mas nao foi este script que ligou: nao desligo (pode ser o usuario usando)'
        } else { 'ja estava desligado' }
    }
}
