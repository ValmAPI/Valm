# Valm Server Script Reconstruction

`ValmSV` is the standalone extraction of Valm Dex's existing SSS reconstruction workflow.

## Files

- `ValmSV`: standalone Luau module. Returns an API table with `Run`, `RunAsync`, and `GetStatus`.
- `Integration.lua`: small host-integration example.

## Behavior

- Scans runtime-exposed script instances in ServerScriptService, ServerStorage, ReplicatedStorage, Workspace, ReplicatedFirst, StarterPlayer, StarterGui, StarterPack, Lighting, SoundService, TextChatService, Chat, Teams, and Players.
- Uses the executor's direct `decompile()` function only.
- Preserves the source instance's exact Script, LocalScript, or ModuleScript class.
- Copies ServerStorage descendants into `ServerStorage.VD Reconst`.
- Copies ServerScriptService descendants into `ServerScriptService.VD Reconst`.
- Copies other discovered hierarchies beneath `ServerScriptService.VD Reconst` while retaining the original service path.
- Disables reconstructed Script and LocalScript instances before source assignment and keeps them disabled.
- Creates no empty scripts or placeholder source when decompilation fails.
- Marks generated folders and instances as local Valm reconstruction objects.
- Does not delete unrelated objects or overwrite a non-Valm object at a target path.
- Reports static ServerStorage and ServerScriptService references found in recovered source.

## API

`ValmSV.Run(Context)` runs synchronously and returns a result table or `nil, ErrorMessage`.

Context fields:

| Field | Purpose |
| --- | --- |
| `Game` | Game object; defaults to `game`. |
| `Instance` | Instance factory; defaults to `Instance`. |
| `Decompile` | Required direct executor decompile callback. |
| `Roots` | Optional array of service names to scan. |
| `OnOutput` | Receives each output line. |
| `OnStatus` | Receives status updates. |
| `OnProgress` | Receives index, total, decompiled count, reconstructed count, elapsed time. |
| `Wait` | Optional yield callback. |
| `MaxVisitedObjects` | Defaults to 85,000. |
| `MaxScriptObjects` | Defaults to 1,800. |
| `YieldEvery` | Defaults to 250 visited objects. |

`ValmSV.RunAsync(Context, Callback)` starts `Run` through `task.spawn`.

## Access limitation

This module does not bypass Roblox server/client permissions. ServerScriptService and ServerStorage source is recoverable only when the active runtime exposes the relevant instances and its direct executor `decompile()` callback returns the source. A client executor commonly cannot access authoritative server-only source. Created `VD Reconst` objects are local copies and do not modify the live server.

## Provenance

The implementation follows the direct-decompile-only reconstruction workflow previously used in Valm Dex 3.6.193, with its UI dependencies separated into a context API. The original class, hierarchy, no-placeholder, disabled-script, and local-copy behaviors are retained.