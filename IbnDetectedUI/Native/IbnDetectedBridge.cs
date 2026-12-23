using System;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;

namespace IbnDetectedUI.Native;

public sealed class IbnDetectedBridge : IDisposable
{
    private const string DllName = "IbnDetected_core.dll";

    static IbnDetectedBridge()
    {
        NativeLibrary.SetDllImportResolver(typeof(IbnDetectedBridge).Assembly, ResolveNativeLibrary);
    }

    private static IntPtr ResolveNativeLibrary(string libraryName, Assembly assembly, DllImportSearchPath? searchPath)
    {
        if (!string.Equals(libraryName, DllName, StringComparison.OrdinalIgnoreCase))
            return IntPtr.Zero;

        string[] candidates =
        [
            Path.Combine(AppContext.BaseDirectory, DllName),
            Path.Combine(Environment.CurrentDirectory, DllName),
            Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "x64", "Release", DllName)),
            Path.GetFullPath(Path.Combine(Environment.CurrentDirectory, "x64", "Release", DllName))
        ];

        foreach (string path in candidates)
        {
            if (File.Exists(path) && NativeLibrary.TryLoad(path, out IntPtr handle))
                return handle;
        }

        return IntPtr.Zero;
    }

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr ibn_create();

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern void ibn_destroy(IntPtr ctx);

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern int ibn_attach(
        IntPtr ctx,
        [MarshalAs(UnmanagedType.LPUTF8Str)] string processName,
        byte[] errorBuf,
        int errorBufLen);

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern int ibn_refresh(IntPtr ctx, byte[] errorBuf, int errorBufLen);

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern void ibn_detach(IntPtr ctx);

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern int ibn_execute(
        IntPtr ctx,
        [MarshalAs(UnmanagedType.LPUTF8Str)] string source,
        byte[] errorBuf,
        int errorBufLen);

    [DllImport(DllName, CallingConvention = CallingConvention.Cdecl)]
    private static extern uint ibn_get_process_id(IntPtr ctx);

    private IntPtr _ctx;
    private bool _disposed;

    public IbnDetectedBridge()
    {
        _ctx = ibn_create();
        if (_ctx == IntPtr.Zero)
        {
            throw new InvalidOperationException("Failed to initialize IbnDetected native context.");
        }
    }

    public bool Attach(string processName, out string error)
    {
        ThrowIfDisposed();
        var buf = new byte[2048];
        int ok = ibn_attach(_ctx, processName, buf, buf.Length);
        error = ReadUtf8(buf);
        return ok != 0;
    }

    public bool Refresh(out string error)
    {
        ThrowIfDisposed();
        var buf = new byte[2048];
        int ok = ibn_refresh(_ctx, buf, buf.Length);
        error = ReadUtf8(buf);
        return ok != 0;
    }

    public void Detach()
    {
        if (_disposed || _ctx == IntPtr.Zero)
            return;
        ibn_detach(_ctx);
    }

    public bool Execute(string source, out string error)
    {
        ThrowIfDisposed();
        var buf = new byte[4096];
        int ok = ibn_execute(_ctx, source ?? string.Empty, buf, buf.Length);
        error = ReadUtf8(buf);
        return ok != 0;
    }

    public uint GetProcessId()
    {
        if (_disposed || _ctx == IntPtr.Zero)
            return 0;
        return ibn_get_process_id(_ctx);
    }

    private static string ReadUtf8(byte[] buffer)
    {
        int len = Array.IndexOf(buffer, (byte)0);
        if (len < 0) len = buffer.Length;
        return len == 0 ? string.Empty : Encoding.UTF8.GetString(buffer, 0, len);
    }

    private void ThrowIfDisposed()
    {
        ObjectDisposedException.ThrowIf(_disposed, this);
    }

    public void Dispose()
    {
        if (_disposed)
            return;
        _disposed = true;
        if (_ctx != IntPtr.Zero)
        {
            ibn_destroy(_ctx);
            _ctx = IntPtr.Zero;
        }
    }
}
