# BlazorWebView.WinUI
 Build WinUI apps with Blazor and WebView2.

This prototype starts from [w-ahmad/BlazorWebView.WinUI](https://github.com/w-ahmad/BlazorWebView.WinUI)
at commit `42ed4a9`. The original MIT license and copyright notice remain in [LICENSE](LICENSE).
The control uses `Microsoft.AspNetCore.Components.WebView` and WinUI WebView2 directly;
it does not require MAUI or a local web server.

The projects target .NET 11. First create the local package as described below, then
build `src\BlazorWebView.WinUI.slnx` for x64 with Visual Studio MSBuild and the
Windows app development build tools. `src\HybridSampleApp`
defaults to an unpackaged example: use Counter to change a singleton service from either WinUI
or Razor. The WinUI button accesses the service through `TryDispatchAsync`, and the
JavaScript button calls a local script. The sample also references a
Razor class library containing a stylesheet. Run the dependency-free focused checks
with `dotnet run --project tests\PrototypeChecks\PrototypeChecks.csproj`.

## Using the control

`src\SampleApp` consumes the control as a local NuGet package, while
`src\HybridSampleApp` references its source project. Both also reference the same
Razor class library and show `Microsoft.NET.Sdk.Razor`, the `wwwroot` host page,
service registration, and the `BlazorWebView` XAML. Use the versions in those
projects as the tested starting point. For an unpackaged app, publish and deploy
the entire output directory, including `wwwroot`, rather than deploying only the
executable.

### Local package

From the repository root in PowerShell, using Visual Studio MSBuild:

```powershell
$msbuild = 'C:\Program Files\Microsoft Visual Studio\18\Enterprise\MSBuild\Current\Bin\MSBuild.exe'
$feed = Join-Path (Get-Location) 'artifacts\local-feed'
$cache = Join-Path $env:TEMP ("bw-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
$fallback = Join-Path $env:USERPROFILE '.nuget\packages'
& $msbuild src\BlazorWebView.WinUI\BlazorWebView.WinUI.csproj /restore /t:Pack /p:Configuration=Release /p:Platform=x64 /p:PackageVersion=0.1.0-local.20261230 "/p:PackageOutputPath=$feed"
if ($LASTEXITCODE -ne 0) { throw 'Pack failed.' }
& $msbuild src\SampleApp\SampleApp.csproj /restore /t:Build /p:Configuration=Release /p:Platform=x64 /p:RuntimeIdentifier=win-x64 "/p:RestorePackagesPath=$cache" "/p:RestoreFallbackFolders=$fallback"
if ($LASTEXITCODE -ne 0) { throw 'Sample build failed.' }
```

Adjust `$msbuild` for your Visual Studio installation. `SampleApp` adds the local
feed to its restore sources and requests the exact prerelease version above. The
fresh cache prevents a previously restored copy of that version from masking
changes; the fallback reuses the ordinary NuGet cache for other dependencies.
If the exact prerelease exists in the fallback cache, choose another version in
both commands and `SampleApp.csproj`. Restore requires access to the configured
sources for dependencies not already cached. This package is for local testing,
not publication. Repack after changing the control or its shared targets.

### Starter template

The local `dotnet new` template creates a WinUI application with a Razor counter
and a separate Razor class library. It references the local control package above,
which must be packed first. Install the template directly from this repository:

```powershell
dotnet new install .\templates\WinUIBlazorHybrid
$feed = (Resolve-Path .\artifacts\local-feed).Path
dotnet new winui-blazor-hybrid --name MyHybridApp --output .\MyHybridApp --packageSource "$feed"
```

Use an app name valid for both a C# namespace and an MSIX identity. The optional
`--packageVersion` parameter defaults to `0.1.0-local.20261230`; `--packageSource`
adds a NuGet source while retaining configured sources. If omitted, the generated
app's directory is used as the additional source, so configure a feed containing
the requested package before restoring. Do not put semicolons in the source path.

Build `.\MyHybridApp\MyHybridApp\MyHybridApp.csproj` for x64 using Visual Studio
MSBuild. The generated README describes unsigned MSIX builds. Run
`.\tests\Test-StarterTemplate.ps1` to check generation and unsigned MSIX assets.
The template can
also be packed locally with `dotnet pack .\templates\BlazorWebView.WinUI3.Templates.csproj`;
neither package has been published. Uninstall the folder-based template with
`dotnet new uninstall .\templates\WinUIBlazorHybrid`.

For single-project MSIX packaging, the NuGet package imports the shared
static-assets target automatically through `buildTransitive`. For unpackaged
WinUI apps with `WindowsPackageType=None`, it also copies the control's resource
index to build and publish outputs. A source-project consumer must instead import
`src\BlazorWebView.StaticAssets.targets` explicitly, as `HybridSampleApp` does;
project references do not import it. A packaged app needs its own MSIX manifest
and assets.

The shared target selects Razor publish assets and adds them to
`AppxPackagePayload` before `GetPackagingOutputs`. In the tested configuration,
standard MSIX builds without the import omitted Blazor framework and Razor class
library files, causing a blank Razor area. This integration depends on SDK target
ordering and static-web-assets tasks; we did not find Microsoft documentation
guaranteeing them as a stable packaging contract. SDK upgrades or different
configurations may require changes, so check the actual package for every
configuration and asset your app needs.

Package contents were checked with .NET SDK 11.0.101, Windows App SDK
1.8.260921001, MSIX build tools 1.7.20250829.1, and Visual Studio MSBuild:
x64 Release unsigned packages generated on build and publish with
`GenerateAppxPackageOnBuild=true`. An isolated test also confirmed that one
SDK-generated JavaScript module manifest classified as `AssetKind=Publish` was
included from its publish source. This does not verify every publish-only asset.

To build unsigned x64 sample packages and check their contents using Visual Studio
MSBuild and PowerShell:

```powershell
.\tests\Test-MsixAssets.ps1
```

The script builds both apps and checks the control DLL and resource index and
selected app, framework, generated CSS, and Razor class library files are present
once and nonempty. To inspect an
existing package, use `.\tests\Test-MsixAssets.ps1 -PackagePath <path> -App
HybridSampleApp` (or `SampleApp`). The script does not install or sign packages.

Before `SampleApp` was converted to a NuGet consumer, both source-project samples
rendered from registered development layouts extracted from unsigned MSIX packages
in Windows Sandbox using a fixed WebView2 runtime. RCL styling and counter
interaction were verified in both; the first also demonstrated shared WinUI/Razor
state and JavaScript interop. Earlier self-contained unpackaged publishes also
rendered in Sandbox. The NuGet consumer was also tested as an unpackaged publish
and as a registered development layout extracted from an unsigned MSIX. Both
rendered the Razor page and RCL styling, and the counter incremented. These tests
used a guest-only WebView2 executable-folder override after the app appeared blank
with the guest's default runtime configuration. Signed MSIX installation and
successful normal evergreen WebView2 runtime discovery remain unverified.

In a subsequent Sandbox test, both the unpackaged NuGet consumer and a registered
development layout had an empty WebView accessibility tree with default runtime
discovery. With Microsoft's x64 Fixed Version runtime 159.0.4402.78 selected,
both exposed the Razor home page in the accessibility tree. The guest desktop was
not available for screenshots or interaction during this comparison.

The guest's WebView2 loader returned `0x80070002` (file not found) for default
discovery and returned version `159.0.4402.78` for the Fixed Version runtime.
The machine registration reported version `158.0.4370.61`, while the only
discovered runtime executable was version `159.0.4402.78`; the test does not
establish why default discovery failed. This points to guest runtime provisioning,
not a demonstrated control defect.

For a blank view, handle `BlazorWebViewInitializationFailed` and record its
exception. Check the user and machine WebView2 runtime registrations and compare
their `pv` values with installed runtime files:

```powershell
$client = 'Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
Get-ItemProperty "HKCU:\Software\$client", "HKLM:\Software\WOW6432Node\$client" -ErrorAction SilentlyContinue |
    Select-Object PSPath, pv, location
Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft\EdgeWebView\Application" -Filter msedgewebview2.exe -Recurse -ErrorAction SilentlyContinue |
    Select-Object FullName, @{Name='FileVersion'; Expression={$_.VersionInfo.FileVersion}}
```

Missing registration or files are diagnostic clues, not a complete runtime
health check. See Microsoft's [WebView2 distribution guidance](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/distribution)
for runtime detection and installation options.

The example's window waits for the Blazor view to be disposed before closing.
Applications should await `BlazorWebView.DisposeAsync()` while their UI dispatcher
is still running, and can handle `BlazorWebViewInitializationFailed` to report native
WebView initialization errors.

## Known issues and provenance

Collection changes, including `RootComponents.Clear()`, are tracked so a reset
can identify removed components. A live unpackaged Sandbox harness verified
rendering, clearing, re-adding the same selector, and component disposal;
other dynamic root-component sequences remain unverified.

The inherited `StaticContentProvider.cs` was added in the original repository's
commit `b0852cb` without a Microsoft notice. All 380 MIME mappings match the
[MAUI file last changed before that commit](https://github.com/dotnet/maui/blob/3a8455a83e74a9c20d0173aaf4374a11896caf58/src/BlazorWebView/src/Maui/Windows/StaticContentProvider.cs),
which also has matching surrounding code and comments. Its file header states
Apache 2.0, while that revision's [repository license](https://github.com/dotnet/maui/blob/3a8455a83e74a9c20d0173aaf4374a11896caf58/LICENSE.txt)
states MIT. Similar mappings and comments also occur in
[ASP.NET Core's MIT-licensed provider](https://github.com/dotnet/aspnetcore/blob/v8.0.6/src/Middleware/StaticFiles/src/FileExtensionContentTypeProvider.cs).
The available history does not prove which source was copied or resolve the
applicable notices. Review attribution and licensing before distribution; the
original repository's license remains unchanged.


https://github.com/w-ahmad/BlazorWebView.WinUI/assets/17172092/ee581dab-cd60-49e8-b11e-ff7ca23784c2

https://github.com/w-ahmad/BlazorWebView.WinUI/tree/main/src/SampleApp

https://github.com/w-ahmad/BlazorWebView.WinUI/assets/17172092/88faf0ee-0b5b-429b-8136-efaffb343737

https://github.com/w-ahmad/BlazorWebView.WinUI/tree/main/src/HybridSampleApp

