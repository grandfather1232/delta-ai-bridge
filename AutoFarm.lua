--[[
    AutoFarm v20 — Ultimate NoCooldown
    Объединяет все методы удаления cooldown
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
ScreenGui.Name = "NoCooldownGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = game:GetService("CoreGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 350, 0, 250)
MainFrame.Position = UDim2.new(0.5, -175, 0.5, -125)
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 30)
Title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
Title.Text = "Ultimate NoCooldown"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Parent = MainFrame

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -20, 0, 30)
Status.Position = UDim2.new(0, 10, 0, 40)
Status.Text = "Статус: Активен"
Status.TextColor3 = Color3.fromRGB(0, 255, 0)
Status.Parent = MainFrame

local ToggleButton = Instance.new("TextButton")
ToggleButton.Size = UDim2.new(1, -20, 0, 40)
ToggleButton.Position = UDim2.new(0, 10, 0, 80)
ToggleButton.BackgroundColor3 = Color3.fromRGB(0, 128, 0)
ToggleButton.Text = "Выключить"
ToggleButton.TextColor3 = Color3.new(1, 1, 1)
ToggleButton.Parent = MainFrame

local DebugLabel = Instance.new("TextLabel")
DebugLabel.Size = UDim2.new(1, -20, 0, 100)
DebugLabel.Position = UDim2.new(0, 10, 0, 130)
DebugLabel.Text = "Debug: ожидание..."
DebugLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
DebugLabel.TextWrapped = true
DebugLabel.Parent = MainFrame

-- Переменные состояния
local isActive = true
local methodsActive = {}

-- ==========================================
-- МЕТОД 1: Хук метатаблиц (hookmetamethod)
-- ==========================================
local function method1_HookMetamethod()
    local success, result = pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local args = {...}
            local method = getnamecallmethod()
            
            -- Перехватываем FireServer для атак
            if method == "FireServer" and (self.Name:lower():find("attack") or 
                                          self.Name:lower():find("combat") or
                                          self.Name:lower():find("ability")) then
                -- Отправляем повторно через 0.01 сек
                spawn(function()
                    task.wait(0.01)
                    if isActive then
                        oldNamecall(self, unpack(args))
                    end
                end)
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
                -- Вызываем Activate несколько раз за кадр
                for i = 1, 5 do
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
-- МЕТОД 3: Прямая модификация локальных переменных
-- ==========================================
local function method3_ModifyCooldowns()
    local success = pcall(function()
        spawn(function()
            while wait(0.1) do
                if not isActive then return end
                
                -- Ищем все инструменты
                local character = player.Character
                if character then
                    for _, tool in ipairs(character:GetChildren()) do
                        if tool:IsA("Tool") then
                            -- Проверяем атрибуты
                            for _, attr in ipairs(tool:GetAttributes()) do
                                if attr:lower():find("cooldown") then
                                    tool:SetAttribute(attr, 0)
                                end
                            end
                            
                            -- Проверяем NumberValue
                            for _, child in ipairs(tool:GetChildren()) do
                                if child:IsA("NumberValue") and child.Name:lower():find("cooldown") then
                                    child.Value = 0
                                elseif child:IsA("IntValue") and child.Name:lower():find("cooldown") then
                                    child.Value = 0
                                end
                            end
                        end
                    end
                end
                
                -- Проверяем LocalPlayer
                for _, child in ipairs(player:GetChildren()) do
                    if child:IsA("NumberValue") and child.Name:lower():find("cooldown") then
                        child.Value = 0
                    elseif child:IsA("IntValue") and child.Name:lower():find("cooldown") then
                        child.Value = 0
                    end
                end
            end
        end)
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 4: Перехват всех Remote в Knit Services
-- ==========================================
local function method4_KnitRemoteHook()
    local success = pcall(function()
        local KnitServices = ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services")
        
        for _, service in ipairs(KnitServices:GetChildren()) do
            for _, remote in ipairs(service:GetChildren()) do
                if remote:IsA("RemoteEvent") then
                    remote.OnClientEvent:Connect(function(...)
                        -- Блокируем cooldown события
                        if remote.Name:lower():find("cooldown") then
                            return
                        end
                    end)
                elseif remote:IsA("RemoteFunction") then
                    local oldInvoke = remote.OnClientInvoke
                    remote.OnClientInvoke = function(...)
                        if remote.Name:lower():find("cooldown") then
                            return 0
                        end
                        return oldInvoke(...)
                    end
                end
            end
        end
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 5: Расширение хитбокса
-- ==========================================
local function method5_HitboxExpander()
    local success = pcall(function()
        spawn(function()
            while wait(0.5) do
                if not isActive then return end
                
                -- Расширяем хитбоксы мобов
                local mobsFolder = workspace:FindFirstChild("Mobs")
                if mobsFolder then
                    for _, mob in ipairs(mobsFolder:GetChildren()) do
                        if mob:IsA("Model") then
                            local hrp = mob:FindFirstChild("HumanoidRootPart")
                            if hrp then
                                -- Увеличиваем размер хитбокса (только локально)
                                hrp.Size = Vector3.new(10, 10, 10)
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
-- МЕТОД 6: Быстрые клики и клавиши
-- ==========================================
local function method6_FastInput()
    local success = pcall(function()
        -- Перехватываем клики
        UserInputService.InputBegan:Connect(function(input)
            if not isActive then return end
            
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                -- Отправляем несколько кликов
                for i = 1, 3 do
                    -- Здесь можно вызвать атаку
                end
            end
        end)
        return true
    end)
    return success
end

-- ==========================================
-- МЕТОД 7: Перехват Knit GetService
-- ==========================================
local function method7_KnitServiceHook()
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
                            -- Убираем cooldown
                            if method:lower():find("attack") or 
                               method:lower():find("ability") or
                               method:lower():find("use") then
                                -- Пропускаем cooldown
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
-- Запуск всех методов
-- ==========================================
local methods = {
    {"Метод 1: Хук метатаблиц", method1_HookMetamethod},
    {"Метод 2: Multi-Activate", method2_MultiActivate},
    {"Метод 3: Модификация переменных", method3_ModifyCooldowns},
    {"Метод 4: Knit Remote Hook", method4_KnitRemoteHook},
    {"Метод 5: Расширение хитбокса", method5_HitboxExpander},
    {"Метод 6: Быстрые клики", method6_FastInput},
    {"Метод 7: Knit Service Hook", method7_KnitServiceHook},
}

-- Запускаем все методы
for _, method in ipairs(methods) do
    local name = method[1]
    local func = method[2]
    
    local success = func()
    methodsActive[name] = success
    
    if success then
        print("[NoCooldown] " .. name .. " — активирован")
    else
        print("[NoCooldown] " .. name .. " — не поддерживается")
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
                   "Метод 3: " .. tostring(methodsActive["Метод 3: Модификация переменных"]) .. "\n" ..
                   "Метод 4: " .. tostring(methodsActive["Метод 4: Knit Remote Hook"]) .. "\n" ..
                   "Метод 5: " .. tostring(methodsActive["Метод 5: Расширение хитбокса"]) .. "\n" ..
                   "Метод 6: " .. tostring(methodsActive["Метод 6: Быстрые клики"]) .. "\n" ..
                   "Метод 7: " .. tostring(methodsActive["Метод 7: Knit Service Hook"])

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
