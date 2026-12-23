# IbnDetected

User-mode Luau runner for Windows. Runs entirely from user mode — no kernel driver, no DLL injection, no persistent hooks.

## Architecture

```mermaid
flowchart TD
    A["IbnDetectedUI<br/>WPF (.NET 10) Editor"]
    B["IbnDetected_core.dll<br/>C ABI Bridge"]
    C["IbnDetected.exe<br/>CLI Runner"]
    D["attachment_t<br/>DataModel & Instance Traversal"]
    E["executor_t<br/>Luau Compiler · Zstd · Bytecode Swap"]
    F["memory_t<br/>Process Memory R/W"]

    A --> B
    B --> D
    C --> D
    D --> F
    D --> E
    E --> F
```

## How it works

The WPF frontend (`IbnDetectedUI`) P/Invokes into `IbnDetected_core.dll` (`ibn_attach`, `ibn_refresh`, `ibn_execute`, `ibn_detach`), or you can run `IbnDetected.exe` directly to execute `main.luau` from the same directory.

1. `memory_t` opens `RobloxPlayerBeta.exe` and locates its module base.
2. `attachment_t` walks the `DataModel` pointer and `Instance` hierarchy using the offsets in `IbnDetected/src/update/offsets.h`.
3. `executor_t` prepends the embedded environment script (`src/env/init.luau`, providing `getgenv` and `identifyexecutor`), compiles the Luau source via `vendor/luau`, wraps it in an `RSB1` Zstd-compressed container, and XOR-scrambles it with `XXH32`.
4. The compiled payload is written to remote memory and swapped into `CollisionMatchers2D`'s `Jest` `ModuleScript` bytecode container while `PlayerListManager`'s self pointer is temporarily redirected, triggered via Escape, and restored immediately after via `bytecode_guard_t`.

## Requirements

- Windows x64
- Visual Studio 2022/2026 (`v145` toolset, C++20, MASM)
- .NET 10 SDK (for `IbnDetectedUI`)
- Up-to-date offsets in `IbnDetected/src/update/offsets.h` for your target build

## Building

Open `IbnDetected.sln` and build `Release | x64` to produce `IbnDetected.exe` and `IbnDetected_core.dll` in `x64/Release/`.

Then build the WPF UI:

```powershell
dotnet build IbnDetectedUI\IbnDetectedUI.csproj -c Release
```

Both outputs land in `x64/Release/` alongside `main.luau` and `scripts/ibndetected_menu.luau`.
