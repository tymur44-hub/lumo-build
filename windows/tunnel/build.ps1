param([string]$OutputDir)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
try {
    git clone --quiet --depth 1 --branch v26.7.28 https://github.com/XTLS/Xray-core.git $dir
    if ($LASTEXITCODE -or (git -C $dir rev-parse HEAD) -ne '5ca6f4b7d4dc20a881d4330e498892697627ec0c') { throw 'Unexpected Xray revision' }
    Copy-Item "$PSScriptRoot/main.go" "$dir/lumo.go"
    Copy-Item "$PSScriptRoot/media.go" "$dir/media.go"
    Copy-Item "$PSScriptRoot/../../android/app/src/main/java/ru/volshebnymir/lumo/core/Fast.kt" "$dir/Fast.kt"
    Copy-Item "$dir/LICENSE" "$OutputDir/Xray-LICENSE.txt"
    Push-Location $dir
    try {
        $env:GOTOOLCHAIN = 'auto'
        $env:CGO_ENABLED = '0'
        go build -mod=readonly -trimpath -ldflags="-checklinkname=0 -s -w" -o "$OutputDir/LumoTunnel.exe" lumo.go media.go
        if ($LASTEXITCODE) { throw 'Tunnel build failed' }
        & "$OutputDir/LumoTunnel.exe" --check
        if ($LASTEXITCODE) { throw 'Tunnel startup failed' }
    } finally { Pop-Location }
} finally { Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue }
