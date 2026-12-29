using HybridSampleApp;
using Microsoft.AspNetCore.Components.WebView.WinUI;
using System.Collections.ObjectModel;
using System.Collections.Specialized;

var validPaths = new[] { "index.html", "_content/SampleAssets/sample.css", "css\\app.css", "a..b.css" };
var invalidPaths = new[] { "..\\secret.txt", "css/../secret.txt", "C:\\secret.txt", "\\secret.txt", "file.txt:stream", Uri.UnescapeDataString("%2e%2e%2fsecret.txt") };

foreach (var path in validPaths)
{
    if (!AssetPath.IsRelative(path))
    {
        throw new InvalidOperationException($"Expected a valid asset path: {path}");
    }
}

foreach (var path in invalidPaths)
{
    if (AssetPath.IsRelative(path))
    {
        throw new InvalidOperationException($"Expected an invalid asset path: {path}");
    }
}

var counter = new CounterState();
var notifications = 0;
void Changed() => notifications++;
counter.Changed += Changed;
counter.Increment();
counter.Increment();
counter.Changed -= Changed;
counter.Increment();
if (counter.Count != 3 || notifications != 2)
{
    throw new InvalidOperationException("Counter state or change notifications are incorrect.");
}

var roots = new ObservableCollection<object>();
var tracker = new RootComponentTracker<object>();
var first = new object();
var second = new object();
(object[] Added, object[] Removed) change = ([], []);
NotifyCollectionChangedEventArgs? lastEvent = null;
roots.CollectionChanged += (_, args) =>
{
    lastEvent = args;
    change = tracker.Update(roots);
};
roots.Add(first);
roots.Add(second);
roots.Clear();
if (lastEvent?.Action != NotifyCollectionChangedAction.Reset || lastEvent.OldItems != null ||
    change.Added.Length != 0 || !change.Removed.SequenceEqual([first, second]))
{
    throw new InvalidOperationException("Clearing root components did not identify all removed items.");
}
roots.Add(first);
if (!change.Added.SequenceEqual([first]) || change.Removed.Length != 0)
{
    throw new InvalidOperationException("A root component could not be added again after clearing.");
}
roots.Remove(first);
if (change.Added.Length != 0 || !change.Removed.SequenceEqual([first]))
{
    throw new InvalidOperationException("Removing a root component did not identify the removed item.");
}

Console.WriteLine("Prototype checks passed.");
