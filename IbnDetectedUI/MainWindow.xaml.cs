using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Media3D;
using System.Windows.Threading;
using IbnDetectedUI.Animations;
using IbnDetectedUI.Models;
using IbnDetectedUI.Native;
using Microsoft.Win32;

namespace IbnDetectedUI;

public partial class MainWindow : Window
{
    private readonly ObservableCollection<ScriptTab> _tabs = new();
    private readonly List<ScriptEntry> _allScripts = new();
    private readonly ObservableCollection<ScriptEntry> _filteredScripts = new();
    private readonly ObservableCollection<ScriptEntry> _detectedClients = new();
    private readonly DispatcherTimer _statusTimer;
    private readonly DispatcherTimer _toastTimer;

    private IbnDetectedBridge? _bridge;
    private ScriptTab? _activeTab;
    private bool _suppressEditorChange;
    private bool _isBusy;
    private bool _isAttached;
    private bool _isClosingAnimated;
    private bool _isConsoleVisible = true;
    private bool _isSidebarVisible = true;
    private double _lastSidebarWidth = 210;
    private double _lastConsoleHeight = 135;
    private int _untitledCounter = 1;

    private static readonly IEasingFunction EaseOutCubic = new CubicEase { EasingMode = EasingMode.EaseOut };
    private static readonly IEasingFunction EaseInCubic = new CubicEase { EasingMode = EasingMode.EaseIn };

    public ICommand ExecuteShortcutCommand { get; }
    public ICommand SaveShortcutCommand { get; }
    public ICommand OpenShortcutCommand { get; }
    public ICommand NewTabShortcutCommand { get; }

    public MainWindow()
    {
        ExecuteShortcutCommand = new RelayCommand(() => _ = ExecuteCurrentScriptAsync());
        SaveShortcutCommand = new RelayCommand(SaveCurrentTab);
        OpenShortcutCommand = new RelayCommand(OpenScriptDialog);
        NewTabShortcutCommand = new RelayCommand(() => AddNewTab());

        InitializeComponent();

        TabsItemsControl.ItemsSource = _tabs;
        ScriptsListBox.ItemsSource = _filteredScripts;
        ClientsListBox.ItemsSource = _detectedClients;

        _toastTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(3.2) };
        _toastTimer.Tick += (_, _) =>
        {
            _toastTimer.Stop();
            HideToastAnimated();
        };

        _statusTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2.5) };
        _statusTimer.Tick += async (_, _) => await PollAttachmentAsync();

        Loaded += MainWindow_Loaded;
        Closed += MainWindow_Closed;
    }

    private bool TryInitializeBridge()
    {
        if (_bridge != null)
            return true;

        try
        {
            _bridge = new IbnDetectedBridge();
            AppendConsole("IbnDetected native engine loaded.", ConsoleLevel.Info);
            return true;
        }
        catch (Exception ex)
        {
            string expectedPath = Path.Combine(AppContext.BaseDirectory, "IbnDetected_core.dll");
            AppendConsole($"Failed to load IbnDetected_core.dll ({expectedPath}): {ex.Message}", ConsoleLevel.Error);
            ShowToast("Failed to load IbnDetected_core.dll", ToastKind.Error);
            return false;
        }
    }

    private void MainWindow_Loaded(object sender, RoutedEventArgs e)
    {
        PlayWindowEntranceAnimation();
        TryInitializeBridge();

        LoadInitialTabs();
        RefreshLocalScripts();
        RefreshClientsList();
        _statusTimer.Start();
    }

    private void MainWindow_Closed(object? sender, EventArgs e)
    {
        _statusTimer.Stop();
        _toastTimer.Stop();
        _bridge?.Dispose();
        _bridge = null;
    }

    private void PlayWindowEntranceAnimation()
    {
        var dur = TimeSpan.FromMilliseconds(220);
        RootBorder.BeginAnimation(OpacityProperty, new DoubleAnimation(0, 1, dur) { EasingFunction = EaseOutCubic });
        WindowScale.BeginAnimation(ScaleTransform.ScaleXProperty, new DoubleAnimation(0.975, 1, dur) { EasingFunction = EaseOutCubic });
        WindowScale.BeginAnimation(ScaleTransform.ScaleYProperty, new DoubleAnimation(0.975, 1, dur) { EasingFunction = EaseOutCubic });
        WindowTranslate.BeginAnimation(TranslateTransform.YProperty, new DoubleAnimation(8, 0, dur) { EasingFunction = EaseOutCubic });
    }

    private void LoadInitialTabs()
    {
        string menuLuau = Path.Combine(AppContext.BaseDirectory, "scripts", "ibndetected_menu.luau");
        if (File.Exists(menuLuau))
        {
            OpenFileIntoTab(menuLuau);
            return;
        }

        string mainLuau = Path.Combine(AppContext.BaseDirectory, "main.luau");
        if (File.Exists(mainLuau))
        {
            try
            {
                string content = File.ReadAllText(mainLuau, Encoding.UTF8);
                var tab = new ScriptTab(Path.GetFileName(mainLuau), content, mainLuau);
                _tabs.Add(tab);
                SelectTab(tab);
                return;
            }
            catch (Exception ex)
            {
                AppendConsole($"Could not read main.luau: {ex.Message}", ConsoleLevel.Warning);
            }
        }

        AddNewTab("-- IbnDetected Luau editor\nprint(\"hello from IbnDetected!\")\n");
    }

    private void AddNewTab(string initialContent = "")
    {
        var tab = new ScriptTab($"Script {_untitledCounter++}.luau", initialContent);
        _tabs.Add(tab);
        SelectTab(tab);
        EditorTextBox.Focus();
    }

    private void SelectTab(ScriptTab tab)
    {
        bool switched = _activeTab != tab;

        if (_activeTab != null)
        {
            _activeTab.Content = EditorTextBox.Text;
            _activeTab.IsSelected = false;
        }

        _activeTab = tab;
        _activeTab.IsSelected = true;

        _suppressEditorChange = true;
        EditorTextBox.Text = _activeTab.Content;
        _suppressEditorChange = false;

        ActiveFileLabel.Text = _activeTab.FilePath ?? _activeTab.Title;
        UpdateLineNumbers();
        UpdateCursorPosition();

        if (switched && IsLoaded)
        {
            EditorTextBox.BeginAnimation(OpacityProperty, new DoubleAnimation(0.45, 1.0, TimeSpan.FromMilliseconds(140))
            {
                EasingFunction = EaseOutCubic
            });
        }
    }

    private void CloseTab(ScriptTab tab)
    {
        int index = _tabs.IndexOf(tab);
        if (index < 0)
            return;

        _tabs.RemoveAt(index);
        if (_tabs.Count == 0)
        {
            _activeTab = null;
            AddNewTab();
            return;
        }

        if (_activeTab == tab)
        {
            int nextIndex = Math.Min(index, _tabs.Count - 1);
            _activeTab = null;
            SelectTab(_tabs[nextIndex]);
        }
    }

    private async Task AttachAsync()
    {
        if (_isBusy)
            return;

        if (!TryInitializeBridge() || _bridge == null)
            return;

        SetBusy(true, "Attaching...");
        SetStatusPill("Attaching...", "Theme.WarningForegroundBrush", pulse: true);
        AppendConsole("Attaching to RobloxPlayerBeta.exe...", ConsoleLevel.Info);

        string error = string.Empty;
        bool ok = false;
        uint pid = 0;

        await Task.Run(() =>
        {
            ok = _bridge.Attach("RobloxPlayerBeta.exe", out error);
            if (ok)
                pid = _bridge.GetProcessId();
        });

        SetBusy(false);
        RefreshClientsList();

        if (ok)
        {
            _isAttached = true;
            SetStatusPill(pid > 0 ? $"Attached (PID {pid})" : "Attached", "Theme.SuccessForegroundBrush", glow: true);
            AttachBtnText.Text = "Re-Attach";
            AppendConsole($"Attached successfully to RobloxPlayerBeta.exe (PID {pid}).", ConsoleLevel.Success);
            ShowToast($"Attached to Roblox (PID {pid})", ToastKind.Success);
        }
        else
        {
            _isAttached = false;
            SetStatusPill("Not Attached", "Theme.NeutralForegroundBrush");
            AttachBtnText.Text = "Attach";
            string msg = string.IsNullOrWhiteSpace(error) ? "Failed to attach to Roblox." : error;
            AppendConsole($"Attach failed: {msg}", ConsoleLevel.Error);
            ShowToast(msg, ToastKind.Error);
        }
    }

    private async Task ExecuteCurrentScriptAsync()
    {
        if (_isBusy)
            return;

        if (!TryInitializeBridge() || _bridge == null)
            return;

        string source = EditorTextBox.Text;
        if (string.IsNullOrWhiteSpace(source))
        {
            ShowToast("Editor is empty", ToastKind.Warning);
            AppendConsole("Skipped execution: script is empty.", ConsoleLevel.Warning);
            return;
        }

        if (!_isAttached)
        {
            ShowToast("Not attached — click Attach first", ToastKind.Warning);
            AppendConsole("Cannot execute: not attached to RobloxPlayerBeta.exe.", ConsoleLevel.Warning);
            return;
        }

        SetBusy(true, "Running...");
        string error = string.Empty;
        bool ok = false;

        await Task.Run(() =>
        {
            ok = _bridge.Execute(source, out error);
        });

        SetBusy(false);
        AttachBtnText.Text = _isAttached ? "Re-Attach" : "Attach";

        if (ok)
        {
            int lines = source.Split('\n').Length;
            AppendConsole($"Executed script ({lines} lines, {source.Length} chars).", ConsoleLevel.Success);
            ShowToast("Script executed", ToastKind.Success);
        }
        else
        {
            string msg = string.IsNullOrWhiteSpace(error) ? "Execution failed." : error;
            AppendConsole($"Execute error: {msg}", ConsoleLevel.Error);
            ShowToast(msg, ToastKind.Error);

            if (msg.Contains("not attached", StringComparison.OrdinalIgnoreCase))
            {
                _isAttached = false;
                SetStatusPill("Not Attached", "Theme.NeutralForegroundBrush");
                AttachBtnText.Text = "Attach";
            }
        }
    }

    private async Task PollAttachmentAsync()
    {
        if (_bridge == null || _isBusy || !_isAttached)
            return;

        bool alive = false;
        string error = string.Empty;
        uint pid = 0;

        await Task.Run(() =>
        {
            alive = _bridge.Refresh(out error);
            if (alive)
                pid = _bridge.GetProcessId();
        });

        if (!alive && _isAttached)
        {
            if (string.Equals(error, "not attached", StringComparison.OrdinalIgnoreCase))
            {
                _isAttached = false;
                SetStatusPill("Not Attached", "Theme.NeutralForegroundBrush");
                AttachBtnText.Text = "Attach";
                AppendConsole("Roblox process closed; detached.", ConsoleLevel.Warning);
                RefreshClientsList();
            }
            else if (!string.IsNullOrWhiteSpace(error))
            {
                SetStatusPill(error.Contains("home", StringComparison.OrdinalIgnoreCase) ? "Roblox Home" : "Waiting...", "Theme.WarningForegroundBrush", pulse: true);
            }
        }
        else if (alive && pid > 0)
        {
            SetStatusPill($"Attached (PID {pid})", "Theme.SuccessForegroundBrush", glow: true);
        }
    }

    private void SetBusy(bool busy, string? attachLabel = null)
    {
        _isBusy = busy;
        AttachBtn.IsEnabled = !busy;
        ExecuteBtn.IsEnabled = !busy;
        if (attachLabel != null)
        {
            AttachBtnText.Text = attachLabel;
        }
    }

    private void SetStatusPill(string text, string brushKey, bool pulse = false, bool glow = false)
    {
        StatusText.Text = text;
        if (TryFindResource(brushKey) is Brush brush)
        {
            StatusDot.Fill = brush;
        }

        if (pulse)
        {
            var pulseAnim = new DoubleAnimation(1.0, 0.28, TimeSpan.FromMilliseconds(520))
            {
                AutoReverse = true,
                RepeatBehavior = RepeatBehavior.Forever,
                EasingFunction = EaseInCubic
            };
            StatusDot.BeginAnimation(OpacityProperty, pulseAnim);
        }
        else
        {
            StatusDot.BeginAnimation(OpacityProperty, null);
            StatusDot.Opacity = 1.0;
        }

        StatusDotGlow.BeginAnimation(
            System.Windows.Media.Effects.DropShadowEffect.OpacityProperty,
            new DoubleAnimation(glow ? 0.85 : 0.0, TimeSpan.FromMilliseconds(220)));
    }

    private void RefreshLocalScripts()
    {
        _allScripts.Clear();

        string baseDir = AppContext.BaseDirectory;
        var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

        void AddIfExists(string path, string label)
        {
            if (!File.Exists(path) || !seen.Add(path))
                return;
            _allScripts.Add(new ScriptEntry
            {
                Name = Path.GetFileName(path),
                FullPath = path,
                Subtitle = label
            });
        }

        AddIfExists(Path.Combine(baseDir, "main.luau"), "Default script");

        string scriptsDir = Path.Combine(baseDir, "scripts");
        if (Directory.Exists(scriptsDir))
        {
            var files = Directory.EnumerateFiles(scriptsDir, "*.*", SearchOption.TopDirectoryOnly)
                .Where(f => f.EndsWith(".luau", StringComparison.OrdinalIgnoreCase)
                         || f.EndsWith(".lua", StringComparison.OrdinalIgnoreCase)
                         || f.EndsWith(".txt", StringComparison.OrdinalIgnoreCase))
                .OrderBy(f => f, StringComparer.OrdinalIgnoreCase);

            foreach (var file in files)
            {
                AddIfExists(file, "scripts/");
            }
        }

        ApplyScriptFilter();
    }

    private void ApplyScriptFilter()
    {
        string query = SearchSavedBox?.Text?.Trim() ?? string.Empty;
        _filteredScripts.Clear();

        foreach (var entry in _allScripts)
        {
            if (string.IsNullOrEmpty(query) || entry.Name.Contains(query, StringComparison.OrdinalIgnoreCase))
            {
                _filteredScripts.Add(entry);
            }
        }

        ScriptsEmptyState.Visibility = _filteredScripts.Count == 0 ? Visibility.Visible : Visibility.Collapsed;
    }

    private void RefreshClientsList()
    {
        _detectedClients.Clear();
        try
        {
            var procs = Process.GetProcessesByName("RobloxPlayerBeta");
            uint attachedPid = _bridge?.GetProcessId() ?? 0;

            foreach (var proc in procs)
            {
                try
                {
                    bool isCurrent = _isAttached && attachedPid == (uint)proc.Id;
                    _detectedClients.Add(new ScriptEntry
                    {
                        Name = "RobloxPlayerBeta.exe",
                        FullPath = proc.Id.ToString(),
                        Subtitle = isCurrent ? $"PID {proc.Id}  •  Attached" : $"PID {proc.Id}  •  Ready"
                    });
                }
                finally
                {
                    proc.Dispose();
                }
            }
        }
        catch
        {
        }

        ClientsEmptyState.Visibility = _detectedClients.Count == 0 ? Visibility.Visible : Visibility.Collapsed;
    }

    private void OpenScriptDialog()
    {
        var dlg = new OpenFileDialog
        {
            Title = "Open Luau Script",
            Filter = "Luau / Lua Scripts (*.luau;*.lua;*.txt)|*.luau;*.lua;*.txt|All Files (*.*)|*.*",
            InitialDirectory = Directory.Exists(Path.Combine(AppContext.BaseDirectory, "scripts"))
                ? Path.Combine(AppContext.BaseDirectory, "scripts")
                : AppContext.BaseDirectory
        };

        if (dlg.ShowDialog(this) == true)
        {
            OpenFileIntoTab(dlg.FileName);
        }
    }

    private void OpenFileIntoTab(string path)
    {
        var existing = _tabs.FirstOrDefault(t => string.Equals(t.FilePath, path, StringComparison.OrdinalIgnoreCase));
        if (existing != null)
        {
            SelectTab(existing);
            return;
        }

        try
        {
            string content = File.ReadAllText(path, Encoding.UTF8);
            var tab = new ScriptTab(Path.GetFileName(path), content, path);
            _tabs.Add(tab);
            SelectTab(tab);
            AppendConsole($"Opened {Path.GetFileName(path)}.", ConsoleLevel.Info);
        }
        catch (Exception ex)
        {
            AppendConsole($"Failed to open file: {ex.Message}", ConsoleLevel.Error);
            ShowToast("Could not open script", ToastKind.Error);
        }
    }

    private void SaveCurrentTab()
    {
        if (_activeTab == null)
            return;

        _activeTab.Content = EditorTextBox.Text;
        string? targetPath = _activeTab.FilePath;

        if (string.IsNullOrEmpty(targetPath))
        {
            string scriptsDir = Path.Combine(AppContext.BaseDirectory, "scripts");
            Directory.CreateDirectory(scriptsDir);

            var dlg = new SaveFileDialog
            {
                Title = "Save Luau Script",
                Filter = "Luau Script (*.luau)|*.luau|Lua Script (*.lua)|*.lua|Text File (*.txt)|*.txt|All Files (*.*)|*.*",
                FileName = _activeTab.Title,
                InitialDirectory = scriptsDir
            };

            if (dlg.ShowDialog(this) != true)
                return;

            targetPath = dlg.FileName;
        }

        try
        {
            File.WriteAllText(targetPath, _activeTab.Content, new UTF8Encoding(false));
            _activeTab.FilePath = targetPath;
            _activeTab.IsDirty = false;
            ActiveFileLabel.Text = targetPath;
            RefreshLocalScripts();
            AppendConsole($"Saved {Path.GetFileName(targetPath)}.", ConsoleLevel.Success);
            ShowToast($"Saved {Path.GetFileName(targetPath)}", ToastKind.Success);
        }
        catch (Exception ex)
        {
            AppendConsole($"Failed to save file: {ex.Message}", ConsoleLevel.Error);
            ShowToast("Save failed", ToastKind.Error);
        }
    }

    private void UpdateLineNumbers()
    {
        string text = EditorTextBox.Text;
        int lineCount = 1;
        for (int i = 0; i < text.Length; i++)
        {
            if (text[i] == '\n')
                lineCount++;
        }

        var sb = new StringBuilder(lineCount * 4);
        for (int i = 1; i <= lineCount; i++)
        {
            if (i > 1)
                sb.Append('\n');
            sb.Append(i);
        }

        LineNumbersText.Text = sb.ToString();
    }

    private void UpdateCursorPosition()
    {
        int caret = EditorTextBox.CaretIndex;
        string text = EditorTextBox.Text;
        if (caret > text.Length)
            caret = text.Length;

        int line = 1;
        int col = 1;
        for (int i = 0; i < caret; i++)
        {
            if (text[i] == '\n')
            {
                line++;
                col = 1;
            }
            else if (text[i] != '\r')
            {
                col++;
            }
        }

        CursorPosLabel.Text = $"Ln {line}, Col {col}  •  Luau";
    }

    private enum ConsoleLevel { Info, Success, Warning, Error }
    private enum ToastKind { Info, Success, Warning, Error }

    private void AppendConsole(string message, ConsoleLevel level)
    {
        string tag = level switch
        {
            ConsoleLevel.Success => "OK",
            ConsoleLevel.Warning => "WARN",
            ConsoleLevel.Error => "ERR",
            _ => "INFO"
        };

        string line = $"[{DateTime.Now:HH:mm:ss}] [{tag}] {message}\n";
        ConsoleOutputBox.AppendText(line);
        ConsoleOutputBox.ScrollToEnd();
    }

    private void ShowToast(string message, ToastKind kind)
    {
        string brushKey = kind switch
        {
            ToastKind.Success => "Theme.SuccessForegroundBrush",
            ToastKind.Warning => "Theme.WarningForegroundBrush",
            ToastKind.Error => "Theme.DangerForegroundBrush",
            _ => "Theme.NeutralForegroundBrush"
        };

        if (TryFindResource(brushKey) is Brush brush)
        {
            ToastDot.Fill = brush;
        }

        ToastText.Text = message;
        ToastBanner.Visibility = Visibility.Visible;

        var dur = TimeSpan.FromMilliseconds(200);
        ToastBanner.BeginAnimation(OpacityProperty, new DoubleAnimation(1.0, dur) { EasingFunction = EaseOutCubic });
        ToastTranslate.BeginAnimation(TranslateTransform.YProperty, new DoubleAnimation(14, 0, dur) { EasingFunction = EaseOutCubic });

        _toastTimer.Stop();
        _toastTimer.Start();
    }

    private void HideToastAnimated()
    {
        var dur = TimeSpan.FromMilliseconds(180);
        var fadeOut = new DoubleAnimation(0.0, dur) { EasingFunction = EaseInCubic };
        fadeOut.Completed += (_, _) =>
        {
            if (ToastBanner.Opacity <= 0.05)
                ToastBanner.Visibility = Visibility.Collapsed;
        };
        ToastBanner.BeginAnimation(OpacityProperty, fadeOut);
        ToastTranslate.BeginAnimation(TranslateTransform.YProperty, new DoubleAnimation(0, 10, dur) { EasingFunction = EaseInCubic });
    }

    private void TitleBar_MouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        if (e.OriginalSource is DependencyObject dep && IsInteractiveChild(dep))
            return;

        if (e.ClickCount == 2)
        {
            ToggleMaximize();
            return;
        }

        if (e.ButtonState != MouseButtonState.Pressed)
            return;

        if (WindowState == WindowState.Maximized)
        {
            var mouseInWindow = e.GetPosition(this);
            double xRatio = ActualWidth > 0 ? mouseInWindow.X / ActualWidth : 0.5;
            var screenPos = PointToScreen(mouseInWindow);

            WindowState = WindowState.Normal;
            Left = screenPos.X - (RestoreBounds.Width * xRatio);
            Top = screenPos.Y - mouseInWindow.Y;
        }

        try
        {
            DragMove();
        }
        catch
        {
        }
    }

    private static bool IsInteractiveChild(DependencyObject dep)
    {
        DependencyObject? current = dep;
        while (current != null)
        {
            if (current is ButtonBase || current is TextBoxBase)
                return true;
            if (current is Border b && b.Name == "TabBorder")
                return true;

            current = current is Visual || current is Visual3D
                ? VisualTreeHelper.GetParent(current)
                : LogicalTreeHelper.GetParent(current);
        }
        return false;
    }

    private void ToggleMaximize()
    {
        WindowState = WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized;
    }

    private void MinimizeBtn_Click(object sender, RoutedEventArgs e) => WindowState = WindowState.Minimized;
    private void MaximizeBtn_Click(object sender, RoutedEventArgs e) => ToggleMaximize();

    private void CloseBtn_Click(object sender, RoutedEventArgs e)
    {
        if (_isClosingAnimated)
            return;

        _isClosingAnimated = true;
        var dur = TimeSpan.FromMilliseconds(130);
        var fade = new DoubleAnimation(1.0, 0.0, dur) { EasingFunction = EaseInCubic };
        fade.Completed += (_, _) => Close();
        RootBorder.BeginAnimation(OpacityProperty, fade);
        WindowScale.BeginAnimation(ScaleTransform.ScaleXProperty, new DoubleAnimation(1.0, 0.975, dur) { EasingFunction = EaseInCubic });
        WindowScale.BeginAnimation(ScaleTransform.ScaleYProperty, new DoubleAnimation(1.0, 0.975, dur) { EasingFunction = EaseInCubic });
    }

    private void SidebarToggleBtn_Click(object sender, RoutedEventArgs e)
    {
        var dur = TimeSpan.FromMilliseconds(200);
        if (_isSidebarVisible)
        {
            double current = SidebarColumn.ActualWidth > 40 ? SidebarColumn.ActualWidth : 210;
            _lastSidebarWidth = current;
            _isSidebarVisible = false;
            SidebarSplitterColumn.Width = new GridLength(0);

            var widthAnim = new GridLengthAnimation
            {
                From = new GridLength(current, GridUnitType.Pixel),
                To = new GridLength(0, GridUnitType.Pixel),
                Duration = dur,
                EasingFunction = EaseOutCubic
            };
            widthAnim.Completed += (_, _) =>
            {
                SidebarColumn.BeginAnimation(ColumnDefinition.WidthProperty, null);
                if (!_isSidebarVisible)
                {
                    SidebarColumn.Width = new GridLength(0, GridUnitType.Pixel);
                    SidebarHost.Visibility = Visibility.Collapsed;
                }
            };
            SidebarColumn.BeginAnimation(ColumnDefinition.WidthProperty, widthAnim);
            SidebarHost.BeginAnimation(OpacityProperty, new DoubleAnimation(1.0, 0.0, dur) { EasingFunction = EaseOutCubic });
            SidebarTranslate.BeginAnimation(TranslateTransform.XProperty, new DoubleAnimation(0, -14, dur) { EasingFunction = EaseOutCubic });
        }
        else
        {
            _isSidebarVisible = true;
            SidebarHost.Visibility = Visibility.Visible;
            SidebarSplitterColumn.Width = new GridLength(4);

            var widthAnim = new GridLengthAnimation
            {
                From = new GridLength(0, GridUnitType.Pixel),
                To = new GridLength(_lastSidebarWidth, GridUnitType.Pixel),
                Duration = dur,
                EasingFunction = EaseOutCubic
            };
            widthAnim.Completed += (_, _) =>
            {
                SidebarColumn.BeginAnimation(ColumnDefinition.WidthProperty, null);
                if (_isSidebarVisible)
                    SidebarColumn.Width = new GridLength(_lastSidebarWidth, GridUnitType.Pixel);
            };
            SidebarColumn.BeginAnimation(ColumnDefinition.WidthProperty, widthAnim);
            SidebarHost.BeginAnimation(OpacityProperty, new DoubleAnimation(0.0, 1.0, dur) { EasingFunction = EaseOutCubic });
            SidebarTranslate.BeginAnimation(TranslateTransform.XProperty, new DoubleAnimation(-14, 0, dur) { EasingFunction = EaseOutCubic });
        }
    }

    private void ConsoleToggleBtn_Click(object sender, RoutedEventArgs e)
    {
        var dur = TimeSpan.FromMilliseconds(200);
        if (_isConsoleVisible)
        {
            double current = ConsoleRow.ActualHeight > 40 ? ConsoleRow.ActualHeight : 135;
            _lastConsoleHeight = current;
            _isConsoleVisible = false;
            ConsoleSplitterRow.Height = new GridLength(0);

            var heightAnim = new GridLengthAnimation
            {
                From = new GridLength(current, GridUnitType.Pixel),
                To = new GridLength(0, GridUnitType.Pixel),
                Duration = dur,
                EasingFunction = EaseOutCubic
            };
            heightAnim.Completed += (_, _) =>
            {
                ConsoleRow.BeginAnimation(RowDefinition.HeightProperty, null);
                if (!_isConsoleVisible)
                {
                    ConsoleRow.Height = new GridLength(0, GridUnitType.Pixel);
                    ConsoleHost.Visibility = Visibility.Collapsed;
                }
            };
            ConsoleRow.BeginAnimation(RowDefinition.HeightProperty, heightAnim);
            ConsoleHost.BeginAnimation(OpacityProperty, new DoubleAnimation(1.0, 0.0, dur) { EasingFunction = EaseOutCubic });
            ConsoleTranslate.BeginAnimation(TranslateTransform.YProperty, new DoubleAnimation(0, 10, dur) { EasingFunction = EaseOutCubic });
        }
        else
        {
            _isConsoleVisible = true;
            ConsoleHost.Visibility = Visibility.Visible;
            ConsoleSplitterRow.Height = new GridLength(4);

            var heightAnim = new GridLengthAnimation
            {
                From = new GridLength(0, GridUnitType.Pixel),
                To = new GridLength(_lastConsoleHeight, GridUnitType.Pixel),
                Duration = dur,
                EasingFunction = EaseOutCubic
            };
            heightAnim.Completed += (_, _) =>
            {
                ConsoleRow.BeginAnimation(RowDefinition.HeightProperty, null);
                if (_isConsoleVisible)
                    ConsoleRow.Height = new GridLength(_lastConsoleHeight, GridUnitType.Pixel);
            };
            ConsoleRow.BeginAnimation(RowDefinition.HeightProperty, heightAnim);
            ConsoleHost.BeginAnimation(OpacityProperty, new DoubleAnimation(0.0, 1.0, dur) { EasingFunction = EaseOutCubic });
            ConsoleTranslate.BeginAnimation(TranslateTransform.YProperty, new DoubleAnimation(10, 0, dur) { EasingFunction = EaseOutCubic });
        }
    }

    private void SidebarPane_Checked(object sender, RoutedEventArgs e)
    {
        if (LocalScriptsPanel == null || ClientsPanel == null)
            return;

        var dur = TimeSpan.FromMilliseconds(180);
        if (LocalPaneRadio.IsChecked == true)
        {
            ClientsPanel.Visibility = Visibility.Collapsed;
            LocalScriptsPanel.Visibility = Visibility.Visible;
            LocalScriptsPanel.BeginAnimation(OpacityProperty, new DoubleAnimation(0, 1, dur) { EasingFunction = EaseOutCubic });
            LocalPanelTranslate.BeginAnimation(TranslateTransform.XProperty, new DoubleAnimation(-10, 0, dur) { EasingFunction = EaseOutCubic });
        }
        else
        {
            LocalScriptsPanel.Visibility = Visibility.Collapsed;
            ClientsPanel.Visibility = Visibility.Visible;
            RefreshClientsList();
            ClientsPanel.BeginAnimation(OpacityProperty, new DoubleAnimation(0, 1, dur) { EasingFunction = EaseOutCubic });
            ClientsPanelTranslate.BeginAnimation(TranslateTransform.XProperty, new DoubleAnimation(10, 0, dur) { EasingFunction = EaseOutCubic });
        }
    }

    private void TabItem_MouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        if (sender is FrameworkElement fe && fe.DataContext is ScriptTab tab)
        {
            SelectTab(tab);
            e.Handled = true;
        }
    }

    private void CloseTabBtn_Click(object sender, RoutedEventArgs e)
    {
        if (sender is FrameworkElement fe && fe.DataContext is ScriptTab tab)
        {
            CloseTab(tab);
            e.Handled = true;
        }
    }

    private void NewTabBtn_Click(object sender, RoutedEventArgs e) => AddNewTab();

    private async void AttachBtn_Click(object sender, RoutedEventArgs e) => await AttachAsync();

    private async void ExecuteBtn_Click(object sender, RoutedEventArgs e) => await ExecuteCurrentScriptAsync();

    private void ClearBtn_Click(object sender, RoutedEventArgs e)
    {
        EditorTextBox.Clear();
        EditorTextBox.Focus();
    }

    private void OpenBtn_Click(object sender, RoutedEventArgs e) => OpenScriptDialog();

    private void SaveBtn_Click(object sender, RoutedEventArgs e) => SaveCurrentTab();

    private void SearchSavedBox_TextChanged(object sender, TextChangedEventArgs e) => ApplyScriptFilter();

    private void RefreshScriptsBtn_Click(object sender, RoutedEventArgs e) => RefreshLocalScripts();

    private void RefreshClientsBtn_Click(object sender, RoutedEventArgs e) => RefreshClientsList();

    private void ScriptsListBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (ScriptsListBox.SelectedItem is ScriptEntry entry)
        {
            OpenFileIntoTab(entry.FullPath);
            ScriptsListBox.SelectedItem = null;
        }
    }

    private void DetachBtn_Click(object sender, RoutedEventArgs e)
    {
        _bridge?.Detach();
        _isAttached = false;
        SetStatusPill("Not Attached", "Theme.NeutralForegroundBrush");
        AttachBtnText.Text = "Attach";
        RefreshClientsList();
        AppendConsole("Detached from Roblox.", ConsoleLevel.Info);
        ShowToast("Detached", ToastKind.Info);
    }

    private void ClearConsoleBtn_Click(object sender, RoutedEventArgs e) => ConsoleOutputBox.Clear();

    private void EditorTextBox_TextChanged(object sender, TextChangedEventArgs e)
    {
        UpdateLineNumbers();
        if (_suppressEditorChange || _activeTab == null)
            return;

        _activeTab.Content = EditorTextBox.Text;
        _activeTab.IsDirty = true;
    }

    private void EditorTextBox_SelectionChanged(object sender, RoutedEventArgs e) => UpdateCursorPosition();

    private void EditorTextBox_ScrollChanged(object sender, ScrollChangedEventArgs e)
    {
        GutterScrollViewer.ScrollToVerticalOffset(e.VerticalOffset);
    }

    private sealed class RelayCommand : ICommand
    {
        private readonly Action _execute;
        public RelayCommand(Action execute) => _execute = execute;
        public event EventHandler? CanExecuteChanged { add { } remove { } }
        public bool CanExecute(object? parameter) => true;
        public void Execute(object? parameter) => _execute();
    }
}
