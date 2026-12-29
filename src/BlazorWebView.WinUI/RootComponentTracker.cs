using System.Collections.Generic;
using System.Linq;

namespace Microsoft.AspNetCore.Components.WebView.WinUI;

internal sealed class RootComponentTracker<T>
{
    private T[] _previous = [];

    public (T[] Added, T[] Removed) Update(IEnumerable<T> current)
    {
        var next = current.ToArray();
        var added = next.Except(_previous).ToArray();
        var removed = _previous.Except(next).ToArray();
        _previous = next;
        return (added, removed);
    }
}
