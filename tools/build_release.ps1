param(
    [string]$GodotExe = "C:\Godot\Godot_v4.8-stable_win64_console.exe"
)
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DistDir = Join-Path $ProjectRoot "dist"
$BuildWeb = Join-Path $ProjectRoot "build\web"
$BuildWin = Join-Path $ProjectRoot "build\windows"
$ItchPack = Join-Path $DistDir "itch_pack"

New-Item -ItemType Directory -Force -Path $DistDir, $BuildWeb, $BuildWin, $ItchPack | Out-Null

# 1. Resolve Godot version & export templates
$VerRaw = (& $GodotExe --version).Trim()
$VerShort = ($VerRaw -split '\.official')[0]
$TplDir = Join-Path $env:APPDATA "Godot\export_templates\$VerShort"
Write-Host "Godot version: $VerRaw | Templates dir: $TplDir"

$WebTpl = Join-Path $TplDir "web_nothreads_release.zip"
$WinTpl = Join-Path $TplDir "windows_release_x86_64.exe"

if (-not (Test-Path $WebTpl) -or -not (Test-Path $WinTpl)) {
    Write-Host "Export templates missing for $VerShort. Downloading official .tpz..."
    $Tag = $VerShort -replace '\.stable$', '-stable'
    $TpzUrl = "https://github.com/godotengine/godot/releases/download/$Tag/Godot_v${Tag}_export_templates.tpz"
    $TpzPath = Join-Path $env:TEMP "Godot_v${Tag}_export_templates.tpz"
    $ExtractDir = Join-Path $env:TEMP "godot_tpl_extract_$Tag"
    if (-not (Test-Path $TpzPath) -or (Get-Item $TpzPath).Length -lt 100000000) {
        Write-Host "URL: $TpzUrl"
        & curl.exe -L --fail --retry 3 --silent --show-error -o $TpzPath $TpzUrl
        if ($LASTEXITCODE -ne 0) { throw "Template download failed with exit code $LASTEXITCODE" }
    } else {
        Write-Host "Reusing already-downloaded template archive: $TpzPath"
    }
    if (Test-Path $ExtractDir) { Remove-Item -Recurse -Force $ExtractDir }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($TpzPath, $ExtractDir)
    New-Item -ItemType Directory -Force -Path $TplDir | Out-Null
    Copy-Item -Path (Join-Path $ExtractDir "templates\*") -Destination $TplDir -Force -Recurse
    Remove-Item -Force $TpzPath -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $ExtractDir -ErrorAction SilentlyContinue
    Write-Host "Installed export templates into $TplDir"
}

# 2. Export Web (HTML5, thread_support = false)
Write-Host "Exporting Web (HTML5)..."
Remove-Item -Path (Join-Path $BuildWeb "*") -Recurse -Force -ErrorAction SilentlyContinue
& $GodotExe --headless --path $ProjectRoot --export-release "Web" (Join-Path $BuildWeb "index.html")
if ($LASTEXITCODE -ne 0) { throw "Web export failed with exit code $LASTEXITCODE" }

# 3. Export Windows Desktop
Write-Host "Exporting Windows Desktop..."
Remove-Item -Path (Join-Path $BuildWin "*") -Recurse -Force -ErrorAction SilentlyContinue
& $GodotExe --headless --path $ProjectRoot --export-release "Windows Desktop" (Join-Path $BuildWin "LittleRumour.exe")
if ($LASTEXITCODE -ne 0) { throw "Windows export failed with exit code $LASTEXITCODE" }

# 4. Zip archives cleanly at root (no outer wrapper folder!)
$WebZip = Join-Path $DistDir "little-rumour-web.zip"
$WinZip = Join-Path $DistDir "little-rumour-win64.zip"
if (Test-Path $WebZip) { Remove-Item -Force $WebZip }
if (Test-Path $WinZip) { Remove-Item -Force $WinZip }

Compress-Archive -Path (Join-Path $BuildWeb "*") -DestinationPath $WebZip -CompressionLevel Optimal
Compress-Archive -Path (Join-Path $BuildWin "*") -DestinationPath $WinZip -CompressionLevel Optimal

# 5. Strict Zip Integrity Check
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Test-ZipRoot([string]$ZipPath, [string[]]$RequiredExt) {
    $z = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    Write-Host "=== ZIP CHECK: $(Split-Path -Leaf $ZipPath) ($([math]::Round((Get-Item $ZipPath).Length / 1MB, 2)) MB) ==="
    $names = @()
    foreach ($e in $z.Entries) {
        Write-Host "  - $($e.FullName) ($($e.Length) bytes)"
        $names += $e.FullName
        if ($e.FullName -match 'art_source/|\.blend$') { throw "Forbidden dev file in zip: $($e.FullName)" }
        if ($e.Length -le 0) { throw "Zero-byte entry in zip: $($e.FullName)" }
    }
    $z.Dispose()
    foreach ($ext in $RequiredExt) {
        if (-not ($names | Where-Object { $_ -like "*$ext" -and $_ -notmatch '[\\/]' })) {
            throw "Missing required root file matching *$ext in $ZipPath"
        }
    }
}

Test-ZipRoot $WebZip @("index.html", ".js", ".wasm", ".pck")
Test-ZipRoot $WinZip @("LittleRumour.exe")

Write-Host "=== ALL RELEASE EXPORTS & ZIP CHECKS PASSED ==="
