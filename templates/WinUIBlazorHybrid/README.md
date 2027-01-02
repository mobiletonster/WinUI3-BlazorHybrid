# WinUIHybridStarter

The app uses the `BlazorWebView.WinUI3` NuGet package and the adjacent Razor
class library. It targets .NET 11 and Windows App SDK 1.8.
The starter adapts the sample from [w-ahmad/BlazorWebView.WinUI](https://github.com/w-ahmad/BlazorWebView.WinUI);
its original MIT notice is in [LICENSE](LICENSE).

Build `WinUIHybridStarter\WinUIHybridStarter.csproj` for x64 with Visual Studio
MSBuild and the Windows app development build tools. The selected NuGet feed
must contain the requested control package; it is not published by this template.
The WebView2 Runtime must be installed to run the app.

The app defaults to unpackaged deployment. To create an unsigned development
MSIX, build with `WindowsPackageType=MSIX`, `GenerateAppxPackageOnBuild=true`,
`AppxBundle=Never`, and `AppxPackageSigningEnabled=false`. The control package
automatically imports the static-assets packaging target. Check the package
contents for your SDK and configuration before distributing it.

Change the package identity and publisher in `Package.appxmanifest` for your
application, and use an appropriate signing certificate when distributing it.
