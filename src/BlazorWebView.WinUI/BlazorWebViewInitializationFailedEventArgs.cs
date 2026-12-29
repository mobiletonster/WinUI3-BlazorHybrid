using System;

namespace Microsoft.AspNetCore.Components.WebView.WinUI;

/// <summary>Describes a failure to initialize the native web view.</summary>
public sealed class BlazorWebViewInitializationFailedEventArgs : EventArgs
{
    internal BlazorWebViewInitializationFailedEventArgs(Exception exception) => Exception = exception;

    /// <summary>Gets the initialization exception.</summary>
    public Exception Exception { get; }
}
