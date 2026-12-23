--[[
    AutoFarm v20 — Ultimate Multi-Damage
    Использует все возможные методы для многократного урона
]]

local SCRIPT = [[
-- Версия
local AutoFarmVersion = 20
getgenv().AutoFarmVersion = AutoFarmVersion

-- Сервисы
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

-- GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MultiDamageGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = game:GetService("CoreGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 400, 0, 300)
MainFrame.Position = UDim2.new(0.5, -200, 0.5, -150)
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 30)
Title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
Title.Text = "Ultimate Multi-Damage"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Parent = MainFrame

-- Настройки множителя
local MultiplierLabel = Instance.new("TextLabel")
MultiplierLabel.Size = UDim2.new(0, 150, 0, 30)
MultiplierLabel.Position = UDim2.new(0, 10, 0, 40)
MultiplierLabel.Text = "Множитель урона:"
MultiplierLabel.TextColor3 = Color3.new(1, 1, 1)
MultiplierLabel.Parent = MainFrame

local MultiplierBox = Instance.new("TextBox")
MultiplierBox.Size = UDim2.new(0, 80, 0, 30)
MultiplierBox.Position = UDim2.new(0, 170, 0, 40)
MultiplierBox.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
MultiplierBox.Text = "5"
MultiplierBox.TextColor3 = Color3.new(1, 1, 1)
MultiplierBox.Parent = MainFrame

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -20, 0, 30)
Status.Position = UDim2.new(0, 10, 0, 80)
Status.Text = "Статус: Активен"
Status.TextColor3 = Color3.fromRGB(0, 255, 0)
Status.Parent = MainFrame

local ToggleButton = Instance.new("TextButton")
ToggleButton.Size = UDim2.new(1, -20, 0, 40)
ToggleButton.Position = UDim2.new(0, 10, 0, 120)
ToggleButton.BackgroundColor3 = Color3.fromRGB(0, 128, 0)
ToggleButton.Text = "Выключить"
ToggleButton.TextColor3 = Color3.new(1, 1, 1)
ToggleButton.Parent = MainFrame

local DebugLabel = Instance.new("TextLabel")
DebugLabel.Size = UDim2.new(1, -20, 0, 120)
DebugLabel.Position = UDim2.new(0, 10, 0, 170)
DebugLabel.Text = "Debug: ожидание..."
DebugLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
DebugLabel.TextWrapped = true
DebugLabel.Parent = MainFrame

-- Переменные состояния
local isActive = true
local multiplier = 5
local methodsActive = {}

-- ==========================================
-- МЕТОД 1: Хук метатаблиц (дублирование пакетов)
-- ==========================================
local function method1_HookMetamethod()
    local success, result = pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local args = {...}
            local method = getnamecallmethod()
            
            -- Перехватываем FireServer для атак
            if method == "FireServer" and (self.Name:lower():find("attack") or 
                                          self.Name:lower():find("damage") or
                                          self.Name:lower():find("hit") or
                                          self.Name:lower():find("combat")) then
                -- Дублируем пакет multiplier раз
                if isActive then
                    for i = 1, multiplier do
                        spawn(function()
                            task.wait(i * 0.01)  -- Небольшая задержка между пакетами
                            if isActive then
                                oldNamecall(self, unpack(args))
                            end
                        end)
                    end
                end
            end
            
            return oldNamecall(self, ...)
        end))
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 2: Многократный вызов tool:Activate()
-- ==========================================
local function method2_MultiActivate()
    local success = pcall(function()
        RunService.Heartbeat:Connect(function()
            if not isActive then return end
            
            local character = player.Character
            if not character then return end
            
            local tool = character:FindFirstChildOfClass("Tool")
            if tool then
                -- Вызываем Activate multiplier раз за кадр
                for i = 1, multiplier do
                    if tool:FindFirstChild("Activated") then
                        tool:Activate()
                    end
                end
            end
        end)
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 3: Перехват RemoteEvent в Knit Services
-- ==========================================
local function method3_KnitRemoteHook()
    local success = pcall(function()
        local KnitServices = ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services")
        
        for _, service in ipairs(KnitServices:GetChildren()) do
            for _, remote in ipairs(service:GetChildren()) do
                if remote:IsA("RemoteEvent") then
                    local oldFireServer = remote.FireServer
                    remote.FireServer = function(self, ...)
                        -- Дублируем вызовы атак
                        if isActive and (remote.Name:lower():find("attack") or 
                                        remote.Name:lower():find("damage") or
                                        remote.Name:lower():find("hit")) then
                            for i = 1, multiplier do
                                spawn(function()
                                    task.wait(i * 0.01)
                                    oldFireServer(self, ...)
                                end)
                            end
                        else
                            oldFireServer(self, ...)
                        end
                    end
                elseif remote:IsA("RemoteFunction") then
                    local oldInvoke = remote.InvokeServer
                    remote.InvokeServer = function(self, ...)
                        -- Дублируем вызовы атак
                        if isActive and (remote.Name:lower():find("attack") or 
                                        remote.Name:lower():find("damage") or
                                        remote.Name:lower():find("hit")) then
                            local results = {}
                            for i = 1, multiplier do
                                spawn(function()
                                    task.wait(i * 0.01)
                                    table.insert(results, oldInvoke(self, ...))
                                end)
                            end
                            return results[1]  -- Возвращаем первый результат
                        else
                            return oldInvoke(self, ...)
                        end
                    end
                end
            end
        end
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 4: Перехват всех Remote в игре
-- ==========================================
local function method4_GlobalRemoteHook()
    local success = pcall(function()
        local function hookRemote(remote)
            if remote:IsA("RemoteEvent") then
                local oldFireServer = remote.FireServer
                remote.FireServer = function(self, ...)
                    if isActive and (remote.Name:lower():find("attack") or 
                                    remote.Name:lower():find("damage") or
                                    remote.Name:lower():find("hit") or
                                    remote.Name:lower():find("combat")) then
                        for i = 1, multiplier do
                            spawn(function()
                                task.wait(i * 0.01)
                                oldFireServer(self, ...)
                            end)
                        end
                    else
                        oldFireServer(self, ...)
                    end
                end
            elseif remote:IsA("RemoteFunction") then
                local oldInvoke = remote.InvokeServer
                remote.InvokeServer = function(self, ...)
                    if isActive and (remote.Name:lower():find("attack") or 
                                    remote.Name:lower():find("damage") or
                                    remote.Name:lower():find("hit") or
                                    remote.Name:lower():find("combat")) then
                        for i = 1, multiplier do
                            spawn(function()
                                task.wait(i * 0.01)
                                oldInvoke(self, ...)
                            end)
                        end
                        return oldInvoke(self, ...)
                    else
                        return oldInvoke(self, ...)
                    end
                end
            end
        end
        
        -- Сканируем все папки
        local function scanFolder(folder)
            for _, child in ipairs(folder:GetChildren()) do
                if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
                    hookRemote(child)
                elseif child:IsA("Folder") or child:IsA("Model") then
                    scanFolder(child)
                end
            end
        end
        
        scanFolder(ReplicatedStorage)
        scanFolder(game:GetService("Workspace"))
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 5: Перехват Knit GetService
-- ==========================================
local function method5_KnitServiceHook()
    local success = pcall(function()
        local Knit = require(ReplicatedStorage.Packages.Knit)
        local oldGetService = Knit.GetService
        
        Knit.GetService = function(self, serviceName)
            local service = oldGetService(self, serviceName)
            
            if service then
                -- Перехватываем методы сервиса
                for _, method in ipairs(service:GetMethods()) do
                    local oldMethod = service[method]
                    if type(oldMethod) == "function" then
                        service[method] = function(...)
                            -- Дублируем вызовы атак
                            if isActive and (method:lower():find("attack") or 
                                            method:lower():find("damage") or
                                            method:lower():find("hit")) then
                                for i = 1, multiplier do
                                    spawn(function()
                                        task.wait(i * 0.01)
                                        oldMethod(...)
                                    end)
                                end
                                return oldMethod(...)
                            end
                            return oldMethod(...)
                        end
                    end
                end
            end
            
            return service
        end
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 6: Быстрые клики (многократные)
-- ==========================================
local function method6_FastClicks()
    local success = pcall(function()
        UserInputService.InputBegan:Connect(function(input)
            if not isActive then return end
            
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                -- Отправляем несколько кликов
                local character = player.Character
                if character then
                    local tool = character:FindFirstChildOfClass("Tool")
                    if tool then
                        for i = 1, multiplier do
                            spawn(function()
                                task.wait(i * 0.01)
                                tool:Activate()
                            end)
                        end
                    end
                end
            end
        end)
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 7: Прямая модификация урона
-- ==========================================
local function method7_DamageModification()
    local success = pcall(function()
        spawn(function()
            while wait(0.1) do
                if not isActive then return end
                
                -- Ищем инструменты и модифицируем урон
                local character = player.Character
                if character then
                    for _, tool in ipairs(character:GetChildren()) do
                        if tool:IsA("Tool") then
                            -- Модифицируем атрибуты урона
                            for attr, value in pairs(tool:GetAttributes()) do
                                if attr:lower():find("damage") or attr:lower():find("dmg") then
                                    tool:SetAttribute(attr, value * multiplier)
                                end
                            end
                            
                            -- Модифицируем NumberValue
                            for _, child in ipairs(tool:GetChildren()) do
                                if child:IsA("NumberValue") and (child.Name:lower():find("damage") or child.Name:lower():find("dmg")) then
                                    child.Value = child.Value * multiplier
                                end
                            end
                        end
                    end
                end
            end
        end)
        return true
    end)
    return success
end

-- ==========================================
-- Запуск всех методов
-- ==========================================
local methods = {
    {"Метод 1: Хук метатаблиц", method1_HookMetamethod},
    {"Метод 2: Multi-Activate", method2_MultiActivate},
    {"Метод 3: Knit Remote Hook", method3_KnitRemoteHook},
    {"Метод 4: Global Remote Hook", method4_GlobalRemoteHook},
    {"Метод 5: Knit Service Hook", method5_KnitServiceHook},
    {"Метод 6: Fast Clicks", method6_FastClicks},
    {"Метод 7: Damage Mod", method7_DamageModification},
}

-- Запускаем все методы
for _, method in ipairs(methods) do
    local name = method[1]
    local func = method[2]
    
    local success = func()
    methodsActive[name] = success
    
    if success then
        print("[MultiDamage] " .. name .. " — активирован")
    else
        print("[MultiDamage] " .. name .. " — не поддерживается")
    end
end

-- Обновляем статус
local activeCount = 0
for _, active in pairs(methodsActive) do
    if active then activeCount = activeCount + 1 end
end

Status.Text = "Статус: Активен (" .. activeCount .. "/7 методов)"
DebugLabel.Text = "Debug: " .. activeCount .. " методов активно\n" ..
                   "Метод 1: " .. tostring(methodsActive["Метод 1: Хук метатаблиц"]) .. "\n" ..
                   "Метод 2: " .. tostring(methodsActive["Метод 2: Multi-Activate"]) .. "\n" ..
                   "Метод 3: " .. tostring(methodsActive["Метод 3: Knit Remote Hook"]) .. "\n" ..
                   "Метод 4: " .. tostring(methodsActive["Метод 4: Global Remote Hook"]) .. "\n" ..
                   "Метод 5: " .. tostring(methodsActive["Метод 5: Knit Service Hook"]) .. "\n" ..
                   "Метод 6: " .. tostring(methodsActive["Метод 6: Fast Clicks"]) .. "\n" ..
                   "Метод 7: " .. tostring(methodsActive["Метод 7: Damage Mod"])

-- Обновление множителя
MultiplierBox.FocusLost:Connect(function()
    local value = tonumber(MultiplierBox.Text)
    if value and value > 0 then
        multiplier = value
        DebugLabel.Text = "Множитель установлен: " .. multiplier
    else
        MultiplierBox.Text = "5"
        multiplier = 5
    end
end)

-- Кнопка вкл/выкл
ToggleButton.MouseButton1Click:Connect(function()
    isActive = not isActive
    if isActive then
        ToggleButton.Text = "Выключить"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(0, 128, 0)
        Status.Text = "Статус: Активен"
        Status.TextColor3 = Color3.fromRGB(0, 255, 0)
    else
        ToggleButton.Text = "Включить"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(128, 0, 0)
        Status.Text = "Статус: Неактивен"
        Status.TextColor3 = Color3.fromRGB(255, 0, 0)
    end
end)
]]

-- Запуск
loadstring(SCRIPT)()
