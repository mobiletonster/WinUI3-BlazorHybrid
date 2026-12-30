param(
    [string] $MSBuildPath,
    [string] $PackagePath,
    [ValidateSet('HybridSampleApp', 'SampleApp')]
    [string] $App
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Test-PackageAssets([string] $Path, [string] $Name) {
    $required = @(
        'BlazorWebView.WinUI.dll',
        'BlazorWebView.WinUI.pri',
        'wwwroot/index.html',
        'wwwroot/css/app.css',
        'wwwroot/_framework/blazor.webview.js',
        'wwwroot/_framework/blazor.modules.json',
        'wwwroot/_content/SampleAssets/sample.css',
        "wwwroot/$Name.styles.css"
    )
    if ($Name -eq 'HybridSampleApp') {
        $required += 'wwwroot/sample.js'
    }

    $archive = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Path).Path)
    try {
        foreach ($asset in $required) {
            $entries = @($archive.Entries | Where-Object { $_.FullName.Replace('\', '/') -ceq $asset })
            if ($entries.Count -ne 1 -or $entries[0].Length -eq 0) {
                throw "Package '$Path' must contain one nonempty '$asset' entry; found $($entries.Count)."
            }
        }
    }
    finally {
        $archive.Dispose()
    }
    Write-Host "$Name package assets verified."
}

if ($PackagePath) {
    if (-not $App) {
        throw 'Specify -App when checking an existing -PackagePath.'
    }
    Test-PackageAssets $PackagePath $App
    return
}

if (-not $MSBuildPath) {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) {
        throw 'Visual Studio MSBuild was not found. Pass its path using -MSBuildPath.'
    }
    $MSBuildPath = & $vswhere -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
}
if (-not $MSBuildPath -or -not (Test-Path -LiteralPath $MSBuildPath -PathType Leaf)) {
    throw 'Visual Studio MSBuild was not found. Pass its path using -MSBuildPath.'
}

$root = Split-Path -Parent $PSScriptRoot
$workDir = Join-Path ([System.IO.Path]::GetTempPath()) ("blazor-msix-check-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $workDir | Out-Null
try {
    foreach ($name in @('HybridSampleApp', 'SampleApp')) {
        $project = Join-Path $root "src\$name\$name.csproj"
        $output = (Join-Path $workDir $name) + '\'
        & $MSBuildPath $project /restore /t:Rebuild /p:Configuration=Release /p:Platform=x64 `
            /p:RuntimeIdentifier=win-x64 /p:WindowsPackageType=MSIX `
            /p:AppxPackageSigningEnabled=false /p:AppxBundle=Never `
            /p:GenerateAppxPackageOnBuild=true "/p:AppxPackageDir=$output" /verbosity:minimal /nologo
        if ($LASTEXITCODE -ne 0) {
            throw "MSIX build failed for $name (exit $LASTEXITCODE)."
        }
        $packages = @(Get-ChildItem -LiteralPath $output -Filter '*.msix' -File -Recurse)
        if ($packages.Count -ne 1) {
            throw "Expected one MSIX for $name; found $($packages.Count)."
        }
        Test-PackageAssets $packages[0].FullName $name
    }
}
finally {
    Remove-Item -LiteralPath $workDir -Recurse -Force
}
