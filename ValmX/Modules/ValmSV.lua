local ValmSV = {}
ValmSV.Version = "1.0.0"
ValmSV.Name = "Valm Server Script Reconstruction"
local DefaultRoots = {
    "ServerScriptService",
    "ServerStorage",
    "ReplicatedStorage",
    "Workspace",
    "ReplicatedFirst",
    "StarterPlayer",
    "StarterGui",
    "StarterPack",
    "Lighting",
    "SoundService",
    "TextChatService",
    "Chat",
    "Teams",
    "Players"
}
local ScriptClasses = {
    Script = true,
    LocalScript = true,
    ModuleScript = true
}
local InvalidMarkers = {
    "decompilation failed",
    "failed to decompile",
    "unable to decompile",
    "decompile error",
    "getscriptbytecode is not supported",
    "request failed:",
    "returned empty",
    "returned an invalid response",
    "<!doctype html",
    "<html",
    "stack traceback:"
}
local function SafeCall(Callback, ...)
    if type(Callback) ~= "function" then
        return false, "callback unavailable"
    end
    return pcall(Callback, ...)
end
local function IsValidSource(Source)
    if type(Source) ~= "string" or Source:match("^%s*$") then
        return false
    end
    local Header = string.lower(Source:gsub("^%s+", ""):sub(1, 1024))
    for _, Marker in ipairs(InvalidMarkers) do
        if Header:find(Marker, 1, true) then
            return false
        end
    end
    return true
end
local function GetClassName(Object)
    local Success, ClassName = pcall(function()
        return Object.ClassName
    end)
    if Success and ScriptClasses[ClassName] then
        return ClassName
    end
    for ClassName in pairs(ScriptClasses) do
        local MatchSuccess, IsMatch = pcall(function()
            return Object:IsA(ClassName)
        end)
        if MatchSuccess and IsMatch then
            return ClassName
        end
    end
    return nil
end
local function GetPath(Object)
    local Success, Path = pcall(function()
        return Object:GetFullName()
    end)
    if Success and type(Path) == "string" then
        return Path
    end
    local Name = "Unknown"
    pcall(function()
        Name = Object.Name
    end)
    return tostring(Name)
end
local function GetPathSegments(Object, Game)
    local Segments = {}
    local Current = Object
    local Steps = 0
    while Current and Current ~= Game and Steps < 128 do
        local Name
        local Parent
        local Success = pcall(function()
            Name = Current.Name
            Parent = Current.Parent
        end)
        if not Success then
            break
        end
        if Name ~= nil then
            table.insert(Segments, 1, tostring(Name))
        end
        Current = Parent
        Steps += 1
    end
    return Segments
end
local function GetServerRoot(Object, Game)
    local Current = Object
    local Steps = 0
    while Current and Current ~= Game and Steps < 128 do
        local Parent
        local Name
        local Success = pcall(function()
            Parent = Current.Parent
            Name = Current.Name
        end)
        if not Success then
            return nil
        end
        if Parent == Game and (Name == "ServerScriptService" or Name == "ServerStorage") then
            return Name
        end
        Current = Parent
        Steps += 1
    end
    return nil
end
local function GetService(Game, Name)
    local Success, Service = pcall(function()
        return Game:GetService(Name)
    end)
    if Success then
        return Service
    end
    return nil
end
local function Emit(Context, Message)
    if type(Context.OnOutput) == "function" then
        pcall(Context.OnOutput, tostring(Message))
    end
end
local function SetStatus(Context, Message)
    if type(Context.OnStatus) == "function" then
        pcall(Context.OnStatus, tostring(Message))
    end
end
local function Yield(Context)
    if type(Context.Wait) == "function" then
        pcall(Context.Wait)
    elseif type(task) == "table" and type(task.wait) == "function" then
        pcall(task.wait, 0.01)
    end
end
local function SetAttribute(Object, Name, Value)
    pcall(function()
        Object:SetAttribute(Name, Value)
    end)
end
local function GetAttribute(Object, Name)
    local Success, Value = pcall(function()
        return Object:GetAttribute(Name)
    end)
    return Success and Value or nil
end
local function GetChildren(Object)
    local Success, Children = pcall(function()
        return Object:GetChildren()
    end)
    if Success and type(Children) == "table" then
        return Children
    end
    return {}
end
local function GetOrCreateRoot(Context, Game, InstanceApi, RootName, RootCache)
    local Cached = RootCache[RootName]
    if Cached then
        local Parent
        pcall(function()
            Parent = Cached.Parent
        end)
        if Parent then
            return Cached
        end
    end
    local ServiceRoot = GetService(Game, RootName)
    if not ServiceRoot then
        return nil, RootName .. " is unavailable to this runtime"
    end
    local Root
    local FindSuccess, FindError = pcall(function()
        Root = ServiceRoot:FindFirstChild("VD Reconst")
    end)
    if not FindSuccess then
        return nil, "Cannot inspect " .. RootName .. ": " .. tostring(FindError)
    end
    if Root then
        local Owned = GetAttribute(Root, "ValmReconstructionRoot") == true
        local IsFolder = false
        pcall(function()
            IsFolder = Root:IsA("Folder")
        end)
        if not Owned or not IsFolder then
            return nil, "VD Reconst already exists in " .. RootName .. " and is not an owned reconstruction folder"
        end
    else
        local CreateSuccess, CreateError = pcall(function()
            Root = InstanceApi.new("Folder")
            Root.Name = "VD Reconst"
            Root:SetAttribute("ValmReconstructionRoot", true)
            Root:SetAttribute("ValmLocalOnly", true)
            Root.Parent = ServiceRoot
        end)
        if not CreateSuccess or not Root then
            return nil, "Cannot create VD Reconst in " .. RootName .. ": " .. tostring(CreateError)
        end
        local Parent
        pcall(function()
            Parent = Root.Parent
        end)
        if Parent ~= ServiceRoot then
            pcall(function()
                Root:Destroy()
            end)
            return nil, "The runtime rejected VD Reconst parenting in " .. RootName
        end
    end
    RootCache[RootName] = Root
    return Root
end
local function GetOrCreateFolder(Context, InstanceApi, Parent, Name)
    local Existing
    local FindSuccess, FindError = pcall(function()
        Existing = Parent:FindFirstChild(Name)
    end)
    if not FindSuccess then
        return nil, "Cannot inspect hierarchy component " .. tostring(Name) .. ": " .. tostring(FindError)
    end
    if Existing then
        local IsFolder = false
        pcall(function()
            IsFolder = Existing:IsA("Folder")
        end)
        if IsFolder then
            return Existing
        end
        if GetAttribute(Existing, "ValmReconstructed") == true then
            pcall(function()
                Existing:Destroy()
            end)
        else
            return nil, "Hierarchy collision at " .. tostring(Name)
        end
    end
    local Folder
    local CreateSuccess, CreateError = pcall(function()
        Folder = InstanceApi.new("Folder")
        Folder.Name = Name
        Folder:SetAttribute("ValmReconstructed", true)
        Folder:SetAttribute("ValmLocalOnly", true)
        Folder.Parent = Parent
    end)
    if not CreateSuccess or not Folder then
        return nil, "Cannot create hierarchy folder " .. tostring(Name) .. ": " .. tostring(CreateError)
    end
    return Folder
end
local function CreateReconstruction(Context, Game, InstanceApi, Object, Source, RootCache, SeenPaths)
    local ScriptPath = GetPath(Object)
    if SeenPaths[ScriptPath] then
        return true, "already reconstructed"
    end
    if not IsValidSource(Source) then
        return false, "Recovered source is unavailable; no placeholder was created"
    end
    local Segments = GetPathSegments(Object, Game)
    if #Segments == 0 then
        return false, "Could not determine the original script path"
    end
    local SourceRootName = Segments[1]
    local DestinationRootName = SourceRootName == "ServerStorage" and "ServerStorage" or "ServerScriptService"
    if SourceRootName == "ServerStorage" or SourceRootName == "ServerScriptService" then
        table.remove(Segments, 1)
    end
    if #Segments == 0 then
        return false, "Could not determine the script name"
    end
    local Root, RootError = GetOrCreateRoot(Context, Game, InstanceApi, DestinationRootName, RootCache)
    if not Root then
        return false, RootError
    end
    local ClassName = GetClassName(Object)
    if not ClassName then
        return false, "Unsupported script class"
    end
    local Parent = Root
    for Index = 1, #Segments - 1 do
        local NextParent, FolderError = GetOrCreateFolder(Context, InstanceApi, Parent, Segments[Index])
        if not NextParent then
            return false, FolderError
        end
        Parent = NextParent
    end
    local Existing
    local ExistingSuccess, ExistingError = pcall(function()
        Existing = Parent:FindFirstChild(tostring(Segments[#Segments]))
    end)
    if not ExistingSuccess then
        return false, "Cannot inspect reconstructed target: " .. tostring(ExistingError)
    end
    if Existing and GetAttribute(Existing, "ValmReconstructed") ~= true then
        return false, "A non-Valm object already occupies this hierarchy path"
    end
    local Reconstructed
    local SourceSet = false
    local CreateSuccess, CreateError = pcall(function()
        Reconstructed = InstanceApi.new(ClassName)
        Reconstructed.Name = tostring(Segments[#Segments])
        if ClassName == "Script" or ClassName == "LocalScript" then
            Reconstructed.Disabled = true
            if Reconstructed.Disabled ~= true then
                error("Could not disable the reconstructed script before source assignment")
            end
        end
        Reconstructed.Source = Source
        SourceSet = Reconstructed.Source == Source
        if not SourceSet then
            error("The executor did not accept the recovered source")
        end
        Reconstructed:SetAttribute("ValmReconstructed", true)
        Reconstructed:SetAttribute("ValmLocalOnly", true)
        Reconstructed:SetAttribute("ValmSourceRecovered", true)
        Reconstructed:SetAttribute("ValmOriginalPath", ScriptPath)
        Reconstructed:SetAttribute("ValmOriginalClass", ClassName)
    end)
    if not CreateSuccess or not Reconstructed or not SourceSet then
        if Reconstructed then
            pcall(function()
                Reconstructed:Destroy()
            end)
        end
        return false, tostring(CreateError or "Could not create a source-backed reconstruction")
    end
    if Existing then
        local DestroySuccess, DestroyError = pcall(function()
            Existing:Destroy()
        end)
        if not DestroySuccess then
            pcall(function()
                Reconstructed:Destroy()
            end)
            return false, "Could not replace the previous Valm reconstruction: " .. tostring(DestroyError)
        end
    end
    local ParentSuccess, ParentError = pcall(function()
        Reconstructed.Parent = Parent
        if Reconstructed.Parent ~= Parent then
            error("The runtime rejected reconstruction parenting")
        end
        if ClassName == "Script" or ClassName == "LocalScript" then
            Reconstructed.Disabled = true
        end
    end)
    if not ParentSuccess then
        pcall(function()
            Reconstructed:Destroy()
        end)
        return false, "Could not parent reconstructed source: " .. tostring(ParentError)
    end
    SeenPaths[ScriptPath] = true
    return true, GetPath(Reconstructed) .. " [" .. ClassName .. "]"
end
local function AnalyzeReferences(Source, SourceName, ReferenceSet, References)
    local Patterns = {
        'game%s*:%s*GetService%s*%(%s*["\'](ServerStorage)["\']%s*%)',
        'game%s*:%s*GetService%s*%(%s*["\'](ServerScriptService)["\']%s*%)',
        '(ServerStorage%s*:%s*WaitForChild%s*%(%s*["\'][^"\']+["\']%s*%))',
        '(ServerScriptService%s*:%s*WaitForChild%s*%(%s*["\'][^"\']+["\']%s*%))'
    }
    for _, Pattern in ipairs(Patterns) do
        for Match in Source:gmatch(Pattern) do
            local Key = tostring(Match)
            if not ReferenceSet[Key] then
                ReferenceSet[Key] = true
                References[#References + 1] = {Path = Key, Source = SourceName}
            end
        end
    end
end
function ValmSV.Run(Context)
    Context = type(Context) == "table" and Context or {}
    local Game = Context.Game or game
    local InstanceApi = Context.Instance or Instance
    local Decompile = Context.Decompile
    if type(Decompile) ~= "function" then
        local ErrorMessage = "The executor's direct decompile() function is unavailable. ValmSV does not substitute another provider."
        Emit(Context, ErrorMessage)
        SetStatus(Context, "Decompile API unavailable")
        return nil, ErrorMessage
    end
    local RootNames = type(Context.Roots) == "table" and Context.Roots or DefaultRoots
    local MaxVisitedObjects = math.max(1, tonumber(Context.MaxVisitedObjects) or 85000)
    local MaxScriptObjects = math.max(1, tonumber(Context.MaxScriptObjects) or 1800)
    local YieldEvery = math.max(1, tonumber(Context.YieldEvery) or 250)
    local MaxOutputLines = math.max(20, tonumber(Context.MaxOutputLines) or 220)
    local RootCache = {}
    local SeenObjects = {}
    local SeenPaths = {}
    local ScriptObjects = {}
    local References = {}
    local ReferenceSet = {}
    local OutputCount = 0
    local ObjectCount = 0
    local FailedCount = 0
    local DecompiledCount = 0
    local ReconstructedCount = 0
    local ServerScriptsFound = 0
    local ServerScriptsDecompiled = 0
    local ClientScriptsDecompiled = 0
    local ServerRootCounts = {ServerStorage = 0, ServerScriptService = 0}
    local Truncated = false
    local function AddOutput(Message)
        OutputCount += 1
        if OutputCount <= MaxOutputLines then
            Emit(Context, Message)
        end
    end
    AddOutput("ValmSV " .. ValmSV.Version .. " · direct executor decompile only")
    AddOutput("Recovered source is copied into local VD Reconst folders. The live server is not modified.")
    AddOutput("Only source returned by the configured direct decompile() function is reconstructed.")
    SetStatus(Context, "Discovering runtime-visible script instances")
    for _, RootName in ipairs(RootNames) do
        local Root = GetService(Game, tostring(RootName))
        if Root then
            local Children = GetChildren(Root)
            if RootName == "ServerStorage" or RootName == "ServerScriptService" then
                ServerRootCounts[RootName] = #Children
            end
            AddOutput("Scanning " .. tostring(RootName) .. " · " .. tostring(#Children) .. " direct children")
            local Stack = {}
            for Index = #Children, 1, -1 do
                Stack[#Stack + 1] = Children[Index]
            end
            while #Stack > 0 do
                local Object = table.remove(Stack)
                if Object and not SeenObjects[Object] then
                    SeenObjects[Object] = true
                    ObjectCount += 1
                    local ClassName = GetClassName(Object)
                    if ClassName and GetAttribute(Object, "ValmReconstructed") ~= true and GetAttribute(Object, "ValmReferenceOnly") ~= true then
                        if #ScriptObjects < MaxScriptObjects then
                            ScriptObjects[#ScriptObjects + 1] = Object
                        else
                            Truncated = true
                        end
                    end
                    local Descendants = GetChildren(Object)
                    for Index = #Descendants, 1, -1 do
                        Stack[#Stack + 1] = Descendants[Index]
                    end
                    if ObjectCount >= MaxVisitedObjects then
                        Truncated = true
                        break
                    end
                    if ObjectCount % YieldEvery == 0 then
                        SetStatus(Context, "Discovering · " .. tostring(ObjectCount) .. " objects · " .. tostring(#ScriptObjects) .. " scripts")
                        Yield(Context)
                    end
                end
            end
        else
            AddOutput(tostring(RootName) .. " is not exposed to this runtime")
        end
        if Truncated then
            break
        end
    end
    AddOutput("Discovered " .. tostring(#ScriptObjects) .. " script instances across " .. tostring(ObjectCount) .. " visited objects")
    AddOutput("ServerStorage direct children: " .. tostring(ServerRootCounts.ServerStorage))
    AddOutput("ServerScriptService direct children: " .. tostring(ServerRootCounts.ServerScriptService))
    if ServerRootCounts.ServerStorage == 0 then
        AddOutput("ServerStorage contents were not exposed to this runtime")
    end
    if ServerRootCounts.ServerScriptService == 0 then
        AddOutput("ServerScriptService contents were not exposed to this runtime")
    end
    if Truncated then
        AddOutput("Discovery reached a configured safety limit; results may be incomplete")
    end
    local StartTime = os.clock()
    for Index, Object in ipairs(ScriptObjects) do
        local ScriptPath = GetPath(Object)
        local ServerRoot = GetServerRoot(Object, Game)
        if ServerRoot then
            ServerScriptsFound += 1
        end
        SetStatus(Context, "Decompiling " .. tostring(Index) .. " / " .. tostring(#ScriptObjects) .. " · " .. ScriptPath)
        local DecompileSuccess, Source, DecompileError = pcall(Decompile, Object)
        if DecompileSuccess and IsValidSource(Source) then
            DecompiledCount += 1
            if ServerRoot then
                ServerScriptsDecompiled += 1
                AddOutput("SERVER SOURCE · " .. ScriptPath .. " · " .. tostring(#Source) .. " bytes")
            else
                ClientScriptsDecompiled += 1
                AddOutput("VIEWABLE SOURCE · " .. ScriptPath .. " · " .. tostring(#Source) .. " bytes")
            end
            AnalyzeReferences(Source, ScriptPath, ReferenceSet, References)
            local CreateSuccess, CreateResult = CreateReconstruction(Context, Game, InstanceApi, Object, Source, RootCache, SeenPaths)
            if CreateSuccess then
                ReconstructedCount += 1
                AddOutput("Reconstructed · " .. tostring(CreateResult))
            else
                AddOutput("Reconstruction skipped · " .. ScriptPath .. " · " .. tostring(CreateResult))
            end
        else
            FailedCount += 1
            local FailureText = DecompileSuccess and tostring(DecompileError or "executor returned empty or invalid source") or tostring(Source)
            AddOutput("Decompile failed · " .. ScriptPath .. " · " .. FailureText:sub(1, 220))
        end
        if Index % 5 == 0 or Index == #ScriptObjects then
            local Elapsed = math.max(0.001, os.clock() - StartTime)
            local Percent = #ScriptObjects > 0 and math.floor(Index / #ScriptObjects * 100) or 100
            SetStatus(Context, "Decompiled " .. tostring(Index) .. " / " .. tostring(#ScriptObjects) .. " · " .. tostring(Percent) .. "%")
            if type(Context.OnProgress) == "function" then
                pcall(Context.OnProgress, Index, #ScriptObjects, DecompiledCount, ReconstructedCount, Elapsed)
            end
            Yield(Context)
        end
    end
    local Elapsed = os.clock() - StartTime
    AddOutput("RECONSTRUCTION SUMMARY")
    AddOutput("Scripts discovered: " .. tostring(#ScriptObjects))
    AddOutput("Game objects visited: " .. tostring(ObjectCount))
    AddOutput("Scripts directly decompiled: " .. tostring(DecompiledCount))
    AddOutput("Server scripts found: " .. tostring(ServerScriptsFound))
    AddOutput("Server sources returned by executor: " .. tostring(ServerScriptsDecompiled))
    AddOutput("Client-visible sources returned by executor: " .. tostring(ClientScriptsDecompiled))
    AddOutput("Reconstruction copies created: " .. tostring(ReconstructedCount))
    AddOutput("Failures: " .. tostring(FailedCount))
    AddOutput("Elapsed: " .. string.format("%.2f seconds", Elapsed))
    AddOutput("ServerScriptService output: ServerScriptService.VD Reconst")
    AddOutput("ServerStorage output: ServerStorage.VD Reconst")
    AddOutput("No unavailable source placeholders are created")
    AddOutput("Script and LocalScript copies remain Disabled")
    AddOutput("ModuleScript copies retain the original ModuleScript class")
    AddOutput("All created objects are local executor copies, not authoritative server changes")
    AddOutput("SERVER REFERENCES FOUND IN RECOVERED SOURCES")
    if #References == 0 then
        AddOutput("No static ServerStorage or ServerScriptService references were identified")
    else
        for _, Reference in ipairs(References) do
            AddOutput(tostring(Reference.Path) .. " · referenced by " .. tostring(Reference.Source))
        end
    end
    SetStatus(Context, "Complete · " .. tostring(DecompiledCount) .. " sources · " .. tostring(ReconstructedCount) .. " copies")
    local Result = {
        Discovered = #ScriptObjects,
        Visited = ObjectCount,
        Decompiled = DecompiledCount,
        Reconstructed = ReconstructedCount,
        ServerFound = ServerScriptsFound,
        ServerDecompiled = ServerScriptsDecompiled,
        ClientDecompiled = ClientScriptsDecompiled,
        Failed = FailedCount,
        Elapsed = Elapsed,
        Truncated = Truncated,
        References = References,
        ServerRootCounts = ServerRootCounts
    }
    return Result
end
function ValmSV.RunAsync(Context, Callback)
    if type(task) ~= "table" or type(task.spawn) ~= "function" then
        return false, "task.spawn is unavailable"
    end
    task.spawn(function()
        local Success, Result, ErrorMessage = pcall(ValmSV.Run, Context)
        if type(Callback) == "function" then
            pcall(Callback, Success and Result ~= nil, Result, ErrorMessage)
        end
    end)
    return true
end
function ValmSV.GetStatus()
    return {
        Name = ValmSV.Name,
        Version = ValmSV.Version,
        SourceMode = "Direct executor decompile()",
        MaxVisitedObjects = 85000,
        MaxScriptObjects = 1800,
        PreservesOriginalClass = true,
        CreatesUnavailablePlaceholders = false,
        ModifiesAuthoritativeServer = false
    }
end
return ValmSV