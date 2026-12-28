local SCRIPT = [==[
local VERSION=23
local env=(getgenv and getgenv()) or _G

-- Останавливаем предыдущий экземпляр и помечаем, какая версия работает
if type(env.AutoFarmStop)=="function" then
 pcall(env.AutoFarmStop)
end

env.AutoFarmVersion=VERSION
env.AutoFarmJob=game.JobId

-- Сохранение настроек: файл переживает смену сервера и перезаход в игру.
-- Если writefile недоступен, настройки хранятся хотя бы в getgenv до выхода.
local HttpService=game:GetService("HttpService")
local SETTINGS_FILE="AutoFarmSettings.json"

local settings={
 speed=50,        -- скорость движения к мобу
 noclip=false,    -- ручной noclip
 aim=false,       -- авто-наведение
 antiStuck=false, -- антизастревание
 height=-8,       -- высота относительно моба (минус = ниже)
 dist=0,          -- расстояние от моба (плюс = впереди, минус = сзади)
 slot=2,          -- какой слот держать в руках (1-9)
 tp=false,        -- false = ходьба к мобу, true = мгновенный телепорт
 remote=true,     -- ключи и двери берём без телепорта (запасной способ: с телепортом)
 buff=true,       -- авто-выбор баффов после зачистки
 buffPick=4,      -- какой вариант брать: 1, 2, 3 или 4 = случайный
 buffGui="",      -- (не используется)
 slotTools={},     -- имена предметов по слотам, запоминаются между серверами
 keyDelay=.2,     -- пауза между клавишами способностей (сек)
 cycleDelay=.3,   -- пауза между циклами способностей (сек)
 clickDelay=.1,   -- удержание и пауза левой кнопки мыши (сек)
 keepDist=true,   -- держаться подальше от остальных мобов, чтобы не окружили
 keepRadius=10,   -- на сколько studs отталкиваться от каждого стороннего моба
 skillKeys="F,F,C,V", -- какие клавиши жать по очереди (через запятую), редактируется в меню
 waypoints={},    -- сохранённые точки карты: имя -> {x=,y=,z=}
 followEnabled=false, -- следовать за игроком, кнопка в меню
 followName="",   -- ник/имя игрока, за которым следовать
 aggroRadius=40,  -- в режиме следования: мобы ближе этого радиуса - атакуем, иначе просто идём за игроком
 tpMaxJump=0,     -- 0 = в режиме телепорта скачок всегда мгновенный; >0 = подбегать, если дальше этого (studs)
 eventStages="",  -- точки подземелья по порядку, через запятую (имя содержит...), пусто = выключено
 platformName="", -- имя платформы, на которую нужно встать, чтобы заспавнились мобы (пусто = выключено)
 platformWait=5,  -- сколько секунд стоять на платформе и ждать
 orbitEnabled=false, -- кружить вокруг моба вместо фиксированной точки
 orbitRadius=8,   -- радиус орбиты вокруг моба (studs)
 orbitSpeed=60,   -- скорость вращения вокруг моба (градусов/сек)
 retreatEnabled=false, -- отступать при низком HP
 retreatMode=false,    -- false = назад от моба, true = вниз (под карту)
 retreatHP=30,    -- при каком % HP начинать отступать
 retreatRecoverHP=80, -- при каком % HP возвращаться в бой
 retreatDist=15   -- на сколько studs отступать (назад) или вниз (под карту)
}

local function loadSettings()
 local data=nil

 pcall(function()
  if readfile and isfile and isfile(SETTINGS_FILE) then
   data=HttpService:JSONDecode(readfile(SETTINGS_FILE))
  end
 end)

 if type(data)~="table" and type(env.AutoFarmSettings)=="table" then
  data=env.AutoFarmSettings
 end

 if type(data)=="table" then
  for key,default in pairs(settings) do
   local value=data[key]

   if value~=nil and type(value)==type(default) then
    settings[key]=value
   end
  end
 end

 settings.speed=math.clamp(settings.speed,5,1000)
 settings.height=math.clamp(settings.height,-50,50)
 settings.dist=math.clamp(settings.dist,-50,50)
 settings.slot=math.floor(math.clamp(settings.slot,1,9))
 settings.buffPick=math.floor(math.clamp(settings.buffPick,1,4))
 settings.keyDelay=math.clamp(settings.keyDelay,0,2)
 settings.cycleDelay=math.clamp(settings.cycleDelay,0,3)
 settings.clickDelay=math.clamp(settings.clickDelay,.02,1)
 settings.keepRadius=math.clamp(settings.keepRadius,0,40)

 if type(settings.skillKeys)~="string" or settings.skillKeys=="" then
  settings.skillKeys="F,F,C,V"
 end

 if type(settings.waypoints)~="table" then
  settings.waypoints={}
 end

 for name,pos in pairs(settings.waypoints) do
  if type(name)~="string"
  or type(pos)~="table"
  or type(pos.x)~="number" or type(pos.y)~="number" or type(pos.z)~="number" then
   settings.waypoints[name]=nil
  end
 end

 settings.aggroRadius=math.clamp(settings.aggroRadius,5,150)
 settings.tpMaxJump=math.clamp(settings.tpMaxJump,0,300)

 if type(settings.eventStages)~="string" then
  settings.eventStages=""
 end

 if type(settings.platformName)~="string" then
  settings.platformName=""
 end

 settings.platformWait=math.clamp(settings.platformWait,1,60)
 settings.orbitRadius=math.clamp(settings.orbitRadius,2,60)
 settings.orbitSpeed=math.clamp(settings.orbitSpeed,5,360)
 settings.retreatHP=math.clamp(settings.retreatHP,5,90)
 settings.retreatRecoverHP=math.clamp(settings.retreatRecoverHP,10,100)
 settings.retreatDist=math.clamp(settings.retreatDist,5,200)

 for key,value in pairs(settings.slotTools) do
  if type(value)~="string" then
   settings.slotTools[key]=nil
  end
 end
end

local function saveSettings()
 env.AutoFarmSettings=settings

 pcall(function()
  if writefile then
   writefile(SETTINGS_FILE,HttpService:JSONEncode(settings))
  end
 end)
end

loadSettings()

-- После перехода на другой сервер скрипт запускается очень рано:
-- ждём, пока игра полностью загрузится (иначе окна и объекты ещё не созданы)
if not game:IsLoaded() then
 game.Loaded:Wait()
end

local P=game:GetService("Players")
local R=game:GetService("RunService")
local V=game:GetService("VirtualInputManager")
local RS=game:GetService("ReplicatedStorage")
local Core=game:GetService("CoreGui")
local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local me=P.LocalPlayer
local pg=me:WaitForChild("PlayerGui")

-- PlayerGui могли пересоздать после загрузки: берём актуальный
local function refreshPg()
 local current=me:FindFirstChildOfClass("PlayerGui")

 if current then
  pg=current
 end
end

-- Remote-объекты берём напрямую (без FindFirstChild), но только в момент вызова,
-- внутри pcall. Папка Knit.Services создаётся игрой не сразу после входа,
-- а в лобби часть Remote (например VoteOn) вообще отсутствует: обращение
-- на старте роняло весь скрипт ("Services is not a valid member of Knit").

pcall(function()
 local old=Core:FindFirstChild("AutoFarm")
 if old then old:Destroy() end
end)

local on=false
local target=nil
local follow=nil
local retryBusy=false
local startedCount=0
local interacting=false
local keyDone=false
local doorDone=false
local slotBusy=false
local slotIndex=settings.slot
local slotName=settings.slotTools[tostring(slotIndex)] -- имя предмета этого слота (если уже узнали)
local lastEquipAt=0
local missingSince=0
local startedAt=os.clock()

-- Таблица "имя клавиши" -> KeyCode, для разбора списка клавиш из меню
local KEYCODE_BY_NAME={}

for _,item in ipairs(Enum.KeyCode:GetEnumItems()) do
 KEYCODE_BY_NAME[item.Name:upper()]=item
end

-- Разбирает строку вида "F,F,C,V" в список KeyCode; неизвестные клавиши
-- пропускаются. Возвращает список и "чистую" строку (без ошибок пользователя)
local function parseSkillKeys(text)
 local list={}
 local clean={}

 for token in text:gmatch("[^,]+") do
  token=token:gsub("^%s+",""):gsub("%s+$","")
  local key=KEYCODE_BY_NAME[token:upper()]

  if key then
   table.insert(list,key)
   table.insert(clean,token:upper())
  end
 end

 return list,table.concat(clean,",")
end

local skillKeys=select(1,parseSkillKeys(settings.skillKeys)) -- список клавиш для attackSkills
local skillKeysStr=settings.skillKeys                        -- та же строка для показа в меню

local SLOT_KEYS={
 Enum.KeyCode.One,
 Enum.KeyCode.Two,
 Enum.KeyCode.Three,
 Enum.KeyCode.Four,
 Enum.KeyCode.Five,
 Enum.KeyCode.Six,
 Enum.KeyCode.Seven,
 Enum.KeyCode.Eight,
 Enum.KeyCode.Nine
}
local characterVersion=0
local lastPick=0

-- Настройки телепорта к мобу
local noclipEnabled=settings.noclip -- ручной noclip, кнопка в меню
local aimEnabled=settings.aim       -- авто-наведение, кнопка в меню
local antiStuckEnabled=settings.antiStuck -- антизастревание, кнопка в меню
local teleportMode=settings.tp    -- false = ходьба, true = телепорт, кнопка в меню
local remotePick=settings.remote  -- подбор ключей и дверей без телепорта, кнопка в меню
local buffEnabled=settings.buff   -- авто-выбор баффов, кнопка в меню
local buffPick=settings.buffPick  -- 1, 2, 3 или 4 (случайный)
local knownBuffGui=settings.buffGui -- имя окна баффов, запомненное раньше
local remoteFails=0               -- сколько раз подряд не сработал подбор на расстоянии
local keyDelay=settings.keyDelay   -- пауза между клавишами способностей
local cycleDelay=settings.cycleDelay -- пауза между циклами способностей
local clickDelay=settings.clickDelay -- темп кликов мыши
local keepDistEnabled=settings.keepDist -- держать дистанцию от других мобов, кнопка в меню
local KEEP_RADIUS=settings.keepRadius   -- желаемый минимум studs до стороннего моба
local runId=0            -- номер запуска (чтобы старые циклы не жили после STOP/START)
local OFFSET_Y=settings.height   -- высота точки остановки относительно моба (минус = ниже)
local OFFSET_DIST=settings.dist   -- расстояние от моба по горизонтали (плюс = впереди, минус = сзади)
local MOVE_SPEED=settings.speed   -- скорость "бега" к мобу, studs/сек (меньше = плавнее)
local ARRIVE_DIST=1.5     -- считаем, что дошли, когда ближе этого расстояния
local CHECK_WINDOW=.4     -- как часто сверяем пройденный путь с ожидаемым (сек)
local MIN_PROGRESS=.5     -- прошли меньше этой доли ожидаемого пути = застряли
local NOCLIP_TIME=2       -- сколько секунд авто-noclip держится после включения
local REPOSITION_DIST=6   -- телепорт снова, только если ушли дальше от точки (studs)
local TP_MAX_JUMP=settings.tpMaxJump -- 0 = всегда мгновенный скачок; >0 = подбегать, если дальше (кнопками в меню)
local TARGET_TIMEOUT=25   -- если моб не умирает столько секунд, берём другого (0 = выключено)
local followEnabled=settings.followEnabled -- следовать за игроком, кнопка в меню
local followName=settings.followName       -- ник/имя игрока
local AGGRO_RADIUS=settings.aggroRadius    -- радиус, в котором мобы важнее слежения за игроком
local followTarget=nil                     -- HumanoidRootPart игрока, за которым идём сейчас

-- Разбирает "Lever,Switch,Altar" в список подстрок по порядку (нижний регистр)
local function parseStages(text)
 local list={}

 for token in text:gmatch("[^,]+") do
  token=token:gsub("^%s+",""):gsub("%s+$","")
  if token~="" then table.insert(list,token:lower()) end
 end

 return list
end

local eventStagesStr=settings.eventStages      -- строка, как в поле меню
local eventStages=parseStages(eventStagesStr)  -- тот же список, разобранный
local eventIndex=1                             -- какой этап сейчас проходим

local platformName=settings.platformName:lower() -- имя платформы (нижний регистр), пусто = выключено
local platformWait=settings.platformWait         -- сколько секунд ждать на платформе
local platformDone=false                         -- уже встали в этом подземелье

local orbitEnabled=settings.orbitEnabled -- кружить вокруг моба, кнопка в меню
local ORBIT_RADIUS=settings.orbitRadius  -- радиус орбиты (studs)
local ORBIT_SPEED=settings.orbitSpeed    -- градусов в секунду
local orbitAngle=math.random(0,359)      -- текущий угол на орбите

local retreatEnabled=settings.retreatEnabled -- отступать при низком HP, кнопка в меню
local retreatMode=settings.retreatMode       -- false = назад, true = вниз
local RETREAT_HP=settings.retreatHP          -- % HP, при котором начинаем отступать
local RETREAT_RECOVER_HP=settings.retreatRecoverHP -- % HP, при котором возвращаемся в бой
local RETREAT_DIST=settings.retreatDist      -- studs назад/вниз
local retreating=false                       -- сейчас в отступлении

local tpTarget=nil
local lastTP=0
local lostAt=0
local targetSince=0
local gliding=false
local autoNoclip=false
local lastGlide=0
local winStart=0
local winPos=nil
local winDist=0
local autoUntil=0

-- Возвращает HumanoidRootPart моба, если он жив и лежит в workspace.Mobs
local function mobRoot(m)
 local folder=workspace:FindFirstChild("Mobs")
 if not folder or not m or not m:IsA("Model") then return nil end
 if not m:IsDescendantOf(folder) then return nil end

 local h=m:FindFirstChildOfClass("Humanoid")
 local t=m:FindFirstChild("HumanoidRootPart")

 if h and t and h.Health>0 then return t end
 return nil
end

-- Ищет игрока по имени/отображаемому имени (без учёта регистра) и возвращает
-- HumanoidRootPart его персонажа, если тот жив
local function followRoot()
 if not followEnabled or followName=="" then return nil end

 local lname=followName:lower()

 for _,plr in ipairs(P:GetPlayers()) do
  if plr~=me and (plr.Name:lower()==lname or plr.DisplayName:lower()==lname) then
   local c=plr.Character
   local hum=c and c:FindFirstChildOfClass("Humanoid")
   local r=c and c:FindFirstChild("HumanoidRootPart")

   if hum and r and hum.Health>0 then return r end
  end
 end

 return nil
end

-- Удержание на месте (нулевая скорость), чтобы не падать между телепортами
local holdAtt=nil
local holdVel=nil

local function ensureHold(root)
 if holdVel and holdVel.Parent==root then return end

 if holdVel then holdVel:Destroy() end
 if holdAtt then holdAtt:Destroy() end

 holdAtt=Instance.new("Attachment")
 holdAtt.Parent=root

 holdVel=Instance.new("LinearVelocity")
 holdVel.Attachment0=holdAtt
 holdVel.MaxForce=math.huge
 holdVel.VectorVelocity=Vector3.zero
 holdVel.Parent=root
end

local function releaseHold()
 if holdVel then holdVel:Destroy() holdVel=nil end
 if holdAtt then holdAtt:Destroy() holdAtt=nil end
end

local g=Instance.new("ScreenGui")
g.Name="AutoFarm"
g.ResetOnSpawn=false
g.IgnoreGuiInset=true
g.Parent=Core

local f=Instance.new("Frame",g)
f.Size=UDim2.fromOffset(165,320)
f.Position=UDim2.new(.5,-82,.5,0)
f.BackgroundColor3=Color3.fromRGB(35,35,45)
f.Active=true
f.Draggable=true

local status=Instance.new("TextLabel",f)
status.Size=UDim2.new(1,0,0,25)
status.Text="AUTO FARM ON"
status.TextColor3=Color3.new(1,1,1)
status.BackgroundTransparency=1
status.TextSize=14

local ver=Instance.new("TextLabel",f)
ver.Size=UDim2.fromOffset(30,14)
ver.Position=UDim2.new(1,-32,0,2)
ver.Text="v"..VERSION
ver.TextSize=10
ver.TextColor3=Color3.fromRGB(160,160,160)
ver.BackgroundTransparency=1

local stop=Instance.new("TextButton",f)
stop.Size=UDim2.fromOffset(75,32)
stop.Position=UDim2.fromOffset(85,280)
stop.Text="STOP"
stop.TextColor3=Color3.new(1,1,1)
stop.BackgroundColor3=Color3.fromRGB(160,40,40)

local dbg=Instance.new("TextLabel",f)
dbg.Size=UDim2.new(1,-10,0,34)
dbg.Position=UDim2.fromOffset(5,28)
dbg.Text=""
dbg.TextColor3=Color3.fromRGB(200,200,200)
dbg.BackgroundTransparency=1
dbg.TextSize=11
dbg.TextWrapped=true

-- Прокручиваемая область с настройками (меню не вылезает за экран)
local body=Instance.new("ScrollingFrame",f)
body.Position=UDim2.fromOffset(0,65)
body.Size=UDim2.new(1,0,0,210)
body.BackgroundTransparency=1
body.BorderSizePixel=0
body.ScrollBarThickness=4
body.CanvasSize=UDim2.new(0,0,0,1060)

local UI={}

-- Строка "минус / значение / плюс"
local function makeRow(y)
 local minus=Instance.new("TextButton",body)
 minus.Size=UDim2.fromOffset(35,26)
 minus.Position=UDim2.fromOffset(5,y)
 minus.Text="-"
 minus.TextColor3=Color3.new(1,1,1)
 minus.BackgroundColor3=Color3.fromRGB(60,60,80)

 local label=Instance.new("TextLabel",body)
 label.Size=UDim2.fromOffset(75,26)
 label.Position=UDim2.fromOffset(45,y)
 label.TextColor3=Color3.new(1,1,1)
 label.BackgroundTransparency=1
 label.TextSize=12

 local plus=Instance.new("TextButton",body)
 plus.Size=UDim2.fromOffset(35,26)
 plus.Position=UDim2.fromOffset(125,y)
 plus.Text="+"
 plus.TextColor3=Color3.new(1,1,1)
 plus.BackgroundColor3=Color3.fromRGB(60,60,80)

 return minus,label,plus
end

-- Кнопка-переключатель на всю ширину
local function makeToggle(y)
 local button=Instance.new("TextButton",body)
 button.Size=UDim2.new(1,-10,0,26)
 button.Position=UDim2.fromOffset(5,y)
 button.TextSize=11
 button.TextColor3=Color3.new(1,1,1)
 return button
end

UI.speedMinus,UI.speedLabel,UI.speedPlus=makeRow(0)
UI.heightMinus,UI.heightLabel,UI.heightPlus=makeRow(30)
UI.distMinus,UI.distLabel,UI.distPlus=makeRow(60)
UI.noclipBtn=makeToggle(90)
UI.aimBtn=makeToggle(120)
UI.stuckBtn=makeToggle(150)
UI.slotMinus,UI.slotLabel,UI.slotPlus=makeRow(180)
UI.modeBtn=makeToggle(210)
UI.pickBtn=makeToggle(240)
UI.buffBtn=makeToggle(270)
UI.buffMinus,UI.buffLabel,UI.buffPlus=makeRow(300)
UI.scanBtn=makeToggle(330)
UI.keyMinus,UI.keyLabel,UI.keyPlus=makeRow(360)
UI.cycMinus,UI.cycLabel,UI.cycPlus=makeRow(390)
UI.clkMinus,UI.clkLabel,UI.clkPlus=makeRow(420)
UI.keepBtn=makeToggle(450)
UI.keepMinus,UI.keepLabel,UI.keepPlus=makeRow(480)

UI.comboBox=Instance.new("TextBox",body)
UI.comboBox.Size=UDim2.new(1,-10,0,26)
UI.comboBox.Position=UDim2.fromOffset(5,510)
UI.comboBox.Text=skillKeysStr
UI.comboBox.PlaceholderText="F,F,C,V"
UI.comboBox.ClearTextOnFocus=false
UI.comboBox.TextColor3=Color3.new(1,1,1)
UI.comboBox.BackgroundColor3=Color3.fromRGB(25,25,33)
UI.comboBox.TextSize=12

UI.comboBtn=makeToggle(540)
UI.comboBtn.Text="СОХРАНИТЬ КОМБО"
UI.comboBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

-- Сохранённые точки карты: имя + запомнить/телепорт/удалить/список.
-- Координаты привязаны к конкретной карте/инстансу: если подземелье
-- генерируется заново при повторном заходе, старые точки могут не подойти.
UI.wpBox=Instance.new("TextBox",body)
UI.wpBox.Size=UDim2.new(1,-10,0,26)
UI.wpBox.Position=UDim2.fromOffset(5,570)
UI.wpBox.Text="P1"
UI.wpBox.PlaceholderText="имя точки"
UI.wpBox.ClearTextOnFocus=false
UI.wpBox.TextColor3=Color3.new(1,1,1)
UI.wpBox.BackgroundColor3=Color3.fromRGB(25,25,33)
UI.wpBox.TextSize=12

UI.wpSaveBtn=Instance.new("TextButton",body)
UI.wpSaveBtn.Size=UDim2.fromOffset(48,26)
UI.wpSaveBtn.Position=UDim2.fromOffset(5,600)
UI.wpSaveBtn.Text="ЗАПОМНИТЬ"
UI.wpSaveBtn.TextSize=10
UI.wpSaveBtn.TextColor3=Color3.new(1,1,1)
UI.wpSaveBtn.BackgroundColor3=Color3.fromRGB(40,130,60)

UI.wpGoBtn=Instance.new("TextButton",body)
UI.wpGoBtn.Size=UDim2.fromOffset(48,26)
UI.wpGoBtn.Position=UDim2.fromOffset(58,600)
UI.wpGoBtn.Text="ИДТИ"
UI.wpGoBtn.TextSize=10
UI.wpGoBtn.TextColor3=Color3.new(1,1,1)
UI.wpGoBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

UI.wpDelBtn=Instance.new("TextButton",body)
UI.wpDelBtn.Size=UDim2.fromOffset(48,26)
UI.wpDelBtn.Position=UDim2.fromOffset(111,600)
UI.wpDelBtn.Text="УДАЛИТЬ"
UI.wpDelBtn.TextSize=10
UI.wpDelBtn.TextColor3=Color3.new(1,1,1)
UI.wpDelBtn.BackgroundColor3=Color3.fromRGB(160,40,40)

UI.wpListBtn=makeToggle(630)
UI.wpListBtn.Text="СПИСОК ТОЧЕК"
UI.wpListBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

UI.wpStatus=Instance.new("TextLabel",body)
UI.wpStatus.Size=UDim2.new(1,-10,0,20)
UI.wpStatus.Position=UDim2.fromOffset(5,660)
UI.wpStatus.Text=""
UI.wpStatus.TextSize=11
UI.wpStatus.TextColor3=Color3.fromRGB(180,180,180)
UI.wpStatus.BackgroundTransparency=1

UI.followBtn=makeToggle(690)

UI.followBox=Instance.new("TextBox",body)
UI.followBox.Size=UDim2.new(1,-10,0,26)
UI.followBox.Position=UDim2.fromOffset(5,720)
UI.followBox.Text=followName
UI.followBox.PlaceholderText="ник игрока"
UI.followBox.ClearTextOnFocus=false
UI.followBox.TextColor3=Color3.new(1,1,1)
UI.followBox.BackgroundColor3=Color3.fromRGB(25,25,33)
UI.followBox.TextSize=12

UI.followSaveBtn=makeToggle(750)
UI.followSaveBtn.Text="СОХРАНИТЬ ИГРОКА"
UI.followSaveBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

UI.aggroMinus,UI.aggroLabel,UI.aggroPlus=makeRow(780)
local tpjMinus,tpjLabel,tpjPlus=makeRow(810)

-- Этапы прохождения подземелья: список имён объектов по порядку
UI.stageBox=Instance.new("TextBox",body)
UI.stageBox.Size=UDim2.new(1,-10,0,26)
UI.stageBox.Position=UDim2.fromOffset(5,840)
UI.stageBox.Text=eventStagesStr
UI.stageBox.PlaceholderText="Lever,Switch,Altar"
UI.stageBox.ClearTextOnFocus=false
UI.stageBox.TextColor3=Color3.new(1,1,1)
UI.stageBox.BackgroundColor3=Color3.fromRGB(25,25,33)
UI.stageBox.TextSize=12

UI.stageBtn=makeToggle(870)
UI.stageBtn.Text="СОХРАНИТЬ ЭТАПЫ"
UI.stageBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

UI.scanPromptsBtn=makeToggle(900)
UI.scanPromptsBtn.Text="СКАН ТОЧЕК (ProximityPrompt)"
UI.scanPromptsBtn.TextSize=10
UI.scanPromptsBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

UI.scanNearbyBtn=makeToggle(930)
UI.scanNearbyBtn.Text="СКАН РЯДОМ (ближайшие части)"
UI.scanNearbyBtn.TextSize=10
UI.scanNearbyBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

-- Платформа: встать и подождать, пока заспавнятся мобы
UI.platformBox=Instance.new("TextBox",body)
UI.platformBox.Size=UDim2.new(1,-10,0,26)
UI.platformBox.Position=UDim2.fromOffset(5,960)
UI.platformBox.Text=settings.platformName
UI.platformBox.PlaceholderText="имя платформы"
UI.platformBox.ClearTextOnFocus=false
UI.platformBox.TextColor3=Color3.new(1,1,1)
UI.platformBox.BackgroundColor3=Color3.fromRGB(25,25,33)
UI.platformBox.TextSize=12

UI.platformBtn=makeToggle(990)
UI.platformBtn.Text="СОХРАНИТЬ ПЛАТФОРМУ"
UI.platformBtn.BackgroundColor3=Color3.fromRGB(60,60,80)

UI.platWaitMinus,UI.platWaitLabel,UI.platWaitPlus=makeRow(1020)

UI.startBtn=Instance.new("TextButton",f)
UI.startBtn.Size=UDim2.fromOffset(75,32)
UI.startBtn.Position=UDim2.fromOffset(5,280)
UI.startBtn.Text="START"
UI.startBtn.TextColor3=Color3.new(1,1,1)
UI.startBtn.BackgroundColor3=Color3.fromRGB(40,130,60)

local function press(k)
 V:SendKeyEvent(true,k,false,game)
 task.wait(.12)
 V:SendKeyEvent(false,k,false,game)
end

local function holdE(duration)
 V:SendKeyEvent(true,Enum.KeyCode.E,false,game)
 task.wait(duration)
 V:SendKeyEvent(false,Enum.KeyCode.E,false,game)
end

-- Подсказка исчезла/выключилась: ключ взят или дверь открыта
local function promptGone(entry)
 return not entry.prompt.Parent
  or not entry.prompt.Enabled
  or not entry.part.Parent
end

-- Нажимаем E, пока не пройдёт duration или пока подсказка не исчезнет
local function repeatE(duration,entry)
 local elapsed=0

 while on and elapsed<duration do
  press(Enum.KeyCode.E)
  task.wait(.3)
  elapsed=elapsed+.42

  if entry and promptGone(entry) then break end
 end
end

local function getRoot()
 local c=me.Character
 return c and c:FindFirstChild("HumanoidRootPart")
end

-- Универсальные точки прохождения подземелья (этапы), которые нужно
-- активировать по порядку, одну группу за другой: например сначала все
-- рычаги "Lever", потом "Switch", потом "Altar". Задаются в меню строкой
-- через запятую; пока список пуст, этот блок ничего не делает.
local function findEventPoints(substr)
 local list={}

 for _,obj in ipairs(workspace:GetDescendants()) do
  if obj.Name:lower():find(substr,1,true) then
   local prompt=obj:FindFirstChildWhichIsA("ProximityPrompt",true)
   local part=obj:IsA("BasePart") and obj
    or obj:FindFirstChildWhichIsA("BasePart",true)

   if prompt and part and part:IsA("BasePart") and prompt.Enabled then
    table.insert(list,{part=part,prompt=prompt})
   end
  end
 end

 return list
end

local function activateEventPoint(entry)
 -- сначала пробуем на расстоянии, как с ключами и дверями
 if remotePick and fireproximityprompt then
  for attempt=1,2 do
   if not on then return false end

   pcall(function()
    entry.prompt.HoldDuration=0
    fireproximityprompt(entry.prompt)
   end)

   task.wait(.4)
   if promptGone(entry) then return true end
  end
 end

 -- запасной способ: телепорт к точке и удержание E
 local root=getRoot()
 if not root then return false end

 interacting=true
 root.CFrame=entry.part.CFrame*CFrame.new(0,2,0)
 task.wait(.3)

 for attempt=1,3 do
  if not on then break end
  holdE(1.5)
  task.wait(.2)
  if promptGone(entry) then break end
 end

 interacting=false
 return promptGone(entry)
end

local function eventLoop(myRun)
 while on and myRun==runId do
  if #eventStages>0 and eventIndex<=#eventStages then
   local substr=eventStages[eventIndex]
   local points=findEventPoints(substr)

   if #points>0 then
    status.Text="EVENT "..eventIndex.."/"..#eventStages

    local allDone=true

    for _,entry in ipairs(points) do
     if not on then break end
     if not activateEventPoint(entry) then allDone=false end
    end

    if allDone then
     eventIndex=eventIndex+1
    end

    if on then status.Text="AUTO FARM ON" end
   end
  end

  task.wait(.5)
 end
end

-- Платформа, на которую нужно встать, чтобы через время заспавнились мобы.
-- В отличие от этапов выше, тут нет ProximityPrompt - просто становимся
-- сверху на нужную деталь и ждём PLATFORM_WAIT секунд.
local function findPlatform(substr)
 for _,obj in ipairs(workspace:GetDescendants()) do
  if obj:IsA("BasePart") and obj.Name:lower():find(substr,1,true) then
   return obj
  end
 end

 return nil
end

local function platformLoop(myRun)
 while on and myRun==runId do
  if platformName~="" and not platformDone then
   local part=findPlatform(platformName)

   if part then
    local root=getRoot()

    if root then
     interacting=true
     status.Text="GOING TO PLATFORM"

     local top=part.Position+Vector3.new(0,part.Size.Y/2+3,0)
     root.CFrame=CFrame.new(top)
     root.AssemblyLinearVelocity=Vector3.zero
     pcall(ensureHold,root)

     status.Text="WAITING ON PLATFORM"
     task.wait(platformWait)

     pcall(releaseHold)
     interacting=false
    end

    platformDone=true
    if on then status.Text="AUTO FARM ON" end
   end
  end

  task.wait(.5)
 end
end

-- Текущая позиция курсора: клики идут туда, где он уже стоит
local function mouseXY()
 local m=UIS:GetMouseLocation()
 return m.X,m.Y
end

-- Курсор над меню: автоклики на это время не шлём, иначе они мешают
-- нажимать кнопки (+, -, NOCLIP, STOP)
local function overGui()
 local m=UIS:GetMouseLocation()
 local p=f.AbsolutePosition
 local sz=f.AbsoluteSize

 return m.X>=p.X-10 and m.X<=p.X+sz.X+10
  and m.Y>=p.Y-10 and m.Y<=p.Y+sz.Y+10
end

-- Курсор свободен: над меню или зажат левый Ctrl (чтобы дотянуться до кнопок)
local function cursorFree()
 return overGui() or UIS:IsKeyDown(Enum.KeyCode.LeftControl)
end

-- Экранная точка цели; без цели - текущая позиция курсора
local function aimXY()
 local cam=workspace.CurrentCamera
 local t=target and target:FindFirstChild("HumanoidRootPart")

 if cam and t then
  local p=cam:WorldToViewportPoint(t.Position)
  return p.X,p.Y
 end

 return mouseXY()
end

-- Куда кликать: на цель при включённом наведении, иначе туда, где курсор
local function clickXY()
 if aimEnabled and not cursorFree() then
  return aimXY()
 end

 return mouseXY()
end

-- Экипировка второго слота
local function equippedTool()
 local c=me.Character
 return c and c:FindFirstChildOfClass("Tool")
end

local function waitTool(timeout)
 local t0=os.clock()

 while on and os.clock()-t0<timeout do
  local tool=equippedTool()
  if tool then return tool end
  task.wait(.1)
 end

 return nil
end

-- Держим нужный слот в руках. Чтобы не "мигать" (надел-снял):
--  * имя предмета слота запоминаем и сохраняем между серверами;
--  * жмём клавишу только если нужного предмета нет в руках дольше секунды;
--  * между нажатиями минимум 2.5 сек и первые 3 сек после запуска не жмём;
--  * ничего не делаем, пока рюкзак пуст.
local function ensureSlot()
 if slotBusy or not on then return end
 if os.clock()-startedAt<3 then return end

 local c=me.Character
 local hum=c and c:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health<=0 then return end

 local now=os.clock()
 local tool=equippedTool()

 -- нужный предмет уже в руках
 if slotName and tool and tool.Name==slotName then
  missingSince=0
  return
 end

 -- не нажимаем сразу: игра может надевать/снимать предмет сама
 if missingSince==0 then missingSince=now end
 if now-missingSince<1 then return end
 if now-lastEquipAt<2.5 then return end

 -- нечего экипировать (рюкзак ещё не загрузился)
 local backpack=me:FindFirstChildOfClass("Backpack")
 if not tool and not (backpack and #backpack:GetChildren()>0) then return end

 slotBusy=true
 lastEquipAt=now

 local index=slotIndex
 local before=tool and tool.Name
 status.Text="SELECTING SLOT "..index

 press(SLOT_KEYS[index])

 -- ждём, пока в руках что-то изменится
 local after=nil
 local deadline=os.clock()+1.5

 while on and os.clock()<deadline do
  local current=equippedTool()

  if current and current.Name~=before then
   after=current
   break
  end

  if not current and before then
   after=false
   break
  end

  task.wait(.1)
 end

 -- в руках было что-то и стало пусто: мы сняли нужный предмет, надеваем снова
 if after==false then
  press(SLOT_KEYS[index])
  after=waitTool(1.5)
 end

 -- запоминаем имя предмета этого слота (и сохраняем для следующих серверов)
 if after and index==slotIndex and slotName~=after.Name then
  slotName=after.Name
  settings.slotTools[tostring(index)]=slotName
  saveSettings()
 end

 slotBusy=false
 missingSince=0
 if on then status.Text="AUTO FARM ON" end
end

-- Диагностика, почему никто не выбрался в цели: сколько моделей в
-- workspace.Mobs и какой именно критерий у них не проходит
local function mobsDiag()
 local folder=workspace:FindFirstChild("Mobs")
 if not folder then return "no Mobs folder" end

 local total,notModel,noHum,noRoot,dead=0,0,0,0,0

 for _,n in ipairs(folder:GetChildren()) do
  total=total+1

  if not n:IsA("Model") then
   notModel=notModel+1
  else
   local h=n:FindFirstChildOfClass("Humanoid")
   local t=n:FindFirstChild("HumanoidRootPart")

   if not h then
    noHum=noHum+1
   elseif not t then
    noRoot=noRoot+1
   elseif h.Health<=0 then
    dead=dead+1
   end
  end
 end

 return "children="..total.." notModel="..notModel.." noHum="..noHum.." noRoot="..noRoot.." dead="..dead
end

local function nearest(r,skip)
 local folder=workspace:FindFirstChild("Mobs")
 if not folder then return nil end

 local best=nil
 local distance=math.huge

 for _,n in ipairs(folder:GetChildren()) do
  if n:IsA("Model") and n~=me.Character and n~=skip then
   local h=n:FindFirstChildOfClass("Humanoid")
   local t=n:FindFirstChild("HumanoidRootPart")

   if h and t and h.Health>0 then
    local d=(r.Position-t.Position).Magnitude
    if d<distance then
     best=n
     distance=d
    end
   end
  end
 end

 return best
end

-- Способности по очереди: первая сразу, дальше пауза 0.4 между клавишами
-- Способности по очереди: клавиши и их число задаются в меню (SKILLKEYS)
local function attackSkills()
 for i,k in ipairs(skillKeys) do
  if not on then return end
  if i>1 and keyDelay>0 then task.wait(keyDelay) end
  press(k)
 end
end

local function dungeonComplete()
 local screen=pg:FindFirstChild("DungeonComplete")
 if not screen then return false end
 if screen:IsA("ScreenGui") and not screen.Enabled then
  return false
 end

 local button=screen:FindFirstChild("RetryBtn",true)
 if not button or not button:IsA("GuiObject") then
  return false
 end

 local obj=button
 while obj and obj~=pg do
  if obj:IsA("GuiObject") and not obj.Visible then
   return false
  end
  if obj:IsA("ScreenGui") and not obj.Enabled then
   return false
  end
  obj=obj.Parent
 end

 return true
end

-- Событие старта подземелья: в лобби его может не быть, поэтому подключаемся
-- с повторами в отдельном потоке и не роняем весь скрипт
task.spawn(function()
 for attempt=1,150 do
  local ok=pcall(function()
   RS.ReplicatedStorage.Packages.Knit.Services.DungeonService.RE.DungeonStarted.OnClientEvent:Connect(function()
    startedCount=startedCount+1
    keyDone=false
    doorDone=false
    eventIndex=1
    platformDone=false
    target=nil
   end)
  end)

  if ok then break end
  task.wait(2)
 end
end)

local function startDungeon(tries)
 status.Text="STARTING DUNGEON"

 -- Папка Services появляется не сразу после входа: ждём её (до ~60 сек)
 local remote=nil

 for attempt=1,(tries or 30) do
  if not on then return end

  local found,result=pcall(function()
   return RS.ReplicatedStorage.Packages.Knit.Services.DungeonService.RF.StartDungeon
  end)

  if found and result then
   remote=result
   break
  end

  task.wait(2)
 end

 local ok=false

 if remote then
  ok=pcall(function()
   remote:InvokeServer()
  end)
 end

 if ok then
  status.Text="AUTO FARM ON"
 else
  status.Text="START ERROR"
 end
end

local function retryLoop(myRun)
 while on and myRun==runId do
  refreshPg()

  if dungeonComplete() and not retryBusy then
   retryBusy=true
   status.Text="RETRYING..."

   local before=startedCount

   local ok=pcall(function()
    RS.ReplicatedStorage.Packages.Knit.Services.PartyService.RF.VoteOn:InvokeServer("Retry")
   end)

   if ok then
    status.Text="WAITING..."
    local elapsed=0

    while on and elapsed<10 do
     if startedCount>before then break end
     task.wait(.5)
     elapsed=elapsed+.5
    end

    if on and startedCount==before then
     startDungeon(3)
    end
   else
    status.Text="RETRY ERROR"
   end

   while on and dungeonComplete() do
    task.wait(.5)
   end

   task.wait(2)
   retryBusy=false
  end

  task.wait(.5)
 end
end

local function findKey()
 local keys={}

 for _,obj in ipairs(workspace:GetDescendants()) do
  if obj.Name:lower()=="key" then
   local prompt=obj:FindFirstChildWhichIsA("ProximityPrompt",true)
   local part=obj:IsA("BasePart") and obj
    or obj:FindFirstChild("Handle",true)
    or obj:FindFirstChildWhichIsA("BasePart",true)

   if prompt and part and part:IsA("BasePart") and prompt.Enabled then
    table.insert(keys,{part=part,prompt=prompt})
   end
  end
 end

 return keys[2]
end

local function findDoors()
 local doors={}

 for _,obj in ipairs(workspace:GetDescendants()) do
  if obj.Name:lower()=="keyhole" then
   local prompt=obj:FindFirstChildWhichIsA("ProximityPrompt",true)
   local part=obj:IsA("BasePart") and obj
    or obj:FindFirstChildWhichIsA("BasePart",true)

   if prompt and part and part:IsA("BasePart") and prompt.Enabled then
    table.insert(doors,{part=part,prompt=prompt})
   end
  end
 end

 return doors
end

-- Использовать ProximityPrompt прямо на расстоянии, без телепорта и без нажатия E.
-- Возвращает true, если после нажатия подсказка исчезла/выключилась (ключ взят,
-- дверь открыта). Если не вышло, вызывающий код использует старый способ с телепортом.
local function remoteUse(entry,interval)
 if not remotePick or not fireproximityprompt then return false end

 -- два раза подряд не вышло: на расстоянии не работает, не тратим время
 if remoteFails>=2 then return false end

 local prompt=entry.prompt
 interval=interval or .5

 for attempt=1,2 do
  if not on then return false end

  pcall(function()
   prompt.HoldDuration=0
   fireproximityprompt(prompt)
  end)

  task.wait(interval)

  if promptGone(entry) then
   remoteFails=0
   return true
  end
 end

 remoteFails=remoteFails+1
 return false
end

local function collectKey()
 local key=findKey()
 if not key then return false end

 -- без телепорта: берём ключ прямо на расстоянии
 if remotePick then
  status.Text="PICKING KEY"

  if remoteUse(key,.4) then
   if on then status.Text="AUTO FARM ON" end
   return on
  end
 end

 -- запасной способ: телепорт к ключу и нажатия E
 local root=getRoot()
 if not root then return false end

 interacting=true
 status.Text="GOING TO KEY"

 root.CFrame=key.part.CFrame*CFrame.new(0,2,0)
 task.wait(.3)

 if on then
  status.Text="PICKING KEY"
  repeatE(5,key)
 end

 interacting=false
 return on
end

local function unlockDoors()
 local doors=findDoors()
 if #doors==0 then return false end

 for i,door in ipairs(doors) do
  if not on then break end

  -- без телепорта: открываем дверь прямо на расстоянии
  local opened=false

  if remotePick then
   status.Text="UNLOCKING DOOR "..i
   opened=remoteUse(door,.35)
  end

  -- запасной способ: телепорт к двери и удержание E
  if not opened then
   local root=getRoot()
   if not root then break end

   interacting=true

   status.Text="GOING TO DOOR "..i
   root.CFrame=door.part.CFrame*CFrame.new(0,0,-1)
   root.AssemblyLinearVelocity=Vector3.zero

   local attachment=Instance.new("Attachment")
   attachment.Parent=root

   local velocity=Instance.new("LinearVelocity")
   velocity.Attachment0=attachment
   velocity.MaxForce=math.huge
   velocity.VectorVelocity=Vector3.zero
   velocity.Parent=root

   task.wait(.5)

   if on then
    status.Text="UNLOCKING DOOR "..i

    for attempt=1,3 do
     if not on then break end
     holdE(1.5)
     task.wait(.2)

     if promptGone(door) then break end
    end
   end

   velocity:Destroy()
   attachment:Destroy()
   task.wait(.3)

   interacting=false
  end
 end

 if on then
  doorDone=true
  ensureSlot()
  task.wait(.2)
 end

 interacting=false
 if on then status.Text="AUTO FARM ON" end

 return on
end

local function keyDoorLoop(myRun)
 while on and myRun==runId do
  if not keyDone then
   if findKey() then
    if collectKey() and on then
     keyDone=true
    end
   end
  end

  -- ключ взят: сразу открываем двери, не ждём следующего круга
  if keyDone and not doorDone then
   if #findDoors()>0 then
    unlockDoors()
   end
  end

  task.wait(.3)
 end
end

-- Без столкновений: не застреваем в стенах/полу, пока бежим к мобу.
-- Отключаем CanCollide и на Stepped, и на Heartbeat, чтобы игра не успела
-- вернуть его. Удержание на месте (ensureHold) включается там же,
-- чтобы без столкновений не провалиться вниз.
local noclipConns={}
local noclipParts={}

local function applyNoclip()
 local c=me.Character
 if not c then return end

 local root=c:FindFirstChild("HumanoidRootPart")
 if root then pcall(ensureHold,root) end

 for _,part in ipairs(c:GetDescendants()) do
  if part:IsA("BasePart") and part.CanCollide then
   noclipParts[part]=true
   part.CanCollide=false
  end
 end
end

local function setNoclip(state)
 if state then
  if #noclipConns>0 then return end

  noclipConns[1]=R.Stepped:Connect(applyNoclip)
  noclipConns[2]=R.Heartbeat:Connect(applyNoclip)
 else
  for _,conn in ipairs(noclipConns) do
   conn:Disconnect()
  end

  noclipConns={}

  for part in pairs(noclipParts) do
   if part.Parent then part.CanCollide=true end
  end

  noclipParts={}
 end
end

-- Временный noclip, включённый автоматически (когда застряли)
local function endAuto()
 if autoNoclip then
  autoNoclip=false

  if not noclipEnabled then
   setNoclip(false)
  end
 end
end

-- Точка, куда идём: относительно моба по высоте и расстоянию.
-- По умолчанию (height=-8, dist=0) это точка на 8 studs под мобом.
-- Отталкивает точку назначения от других живых мобов (не от текущей цели),
-- чтобы персонаж не оказывался зажат между несколькими мобами. Считается
-- заново каждый раз: если сторонний моб подбежал ближе KEEP_RADIUS, точка
-- сдвигается от него, и персонаж сам отходит (через обычный glideStep).
local function applyKeepDistance(point)
 if not keepDistEnabled or KEEP_RADIUS<=0 then return point end

 local folder=workspace:FindFirstChild("Mobs")
 if not folder then return point end

 local push=Vector3.zero

 for _,m in ipairs(folder:GetChildren()) do
  if m~=target and m:IsA("Model") then
   local h=m:FindFirstChildOfClass("Humanoid")
   local mt=m:FindFirstChild("HumanoidRootPart")

   if h and mt and h.Health>0 then
    local flatPoint=Vector3.new(point.X,0,point.Z)
    local flatMob=Vector3.new(mt.Position.X,0,mt.Position.Z)
    local diff=flatPoint-flatMob
    local dist=diff.Magnitude

    if dist<.1 then
     push=push+Vector3.new(KEEP_RADIUS,0,0)
    elseif dist<KEEP_RADIUS then
     push=push+diff.Unit*(KEEP_RADIUS-dist)
    end
   end
  end
 end

 if push.Magnitude<=0 then return point end

 -- не уходим слишком далеко от самой цели из-за толпы мобов вокруг
 local maxPush=KEEP_RADIUS*1.5

 if push.Magnitude>maxPush then
  push=push.Unit*maxPush
 end

 return Vector3.new(point.X+push.X,point.Y,point.Z+push.Z)
end

-- Точка, куда идём: относительно моба по высоте и расстоянию.
-- По умолчанию (height=-8, dist=0) это точка на 8 studs под мобом.
local function goalFor(t)
 local look=t.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)

 if flat.Magnitude>.001 then
  flat=flat.Unit
 else
  flat=Vector3.zero
 end

 local point=t.Position+flat*OFFSET_DIST+Vector3.new(0,OFFSET_Y,0)

 return applyKeepDistance(point)
end

-- Антизастревание: каждые CHECK_WINDOW сек сравнивает, сколько персонаж
-- реально прошёл и сколько должен был при MOVE_SPEED. Если меньше доли
-- MIN_PROGRESS, на NOCLIP_TIME секунд включает noclip и затем выключает.
-- Работает, только если включено в меню и ручной noclip выключен.
local function antiStuck(root,dist)
 local now=os.clock()

 -- новое окно измерения: начало движения или пауза (ключи/двери, лаг)
 if not winPos or now-lastGlide>.5 then
  winStart=now
  winPos=root.Position
  winDist=dist
 end

 lastGlide=now

 if not antiStuckEnabled or noclipEnabled then
  endAuto()
  winStart=now
  winPos=root.Position
  winDist=dist
  return
 end

 if autoNoclip then
  if now>=autoUntil then
   endAuto()
   winStart=now
   winPos=root.Position
   winDist=dist
  end
 elseif now-winStart>=CHECK_WINDOW then
  local moved=(root.Position-winPos).Magnitude
  local expected=math.min(MOVE_SPEED*(now-winStart),winDist)

  if expected>2 and moved<expected*MIN_PROGRESS then
   autoNoclip=true
   autoUntil=now+NOCLIP_TIME
   setNoclip(true)
  end

  winStart=now
  winPos=root.Position
  winDist=dist
 end
end

-- Решение: какого моба бить и нужно ли к нему идти (раз в 0.2 сек)
local function farmStep()
 local root=getRoot()
 if not root then
  dbg.Text="NO ROOT"
  return
 end

 if not workspace:FindFirstChild("Mobs") then
  dbg.Text="NO workspace.Mobs"
  return
 end

 local prev=target
 local t=mobRoot(target)

 -- моб на месте и жив, но Humanoid/HRP на миг пропал: ждём до 0.5 сек
 if not t and target then
  local folder=workspace:FindFirstChild("Mobs")
  local h=target:FindFirstChildOfClass("Humanoid")

  if folder and target:IsDescendantOf(folder) and (not h or h.Health>0) then
   if lostAt==0 then lostAt=os.clock() end

   if os.clock()-lostAt<.5 then
    dbg.Text="WAIT..."
    return
   end
  end
 end

 if t then
  lostAt=0

  -- моб слишком долго не умирает: переходим к другому
  if TARGET_TIMEOUT>0 and os.clock()-targetSince>TARGET_TIMEOUT then
   local other=nearest(root,target)

   if other then
    target=other
    t=mobRoot(target)
   end
  end
 else
  -- цель мертва или исчезла: короткая пауза, затем следующая
  lostAt=0
  gliding=false
  endAuto()

  local candidate=nearest(root)

  if followEnabled then
   -- в режиме следования атакуем только мобов рядом, иначе просто идём за игроком
   local ct=candidate and candidate:FindFirstChild("HumanoidRootPart")

   if ct and (root.Position-ct.Position).Magnitude<=AGGRO_RADIUS then
    target=candidate
   else
    target=nil
   end
  else
   target=candidate
  end

  t=mobRoot(target)
 end

 if target~=prev then
  targetSince=os.clock()
 end

if not t then
  gliding=false
  endAuto()

  -- нет моба в зоне атаки: в режиме следования идём к игроку
  if followEnabled then
   local froot=followRoot()

   if froot then
    local fdesired=goalFor(froot)
    local fdist=(root.Position-fdesired).Magnitude

    if followTarget~=froot or (not gliding and fdist>REPOSITION_DIST) then
     gliding=true
     followTarget=froot
     tpTarget=nil
     winPos=nil
    end

    if noclipEnabled or autoNoclip then
     pcall(ensureHold,root)
    else
     pcall(releaseHold)
    end

    dbg.Text="FOLLOW "..followName.." d="..math.floor(fdist)..(gliding and " GO" or " AT")
    return
   end

   followTarget=nil
   dbg.Text="NO TARGET/PLAYER"
   return
  end

  followTarget=nil
  dbg.Text="NO TARGET ("..mobsDiag()..")"
  return
 end

 followTarget=nil

 -- идти к мобу: новая цель или моб ушёл дальше REPOSITION_DIST
 local desired=goalFor(t)
 local dist=(root.Position-desired).Magnitude

 if target~=tpTarget or (not gliding and dist>REPOSITION_DIST) then
  gliding=true
  tpTarget=target
  winPos=nil
 end


 -- Удержание (нулевая скорость через физику) нужно только когда у персонажа
 -- отключены столкновения (noclip), иначе оно мешает обычной ходьбе,
 -- не давая персонажу сдвинуться с места.
 if noclipEnabled or autoNoclip then
  pcall(ensureHold,root)
 else
  pcall(releaseHold)
 end

 dbg.Text=target.Name.." d="..math.floor(dist)..(gliding and " GO" or " AT")..(autoNoclip and " NC" or "")
end

-- Плавное перемещение каждый кадр: маленькие шаги со скоростью MOVE_SPEED
-- вместо одного далёкого телепорта. Когда дошли, ничего не пишем.
-- Орбита вокруг моба: вместо фиксированной точки (HEIGHT/DIST) персонаж
-- кружит вокруг цели на радиусе ORBIT_RADIUS, атакуя на ходу. Угол растёт
-- каждый кадр сам по себе, поэтому цель движения постоянно "уезжает" -
-- обычная логика gliding/ARRIVE_DIST для этого не подходит, движение
-- считается отдельно и включается, только когда glideStep ничего не делает.
local function orbitStep(dt)
 if not orbitEnabled or not on or interacting or retreating then return end

 local t=mobRoot(target)
 if not t then return end

 local root=getRoot()
 if not root then return end

 orbitAngle=orbitAngle+ORBIT_SPEED*dt
 local rad=math.rad(orbitAngle)
 local flat=Vector3.new(math.cos(rad),0,math.sin(rad))
 local desired=applyKeepDistance(t.Position+flat*ORBIT_RADIUS+Vector3.new(0,OFFSET_Y,0))

 if noclipEnabled or autoNoclip then
  pcall(ensureHold,root)
 else
  pcall(releaseHold)
 end

 if teleportMode and (TP_MAX_JUMP<=0 or (root.Position-desired).Magnitude<=TP_MAX_JUMP) then
  root.CFrame=CFrame.lookAt(desired,t.Position)
 else
  local offset=desired-root.Position
  local dist=offset.Magnitude

  if dist>0.05 then
   local step=math.min(dist,MOVE_SPEED*dt)
   root.CFrame=CFrame.lookAt(root.Position+offset.Unit*step,t.Position)
  else
   root.CFrame=CFrame.lookAt(root.Position,t.Position)
  end
 end

 root.AssemblyLinearVelocity=Vector3.zero
end

local function glideStep(dt)
 if orbitEnabled then return end
 if not gliding then return end

 local root=getRoot()
 local t=nil

 if target then
  t=mobRoot(target)
 elseif followTarget and followTarget.Parent then
  t=followTarget
 end

 if not root or not t then return end

 local desired=goalFor(t)
 local offset=desired-root.Position
 local dist=offset.Magnitude

 if dist<=ARRIVE_DIST then
  -- пришли: сразу ставим на точку
  gliding=false
  endAuto()
  root.CFrame=CFrame.lookAt(desired,t.Position)
  root.AssemblyLinearVelocity=Vector3.zero
  return
 end

 -- режим телепорта: если прыжок большой, сервер может его отклонять и
 -- "кикать" позицию обратно (поэтому раньше вдалеке телепорт как будто
 -- не срабатывал). Вместо одного огромного скачка подбегаем на скорости
 -- MOVE_SPEED и телепортируемся только на последнем, уже безопасном участке.
 if teleportMode and (TP_MAX_JUMP<=0 or dist<=TP_MAX_JUMP) then
  gliding=false
  endAuto()
  root.CFrame=CFrame.lookAt(desired,t.Position)
  root.AssemblyLinearVelocity=Vector3.zero
  return
 end

 antiStuck(root,dist)

 local step=math.min(dist,MOVE_SPEED*dt)
 local newPos=root.Position+offset.Unit*step

 root.CFrame=CFrame.lookAt(newPos,t.Position)
 root.AssemblyLinearVelocity=Vector3.zero
end

-- Бьём сразу, как только есть цель (не ждём, пока дойдём), но не во время
-- отступления при низком HP и не когда орбита сама уже рулит движением
