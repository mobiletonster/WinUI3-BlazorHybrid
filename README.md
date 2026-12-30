# BlazorWebView.WinUI
 Build WinUI apps with Blazor and WebView2.

This prototype starts from [w-ahmad/BlazorWebView.WinUI](https://github.com/w-ahmad/BlazorWebView.WinUI)
at commit `42ed4a9`. The original MIT license and copyright notice remain in [LICENSE](LICENSE).
The control uses `Microsoft.AspNetCore.Components.WebView` and WinUI WebView2 directly;
it does not require MAUI or a local web server.

The projects target .NET 11. Build `src\BlazorWebView.WinUI.slnx` for x64 with Visual
Studio MSBuild and the Windows app development build tools. `src\HybridSampleApp`
defaults to an unpackaged example: use Counter to change a singleton service from either WinUI
or Razor. The WinUI button accesses the service through `TryDispatchAsync`, and the
JavaScript button calls a local script. The sample also references a
Razor class library containing a stylesheet. Run the dependency-free focused checks
with `dotnet run --project tests\PrototypeChecks\PrototypeChecks.csproj`.

## Using the control

`src\SampleApp` is a second, independent WinUI consumer of the same control and
Razor class library. Both sample projects show the required project references,
`Microsoft.NET.Sdk.Razor`, the `wwwroot` host page, service registration, and the
`BlazorWebView` XAML. Use the versions in those projects as the tested starting
point. For an unpackaged app, publish and deploy the entire output directory,
including `wwwroot`, rather than deploying only the executable.

For single-project MSIX packaging, each consumer must explicitly import
`src\BlazorWebView.StaticAssets.targets`, adjusting the path to wherever the file
is kept. A project reference to the control does **not** import it. The import is
present in both samples; an external consumer must also copy or otherwise make
the targets file available. The project needs its own MSIX manifest and assets.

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

The script builds both apps and checks selected app, framework, generated CSS,
and Razor class library files are present once and nonempty. To inspect an
existing package, use `.\tests\Test-MsixAssets.ps1 -PackagePath <path> -App
HybridSampleApp` (or `SampleApp`). The script does not install or sign packages.

Both samples rendered from registered development layouts extracted from unsigned
MSIX packages in Windows Sandbox using a fixed WebView2 runtime. RCL styling and
counter interaction were verified in both; the first also demonstrated shared
WinUI/Razor state and JavaScript interop. Earlier self-contained unpackaged
publishes also rendered in Sandbox. Signed MSIX installation and the evergreen
WebView2 runtime remain unverified.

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

