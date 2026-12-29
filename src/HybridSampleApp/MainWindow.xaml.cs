using Microsoft.Extensions.DependencyInjection;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

// To learn more about WinUI, the WinUI project structure,
// and more about our project templates, see: http://aka.ms/winui-project-info.

namespace HybridSampleApp
{
    /// <summary>
    /// An empty window that can be used on its own or navigated to within a Frame.
    /// </summary>
    public sealed partial class MainWindow : Window
    {
        private readonly ServiceProvider _services;
        private readonly CounterState _counter;
        private bool _closing;

        public MainWindow()
        {
            InitializeComponent();

            var serviceCollection = new ServiceCollection();
            serviceCollection.AddWinUIBlazorWebView();
            serviceCollection.AddBlazorWebViewDeveloperTools();
            serviceCollection.AddSingleton<CounterState>();

            _services = serviceCollection.BuildServiceProvider();
            _counter = _services.GetRequiredService<CounterState>();
            _counter.Changed += UpdateNativeCount;
            UpdateNativeCount();
            blazorWebView.BlazorWebViewInitializationFailed += (_, args) =>
                WebViewStatus.Text = $"WebView failed: {args.Exception.Message}";
            blazorWebView.BlazorWebViewInitialized += (_, args) =>
            {
                WebViewStatus.Text = "WebView initialized";
                args.WebView.CoreWebView2.NavigationCompleted += (_, navigation) =>
                    WebViewStatus.Text = navigation.IsSuccess ? "Page loaded" : $"Navigation failed: {navigation.WebErrorStatus}";
            };
            blazorWebView.Services = _services;
            AppWindow.Closing += AppWindow_Closing;
        }

        private void UpdateNativeCount()
        {
            NativeCount.Text = $"Shared count: {_counter.Count}";
        }

        private async void IncrementCount_Click(object sender, RoutedEventArgs e)
        {
            if (!await blazorWebView.TryDispatchAsync(services => services.GetRequiredService<CounterState>().Increment()))
            {
                WebViewStatus.Text = "Blazor is not running.";
            }
        }

        private async void AppWindow_Closing(AppWindow sender, AppWindowClosingEventArgs args)
        {
            if (_closing)
            {
                args.Cancel = true;
                return;
            }

            args.Cancel = true;
            _closing = true;
            _counter.Changed -= UpdateNativeCount;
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

        private void NavigationView_SelectionChanged(NavigationView sender, NavigationViewSelectionChangedEventArgs args)
        {
            if (blazorWebView is null)
            {
                return;
            }

            var path = args.IsSettingsSelected ? "/Settings" :
                ((sender.SelectedItem as NavigationViewItem)?.Content as string) switch
                {
                    "Counter" => "/counter",
                    "Weather" => "/weather",
                    _ => "/"
                };
            blazorWebView.Navigate(path);
        }
    }
}
