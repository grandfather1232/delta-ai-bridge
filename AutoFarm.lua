--[[
    AutoFarm v20 — Меню просмотра предметов сервера
    Добавлено: окно "ПРЕДМЕТЫ" со списком всех предметов в ReplicatedStorage
]]

local SCRIPT = [[
-- Версия скрипта
local AutoFarmVersion = 20
getgenv().AutoFarmVersion = AutoFarmVersion

-- Настройки (заглушка, чтобы не ломать старый код)
local Settings = {}

-- GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AutoFarmGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = game:GetService("CoreGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 400, 0, 600)
MainFrame.Position = UDim2.new(0, 20, 0, 20)
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 30)
Title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
Title.Text = "Предметы сервера"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Parent = MainFrame

local ListFrame = Instance.new("ScrollingFrame")
ListFrame.Size = UDim2.new(1, -10, 1, -40)
ListFrame.Position = UDim2.new(0, 5, 0, 35)
ListFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
ListFrame.BorderSizePixel = 0
ListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
ListFrame.ScrollBarThickness = 5
ListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
ListFrame.Parent = MainFrame

-- Функция для получения всех предметов
local function GetAllItems()
    local items = {}
    
    -- Ищем в ReplicatedStorage
    local function scanFolder(folder, path)
        for _, child in ipairs(folder:GetChildren()) do
            if child:IsA("Tool") or child:IsA("Item") or child:IsA("Key") then
                table.insert(items, {
                    Name = child.Name,
                    Path = path .. "." .. child.Name,
                    Type = child.ClassName
                })
            elseif child:IsA("Folder") or child:IsA("Model") then
                scanFolder(child, path .. "." .. child.Name)
            end
        end
    end
    
    local repStorage = game:GetService("ReplicatedStorage")
    if repStorage then
        scanFolder(repStorage, "ReplicatedStorage")
    end
    
    -- Ищем в Workspace (если есть)
    local workspace = game:GetService("Workspace")
    if workspace:FindFirstChild("Items") then
        scanFolder(workspace.Items, "Workspace.Items")
    end
    
    return items
end

-- Заполнение списка
local function PopulateList()
    -- Очищаем старый список
    for _, child in ipairs(ListFrame:GetChildren()) do
        if child:IsA("TextLabel") or child:IsA("TextButton") then
            child:Destroy()
        end
    end
    
    local items = GetAllItems()
    local y = 0
    
    for _, item in ipairs(items) do
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, -10, 0, 25)
        row.Position = UDim2.new(0, 5, 0, y)
        row.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        row.Text = item.Name .. " [" .. item.Type .. "]"
        row.TextColor3 = Color3.new(1, 1, 1)
        row.TextSize = 14
        row.Parent = ListFrame
        
        -- При нажатии показываем путь (но не выдаём!)
        row.MouseButton1Click:Connect(function()
            -- Просто показываем информацию, без выдачи
            print("Предмет: " .. item.Name)
            print("Путь: " .. item.Path)
            print("Тип: " .. item.Type)
        end)
        
        y = y + 25
    end
    
    ListFrame.CanvasSize = UDim2.new(0, 0, 0, y)
end

-- Заполняем список при запуске
PopulateList()

-- Обновление каждые 5 секунд (на случай появления новых предметов)
spawn(function()
    while wait(5) do
        PopulateList()
    end
end)
]]

-- Запуск скрипта
loadstring(SCRIPT)()
