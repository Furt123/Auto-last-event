local success, Rayfield = pcall(function()
    return loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
end)

if not success or not Rayfield then
    warn("Rayfield не загрузился!")
    return
end

local Window = Rayfield:CreateWindow({
    Name = "Pet Hub | Lucky Raid 🍀",
    LoadingTitle = "Загрузка скрипта...",
    LoadingSubtitle = "TG @Artemkakaktys",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "PetHub",
        FileName = "LuckyRaid"
    }
})

local MainTab = Window:CreateTab("Main", 4483345998)

getgenv().AutoLever = false
getgenv().LeverEnabled = {false, false, false}

local MAX_DISTANCE = 1500
local Network = require(game.ReplicatedStorage.Library.Client.Network)

local function isActivated(lever)
    local handle = lever:FindFirstChild("Handle")
    if handle then
        return handle.Material == Enum.Material.Neon
    end
    return false
end

local function getDistance(hrp, lever)
    return (hrp.Position - lever:GetPivot().Position).Magnitude
end

local function getRooms()
    local ok, result = pcall(function()
        return game:GetService("Workspace").__THINGS.__INSTANCE_CONTAINER.Active.LuckyRaid.Rooms
    end)
    if ok and result then return result end
    return nil
end

local function waitUntilNear(lever, roomName, bossNum)
    while true do
        if not getgenv().AutoLever then return false end
        if not getgenv().LeverEnabled[bossNum] then return false end

        local char = game.Players.LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if not lever or not lever.Parent then
            print("Рычаг " .. roomName .. " уничтожен — новый рейд?")
            return false
        end

        if hrp then
            local dist = getDistance(hrp, lever)
            if dist <= MAX_DISTANCE then return true end
            print("Жду подхода к " .. roomName .. " | Дистанция: " .. math.floor(dist))
        end

        task.wait(0.5)
    end
end

MainTab:CreateToggle({
    Name = "Enable Auto Lever",
    CurrentValue = false,
    Flag = "AutoLeverToggle",
    Callback = function(Value)
        getgenv().AutoLever = Value
        print("AutoLever: " .. tostring(Value))
    end,
})

MainTab:CreateDivider()

local leverNames = {"Рычаг 1 (Boss1)", "Рычаг 2 (Boss2)", "Рычаг 3 (Boss3)"}

for i = 1, 3 do
    MainTab:CreateToggle({
        Name = leverNames[i],
        CurrentValue = false,
        Flag = "Lever" .. i .. "Toggle",
        Callback = function(Value)
            getgenv().LeverEnabled[i] = Value
            print(leverNames[i] .. ": " .. tostring(Value))
        end,
    })
end

Rayfield:LoadConfiguration()

task.spawn(function()
    while true do
        task.wait(0.5)

        if not getgenv().AutoLever then continue end

        local rooms = getRooms()
        if not rooms then
            warn("Комнаты не найдены, ждём...")
            continue
        end

        local lp = game.Players.LocalPlayer
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then continue end

        local allDone = true

        for bossNum, roomName in pairs({"Boss1", "Boss2", "Boss3"}) do
            if not getgenv().AutoLever then break end
            if not getgenv().LeverEnabled[bossNum] then continue end

            local room = rooms:FindFirstChild(roomName)
            if not room then continue end

            local lever = room:FindFirstChild("Lever")
            if not lever then continue end

            if isActivated(lever) then
                print(roomName .. " — уже активирован ✅")
                continue
            end

            allDone = false

            print("Ожидаю подхода к рычагу " .. roomName .. "...")
            local near = waitUntilNear(lever, roomName, bossNum)

            if not near then break end

            pcall(function()
                Network.Invoke("LuckyRaid_PullLever", bossNum)
            end)
            task.wait(0.5)

            lever = room:FindFirstChild("Lever")
            if lever and isActivated(lever) then
                Rayfield:Notify({
                    Title = "Pet Hub",
                    Content = "✅ " .. leverNames[bossNum] .. " активирован!",
                    Duration = 2,
                })
                print(roomName .. " активирован! Жду следующего...")
            else
                warn("⚠️ Рычаг " .. roomName .. " не сработал")
            end

            task.wait(1)
        end

        if allDone then
            print("Все выбранные рычаги активированы, жду нового рейда...")
            task.wait(3)
        end
    end
end)
