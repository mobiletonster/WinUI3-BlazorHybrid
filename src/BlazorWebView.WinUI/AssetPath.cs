using System;
using System.IO;
using System.Linq;

namespace Microsoft.AspNetCore.Components.WebView.WinUI;

internal static class AssetPath
{
    internal static bool IsRelative(string path)
    {
        var segments = path.Split(new[] { '/', '\\' }, StringSplitOptions.RemoveEmptyEntries);
        return !Path.IsPathRooted(path)
            && segments.All(segment => segment is not "." and not ".." && !segment.Contains(':'));
    }
}
