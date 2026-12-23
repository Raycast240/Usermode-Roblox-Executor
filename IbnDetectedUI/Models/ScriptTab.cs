using System.ComponentModel;
using System.IO;
using System.Runtime.CompilerServices;

namespace IbnDetectedUI.Models;

public sealed class ScriptTab : INotifyPropertyChanged
{
    private string _title;
    private string _content;
    private string? _filePath;
    private bool _isDirty;
    private bool _isSelected;

    public ScriptTab(string title, string content = "", string? filePath = null)
    {
        _title = title;
        _content = content;
        _filePath = filePath;
    }

    public string Title
    {
        get => _title;
        set
        {
            if (_title != value)
            {
                _title = value;
                OnPropertyChanged();
                OnPropertyChanged(nameof(DisplayTitle));
            }
        }
    }

    public string Content
    {
        get => _content;
        set
        {
            if (_content != value)
            {
                _content = value;
                OnPropertyChanged();
            }
        }
    }

    public string? FilePath
    {
        get => _filePath;
        set
        {
            if (_filePath != value)
            {
                _filePath = value;
                OnPropertyChanged();
                if (!string.IsNullOrEmpty(value))
                {
                    Title = Path.GetFileName(value);
                }
            }
        }
    }

    public bool IsDirty
    {
        get => _isDirty;
        set
        {
            if (_isDirty != value)
            {
                _isDirty = value;
                OnPropertyChanged();
                OnPropertyChanged(nameof(DisplayTitle));
            }
        }
    }

    public bool IsSelected
    {
        get => _isSelected;
        set
        {
            if (_isSelected != value)
            {
                _isSelected = value;
                OnPropertyChanged();
            }
        }
    }

    public string DisplayTitle => IsDirty ? $"{Title} *" : Title;

    public event PropertyChangedEventHandler? PropertyChanged;

    private void OnPropertyChanged([CallerMemberName] string? propertyName = null)
    {
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
    }
}
