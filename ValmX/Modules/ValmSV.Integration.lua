local ModuleSource = game:HttpGet("https://raw.githubusercontent.com/ValmAPI/Valm/main/SSS%20Reconstruction/Integration.lua")
local ModuleLoader, LoadError = loadstring(ModuleSource)
if type(ModuleLoader) ~= "function" then
    error(tostring(LoadError or "Failed to load the canonical Valm SSS module"), 0)
end
return ModuleLoader()