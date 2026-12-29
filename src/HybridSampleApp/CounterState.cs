#nullable enable
using System;

namespace HybridSampleApp;

public sealed class CounterState
{
    public int Count { get; private set; }

    public event Action? Changed;

    public void Increment()
    {
        Count++;
        Changed?.Invoke();
    }
}
