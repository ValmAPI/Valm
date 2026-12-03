return function(Api, Status, Results)
    local Busy = false
    local OutputLines = {}
    local function PutStatus(Value)
        if Status and type(Status.SetValue) == "function" then
            pcall(Status.SetValue, Status, "Status: " .. tostring(Value))
        end
    end
    local function PutResults()
        if Results and type(Results.SetValue) == "function" then
            pcall(Results.SetValue, Results, table.concat(OutputLines, "\n"))
        end
    end
    local function AddOutput(Value)
        OutputLines[#OutputLines + 1] = tostring(Value)
        while #OutputLines > 220 do
            table.remove(OutputLines, 1)
        end
        PutResults()
    end
    local function GetCompiler()
        if type(loadstring) == "function" then
            return loadstring
        end
        if type(getgenv) == "function" then
            local Success, Environment = pcall(getgenv)
            if Success and type(Environment) == "table" and type(Environment.loadstring) == "function" then
                return Environment.loadstring
            end
        end
        return nil
    end
    local function GetDirectDecompile()
        if type(decompile) == "function" then
            return decompile
        end
        if type(getgenv) == "function" then
            local Success, Environment = pcall(getgenv)
            if Success and type(Environment) == "table" and type(Environment.decompile) == "function" then
                return Environment.decompile
            end
        end
        return nil
    end
    local function Notify(Message)
        if Api and type(Api.Notify) == "function" then
            pcall(Api.Notify, Api, tostring(Message), 4)
        end
    end
    local function Start()
        if Busy then
            return false, "A reconstruction scan is already running"
        end
        Busy = true
        OutputLines = {}
        PutStatus("Loading ValmSV")
        local Success, ErrorMessage = pcall(function()
            local Compiler = GetCompiler()
            if type(Compiler) ~= "function" then
                error("loadstring is unavailable")
            end
            local ModuleSource = game:HttpGet("https://raw.githubusercontent.com/ValmAPI/ValM/main/SSS%20Reconstruction/ValmSV")
            local ModuleChunk, CompileError = Compiler(ModuleSource)
            if type(ModuleChunk) ~= "function" then
                error("ValmSV compilation failed: " .. tostring(CompileError))
            end
            local ValmSV = ModuleChunk()
            if type(ValmSV) ~= "table" or type(ValmSV.RunAsync) ~= "function" then
                error("ValmSV did not return the expected module API")
            end
            local DirectDecompile = GetDirectDecompile()
            if type(DirectDecompile) ~= "function" then
                error("The executor direct decompile() function is unavailable")
            end
            local Started, StartError = ValmSV.RunAsync({
                Game = game,
                Decompile = DirectDecompile,
                OnOutput = AddOutput,
                OnStatus = PutStatus,
                MaxVisitedObjects = 85000,
                MaxScriptObjects = 1800,
                YieldEvery = 250,
                MaxOutputLines = 220
            }, function(Completed, Result, Failure)
                Busy = false
                if Completed then
                    PutStatus("Complete")
                    Notify("SSS reconstruction complete")
                else
                    local Message = tostring(Failure or Result or "Unknown reconstruction error")
                    PutStatus("Failed")
                    AddOutput("SSS reconstruction failed: " .. Message)
                    Notify("SSS reconstruction failed")
                end
            end)
            if not Started then
                error(StartError or "ValmSV could not start")
            end
        end)
        if not Success then
            Busy = false
            PutStatus("Failed")
            AddOutput(tostring(ErrorMessage))
            Notify("SSS reconstruction failed")
            return false, ErrorMessage
        end
        return true
    end
    return {
        Start = Start,
        IsBusy = function()
            return Busy
        end
    }
end