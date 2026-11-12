param(
    [string]$Versao = (Get-Date -Format 'yyyy.MM.dd'),
    [string]$Saida = "$env:USERPROFILE\Desktop\Axis-PrintAgent-Instaladores"
)
# Publica o agente (self-contained, single-file) para Windows/Linux/macOS e gera os instaladores:
#   Windows: AxisPrintAgent-Setup-<versao>.exe (Inno Setup)   Linux: .deb   macOS: .zip com .app + Instalar.command
$ErrorActionPreference = 'Stop'
$proj = Join-Path $PSScriptRoot '..\Axis.PrintAgent' | Resolve-Path
$tmp = Join-Path $env:TEMP 'axis-agent-pub'
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory $Saida -Force | Out-Null

foreach ($a in @(@('win-x64', 'net9.0-windows'), @('linux-x64', 'net9.0'), @('osx-x64', 'net9.0'), @('osx-arm64', 'net9.0'))) {
    dotnet publish $proj -c Release -r $a[0] -f $a[1] --self-contained true -p:PublishSingleFile=true `
        -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=None -o "$tmp\$($a[0])" --nologo -v q
    if ($LASTEXITCODE) { throw "publish falhou: $($a[0])" }
}

$iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup nao encontrado (winget install JRSoftware.InnoSetup).' }
& $iscc "/DVersao=$Versao" "/DFonte=$tmp\win-x64" "/DSaida=$Saida" "$PSScriptRoot\axis-print-agent.iss"
if ($LASTEXITCODE) { throw 'ISCC falhou' }

python "$PSScriptRoot\pack_unix.py" $Versao "$tmp\linux-x64" "$tmp\osx-x64" "$tmp\osx-arm64" "$proj\Assets" $Saida
if ($LASTEXITCODE) { throw 'pack_unix falhou' }

Remove-Item $tmp -Recurse -Force
Get-ChildItem $Saida | ForEach-Object { '{0}  {1:N1} MB' -f $_.Name, ($_.Length / 1MB) }
