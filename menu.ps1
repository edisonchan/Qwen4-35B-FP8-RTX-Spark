# Double-click menu for the Qwen4-35B-FP8 TensorFold Windows ARM64 port.
# English by default; option 6 (or -Lang zh) switches the whole UI to Chinese.
# Compatible with Windows PowerShell 5.1 AND PowerShell 7+:
#   * the child powershell is picked by $PSVersionTable.PSEdition (Core = PS7, else PS5.1);
#   * Invoke-WebRequest always passes -UseBasicParsing (PS5.1 has no IE engine);
#   * curl is only ever called as curl.exe (PS5.1 aliases curl to Invoke-WebRequest);
#   * this file is UTF-8 with BOM + CRLF so PS5.1 decodes the Chinese correctly.
# Child processes are started with the .NET API and WaitForExit() on the direct child only:
# Windows PowerShell 5.1's Start-Process -Wait deadlocks on the detached server grandchild.
# Options 1 and 3 ask which drafting mode to start with: MTP (the default), the external DFlash2
# drafter, or follow .env. -DraftMode mtp|dflash2|env forces it without asking; a non-interactive
# run (-MenuChoice given, no -DraftMode) keeps the classic behaviour and follows .env.
param(
  [string]$MenuChoice = '',
  [string]$StartScript = 'start.ps1',
  [string]$StopScript = 'stop.ps1',
  [string]$Lang = 'en',
  [string]$DraftMode = ''
)

$ErrorActionPreference = 'Continue'
$Root = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$StartPath = if ([System.IO.Path]::IsPathRooted($StartScript)) { $StartScript } else { Join-Path $Root $StartScript }
$StopPath = if ([System.IO.Path]::IsPathRooted($StopScript)) { $StopScript } else { Join-Path $Root $StopScript }

# UI language: 'en' (default) or 'zh'. -Lang zh starts in Chinese; menu option 6 toggles at runtime.
$script:UiLang = if ("$Lang".Trim().ToLowerInvariant() -eq 'zh') { 'zh' } else { 'en' }

# Pick the English or Chinese variant of a message for the current UI language.
function T {
  param([string]$En, [string]$Zh)
  if ($script:UiLang -eq 'zh') { return $Zh }
  return $En
}

# A [menu]-prefixed message in the current UI language, with an optional console colour.
function Say {
  param([string]$En, [string]$Zh, [string]$Color = '')
  $msg = T $En $Zh
  if ($Color) { Write-Host "[menu] $msg" -ForegroundColor $Color }
  else { Write-Host "[menu] $msg" }
}

# Read MODEL_DIR / PORT from .env (regex only, never executed) for status + the download target.
# First run: seed .env from the shipped .env.example_windows so there is a real file to edit; an existing .env is never touched.
$ModelDir = ''
$Port = '8888'
$EnvFile = Join-Path $Root '.env'
$EnvExample = Join-Path $Root '.env.example_windows'
if (-not (Test-Path -LiteralPath $EnvFile) -and (Test-Path -LiteralPath $EnvExample)) {
  Copy-Item -LiteralPath $EnvExample -Destination $EnvFile
  Say 'no .env found: created it from .env.example_windows - edit MODEL_DIR before the first run' '未找到 .env，已从 .env.example_windows 创建，请先编辑 MODEL_DIR' Yellow
}
if (Test-Path -LiteralPath $EnvFile) {
  foreach ($line in (Get-Content -LiteralPath $EnvFile)) {
    if ($line -match '^\s*MODEL_DIR\s*=\s*(.+?)\s*$') { $ModelDir = $Matches[1].Trim('"').Trim("'") }
    if ($line -match '^\s*PORT\s*=\s*([0-9]+)') { $Port = $Matches[1] }
  }
}

function Invoke-Child {
  param([string]$Script, [string[]]$Arguments)
  if (-not (Test-Path -LiteralPath $Script)) {
    Say "missing child script: $Script" "缺少子脚本: $Script" Red
    return 1
  }
  # PS5/PS7: run the child under the same edition that is running this menu.
  if ($PSVersionTable.PSEdition -eq 'Core') { $psExe = [Environment]::ProcessPath }
  else { $psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe' }
  $argLine = '-NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $Script
  foreach ($a in $Arguments) {
    if ($a -match '[\s"]') { $argLine += ' "{0}"' -f ($a -replace '"', '\"') }
    else { $argLine += " $a" }
  }
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $psExe
  $psi.Arguments = $argLine
  $psi.WorkingDirectory = $Root
  $psi.UseShellExecute = $false
  $proc = [System.Diagnostics.Process]::Start($psi)
  $proc.WaitForExit()
  return $proc.ExitCode
}

# Resolve the drafting mode for options 1/3: -DraftMode wins; a non-interactive run (-MenuChoice given,
# no -DraftMode) keeps the classic behaviour and follows .env; an interactive run asks. MTP and DFlash2
# are mutually exclusive (the engine refuses --mtp-confidence together with --drafter), so the choice
# picks one of the three entry scripts: start-mtp.ps1, start-dflash2.ps1, or plain start.ps1.
function Choose-DraftMode {
  $dm = "$DraftMode".Trim().ToLowerInvariant()
  if ($dm) {
    if ($dm -notin @('mtp', 'dflash2', 'env')) {
      Say "unknown -DraftMode '$DraftMode': use mtp, dflash2 or env" "未知的 -DraftMode '$DraftMode'：请用 mtp、dflash2 或 env" Red
      return 'env'
    }
    return $dm
  }
  if ($MenuChoice) { return 'env' }
  Write-Host ''
  Say 'draft mode for this start:' '本次启动的草稿模式：'
  Say '  m) MTP      the built-in drafts of the checkpoint (default)' '  m) MTP      检查点内置 MTP 草稿（默认）'
  Say '  d) DFlash2  the external drafter from DFLASH_DIR in .env' '  d) DFlash2  .env 中 DFLASH_DIR 指向的外部草稿模型'
  Say '  e) .env     follow DRAFTS / DFLASH in .env' '  e) .env     跟随 .env 中的 DRAFTS / DFLASH'
  $answer = (Read-Host (T '[menu] mode [m/d/e, Enter = m]' '[menu] 模式 [m/d/e，回车 = m]')).Trim().ToLowerInvariant()
  switch ($answer) {
    'd' { return 'dflash2' }
    'e' { return 'env' }
    default {
      if ($answer -and $answer -ne 'm') { Say "unknown mode '$answer', using MTP" "未知模式 '$answer'，使用 MTP" Yellow }
      return 'mtp'
    }
  }
}

# Map the resolved mode to the entry script. An explicit -StartScript override always wins.
function Get-DraftStartPath {
  param([string]$Mode)
  if ($StartScript -ne 'start.ps1') { return $StartPath }
  switch ($Mode) {
    'mtp'     { return (Join-Path $Root 'start-mtp.ps1') }
    'dflash2' { return (Join-Path $Root 'start-dflash2.ps1') }
    default   { return $StartPath }
  }
}

# Update (or append) one KEY=value line in .env so a download target chosen here is what start.ps1 reads later.
# Written as UTF-8 without BOM; the file is parsed by regex everywhere, never executed.
function Set-EnvValue {
  param([string]$Key, [string]$Value)
  if (-not (Test-Path -LiteralPath $EnvFile)) {
    if (Test-Path -LiteralPath $EnvExample) { Copy-Item -LiteralPath $EnvExample -Destination $EnvFile }
    else { New-Item -ItemType File -Path $EnvFile -Force | Out-Null }
  }
  $lines = @(Get-Content -LiteralPath $EnvFile)
  $pattern = '^\s*(?:export\s+)?' + [regex]::Escape($Key) + '\s*='
  $replaced = $false
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match $pattern) { $lines[$i] = "$Key=$Value"; $replaced = $true; break }
  }
  if (-not $replaced) { $lines += "$Key=$Value" }
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllLines($EnvFile, $lines, $utf8NoBom)
}

function Show-Status {
  $engine = Join-Path $Root 'TensorFold\dist\native\bin\tensorfold-native.exe'
  if (Test-Path -LiteralPath $engine) { Say "engine    OK    $engine" "引擎    OK    $engine" }
  else { Say "engine    MISSING  $engine" "引擎    缺失  $engine" Red }
  if (Test-Path -LiteralPath (Join-Path $ModelDir 'config.json')) { Say "weights   OK    $ModelDir" "模型文件  OK    $ModelDir" }
  else { Say "weights   MISSING  $ModelDir  (menu 4)" "模型文件  缺失  $ModelDir  （菜单 4）" Yellow }
  $state = Join-Path $Root '.state\server.pid'
  $pidValue = 0; $running = $false
  if (Test-Path -LiteralPath $state) {
    if ([int]::TryParse((Get-Content -LiteralPath $state -Raw).Trim(), [ref]$pidValue)) {
      $running = [bool](Get-Process -Id $pidValue -ErrorAction SilentlyContinue)
    }
  }
  if ($running) { Say "server    running  PID $pidValue" "服务    运行中  PID $pidValue" }
  else { Say "server    not running  (menu 1)" "服务    未运行  （菜单 1）" Yellow }
  $health = T 'no' '未检测'
  if ($running) {
    try {
      $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/health" -UseBasicParsing -TimeoutSec 3
      $health = "$($response.StatusCode)"
    } catch { $health = T 'not ready' '未就绪' }
  }
  Say "API      health: $health   http://127.0.0.1:$Port/v1" "API      健康状态: $health   http://127.0.0.1:$Port/v1"
}

function Invoke-Download {
  $dl = Join-Path $Root 'scripts\download-model.ps1'
  if (-not (Test-Path -LiteralPath $dl)) {
    Say 'missing scripts\download-model.ps1' '缺少 scripts\download-model.ps1' Red
    return
  }
  Write-Host ''
  Say 'download Qwen4-35B-A3B-FP8  (resume on re-run)' '下载 Qwen4-35B-A3B-FP8  （断点续传）'
  if ($ModelDir) {
    $target = (Read-Host (T "[menu] weights directory [Enter = $ModelDir, or type a custom path]" "[menu] 模型文件目录 [回车用默认 = $ModelDir，或输入自定义路径]")).Trim()
    if (-not $target) { $target = $ModelDir }
  } else {
    Say 'MODEL_DIR is not set in .env' '.env 中未设置 MODEL_DIR' Yellow
    $target = (Read-Host (T '[menu] enter the weights directory' '[menu] 请输入模型文件目录')).Trim()
  }
  if (-not $target) { Say 'no path given, cancelled' '未提供路径，已取消' Yellow; return }
  # Relative paths resolve against the project root, so .env and the child script always agree.
  if (-not [System.IO.Path]::IsPathRooted($target)) { $target = Join-Path $Root $target }
  try { $target = [System.IO.Path]::GetFullPath($target) } catch { }
  if ($target -ne $ModelDir) {
    Set-EnvValue -Key 'MODEL_DIR' -Value $target
    $ModelDir = $target
    Say "MODEL_DIR written to .env: $target" "已把 MODEL_DIR 写入 .env: $target"
  }
  Say "target: $target" "目标目录: $target"
  $answer = (Read-Host (T '[menu] start the download? [Y/n]' '[menu] 开始下载？[Y/n]')).Trim()
  if ($answer -match '^[nN]') { Say 'cancelled' '已取消'; return }
  [void](Invoke-Child -Script $dl -Arguments @('-Source', 'auto', '-TargetDir', $target))
}

while ($true) {
  Write-Host ''
  Write-Host '=== Qwen4-35B-FP8 / TensorFold (Windows ARM64) ==='
  Write-Host ('  1) ' + (T 'Start the server (MTP / DFlash2 / follow .env)' '启动服务（MTP / DFlash2 / 跟随 .env）'))
  Write-Host ('  2) ' + (T 'Stop the server' '停止服务'))
  Write-Host ('  3) ' + (T 'Restart the server' '重启服务'))
  Write-Host ('  4) ' + (T 'Download the weights (auto HF / ModelScope)' '下载模型文件（自动选 HF / ModelScope）'))
  Write-Host ('  5) ' + (T 'Status (engine / weights / server / API)' '查看状态（引擎 / 模型文件 / 服务 / API）'))
  Write-Host '  6) 语言 Language (中文 / English)'
  Write-Host ('  0) ' + (T 'Exit' '退出'))
  if ($MenuChoice) { $choice = $MenuChoice } else { $choice = Read-Host (T '  enter a number' '  请输入编号') }

  switch ("$choice".Trim()) {
    '1' {
      $mode = Choose-DraftMode
      $startPath = Get-DraftStartPath $mode
      $name = [System.IO.Path]::GetFileName($startPath)
      Say "starting $name (first load takes about a minute)..." "启动 $name（首次加载约一分钟）..."
      $rc = Invoke-Child -Script $startPath -Arguments @()
      if ($rc -eq 0) { Say 'server started, back to the prompt' '服务已启动，返回命令行' Green; exit 0 }
      Say "$name failed" "$name 失败" Red
    }
    '2' { [void](Invoke-Child -Script $StopPath -Arguments @()) }
    '3' {
      $mode = Choose-DraftMode
      $startPath = Get-DraftStartPath $mode
      $name = [System.IO.Path]::GetFileName($startPath)
      Say "restarting with $name..." "用 $name 重启..."
      $rc = Invoke-Child -Script $startPath -Arguments @('restart')
      if ($rc -eq 0) { Say 'server restarted' '服务已重启' Green; exit 0 }
      Say "$name restart failed" "$name restart 失败" Red
    }
    '4' { Invoke-Download }
    '5' { Show-Status }
    '6' { $script:UiLang = if ($script:UiLang -eq 'zh') { 'en' } else { 'zh' } }
    '0' { exit 0 }
    default { Say 'invalid choice' '无效编号' Yellow }
  }
  if ($MenuChoice) { exit 0 }
}