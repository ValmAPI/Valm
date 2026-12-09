# Valm Modules

This folder contains the standalone Valm Decompiler distribution.

## Files

- `ValmDecompiler.lua`: canonical readable source.
- `ValmDecompiler.min.lua`: generated compressed build of the readable source. Regenerate it from `ValmDecompiler.lua`; do not edit it independently.
- `manifest.json`: module distribution metadata.

The legacy `ValmX/ValmDecompiler` path remains available as a compatibility loader. It fetches and returns the canonical module from this folder, so the full implementation is stored only once.

The SSS reconstruction source and integration example are maintained in the repository's `SSS Reconstruction/` folder. The old paths in this folder remain as small compatibility loaders that fetch those canonical files.

## Loading

Readable source:

~~~lua
local ValmDecompiler = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/Valm/main/ValmX/Modules/ValmDecompiler.lua"))()
~~~

Compressed distribution build:

~~~lua
local ValmDecompiler = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/Valm/main/ValmX/Modules/ValmDecompiler.min.lua"))()
~~~

Legacy compatibility path:

~~~lua
local ValmDecompiler = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/Valm/main/ValmX/ValmDecompiler"))()
~~~

SSS reconstruction:

~~~lua
local ValmSV = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/Valm/main/SSS%20Reconstruction/ValmSV"))()
local Result, ErrorMessage = ValmSV.Run({
    Game = game,
    Decompile = decompile,
    OnOutput = function(Message)
        print(Message)
    end
})
~~~

The SSS module only works with instances and source exposed to the current runtime. It does not grant server-side source access.