# Valm Decompiler

Documentation for the Valm Decompiler integration included with **Valm Dex v3.6.236**.

Valm Decompiler is a Luau bytecode inspection, disassembly, and source reconstruction module. It reconstructs readable Luau from bytecode that the current executor can access. It is designed to work as part of Valm Dex or as a separately loaded module.

> **Important:** Valm Decompiler works with bytecode. It does not bypass Roblox script permissions. A script whose bytecode is not exposed to the executor cannot be decompiled by this module.

## Version

- Valm Dex documentation target: **3.6.236**
- Standalone module version currently reported by the source: **0.3.0-beta.24**

## Features

- Native Luau bytecode parsing and source reconstruction.
- Disassembly for inspecting prototypes and instructions.
- Prototype inspection, including instruction, constant, child-prototype, parameter, and upvalue counts.
- Nested function and closure reconstruction.
- Register scope recovery and readable variable naming.
- PascalCase-style identifiers by default.
- Optional Bytefall fallback integration.
- Synchronous and asynchronous decompilation.
- Per-instance result caching with a manual cache-clear function.
- Safety limits for large or malformed bytecode.

## Requirements

To load the standalone module, your environment must provide:

- A Luau executor that supports **loadstring**.
- HTTP access through **game:HttpGet**, or another way to obtain the module source.
- A bytecode function such as **getscriptbytecode** or **dumpstring**.

The module automatically looks for getscriptbytecode and then dumpstring. If your executor uses a different bytecode function, register it with SetBytecodeProvider.

The standalone module does not create a user interface. The Decompiler tab and its controls are provided by the Valm Dex host integration.

## Installation

### Use it through Valm Dex

1. Use **Valm Dex v3.6.236**.
2. Open the Explorer and select a script instance that your executor can access.
3. Open the Decompiler tab.
4. Run the decompilation action and review the generated source.
5. Use the available Decompiler actions to copy, save, or inspect the result.

The host integration manages bytecode-provider selection and its configured fallback chain.

### Load the standalone module

Run this in an executor that supports HTTP requests and loadstring:

~~~lua
local Url = "https://raw.githubusercontent.com/smokeangeloss-png/Valm/main/ValmX/ValmDecompiler"
local ModuleSource = game:HttpGet(Url)
local ModuleLoader = loadstring(ModuleSource)
assert(type(ModuleLoader) == "function", "Failed to compile Valm Decompiler")
local ValmDecompiler = ModuleLoader()
~~~

The module source is available at [ValmX/ValmDecompiler](https://github.com/smokeangeloss-png/Valm/blob/main/ValmX/ValmDecompiler).

## Basic usage

Pass a Script, LocalScript, or ModuleScript instance that the executor can access:

~~~lua
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
local Target = PlayerScripts and PlayerScripts:FindFirstChild("RbxCharacterSounds")

if Target then
    local DecompiledSource, ErrorMessage = ValmDecompiler.Decompile(Target)

    if DecompiledSource then
        print(DecompiledSource)
    else
        warn(ErrorMessage)
    end
end
~~~

You can also pass a bytecode string directly. A string passed to Decompile, Inspect, or Disassemble is treated as bytecode, not as ordinary Luau source code.

## API

### Decompile(Source, Options)

Reconstructs source from a script instance or a bytecode string.

Returns the reconstructed source when successful, or nil and an error message when capture or reconstruction fails.

~~~lua
local DecompiledSource, ErrorMessage = ValmDecompiler.Decompile(Target)

if DecompiledSource then
    print(DecompiledSource)
else
    warn(ErrorMessage)
end
~~~

Supported options:

| Option | Default | Description |
| --- | --- | --- |
| PascalCase | true | Uses readable PascalCase-style names for reconstructed identifiers. Set to false to disable this naming pass. |
| SkipBytefallFallback | false | Skips the module's local fallback attempt. Primarily used when the host manages its own fallback chain. |

Example without the PascalCase naming pass:

~~~lua
local DecompiledSource, ErrorMessage = ValmDecompiler.Decompile(Target, {
    PascalCase = false
})
~~~

### Inspect(Source)

Parses the bytecode and returns metadata about the chunk and its prototypes.

The result includes BytecodeVersion, TypeVersion, PrototypeCount, InstructionCount, OpcodeMultiplier, OpcodeEncoding, MainPrototype, and Prototypes.

Each prototype summary includes its index, debug name, instruction count, constant count, child count, parameter count, and upvalue count.

~~~lua
local Information, ErrorMessage = ValmDecompiler.Inspect(Target)

if Information then
    print("Bytecode version:", Information.BytecodeVersion)
    print("Prototypes:", Information.PrototypeCount)
    print("Instructions:", Information.InstructionCount)
else
    warn(ErrorMessage)
end
~~~

### Disassemble(Source, ProtoIndex)

Returns a readable bytecode instruction listing with chunk metadata and instruction operands.

- Omit ProtoIndex to disassemble every prototype.
- Pass a zero-based prototype index to disassemble only that prototype.

~~~lua
local Disassembly, ErrorMessage = ValmDecompiler.Disassemble(Target)

if Disassembly then
    print(Disassembly)
else
    warn(ErrorMessage)
end
~~~

### DecompileAsync(Source, Options, Callback)

Starts decompilation in a spawned task.

The callback receives DecompiledSource and ErrorMessage. The function returns true when the task starts, or false and an error message when asynchronous execution is unavailable or the callback is invalid.

~~~lua
local Started, StartError = ValmDecompiler.DecompileAsync(Target, nil, function(DecompiledSource, ErrorMessage)
    if DecompiledSource then
        print(DecompiledSource)
    else
        warn(ErrorMessage)
    end
end)

if not Started then
    warn(StartError)
end
~~~

### Other functions

| Function | Purpose |
| --- | --- |
| SetBytecodeProvider(Callback) | Registers a function that returns bytecode for the supplied script instance. Pass nil to restore the default provider lookup. |
| SetBytefallFallback(Callback) | Registers or clears a fallback decompiler callback. |
| GetBytefallFallback() | Returns the currently configured or detected fallback function, if available. |
| GetStatus() | Returns module version, supported bytecode range, limits, encoding information, and fallback status. |
| ClearCache() | Clears cached decompilation results. |

A custom bytecode provider must return a bytecode string or raise an error. A Bytefall fallback callback receives Source, Bytecode, and Options. It should return a non-empty source string when it succeeds.

## Output and naming

Valm Decompiler tries to make reconstructed output easier to read by:

- Replacing synthetic register names with inferred names when their purpose can be identified.
- Applying PascalCase-style names by default.
- Moving local declarations closer to their first safe use.
- Adding spacing between reconstructed sections.
- Reconstructing supported control flow and nested functions.

The original source's exact local variable names, formatting, comments, and layout are not guaranteed to be recoverable from bytecode. When debug information is missing, some names must be inferred. Naming and formatting are best-effort reconstruction features, not a restoration of the original source file.

## Script access and limitations

Decompilation depends on bytecode access provided by the executor.

- LocalScripts and ModuleScripts can be decompiled when the executor exposes their bytecode.
- Normal Script instances can be attempted by the Valm Dex integration, but success depends on whether the executor can retrieve their bytecode.
- Client-side access does not grant access to server-only script contents.
- Protected or unavailable scripts may return a bytecode-capture error.
- Unsupported opcodes or complex bytecode patterns may require the configured Bytefall fallback.
- Roblox and Luau bytecode changes can affect compatibility.

The current module accepts bytecode versions **3 through 14**. It applies safety limits, including an 8 MiB bytecode limit, 250,000 instructions, 8,192 prototypes, 100,000 output lines, and a 12 MiB reconstructed-output limit.

A failed native reconstruction does not necessarily mean the target is invalid. It can mean the bytecode is inaccessible, the bytecode version is unsupported, or the native reconstruction does not yet handle a particular instruction pattern.

## Troubleshooting

| Message or symptom | What to check |
| --- | --- |
| This executor does not expose getscriptbytecode or dumpstring | Use an executor with a supported bytecode function or register a custom provider. |
| Bytecode capture failed | Confirm the target is a script instance and that the executor can access its bytecode. |
| Unsupported bytecode version | The bytecode version is outside the module's supported range. |
| Native reconstruction failed | Check the error details. The pattern may require a supported fallback or a future reconstruction improvement. |
| Output contains synthetic names | Debug names may be missing from bytecode, so names have to be inferred. |
| Fallback is not connected | Register a Bytefall callback or use the fallback chain provided by the Valm Dex host. |

## Credits and redistribution

Valm Decompiler is part of the Valm project. Retain the project name and attribution when redistributing the module or documentation. Check the repository's license and permissions before redistributing modified copies.


## Organized module distribution

`Modules/ValmDecompiler.lua` is the canonical readable source. `Modules/ValmDecompiler.min.lua` is the generated compressed build from that source and is retained as a distribution artifact. The legacy `ValmX/ValmDecompiler` URL is now a small compatibility loader that fetches the canonical source instead of storing a second full copy.

The standalone `ValmSV` reconstruction module and its host integration live only in `SSS Reconstruction/`. The old paths under `ValmX/Modules/` remain as small compatibility loaders, but the full source is maintained only in `SSS Reconstruction/`.

- `Modules/ValmDecompiler.lua` — canonical readable source.
- `Modules/ValmDecompiler.min.lua` — generated compressed build.
- `../SSS Reconstruction/ValmSV` — standalone server-script reconstruction module.
- `../SSS Reconstruction/Integration.lua` — host integration adapter.

SSS reconstruction only works when the active runtime exposes the relevant script instances and its direct executor `decompile()` function returns source. It does not bypass server/client permissions or modify the authoritative server.