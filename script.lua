-- Fisch Farm bundle (Standalone Lua - No Python required)

local __factories = {}
local __cache = {}

local function __require(name)
    local cached = __cache[name]
    if cached ~= nil then
        return cached
    end
    local factory = __factories[name]
    if not factory then
        error("module not found: " .. tostring(name), 0)
    end
    local module = factory()
    __cache[name] = module
    return module
end

__factories["Config"] = function()
    local Config = {}

    Config.Name = "Fisch Farm"
    Config.Version = "1.0.0"

    Config.Debug = true
    Config.LogToFile = false
    Config.LogFileName = "FischFarm.log"

    Config.AutoStart = false

    Config.Fishing = {
        CastPower = 100,
        PerfectCast = true,
        BiteDelay = 3.0,
        ArmDelay = 0.5,
        CatchGrace = 0.5,
        ForceCatch = true,
        DriveProgress = true,
        AutoShake = true,
        AutoEquipRod = true,
        ResetBeforeCast = true,
        BiteTimeout = 90.0,
        HookGrace = 4.0,
        CatchTimeout = 8.0,
        RecastDelay = 1.5,
        ShakeCooldown = 0.12,
        MaxShakeBursts = 80,
    }

    Config.Teleport = {
        Cooldown = 1.5,
        HeightOffset = 3,
        ApplyPasses = 3,
        ApplyInterval = 0.08,
    }

    Config.UI = {
        ToggleKey = Enum.KeyCode.Insert,
        Accent = Color3.fromRGB(255, 44, 44),
        OkColor = Color3.fromRGB(0, 214, 91),
        OffColor = Color3.fromRGB(214, 38, 38),
    }

    Config.Places = {
        ["Ancient Isle"] = Vector3.new(6056.02783, 195.280167, 276.270325),
        ["Cryogenic Canal"] = Vector3.new(19958.5176, 917.195923, 5332.59375),
        ["Depths"] = Vector3.new(491.758118, -706.123718, 1230.6377),
        ["Depths Entrance"] = Vector3.new(-15.4965982, -706.123718, 1231.43494),
        ["Forsaken Shores"] = Vector3.new(-2491.104, 133.250015, 1561.2926),
        ["Frigid Cavern"] = Vector3.new(20253.6094, 756.525818, 5772.68555),
        ["Glacial Grotto"] = Vector3.new(20003.0273, 1136.42798, 5555.95996),
        ["Keeper's Altar"] = Vector3.new(1297.92285, -805.292236, -284.155823),
        ["Moosewood"] = Vector3.new(379.875458, 134.500519, 233.5495),
        ["Mushgrove Swamp"] = Vector3.new(2434.29785, 131.983276, -691.930542),
        ["Northern Expedition"] = Vector3.new(-1701.02979, 187.638779, 3944.81494),
        ["Northern Summit"] = Vector3.new(19608.791, 131.420105, 5222.15283),
        ["Overgrowth Caves"] = Vector3.new(19746.2676, 416.00293, 5403.5752),
        ["Roslit Bay"] = Vector3.new(-1472.9812, 132.525513, 707.644531),
        ["Snowcap Island"] = Vector3.new(2607.93018, 135.284332, 2436.13208),
        ["Statue of Sovereignty"] = Vector3.new(21.4017925, 159.014709, -1039.14233),
        ["Sunstone Island"] = Vector3.new(-913.809143, 138.160782, -1133.25879),
        ["Terrapin Island"] = Vector3.new(-193.434143, 135.121979, 1951.46936),
        ["Vertigo"] = Vector3.new(-102.40567, -513.299377, 1052.07104),
    }

    return Config
end

__factories["Util"] = function()
    local Config = __require("Config")

    local Players = game:GetService("Players")
    local StarterGui = game:GetService("StarterGui")

    local Util = {}

    local trackedConnections = {}
    local logLines = {}
    local logFileReady = false

    local function appendToFile(line)
        if not Config.LogToFile then
            return
        end
        if type(appendfile) ~= "function" then
            return
        end
        local ok = pcall(function()
            if not logFileReady then
                if type(isfile) == "function" and type(writefile) == "function" then
                    if not isfile(Config.LogFileName) then
                        writefile(Config.LogFileName, "")
                    end
                end
                logFileReady = true
            end
            appendfile(Config.LogFileName, line .. "\n")
        end)
        if not ok then
            logFileReady = false
        end
    end

    function Util.log(fmt, ...)
        local ok, message = pcall(string.format, fmt, ...)
        if not ok then
            message = tostring(fmt)
        end
        local stamp = "??:??:??"
        pcall(function()
            stamp = os.date("%H:%M:%S")
        end)
        local line = "[" .. stamp .. "] " .. message
        print("[FischFarm] " .. line)
        logLines[#logLines + 1] = line
        if #logLines > 400 then
            table.remove(logLines, 1)
        end
        appendToFile(line)
    end

    function Util.warn(fmt, ...)
        local ok, message = pcall(string.format, fmt, ...)
        if not ok then
            message = tostring(fmt)
        end
        Util.log("WARN: " .. message)
    end

    function Util.clamp(value, low, high)
        if value < low then
            return low
        end
        if value > high then
            return high
        end
        return value
    end

    function Util.getPlayer()
        return Players.LocalPlayer
    end

    function Util.getCharacter()
        local player = Players.LocalPlayer
        if not player then
            return nil
        end
        return player.Character
    end

    function Util.getHumanoid()
        local character = Util.getCharacter()
        if not character then
            return nil
        end
        return character:FindFirstChildOfClass("Humanoid")
    end

    function Util.getHRP()
        local character = Util.getCharacter()
        if not character then
            return nil
        end
        return character:FindFirstChild("HumanoidRootPart")
    end

    function Util.isAlive()
        local humanoid = Util.getHumanoid()
        if not humanoid then
            return false
        end
        return humanoid.Health > 0
    end

    function Util.waitForHRP(timeout)
        local deadline = os.clock() + (timeout or 5)
        while os.clock() < deadline do
            local hrp = Util.getHRP()
            if hrp and hrp.Parent then
                return hrp
            end
            task.wait(0.05)
        end
        return Util.getHRP()
    end

    function Util.isRod(tool)
        if not tool then
            return false
        end
        if typeof(tool) ~= "Instance" then
            return false
        end
        if not tool:IsA("Tool") then
            return false
        end
        if tool:FindFirstChild("events") then
            return true
        end
        return tool:FindFirstChild("values") ~= nil
    end

    function Util.getEquippedRod()
        local character = Util.getCharacter()
        if not character then
            return nil
        end
        for _, child in ipairs(character:GetChildren()) do
            if Util.isRod(child) then
                return child
            end
        end
        return nil
    end

    function Util.equipAnyRod()
        local equipped = Util.getEquippedRod()
        if equipped then
            return equipped
        end
        local player = Players.LocalPlayer
        local character = Util.getCharacter()
        if not player or not character then
            return nil
        end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local backpack = player:FindFirstChildOfClass("Backpack")
        if not humanoid or not backpack then
            return nil
        end
        for _, item in ipairs(backpack:GetChildren()) do
            if Util.isRod(item) then
                pcall(function()
                    humanoid:EquipTool(item)
                end)
                local deadline = os.clock() + 2
                while os.clock() < deadline do
                    local result = Util.getEquippedRod()
                    if result then
                        return result
                    end
                    task.wait(0.05)
                end
            end
        end
        return nil
    end

    function Util.getRodValue(rod, name)
        if not rod then
            return nil
        end
        local values = rod:FindFirstChild("values")
        if not values then
            return nil
        end
        local value = values:FindFirstChild(name)
        if not value then
            return nil
        end
        local ok, result = pcall(function()
            return value.Value
        end)
        if ok then
            return result
        end
        return nil
    end

    function Util.notify(title, text, duration)
        pcall(function()
            StarterGui:SetCore("SendNotification", {
                Title = title,
                Text = text,
                Duration = duration or 4,
            })
        end)
    end

    function Util.track(connection)
        if connection then
            trackedConnections[#trackedConnections + 1] = connection
        end
        return connection
    end

    function Util.disconnectAll()
        for _, connection in ipairs(trackedConnections) do
            pcall(function()
                connection:Disconnect()
            end)
        end
        trackedConnections = {}
    end

    function Util.onCharacter(callback)
        local player = Players.LocalPlayer
        if not player then
            return nil
        end
        local connection = player.CharacterAdded:Connect(function(character)
            task.wait(0.25)
            local ok, err = pcall(callback, character)
            if not ok then
                Util.warn("Character callback failed: %s", tostring(err))
            end
        end)
        return Util.track(connection)
    end

    function Util.getViewport()
        local camera = workspace.CurrentCamera
        if camera then
            return camera.ViewportSize
        end
        return Vector2.new(1280, 720)
    end

    function Util.logHistory()
        return logLines
    end

    return Util
end

__factories["Remotes"] = function()
    local Config = __require("Config")
    local Util = __require("Util")

    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")

    local unpackFn = table.unpack or unpack

    local Remotes = {}

    Remotes.Ids = {
        ChargeRod = "RF/ChargeFishingRod",
        RequestMinigame = "RF/RequestFishingMinigameStarted",
        FishingCompleted = "RE/FishingCompleted",
        RodCast = "FishingRod/Cast",
        RodReset = "FishingRod/Reset",
        LureShake = "LureShake/Shake",
        LureStart = "LureShake/Start",
    }

    local NEGATIVE_TTL = 10
    local INSTANCE_TTL = 10

    local netCache = nil
    local netMissUntil = -math.huge
    local definitionCache = {}
    local definitionMissUntil = {}
    local instanceCache = {}
    local instanceMissUntil = {}

    local function collectPackageCandidates(candidates, index)
        if not index then
            return
        end
        local package = index:FindFirstChild("sleitnick_net@0.2.0")
        if not package then
            for _, child in ipairs(index:GetChildren()) do
                if child.Name:match("^sleitnick_net") then
                    package = child
                    break
                end
            end
        end
        if package then
            candidates[#candidates + 1] = package:FindFirstChild("net")
        end
    end

    local function getNet()
        if netCache then
            return netCache
        end
        if os.clock() < netMissUntil then
            return nil
        end

        local candidates = {}
        collectPackageCandidates(candidates, ReplicatedStorage:FindFirstChild("_Index"))

        local packages = ReplicatedStorage:FindFirstChild("Packages")
        if packages then
            collectPackageCandidates(candidates, packages:FindFirstChild("_Index"))
            candidates[#candidates + 1] = packages:FindFirstChild("net")
        end
        candidates[#candidates + 1] = ReplicatedStorage:FindFirstChild("net")

        for _, candidate in ipairs(candidates) do
            if candidate then
                if candidate:IsA("ModuleScript") then
                    local ok, result = pcall(require, candidate)
                    if ok and type(result) == "table" then
                        netCache = result
                        return result
                    end
                else
                    netCache = candidate
                    return candidate
                end
            end
        end

        netMissUntil = os.clock() + NEGATIVE_TTL
        return nil
    end

    local function getDefinition(id)
        local cached = definitionCache[id]
        if cached then
            return cached
        end
        if definitionMissUntil[id] and os.clock() < definitionMissUntil[id] then
            return nil
        end

        local definition = nil
        local net = getNet()
        if net then
            local okDefinitions, definitions = pcall(function()
                return net.Definitions
            end)
            if okDefinitions and type(definitions) == "table" then
                local ok, value = pcall(function()
                    return definitions[id]
                end)
                if ok and value ~= nil then
                    definition = value
                end
            end

            if not definition then
                local ok, value = pcall(function()
                    return net.GetDefinition and net:GetDefinition(id) or nil
                end)
                if ok and value ~= nil then
                    definition = value
                end
            end

            if not definition then
                local ok, value = pcall(function()
                    return net[id]
                end)
                if ok and value ~= nil then
                    definition = value
                end
            end

            if not definition then
                local ok, value = pcall(function()
                    return net:FindFirstChild(id)
                end)
                if ok and value ~= nil then
                    definition = value
                end
            end
        end

        if definition then
            definitionCache[id] = definition
            definitionMissUntil[id] = nil
        else
            definitionMissUntil[id] = os.clock() + NEGATIVE_TTL
        end
        return definition
    end

    local function getPath(instance)
        local parts = {}
        local current = instance
        while current and current ~= game do
            table.insert(parts, 1, current.Name)
            current = current.Parent
        end
        return table.concat(parts, ".")
    end

    local function instanceFromDefinition(definition)
        if typeof(definition) == "Instance" then
            return definition
        end
        local keys = {
            "Remote", "RemoteEvent", "RemoteFunction", "Instance",
            "InstanceRef", "InstanceReference", "_remote", "_instance", "Event",
        }
        for _, key in ipairs(keys) do
            local ok, value = pcall(function()
                return definition[key]
            end)
            if ok and typeof(value) == "Instance" then
                return value
            end
        end
        return nil
    end

    local function findRemoteByName(name)
        if not name or name == "" then
            return nil
        end
        local cached = instanceCache[name]
        if cached then
            return cached
        end
        if instanceMissUntil[name] and os.clock() < instanceMissUntil[name] then
            return nil
        end

        local direct = ReplicatedStorage:FindFirstChild(name)
        if direct and (direct:IsA("RemoteEvent") or direct:IsA("RemoteFunction")) then
            instanceCache[name] = direct
            return direct
        end

        for _, descendant in ipairs(ReplicatedStorage:GetDescendants()) do
            if descendant.Name == name then
                if descendant:IsA("RemoteEvent") or descendant:IsA("RemoteFunction") then
                    instanceCache[name] = descendant
                    return descendant
                end
            end
        end

        instanceMissUntil[name] = os.clock() + INSTANCE_TTL
        return nil
    end

    local function remoteNameFromId(id)
        return id:match("/(.+)$") or id
    end

    function Remotes.getInstance(id)
        local definition = getDefinition(id)
        if definition then
            local instance = instanceFromDefinition(definition)
            if instance then
                return instance
            end
        end
        return findRemoteByName(remoteNameFromId(id))
    end

    local function tryCall(target, method, args)
        if target == nil then
            return false
        end
        local callable = false
        local ok, methodValue = pcall(function()
            return target[method]
        end)
        if ok and type(methodValue) == "function" then
            callable = true
        end
        if not callable then
            return false
        end
        local callOk = pcall(function()
            target[method](target, unpackFn(args))
        end)
        return callOk
    end

    function Remotes.fire(id, ...)
        local args = { ... }
        local definition = getDefinition(id)
        if definition then
            if typeof(definition) ~= "Instance" then
                if tryCall(definition, "FireServer", args) then
                    return true
                end
            end
            local instance = instanceFromDefinition(definition)
            if instance and instance:IsA("RemoteEvent") then
                if tryCall(instance, "FireServer", args) then
                    return true
                end
            end
        end
        local fallback = findRemoteByName(remoteNameFromId(id))
        if fallback and fallback:IsA("RemoteEvent") then
            return tryCall(fallback, "FireServer", args)
        end
        return false
    end

    function Remotes.invoke(id, ...)
        local args = { ... }
        local definition = getDefinition(id)
        if definition then
            if typeof(definition) ~= "Instance" then
                if tryCall(definition, "InvokeServer", args) then
                    return true
                end
            end
            local instance = instanceFromDefinition(definition)
            if instance and instance:IsA("RemoteFunction") then
                if tryCall(instance, "InvokeServer", args) then
                    return true
                end
            end
        end
        local fallback = findRemoteByName(remoteNameFromId(id))
        if fallback and fallback:IsA("RemoteFunction") then
            return tryCall(fallback, "InvokeServer", args)
        end
        return false
    end

    function Remotes.fireRodEvent(tool, eventName, ...)
        if not tool or not eventName then
            return false
        end
        local events = tool:FindFirstChild("events")
        if not events then
            return false
        end
        local remote = events:FindFirstChild(eventName)
        if not remote or not remote:IsA("RemoteEvent") then
            return false
        end
        local args = { ... }
        return tryCall(remote, "FireServer", args)
    end

    function Remotes.getReelFinished()
        local events = ReplicatedStorage:FindFirstChild("events")
        if events then
            local remote = events:FindFirstChild("reelfinished")
            if remote and remote:IsA("RemoteEvent") then
                return remote
            end
        end
        return findRemoteByName("reelfinished")
    end

    function Remotes.fireReelFinished(progress)
        local remote = Remotes.getReelFinished()
        if not remote then
            return false
        end
        return tryCall(remote, "FireServer", { progress or 100, true })
    end

    function Remotes.getShakeButton()
        local player = Players.LocalPlayer
        if not player then
            return nil
        end
        local gui = player:FindFirstChildOfClass("PlayerGui")
        if not gui then
            return nil
        end
        local shakeui = gui:FindFirstChild("shakeui")
        if not shakeui then
            return nil
        end
        return shakeui:FindFirstChild("shake", true)
    end

    function Remotes.fireShakeButton()
        local button = Remotes.getShakeButton()
        if not button then
            return false
        end
        return tryCall(button, "FireServer", {})
    end

    function Remotes.hookLureStart(callback)
        local remote = Remotes.getInstance(Remotes.Ids.LureStart)
        if not remote then
            return false
        end
        if not remote:IsA("RemoteFunction") and not remote:IsA("RemoteEvent") then
            return false
        end
        if remote:GetAttribute("FischFarmHooked") then
            return true
        end
        remote:SetAttribute("FischFarmHooked", true)

        if remote:IsA("RemoteEvent") then
            Util.track(remote.OnClientEvent:Connect(function(...)
                local args = { ... }
                local ok, err = pcall(callback, args)
                if not ok then
                    Util.warn("LureStart hook failed: %s", tostring(err))
                end
            end))
            Util.log("Hooked LureShake/Start as RemoteEvent")
            return true
        end

        if not remote:IsA("RemoteFunction") then
            return false
        end

        local original = remote.OnClientInvoke
        remote.OnClientInvoke = function(...)
            local args = { ... }
            local ok, err = pcall(callback, args)
            if not ok then
                Util.warn("LureStart hook failed: %s", tostring(err))
            end
            if original then
                local callOk, result = pcall(original, ...)
                if callOk then
                    return result
                end
            end
            return nil
        end
        Util.log("Hooked LureShake/Start")
        return true
    end

    function Remotes.describe(instance)
        if not instance then
            return "nil"
        end
        local ok, class = pcall(function()
            return instance.ClassName
        end)
        return string.format("%s (%s)", getPath(instance), tostring(class))
    end

    function Remotes.dumpTool(tool)
        local lines = { "Rod dump: " .. Remotes.describe(tool) }
        if not tool then
            return table.concat(lines, "\n")
        end
        local events = tool:FindFirstChild("events")
        if events then
            for _, child in ipairs(events:GetChildren()) do
                lines[#lines + 1] = string.format("  event %s (%s)", child.Name, child.ClassName)
            end
        else
            lines[#lines + 1] = "  events folder missing"
        end
        local values = tool:FindFirstChild("values")
        if values then
            for _, child in ipairs(values:GetChildren()) do
                local ok, value = pcall(function()
                    return child.Value
                end)
                lines[#lines + 1] = string.format("  value %s = %s", child.Name, ok and tostring(value) or "?")
            end
        else
            lines[#lines + 1] = "  values folder missing"
        end
        return table.concat(lines, "\n")
    end

    function Remotes.dump()
        local lines = { "Fisch Farm remote diagnostics" }
        local net = getNet()
        lines[#lines + 1] = "net module: " .. (net and "resolved" or "NOT resolved")
        if net and type(net.Definitions) == "table" then
            lines[#lines + 1] = "net.Definitions: available"
        elseif net then
            lines[#lines + 1] = "net.Definitions: unavailable"
        end

        for _, id in ipairs({
            Remotes.Ids.ChargeRod,
            Remotes.Ids.RequestMinigame,
            Remotes.Ids.FishingCompleted,
            Remotes.Ids.RodCast,
            Remotes.Ids.RodReset,
            Remotes.Ids.LureShake,
            Remotes.Ids.LureStart,
        }) do
            local definition = getDefinition(id)
            local instance = definition and instanceFromDefinition(definition) or nil
            local state = "missing"
            if definition then
                state = instance and Remotes.describe(instance) or "definition only"
            end
            lines[#lines + 1] = string.format("  %s -> %s", id, state)
        end

        local reelFinished = Remotes.getReelFinished()
        lines[#lines + 1] = "reelfinished: " .. (reelFinished and Remotes.describe(reelFinished) or "missing")
        local shakeButton = Remotes.getShakeButton()
        lines[#lines + 1] = "shake button: " .. (shakeButton and Remotes.describe(shakeButton) or "missing")
        return table.concat(lines, "\n")
    end

    function Remotes.init()
        local found = 0
        local ids = {
            Remotes.Ids.ChargeRod,
            Remotes.Ids.RequestMinigame,
            Remotes.Ids.FishingCompleted,
            Remotes.Ids.RodCast,
            Remotes.Ids.RodReset,
            Remotes.Ids.LureShake,
        }
        for _, id in ipairs(ids) do
            if getDefinition(id) then
                found = found + 1
            end
        end
        Util.log("Remotes resolved: %d/%d definitions", found, #ids)
        if found < #ids then
            Util.warn("Some definitions are missing; open the panel and press Dump remotes.")
        end
        return found
    end

    return Remotes
end

__factories["AutoFish"] = function()
    local Config = __require("Config")
    local Util = __require("Util")
    local Remotes = __require("Remotes")

    local function getService(name)
        local ok, service = pcall(function()
            return game:GetService(name)
        end)
        if ok then
            return service
        end
        return nil
    end

    local Players = getService("Players")
    local ReplicatedStorage = getService("ReplicatedStorage")
    local GuiService = getService("GuiService")
    local VirtualInputManager = getService("VirtualInputManager")

    local unpackFn = table.unpack or unpack

    local AutoFish = {}
    AutoFish.__index = AutoFish

    local STATE_LABELS = {
        idle = "Ready",
        waiting = "Waiting for bite",
        hooked = "Hooked",
        finishing = "Pulling fish",
        cooldown = "Recovering",
        dead = "Respawning",
    }

    local function findChildPath(root, names)
        local current = root
        for _, name in ipairs(names) do
            if not current then
                return nil
            end
            current = current:FindFirstChild(name)
        end
        return current
    end

    function AutoFish.new()
        local self = setmetatable({}, AutoFish)
        self.running = false
        self.generation = 0
        self.state = "idle"
        self.rod = nil
        self.attempts = 0
        self.hookAt = 0
        self.verifyAt = 0
        self.verified = false
        self.biteAt = 0
        self.biteDeadline = 0
        self.catchDeadline = 0
        self.nextActionAt = 0
        self.lastShakeAt = 0
        self.shakeBursts = 0
        self.shakeArgs = nil
        self.armedAt = 0
        self.forceAt = 0
        self.sawMinigame = false
        self.lastCatchAt = 0
        self.lastFish = nil
        self.reelModule = nil
        self.reelMissUntil = 0
        self.hooksInstalled = false
        self.stats = {
            casts = 0,
            catches = 0,
            fails = 0,
        }
        return self
    end

    function AutoFish:alive(gen)
        return self.running and self.generation == gen
    end

    function AutoFish:setState(state)
        self.state = state
    end

    function AutoFish:getReelController()
        if self.reelModule ~= nil then
            return self.reelModule
        end
        if os.clock() < self.reelMissUntil then
            return nil
        end

        local module = findChildPath(ReplicatedStorage, { "client", "legacyControllers", "ReelController" })
        if not module then
            module = ReplicatedStorage:FindFirstChild("ReelController", true)
        end

        local controller = nil
        if module and module:IsA("ModuleScript") then
            local ok, result = pcall(require, module)
            if ok and type(result) == "table" then
                controller = result
            end
        end

        if controller then
            self.reelModule = controller
            Util.log("ReelController resolved")
        else
            self.reelMissUntil = os.clock() + 10
        end
        return controller
    end

    function AutoFish:getActiveReel()
        local controller = self:getReelController()
        if not controller then
            return nil
        end
        local ok, reel = pcall(function()
            return controller.ActiveReel
        end)
        if ok then
            return reel
        end
        return nil
    end

    function AutoFish:getReelGui()
        local player = Players.LocalPlayer
        if not player then
            return nil
        end
        local gui = player:FindFirstChildOfClass("PlayerGui")
        if not gui then
            return nil
        end
        return gui:FindFirstChild("reel")
    end

    function AutoFish:isReelActive()
        local gui = self:getReelGui()
        if gui then
            local enabled = true
            pcall(function()
                enabled = gui.Enabled
            end)
            if enabled then
                return true
            end
        end
        return self:getActiveReel() ~= nil
    end

    function AutoFish:isShakeActive()
        local player = Players.LocalPlayer
        if not player then
            return false
        end
        local gui = player:FindFirstChildOfClass("PlayerGui")
        if not gui then
            return false
        end
        local shakeui = gui:FindFirstChild("shakeui")
        if not shakeui then
            return false
        end
        local enabled = true
        pcall(function()
            enabled = shakeui.Enabled
        end)
        if enabled == false then
            return false
        end
        local safezone = shakeui:FindFirstChild("safezone", true)
        if not safezone then
            return false
        end
        local visible = true
        pcall(function()
            visible = safezone.Visible
        end)
        return visible ~= false
    end

    function AutoFish:isBitten(rod)
        if rod then
            if Util.getRodValue(rod, "bite") == true then
                return true
            end
            if Util.getRodValue(rod, "lured") == true then
                return true
            end
        end
        if self:isReelActive() then
            return true
        end
        if self:isShakeActive() then
            return true
        end
        return false
    end

    function AutoFish:driveReel()
        local reel = self:getActiveReel()
        if not reel then
            return false
        end
        pcall(function()
            local fish = reel.fishPosition
            if fish ~= nil then
                reel.barPosition = fish
            end
            if reel.onbar ~= nil then
                reel.onbar = true
            end
            if reel.frozenUntil ~= nil then
                reel.frozenUntil = os.clock() + 3
            end
        end)
        return true
    end

    function AutoFish:pressShakeButton()
        local button = Remotes.getShakeButton()
        if not button or not GuiService then
            return false
        end

        local previous = nil
        pcall(function()
            previous = GuiService.SelectedObject
            GuiService.SelectedObject = button
        end)

        local sent = false
        if VirtualInputManager then
            sent = pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
            end)
        end

        task.delay(0.2, function()
            pcall(function()
                if GuiService.SelectedObject == button then
                    GuiService.SelectedObject = previous
                end
            end)
        end)

        return sent
    end

    function AutoFish:updateShake(now)
        if not Config.Fishing.AutoShake then
            return
        end
        if not self:isShakeActive() then
            return
        end
        if now - self.lastShakeAt < Config.Fishing.ShakeCooldown then
            return
        end
        if self.shakeBursts >= Config.Fishing.MaxShakeBursts then
            return
        end
        self.lastShakeAt = now
        self.shakeBursts = self.shakeBursts + 1
        local args = self.shakeArgs or {}
        local sent = Remotes.fire(Remotes.Ids.LureShake, unpackFn(args))
        if not sent then
            sent = Remotes.fireShakeButton()
        end
        if not sent then
            sent = self:pressShakeButton()
        end
        if Config.Debug then
            Util.log("Shake burst %d (sent=%s)", self.shakeBursts, tostring(sent))
        end
    end

    function AutoFish:onCatch(...)
        if not self.running then
            return
        end
        local now = os.clock()
        if self.lastCatchAt and now - self.lastCatchAt < 0.75 then
            return
        end
        self.lastCatchAt = now

        local args = { ... }
        for _, value in ipairs(args) do
            if type(value) == "string" then
                self.lastFish = value
                break
            end
        end

        if self.state == "finishing" or self.state == "hooked" then
            self.stats.catches = self.stats.catches + 1
            self:finishCycle("catch event")
        end
    end


    function AutoFish:finishCycle(reason)
        if not self.running then
            return
        end
        Util.log("Catch #%d (%s)", self.stats.catches, reason)
        self:setState("cooldown")
        self.nextActionAt = os.clock() + Config.Fishing.RecastDelay
        self.attempts = 0
    end

    function AutoFish:forceCatch()
        self:setState("finishing")
        self.forceAt = os.clock() + Config.Fishing.CatchGrace
        self.catchDeadline = os.clock() + Config.Fishing.CatchTimeout
        self.sawMinigame = self:isReelActive() or self:isShakeActive()

        local reel = self:getActiveReel()
        local endedByController = false
        if reel then
            endedByController = pcall(function()
                reel:EndMinigame(true)
            end)
        end

        local firedRemote = Remotes.fireReelFinished(100)
        Util.log("Force finish (controller=%s remote=%s)", tostring(endedByController), tostring(firedRemote))
    end

    function AutoFish:waitForLineIn(rod, timeout)
        local deadline = os.clock() + (timeout or 0.8)
        while os.clock() < deadline do
            local lure = Util.getRodValue(rod, "lure")
            if type(lure) ~= "number" or lure <= 0.001 then
                return true
            end
            task.wait(0.05)
        end
        return false
    end

    function AutoFish:doCast()
        local rod
        if Config.Fishing.AutoEquipRod then
            rod = Util.equipAnyRod()
        else
            rod = Util.getEquippedRod()
        end
        if not rod then
            Util.warn("No fishing rod equipped")
            self.attempts = 0
            self:setState("cooldown")
            self.nextActionAt = os.clock() + 2
            return
        end

        self.rod = rod
        self.attempts = self.attempts + 1

        if Config.Fishing.ResetBeforeCast then
            local reset = Remotes.fireRodEvent(rod, "reset")
            if not reset then
                Remotes.fire(Remotes.Ids.RodReset)
            end
            self:waitForLineIn(rod, 0.8)
        end

        local sent = Remotes.fireRodEvent(rod, "cast", Config.Fishing.CastPower, 1)
        if not sent then
            sent = Remotes.fire(Remotes.Ids.RodCast, Config.Fishing.CastPower, 1)
        end

        if not sent then
            Util.warn("Cast signal could not be sent (attempt %d)", self.attempts)
            if self.attempts >= 3 then
                self.attempts = 0
                self:setState("cooldown")
                self.nextActionAt = os.clock() + 2
            else
                self:setState("idle")
                self.nextActionAt = os.clock() + 0.4
            end
            return
        end

        self.stats.casts = self.stats.casts + 1
        self.hookAt = os.clock()
        self.armedAt = self.hookAt + Config.Fishing.ArmDelay
        self.verifyAt = self.hookAt + 1.2
        self.verified = false
        self.biteDeadline = self.hookAt + Config.Fishing.BiteTimeout
        self.shakeBursts = 0
        self:setState("waiting")
        Util.log("Cast sent with power %d (attempt %d)", Config.Fishing.CastPower, self.attempts)
    end

    function AutoFish:onWaiting()
        local now = os.clock()
        local rod = self.rod
        if not rod or not rod.Parent then
            rod = Util.getEquippedRod()
            self.rod = rod
        end

        if now >= self.armedAt and self:isBitten(rod) then
            self.biteAt = now
            self.hookAt = now
            self:setState("hooked")
            Util.log("Bite detected")
            return
        end

        if not self.verified and now >= self.verifyAt then
            self.verified = true
            local lure = Util.getRodValue(rod, "lure")
            local casted = Util.getRodValue(rod, "casted")
            local known = type(lure) == "number" or type(casted) == "boolean"
            local confirmed = (not known) or casted == true or (type(lure) == "number" and lure > 0)
            if not confirmed and self.attempts < 3 then
                Util.log("Cast not confirmed, retrying")
                self:setState("idle")
                self.nextActionAt = now + 0.3
                return
            end
            self.attempts = 0
        end

        if now >= self.biteDeadline then
            Util.warn("Bite timeout, recasting")
            self.attempts = 0
            self:setState("cooldown")
            self.nextActionAt = now + 0.5
        end
    end

    function AutoFish:onHooked()
        local now = os.clock()
        self:updateShake(now)
        if Config.Fishing.DriveProgress then
            self:driveReel()
        end

        if now - self.biteAt < Config.Fishing.BiteDelay then
            return
        end

        if Config.Fishing.ForceCatch then
            self:forceCatch()
            return
        end

        local reel = self:getActiveReel()
        local ready = false
        if reel then
            pcall(function()
                ready = reel.ready == true
            end)
        end
        if ready or not reel then
            self:forceCatch()
        elseif now - self.biteAt >= Config.Fishing.BiteDelay + Config.Fishing.CatchTimeout then
            self:forceCatch()
        end
    end

    function AutoFish:onFinishing()
        local now = os.clock()
        self:updateShake(now)

        local reelActive = self:isReelActive()
        local shakeActive = self:isShakeActive()
        if reelActive or shakeActive then
            self.sawMinigame = true
        end

        if now >= self.forceAt and not reelActive and not shakeActive then
            self.lastCatchAt = now
            if self.sawMinigame then
                self.stats.catches = self.stats.catches + 1
                self:finishCycle("minigame closed")
            else
                self.stats.fails = self.stats.fails + 1
                self:finishCycle("no minigame")
            end
            return
        end

        if now >= self.catchDeadline then
            self.stats.fails = self.stats.fails + 1
            Util.warn("Catch was not confirmed before timeout, recovering")
            self:finishCycle("timeout")
        end
    end

    function AutoFish:onCooldown()
        local now = os.clock()
        if now < self.nextActionAt then
            return
        end
        self:setState("idle")
        self.nextActionAt = now
    end

    function AutoFish:tick()
        if not Util.isAlive() then
            if self.state ~= "dead" then
                self:setState("dead")
                Util.log("Character is dead, waiting for respawn")
            end
            return
        end

        if self.state == "dead" then
            self:setState("idle")
            self.nextActionAt = os.clock() + 0.5
            Util.log("Respawned, resuming")
        end

        local now = os.clock()
        if self.state == "idle" then
            if now >= self.nextActionAt then
                self:doCast()
            end
        elseif self.state == "waiting" then
            self:onWaiting()
        elseif self.state == "hooked" then
            self:onHooked()
        elseif self.state == "finishing" then
            self:onFinishing()
        elseif self.state == "cooldown" then
            self:onCooldown()
        end
    end

    function AutoFish:loop(gen)
        while self:alive(gen) do
            local ok, err = pcall(self.tick, self)
            if not ok then
                Util.warn("AutoFish error: %s", tostring(err))
                self.nextActionAt = os.clock() + 1
                task.wait(0.25)
            end
            task.wait(0.1)
        end
    end

    function AutoFish:installHooks()
        if self.hooksInstalled then
            return
        end
        self.hooksInstalled = true

        local completed = Remotes.getInstance(Remotes.Ids.FishingCompleted)
        if completed and completed:IsA("RemoteEvent") then
            Util.track(completed.OnClientEvent:Connect(function(...)
                self:onCatch(...)
            end))
            Util.log("FishingCompleted hooked")
        end

        Remotes.hookLureStart(function(args)
            self.shakeArgs = args
        end)
        self:getReelController()
    end

    function AutoFish:start()
        if self.running then
            return false
        end
        self.running = true
        self.generation = self.generation + 1
        self.attempts = 0
        self.shakeBursts = 0
        self.armedAt = 0
        self.forceAt = 0
        self.sawMinigame = false
        self:setState("idle")
        self.nextActionAt = os.clock()
        local gen = self.generation
        task.spawn(function()
            self:loop(gen)
        end)
        Util.log("Auto fish started")
        Util.notify(Config.Name, "Auto fish started", 3)
        return true
    end

    function AutoFish:stop()
        if not self.running then
            return false
        end
        self.running = false
        self.generation = self.generation + 1
        self:setState("idle")
        Util.log("Auto fish stopped")
        Util.notify(Config.Name, "Auto fish stopped", 3)
        return true
    end

    function AutoFish:toggle()
        if self.running then
            self:stop()
            return false
        end
        self:start()
        return true
    end

    function AutoFish:isRunning()
        return self.running
    end

    function AutoFish:getStatus()
        local label = STATE_LABELS[self.state] or self.state
        return string.format("%s | casts %d | catches %d", label, self.stats.casts, self.stats.catches)
    end

    function AutoFish:getLastFish()
        return self.lastFish
    end

    return AutoFish
end

__factories["Teleport"] = function()
    local Config = __require("Config")
    local Util = __require("Util")

    local Teleport = {}
    Teleport.__index = Teleport

    function Teleport.new()
        local self = setmetatable({}, Teleport)
        self.lastTeleport = -math.huge
        self.busy = false
        return self
    end

    function Teleport:list()
        local names = {}
        for name in pairs(Config.Places) do
            names[#names + 1] = name
        end
        table.sort(names, function(a, b)
            return a:lower() < b:lower()
        end)
        return names
    end

    function Teleport:remainingCooldown()
        local elapsed = os.clock() - self.lastTeleport
        local remaining = Config.Teleport.Cooldown - elapsed
        if remaining < 0 then
            return 0
        end
        return remaining
    end

    function Teleport:apply(position)
        if typeof(position) ~= "Vector3" then
            return false, "Invalid position"
        end

        local remaining = self:remainingCooldown()
        if remaining > 0 then
            return false, string.format("Cooldown %.1fs", remaining)
        end

        local hrp = Util.waitForHRP(2)
        if not hrp then
            return false, "No HumanoidRootPart"
        end

        self.lastTeleport = os.clock()
        self.busy = true
        local target = position + Vector3.new(0, Config.Teleport.HeightOffset, 0)

        task.spawn(function()
            for i = 1, Config.Teleport.ApplyPasses do
                local current = Util.getHRP()
                if not current then
                    break
                end
                pcall(function()
                    current.CFrame = CFrame.new(target)
                end)
                if i < Config.Teleport.ApplyPasses then
                    task.wait(Config.Teleport.ApplyInterval)
                end
            end
            self.busy = false
        end)

        return true
    end

    function Teleport:to(name)
        if type(name) ~= "string" then
            return false, "Invalid place name"
        end
        local position = Config.Places[name]
        if not position then
            return false, "Unknown place: " .. name
        end
        local ok, err = self:apply(position)
        if ok then
            Util.log("Teleported to %s", name)
        end
        return ok, err
    end

    function Teleport:nearest()
        local hrp = Util.getHRP()
        if not hrp then
            return nil
        end
        local origin = hrp.Position
        local bestName = nil
        local bestDistance = math.huge
        for name, position in pairs(Config.Places) do
            local distance = (position - origin).Magnitude
            if distance < bestDistance then
                bestDistance = distance
                bestName = name
            end
        end
        return bestName, bestDistance
    end

    return Teleport
end

__factories["GUI"] = function()
    local Config = __require("Config")
    local Util = __require("Util")
    local Remotes = __require("Remotes")

    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")

    local GUI = {}
    GUI.__index = GUI

    local COLORS = {
        bg = Color3.fromRGB(8, 8, 10),
        surface = Color3.fromRGB(20, 20, 23),
        surfaceHigh = Color3.fromRGB(28, 28, 32),
        stroke = Color3.fromRGB(46, 46, 52),
        text = Color3.fromRGB(236, 236, 240),
        muted = Color3.fromRGB(148, 148, 156),
        accent = Config.UI.Accent,
        ok = Config.UI.OkColor,
        off = Config.UI.OffColor,
    }

    local PANEL_PADDING = 12
    local HEADER_HEIGHT = 46
    local FOOTER_HEIGHT = 44

    local function create(class, properties, parent)
        local object = Instance.new(class)
        for key, value in pairs(properties) do
            object[key] = value
        end
        object.Parent = parent
        return object
    end

    local function addCorner(object, radius)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = object
        return corner
    end

    local function addStroke(object, color, thickness, transparency)
        local stroke = Instance.new("UIStroke")
        stroke.Color = color or COLORS.stroke
        stroke.Thickness = thickness or 1
        stroke.Transparency = transparency or 0
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = object
        return stroke
    end

    local function addPadding(object, left, right, top, bottom)
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, left or 0)
        padding.PaddingRight = UDim.new(0, right or 0)
        padding.PaddingTop = UDim.new(0, top or 0)
        padding.PaddingBottom = UDim.new(0, bottom or 0)
        padding.Parent = object
        return padding
    end

    local function computeSize(viewport)
        local width = Util.clamp(viewport.X - 24, 280, 420)
        width = math.min(width, math.max(240, viewport.X - 8))
        local height = Util.clamp(viewport.Y - 96, 320, 680)
        height = math.min(height, math.max(240, viewport.Y - 40))
        return Vector2.new(math.floor(width), math.floor(height))
    end

    local function clampPosition(position, size, viewport)
        local x = Util.clamp(position.X.Offset, 0, math.max(0, viewport.X - size.X))
        local y = Util.clamp(position.Y.Offset, 0, math.max(0, viewport.Y - size.Y))
        return UDim2.fromOffset(math.floor(x), math.floor(y))
    end

    function GUI.new(autoFish, teleport, options)
        local self = setmetatable({}, GUI)
        self.autoFish = autoFish
        self.teleport = teleport
        self.options = options or {}
        self.mounted = false
        self.open = false
        self.destroyGeneration = 0
        self.toggles = {}
        self.tween = nil
        self.drag = nil
        self.message = nil
        self.openPosition = nil
        self.screen = nil
        self.panel = nil
        self.content = nil
        self.body = nil
        self.statusLabel = nil
        self.toggleDot = nil
        return self
    end

    function GUI:setMessage(text, duration)
        self.message = {
            text = tostring(text),
            expires = os.clock() + (duration or 3),
        }
        self:refresh()
    end

    function GUI:createToggle(labelText, layoutOrder, getter, onActivate)
        local row = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundColor3 = COLORS.surface,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = true,
            LayoutOrder = layoutOrder,
        }, self.body)
        addCorner(row, 8)

        local circle = create("Frame", {
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.fromOffset(12, 13),
            BackgroundColor3 = COLORS.off,
            BorderSizePixel = 0,
        }, row)
        addCorner(circle, 999)
        local circleStroke = addStroke(circle, COLORS.off, 1, 0.5)

        create("TextLabel", {
            Size = UDim2.new(1, -50, 1, 0),
            Position = UDim2.fromOffset(38, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = COLORS.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = labelText,
        }, row)

        row.Activated:Connect(function()
            if onActivate then
                local ok, err = pcall(onActivate)
                if not ok then
                    Util.warn("Toggle failed: %s", tostring(err))
                end
            end
            self:refresh()
        end)

        local widget = {
            row = row,
            circle = circle,
            stroke = circleStroke,
            getter = getter,
        }
        self.toggles[#self.toggles + 1] = widget
        return widget
    end

    function GUI:createSection(text, layoutOrder)
        return create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = COLORS.muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = text,
            LayoutOrder = layoutOrder,
        }, self.body)
    end

    function GUI:createAction(text, layoutOrder, callback)
        local button = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = COLORS.surfaceHigh,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = true,
            LayoutOrder = layoutOrder,
        }, self.body)
        addCorner(button, 8)

        create("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.fromOffset(12, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextColor3 = COLORS.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = text,
        }, button)

        button.Activated:Connect(function()
            if callback then
                local ok, err = pcall(callback)
                if not ok then
                    self:setMessage(tostring(err), 3)
                end
            end
        end)
        return button
    end

    function GUI:createIslandGrid(layoutOrder)
        local places = self.teleport:list()
        local rows = math.ceil(#places / 2)
        local grid = create("Frame", {
            Size = UDim2.new(1, 0, 0, rows * 40),
            BackgroundTransparency = 1,
            LayoutOrder = layoutOrder,
        }, self.body)

        local layout = Instance.new("UIGridLayout")
        layout.CellSize = UDim2.new(0.5, -4, 0, 34)
        layout.CellPadding = UDim2.fromOffset(8, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = grid

        for index, name in ipairs(places) do
            local button = create("TextButton", {
                BackgroundColor3 = COLORS.surface,
                BorderSizePixel = 0,
                Text = name,
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
                TextColor3 = COLORS.text,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextWrapped = false,
                AutoButtonColor = true,
                LayoutOrder = index,
            }, grid)
            addCorner(button, 7)
            button.Activated:Connect(function()
                local ok, err = self.teleport:to(name)
                if ok then
                    self:setMessage("Teleported to " .. name, 3)
                else
                    self:setMessage(tostring(err or "Teleport failed"), 3)
                end
            end)
        end
        return grid
    end

    function GUI:build(screen)
        local viewport = Util.getViewport()
        local size = computeSize(viewport)

        self.panel = create("Frame", {
            Name = "Panel",
            Size = UDim2.fromOffset(48, 48),
            Position = UDim2.fromOffset(0, 0),
            BackgroundColor3 = COLORS.bg,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = false,
            ZIndex = 1,
        }, screen)
        addCorner(self.panel, 12)
        addStroke(self.panel, COLORS.stroke, 1, 0)

        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new(Color3.fromRGB(22, 22, 26), Color3.fromRGB(7, 7, 8))
        gradient.Rotation = 90
        gradient.Parent = self.panel

        self.content = create("Frame", {
            Name = "Content",
            Size = UDim2.fromOffset(size.X, size.Y),
            Position = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 1,
        }, self.panel)

        local header = create("Frame", {
            Name = "Header",
            Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
            BackgroundTransparency = 1,
            Active = true,
        }, self.content)

        local badge = create("TextLabel", {
            Size = UDim2.fromOffset(30, 17),
            Position = UDim2.fromOffset(PANEL_PADDING, 14),
            BackgroundColor3 = Color3.fromRGB(34, 9, 11),
            BorderSizePixel = 0,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = COLORS.accent,
            Text = "KM",
        }, header)
        addCorner(badge, 4)
        addStroke(badge, COLORS.accent, 1, 0.75)

        create("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0),
            Position = UDim2.fromOffset(PANEL_PADDING + 40, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = COLORS.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = "FISCH FARM",
        }, header)

        local closeButton = create("TextButton", {
            Size = UDim2.fromOffset(28, 28),
            Position = UDim2.new(1, -PANEL_PADDING - 28, 0, 9),
            BackgroundColor3 = COLORS.surfaceHigh,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Text = "X",
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = COLORS.muted,
            AutoButtonColor = true,
        }, header)
        addCorner(closeButton, 7)
        closeButton.Activated:Connect(function()
            self:close()
        end)

        create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.fromOffset(0, HEADER_HEIGHT - 1),
            BackgroundColor3 = COLORS.stroke,
            BorderSizePixel = 0,
        }, self.content)

        self.body = create("ScrollingFrame", {
            Name = "Body",
            Size = UDim2.new(1, 0, 1, -(HEADER_HEIGHT + FOOTER_HEIGHT)),
            Position = UDim2.fromOffset(0, HEADER_HEIGHT),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = COLORS.accent,
            ScrollBarImageTransparency = 0.35,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, self.content)
        addPadding(self.body, PANEL_PADDING, PANEL_PADDING, 10, 10)

        local ok, err = pcall(function()
            self.body.AutomaticCanvasSize = Enum.AutomaticSize.Y
        end)
        if not ok then
            Util.warn("AutomaticCanvasSize unavailable: %s", tostring(err))
            self.body.CanvasSize = UDim2.new(0, 0, 0, 2400)
        end

        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 8)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = self.body

        local order = 1
        self:createSection("FISHING", order)
        order = order + 1

        self:createToggle("Auto fish", order, function()
            return self.autoFish:isRunning()
        end, function()
            self.autoFish:toggle()
        end)
        order = order + 1

        self:createToggle("Auto shake", order, function()
            return Config.Fishing.AutoShake
        end, function()
            Config.Fishing.AutoShake = not Config.Fishing.AutoShake
        end)
        order = order + 1

        self:createToggle("Force catch at 3s", order, function()
            return Config.Fishing.ForceCatch
        end, function()
            Config.Fishing.ForceCatch = not Config.Fishing.ForceCatch
        end)
        order = order + 1

        self:createToggle("Drive reel progress", order, function()
            return Config.Fishing.DriveProgress
        end, function()
            Config.Fishing.DriveProgress = not Config.Fishing.DriveProgress
        end)
        order = order + 1

        self:createToggle("Auto equip rod", order, function()
            return Config.Fishing.AutoEquipRod
        end, function()
            Config.Fishing.AutoEquipRod = not Config.Fishing.AutoEquipRod
        end)
        order = order + 1

        self:createSection("TOOLS", order)
        order = order + 1

        self:createAction("Dump remotes and rod", order, function()
            local text = Remotes.dump()
            Util.log("%s", "\n" .. text)
            local rod = Util.getEquippedRod()
            if rod then
                Util.log("%s", "\n" .. Remotes.dumpTool(rod))
            end
            local copied = false
            if type(setclipboard) == "function" then
                copied = pcall(setclipboard, text)
            end
            self:setMessage(copied and "Dump copied to clipboard" or "Dump printed to console", 4)
        end)
        order = order + 1

        self:createAction("Unload script", order, function()
            if self.options.onUnload then
                self.options.onUnload()
            end
        end)
        order = order + 1

        self:createSection("ISLANDS", order)
        order = order + 1
        self:createIslandGrid(order)

        local footer = create("Frame", {
            Name = "Footer",
            Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT),
            Position = UDim2.new(0, 0, 1, -FOOTER_HEIGHT),
            BackgroundColor3 = COLORS.bg,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
        }, self.content)

        create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.fromOffset(0, 0),
            BackgroundColor3 = COLORS.stroke,
            BorderSizePixel = 0,
        }, footer)

        self.statusLabel = create("TextLabel", {
            Size = UDim2.new(1, -PANEL_PADDING * 2, 1, 0),
            Position = UDim2.fromOffset(PANEL_PADDING, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = COLORS.muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
            TextWrapped = true,
            Text = "",
        }, footer)

        self.toggleButton = create("TextButton", {
            Name = "Toggle",
            Size = UDim2.fromOffset(48, 48),
            Position = UDim2.fromOffset(20, 140),
            BackgroundColor3 = COLORS.bg,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 2,
        }, screen)
        addCorner(self.toggleButton, 10)
        addStroke(self.toggleButton, COLORS.accent, 1.5, 0.45)

        local toggleGradient = Instance.new("UIGradient")
        toggleGradient.Color = ColorSequence.new(Color3.fromRGB(26, 26, 30), Color3.fromRGB(4, 4, 5))
        toggleGradient.Rotation = 90
        toggleGradient.Parent = self.toggleButton

        create("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 20,
            TextColor3 = COLORS.accent,
            Text = "KM",
        }, self.toggleButton)

        self.toggleDot = create("Frame", {
            Size = UDim2.fromOffset(7, 7),
            Position = UDim2.new(1, -11, 0, 4),
            BackgroundColor3 = COLORS.ok,
            BorderSizePixel = 0,
            Visible = false,
        }, self.toggleButton)
        addCorner(self.toggleDot, 999)

        self:makeDraggable(self.toggleButton, self.toggleButton, function()
            self:toggle()
        end)
        self:makeDraggable(self.panel, header, nil)

        self:refresh()
    end

    function GUI:makeDraggable(frame, handle, onTap)
        handle.InputBegan:Connect(function(input)
            if not self.mounted then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if handle ~= self.toggleButton and not self.open then
                    return
                end
                self.drag = {
                    frame = frame,
                    startInput = Vector2.new(input.Position.X, input.Position.Y),
                    startPosition = frame.Position,
                    moved = false,
                    onTap = onTap,
                }
            end
        end)
    end

    function GUI:bindInput()
        Util.track(UserInputService.InputChanged:Connect(function(input)
            local drag = self.drag
            if not drag or not self.mounted then
                return
            end
            if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local position = Vector2.new(input.Position.X, input.Position.Y)
            local delta = position - drag.startInput
            if not drag.moved and delta.Magnitude > 6 then
                drag.moved = true
            end
            if drag.moved then
                local viewport = Util.getViewport()
                local size = drag.frame.AbsoluteSize
                local x = Util.clamp(drag.startPosition.X.Offset + delta.X, 0, math.max(0, viewport.X - size.X))
                local y = Util.clamp(drag.startPosition.Y.Offset + delta.Y, 0, math.max(0, viewport.Y - size.Y))
                drag.frame.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
            end
        end))

        Util.track(UserInputService.InputEnded:Connect(function(input)
            local drag = self.drag
            if not drag then
                return
            end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            self.drag = nil
            if not self.mounted then
                return
            end
            if drag.frame == self.panel and drag.moved then
                self.openPosition = self.panel.Position
            end
            if not drag.moved and drag.onTap then
                drag.onTap()
            end
        end))

        Util.track(UserInputService.InputBegan:Connect(function(input, processed)
            if processed or not self.mounted then
                return
            end
            if input.KeyCode == Config.UI.ToggleKey then
                self:toggle()
            end
        end))
    end

    function GUI:refresh()
        for _, widget in ipairs(self.toggles) do
            local active = false
            local ok, result = pcall(widget.getter)
            if ok then
                active = result == true
            end
            local color = active and COLORS.ok or COLORS.off
            widget.circle.BackgroundColor3 = color
            if widget.stroke then
                widget.stroke.Color = color
            end
        end

        if self.toggleDot then
            local running = self.autoFish:isRunning()
            self.toggleDot.Visible = running
            self.toggleDot.BackgroundColor3 = running and COLORS.ok or COLORS.off
        end

        if self.statusLabel then
            local lines = {}
            if self.message and os.clock() < self.message.expires then
                lines[#lines + 1] = self.message.text
            end
            lines[#lines + 1] = self.autoFish:getStatus()
            local lastFish = self.autoFish:getLastFish()
            if lastFish then
                lines[#lines + 1] = "Last catch: " .. tostring(lastFish)
            end
            self.statusLabel.Text = table.concat(lines, "\n")
        end
    end

    function GUI:playTween(instance, properties, duration)
        if self.tween then
            pcall(function()
                self.tween:Cancel()
            end)
            self.tween = nil
        end

        local info = TweenInfo.new(duration or 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        local ok, tween = pcall(function()
            return TweenService:Create(instance, info, properties)
        end)
        if ok and tween then
            self.tween = tween
            tween:Play()
            return tween
        end

        for key, value in pairs(properties) do
            pcall(function()
                instance[key] = value
            end)
        end
        return nil
    end

    function GUI:open()
        if not self.mounted or self.open then
            return
        end
        self.open = true

        local viewport = Util.getViewport()
        local size = computeSize(viewport)
        self.content.Size = UDim2.fromOffset(size.X, size.Y)

        local center = self.toggleButton.AbsolutePosition + self.toggleButton.AbsoluteSize / 2
        self.panel.Size = UDim2.fromOffset(48, 48)
        self.panel.Position = UDim2.fromOffset(center.X - 24, center.Y - 24)
        self.panel.Visible = true
        pcall(function()
            self.panel.GroupTransparency = 1
        end)

        local targetPosition
        if self.openPosition then
            targetPosition = clampPosition(self.openPosition, size, viewport)
        else
            targetPosition = UDim2.fromOffset(
                math.floor((viewport.X - size.X) / 2),
                math.floor(math.max(48, (viewport.Y - size.Y) / 2))
            )
        end

        self:playTween(self.panel, {
            Size = UDim2.fromOffset(size.X, size.Y),
            Position = targetPosition,
            GroupTransparency = 0,
        }, 0.28)

        self:refresh()
    end

    function GUI:close()
        if not self.mounted or not self.open then
            return
        end
        self.open = false
        self.drag = nil

        local center = self.toggleButton.AbsolutePosition + self.toggleButton.AbsoluteSize / 2
        local targetPosition = UDim2.fromOffset(center.X - 24, center.Y - 24)
        local tween = self:playTween(self.panel, {
            Size = UDim2.fromOffset(48, 48),
            Position = targetPosition,
            GroupTransparency = 1,
        }, 0.22)

        if tween then
            tween.Completed:Connect(function()
                if not self.open and self.panel then
                    self.panel.Visible = false
                end
            end)
        else
            self.panel.Visible = false
        end
    end

    function GUI:toggle()
        if self.open then
            self:close()
        else
            self:open()
        end
    end

    function GUI:isOpen()
        return self.open
    end

    function GUI:applyViewport()
        if not self.mounted or not self.content then
            return
        end
        local viewport = Util.getViewport()
        local size = computeSize(viewport)
        self.content.Size = UDim2.fromOffset(size.X, size.Y)
        if self.open then
            self.panel.Size = UDim2.fromOffset(size.X, size.Y)
            if self.openPosition then
                self.panel.Position = clampPosition(self.openPosition, size, viewport)
                self.openPosition = self.panel.Position
            else
                self.panel.Position = UDim2.fromOffset(
                    math.floor((viewport.X - size.X) / 2),
                    math.floor(math.max(48, (viewport.Y - size.Y) / 2))
                )
            end
        end
    end

    function GUI:startRefresh(gen)
        task.spawn(function()
            while self.mounted and self.destroyGeneration == gen do
                local ok, err = pcall(self.refresh, self)
                if not ok then
                    Util.warn("GUI refresh error: %s", tostring(err))
                end
                task.wait(0.2)
            end
        end)
    end

    function GUI:mount()
        if self.mounted then
            return
        end

        local player = Players.LocalPlayer
        if not player then
            Util.warn("No LocalPlayer, GUI cannot mount")
            return
        end
        local playerGui = player:WaitForChild("PlayerGui")
        local existing = playerGui:FindFirstChild("FischFarmGui")
        if existing then
            existing:Destroy()
        end

        self.destroyGeneration = self.destroyGeneration + 1
        local gen = self.destroyGeneration

        local screen = create("ScreenGui", {
            Name = "FischFarmGui",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            DisplayOrder = 999,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Enabled = true,
        }, playerGui)
        self.screen = screen
        self.mounted = true

        self:build(screen)
        self:bindInput()
        self:startRefresh(gen)

        local camera = workspace.CurrentCamera
        if camera then
            Util.track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                self:applyViewport()
            end))
        end

        Util.log("GUI mounted")
    end

    function GUI:destroy()
        self.mounted = false
        self.destroyGeneration = self.destroyGeneration + 1
        self.open = false
        self.drag = nil
        if self.tween then
            pcall(function()
                self.tween:Cancel()
            end)
            self.tween = nil
        end
        if self.screen then
            self.screen:Destroy()
            self.screen = nil
        end
    end

    return GUI
end

-- ==========================================
-- Entry Point (Main)
-- ==========================================
local Config = __require("Config")
local Util = __require("Util")
local Remotes = __require("Remotes")
local AutoFish = __require("AutoFish")
local Teleport = __require("Teleport")
local GUI = __require("GUI")

local Main = {}

function Main.unloadCurrent()
    if type(getgenv) ~= "function" then
        return
    end
    local ok, env = pcall(getgenv)
    if not ok or type(env) ~= "table" then
        return
    end
    local previous = env.FischFarmUnload
    if type(previous) == "function" then
        pcall(previous)
    end
end

function Main.unload(state)
    if not state or state.unloaded then
        return
    end
    state.unloaded = true

    pcall(function()
        state.autoFish:stop()
    end)
    pcall(function()
        state.gui:destroy()
    end)
    Util.disconnectAll()

    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then
            if env.FischFarm == state then
                env.FischFarm = nil
            end
            if env.FischFarmUnload == state.unload then
                env.FischFarmUnload = nil
            end
        end
    end

    Util.log("Unloaded")
end

function Main.run()
    Main.unloadCurrent()

    Util.log("%s v%s loading", Config.Name, Config.Version)

    Remotes.init()

    local autoFish = AutoFish.new()
    autoFish:installHooks()

    local teleport = Teleport.new()
    local state = {
        autoFish = autoFish,
        teleport = teleport,
        gui = nil,
        unloaded = false,
    }
    state.unload = function()
        Main.unload(state)
    end

    local gui = GUI.new(autoFish, teleport, {
        onUnload = state.unload,
    })
    state.gui = gui
    gui:mount()

    if Config.AutoStart then
        autoFish:start()
    end

    if Config.Debug then
        Util.log("%s", Remotes.dump())
    end

    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then
            env.FischFarm = state
            env.FischFarmUnload = state.unload
        end
    end

    Util.notify(Config.Name, "Loaded. Tap KM to open.", 4)
    Util.log("Loaded")
    return state
end

return Main.run()

