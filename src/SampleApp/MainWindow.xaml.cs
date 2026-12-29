using Microsoft.Extensions.DependencyInjection;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;

namespace SampleApp;

public sealed partial class MainWindow : Window
{
    private readonly ServiceProvider _services;
    private bool _closing;

    public MainWindow()
    {
        InitializeComponent();

        var services = new ServiceCollection();
        services.AddWinUIBlazorWebView();
        services.AddBlazorWebViewDeveloperTools();
        _services = services.BuildServiceProvider();
        blazorWebView.Services = _services;
        AppWindow.Closing += AppWindow_Closing;
    }

    private async void AppWindow_Closing(AppWindow sender, AppWindowClosingEventArgs args)
    {
        args.Cancel = true;
        if (_closing)
        {
            return;
        }

        _closing = true;
        try
        {
            await blazorWebView.DisposeAsync();
        }
        finally
        {
            try
            {
                await _services.DisposeAsync();
            }
            finally
            {
                AppWindow.Closing -= AppWindow_Closing;
                Close();
            }
        }
    }
}
