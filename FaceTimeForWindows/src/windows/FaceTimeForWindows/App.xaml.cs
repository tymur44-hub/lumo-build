using System.IO;
using System.Runtime.InteropServices;
using Microsoft.UI.Xaml;

namespace FaceTimeForWindows;

public partial class App : Application
{
    private Window? _window;

    private static string LogDirectory =>
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "FaceTimeForWindows");

    private static string LogPath => Path.Combine(LogDirectory, "startup.log");

    [DllImport("user32.dll", EntryPoint = "MessageBoxW", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern int ShowMessageBox(nint hWnd, string text, string caption, uint type);

    public App()
    {
        WriteLog("=== FaceTime for Windows 0.2.0 startup ===");
        UnhandledException += OnUnhandledException;
        AppDomain.CurrentDomain.UnhandledException += OnDomainUnhandledException;

        try
        {
            InitializeComponent();
            WriteLog("Application XAML initialized.");
        }
        catch (Exception ex)
        {
            ReportFailure("Ошибка инициализации App.xaml", ex);
            throw;
        }
    }

    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        try
        {
            WriteLog("OnLaunched started.");
            _window = new MainWindow();
            WriteLog("MainWindow created.");
            _window.Activate();
            WriteLog("MainWindow activated successfully.");
        }
        catch (Exception ex)
        {
            ReportFailure("Не удалось открыть главное окно", ex);
        }
    }

    private void OnUnhandledException(object sender, Microsoft.UI.Xaml.UnhandledExceptionEventArgs e)
    {
        ReportFailure("Необработанная ошибка WinUI", e.Exception);
        e.Handled = true;
    }

    private static void OnDomainUnhandledException(object sender, System.UnhandledExceptionEventArgs e)
    {
        if (e.ExceptionObject is Exception ex)
            ReportFailure("Критическая ошибка .NET", ex);
        else
            WriteLog("Критическая ошибка .NET: " + e.ExceptionObject);
    }

    private static void ReportFailure(string stage, Exception exception)
    {
        var details = $"{stage}\n\n{exception}\n\nФайл диагностики: {LogPath}";
        WriteLog(details);

        try
        {
            ShowMessageBox(0, details, "FaceTime for Windows — ошибка запуска", 0x10);
        }
        catch
        {
            // Keep the original exception even if Windows cannot show a dialog.
        }
    }

    private static void WriteLog(string message)
    {
        try
        {
            Directory.CreateDirectory(LogDirectory);
            File.AppendAllText(LogPath, $"[{DateTimeOffset.Now:O}] {message}{Environment.NewLine}{Environment.NewLine}");
        }
        catch
        {
            // Diagnostics must never prevent the application from starting.
        }
    }
}