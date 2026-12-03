local ValmSV = loadstring(game:HttpGet("https://raw.githubusercontent.com/ValmAPI/ValM/main/SSS%20Reconstruction/ValmSV"))()
local DirectDecompile = decompile
local OutputLines = {}
local function AddOutput(Message)
    OutputLines[#OutputLines + 1] = tostring(Message)
    if OnOutput then
        OnOutput(table.concat(OutputLines, "\n"))
    end
end
local function SetStatus(Message)
    if OnStatus then
        OnStatus(tostring(Message))
    end
end
task.spawn(function()
    local Result, ErrorMessage = ValmSV.Run({
        Game = game,
        Decompile = DirectDecompile,
        OnOutput = AddOutput,
        OnStatus = SetStatus,
        MaxVisitedObjects = 85000,
        MaxScriptObjects = 1800,
        YieldEvery = 250
    })
    if not Result then
        SetStatus("Failed · " .. tostring(ErrorMessage))
    end
end)