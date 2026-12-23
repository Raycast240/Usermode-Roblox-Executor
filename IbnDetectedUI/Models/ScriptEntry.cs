namespace IbnDetectedUI.Models;

public sealed class ScriptEntry
{
    public required string Name { get; init; }
    public required string FullPath { get; init; }
    public string Subtitle { get; init; } = string.Empty;
}
