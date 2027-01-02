param(
    [string] $MSBuildPath,
    [string] $FeedPath
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$root = Split-Path -Parent $PSScriptRoot
if (-not $FeedPath) { $FeedPath = Join-Path $root 'artifacts\local-feed' }
$package = Join-Path $FeedPath 'BlazorWebView.WinUI3.0.1.0-local.20261230.nupkg'
if (-not (Test-Path -LiteralPath $package -PathType Leaf)) {
    throw "Pack the control into the local feed first: $package"
}
$FeedPath = (Resolve-Path -LiteralPath $FeedPath).Path
if (-not $MSBuildPath) {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) { throw 'Visual Studio MSBuild was not found.' }
    $MSBuildPath = & $vswhere -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
}
if (-not $MSBuildPath -or -not (Test-Path -LiteralPath $MSBuildPath -PathType Leaf)) {
    throw 'Visual Studio MSBuild was not found. Pass its path using -MSBuildPath.'
}

$work = Join-Path ([IO.Path]::GetTempPath()) ('bwt-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$oldHome = $env:DOTNET_CLI_HOME
$oldTelemetry = $env:DOTNET_CLI_TELEMETRY_OPTOUT
$oldCert = $env:DOTNET_GENERATE_ASPNET_CERTIFICATE
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $env:DOTNET_CLI_HOME = Join-Path $work 'home'
    $env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
    $env:DOTNET_GENERATE_ASPNET_CERTIFICATE = 'false'
    $templateProject = Join-Path $root 'templates\BlazorWebView.WinUI3.Templates.csproj'
    $templatePackage = Join-Path $work 'packages\BlazorWebView.WinUI3.Templates.0.1.0-local.20261230.nupkg'
    & dotnet pack $templateProject --output (Join-Path $work 'packages') --verbosity quiet
    if ($LASTEXITCODE -ne 0) { throw 'Template pack failed.' }
    & dotnet new install $templatePackage
    if ($LASTEXITCODE -ne 0) { throw 'Template install failed.' }
    & dotnet new winui-blazor-hybrid --name TemplateProof --output (Join-Path $work 'app') --packageSource $FeedPath --no-update-check
    if ($LASTEXITCODE -ne 0) { throw 'Template creation failed.' }
    & dotnet new winui-blazor-hybrid --name TemplateOptions --output (Join-Path $work 'options') --packageVersion '0.2.0-test' --packageSource 'C:\feed & proof' --no-update-check
    if ($LASTEXITCODE -ne 0) { throw 'Template option creation failed.' }
    & dotnet new winui-blazor-hybrid --name TemplateDefaults --output (Join-Path $work 'defaults') --no-update-check
    if ($LASTEXITCODE -ne 0) { throw 'Template default creation failed.' }
    [xml] $options = Get-Content -Raw -LiteralPath (Join-Path $work 'options\TemplateOptions\TemplateOptions.csproj')
    $version = $options.Project.ItemGroup.PackageReference | Where-Object Include -eq 'BlazorWebView.WinUI3'
    if ($version.Version -ne '[0.2.0-test]' -or
        $options.Project.PropertyGroup.RestoreAdditionalProjectSources -ne '$(RestoreAdditionalProjectSources);C:\feed & proof') {
        throw 'Package source or version substitution failed.'
    }
    [xml] $defaults = Get-Content -Raw -LiteralPath (Join-Path $work 'defaults\TemplateDefaults\TemplateDefaults.csproj')
    if ($defaults.Project.PropertyGroup.RestoreAdditionalProjectSources -ne '$(RestoreAdditionalProjectSources);$(MSBuildThisFileDirectory)') {
        throw 'Default package source substitution failed.'
    }
    if ((Get-FileHash -LiteralPath (Join-Path $work 'app\LICENSE')).Hash -ne (Get-FileHash -LiteralPath (Join-Path $root 'LICENSE')).Hash) {
        throw 'The generated app is missing the original license.'
    }

    $project = Join-Path $work 'app\TemplateProof\TemplateProof.csproj'
    $cache = Join-Path $work 'cache'
    $fallback = Join-Path $env:USERPROFILE '.nuget\packages'
    $msixDir = (Join-Path $work 'msix') + '\'
    & $MSBuildPath $project /restore /t:Rebuild /p:Configuration=Release /p:Platform=x64 `
        /p:RuntimeIdentifier=win-x64 /p:WindowsPackageType=MSIX `
        /p:AppxPackageSigningEnabled=false /p:AppxBundle=Never /p:GenerateAppxPackageOnBuild=true `
        "/p:AppxPackageDir=$msixDir" "/p:RestorePackagesPath=$cache" "/p:RestoreFallbackFolders=$fallback" /verbosity:minimal /nologo
    if ($LASTEXITCODE -ne 0) { throw 'Generated MSIX build failed.' }
    $restored = Join-Path $cache 'blazorwebview.winui3\0.1.0-local.20261230\blazorwebview.winui3.0.1.0-local.20261230.nupkg'
    if (-not (Test-Path -LiteralPath $restored) -or
        (Get-FileHash -LiteralPath $restored).Hash -ne (Get-FileHash -LiteralPath $package).Hash) {
        throw 'The generated app did not restore the expected local control package.'
    }
    $packages = @(Get-ChildItem -LiteralPath $msixDir -Filter '*.msix' -File -Recurse)
    if ($packages.Count -ne 1) { throw "Expected one MSIX, found $($packages.Count)." }
    $archive = [IO.Compression.ZipFile]::OpenRead($packages[0].FullName)
    try {
        $required = @(
            'BlazorWebView.WinUI.dll', 'BlazorWebView.WinUI.pri', 'wwwroot/index.html',
            'wwwroot/_framework/blazor.webview.js', 'wwwroot/_framework/blazor.modules.json',
            'wwwroot/TemplateProof.styles.css', 'wwwroot/_content/TemplateProof.Assets/starter.css'
        )
        foreach ($asset in $required) {
            $entries = @($archive.Entries | Where-Object { $_.FullName.Replace('\', '/') -ceq $asset })
            if ($entries.Count -ne 1 -or $entries[0].Length -eq 0) {
                throw "Expected one nonempty '$asset' in the generated MSIX."
            }
        }
    }
    finally { $archive.Dispose() }
    Write-Host 'Starter template generation, parameters, local package, and MSIX assets verified.'
}
finally {
    $env:DOTNET_CLI_HOME = $oldHome
    $env:DOTNET_CLI_TELEMETRY_OPTOUT = $oldTelemetry
    $env:DOTNET_GENERATE_ASPNET_CERTIFICATE = $oldCert
    Remove-Item -LiteralPath $work -Recurse -Force
}
