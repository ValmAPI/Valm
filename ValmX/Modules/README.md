# Valm Modules

This folder contains the standalone decompiler and reconstruction modules.

## Files

- `ValmDecompiler.lua`: readable copy of the current standalone Valm Decompiler source.
- `ValmDecompiler.min.lua`: whitespace/comment-minified build of the same source. Its executable token stream is checked against the readable source during packaging.
- `ValmSV.lua`: standalone SSS reconstruction module.
- `ValmSV.Integration.lua`: example host integration.

The original `ValmX/ValmDecompiler` path remains in place for existing integrations. The new folder is an organized distribution copy.

## Loading

Readable:

~~~lua
local ValmDecompiler = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/ValM/main/ValmX/Modules/ValmDecompiler.lua"))()
~~~

Compressed:

~~~lua
local ValmDecompiler = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/ValM/main/ValmX/Modules/ValmDecompiler.min.lua"))()
~~~

SSS reconstruction:

~~~lua
local ValmSV = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/ValM/main/SSS%20Reconstruction/ValmSV"))()
local Result, ErrorMessage = ValmSV.Run({
    Game = game,
    Decompile = decompile,
    OnOutput = function(Message)
        print(Message)
    end
})
~~~

The SSS module only works with instances and source exposed to the current runtime. It does not grant server-side source access.