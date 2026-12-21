--[[
    ================================================================
      DEE KAA HUB | STANDALONE BLOX FRUITS SCRIPT
      Author      : Dee Kaa
      Architecture: 100% Independent Pure Lua (Zero External Loaders)
      UI System   : Draggable LogoHUD + Bilingual (VI / EN) + Theme Blue/White
    ================================================================
]]

-- // ==================== CAU HINH THUONG HIEU ====================
local CONFIG = {
    HubName       = "Dee Kaa Hub",
    Author        = "Dee Kaa",
    Version       = "v1.0 Standalone",
    -- Neu da upload logo len Roblox Creator Hub, dien "rbxassetid://SO_ID" vao day:
    LogoAssetId   = "",
    -- Hoac up file deekaa_logo.png len GitHub repo cua ban va dien link raw vao day (executor se tu tai qua getcustomasset):
    LogoImageUrl  = "https://raw.githubusercontent.com/gtakhia49-afk/DeeKaaRolboxFuit/main/deekaa_logo.png",
    ToggleKey     = Enum.KeyCode.RightShift,
    DefaultLang   = "VI", -- "VI" hoac "EN"
    RequireKey    = true,
    KeysUrl       = "https://raw.githubusercontent.com/gtakhia49-afk/DeeKaaRolboxFuit/main/keys.json",
    SavedKeyPath  = "DeeKaaHub/saved_key.txt",
}

-- // ==================== CLEANUP PHIEN CU ====================
local env = (getgenv and getgenv()) or _G
local CLEANUP_KEY = "DeeKaaHubCleanup"
if type(env[CLEANUP_KEY]) == "function" then
    pcall(env[CLEANUP_KEY])
end

-- // ==================== SERVICES ====================
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local Lighting          = game:GetService("Lighting")
local UserInputService  = game:GetService("UserInputService")
local VirtualUser       = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local function getUiParent()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then return hui end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and typeof(cg) == "Instance" then return cg end
    return PlayerGui
end

-- // ==================== STATE & CONNECTIONS ====================
local Alive = true
local Connections = {}
local ActiveTweens = {}
local EspObjects = {}
local Lang = CONFIG.DefaultLang

local State = {
    -- Farming
    AutoFarmLevel   = false,
    AutoFarmNearest = false,
    AutoFarmChest   = false,
    AutoFarmBoss    = false,
    BringMobs       = true,
    BringRadius     = 260,
    FastAttack      = true,
    AutoHaki        = true,
    TweenSpeed      = 320,
    FarmHeight      = 28,
    SafeMode        = true,
    WeaponType      = "Melee", -- Melee / Sword / Blox Fruit
    SelectedBoss    = "",

    -- Combat / Player
    WalkSpeed       = 16,
    EnableSpeed     = false,
    Fly             = false,
    FlySpeed        = 80,
    NoClip          = false,
    WalkOnWater     = false,
    InfEnergy       = false,

    -- Stats
    AutoStats       = false,
    StatTarget      = "Melee",
    StatAmount      = 3,

    -- Fruit & Raid
    AutoRandomFruit = false,
    AutoStoreFruit  = false,
    AutoCollectFruit= false,

    -- ESP & Visuals
    EspPlayer       = false,
    EspFruit        = false,
    EspChest        = false,
    FullBright      = false,
    NoFog           = false,
    AntiAFK         = true,
}

local function bind(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Connections, c)
    return c
end

-- // ==================== DUAL-MODE LOGO LOADER ====================
local function resolveLogoAsset()
    if CONFIG.LogoAssetId and CONFIG.LogoAssetId ~= "" and CONFIG.LogoAssetId ~= "rbxassetid://0" then
        return CONFIG.LogoAssetId
    end
    local getAsset = getcustomasset or getsynasset
    if type(getAsset) == "function" and type(writefile) == "function" and CONFIG.LogoImageUrl ~= "" and not CONFIG.LogoImageUrl:find("YOUR_GITHUB", 1, true) then
        local ok, asset = pcall(function()
            if type(makefolder) == "function" then pcall(makefolder, "DeeKaaHub") end
            local path = "DeeKaaHub/deekaa_logo.png"
            local hasFile = type(isfile) == "function" and isfile(path)
            if not hasFile then
                local raw = game:HttpGet(CONFIG.LogoImageUrl)
                if raw and #raw > 100 then
                    writefile(path, raw)
                end
            end
            if type(isfile) ~= "function" or isfile(path) then
                return getAsset(path)
            end
            return nil
        end)
        if ok and asset then return asset end
    end
    return nil
end

local ResolvedLogo = nil
local LogoTargets = {}
local function applyLogo(imgLabel)
    if not imgLabel then return end
    table.insert(LogoTargets, imgLabel)
    if ResolvedLogo then
        imgLabel.Image = ResolvedLogo
        imgLabel.ImageTransparency = 0
    end
end
task.spawn(function()
    local asset = resolveLogoAsset()
    if asset and Alive then
        ResolvedLogo = asset
        for _, lbl in ipairs(LogoTargets) do
            if lbl and lbl.Parent then
                lbl.Image = asset
                lbl.ImageTransparency = 0
                for _, ch in ipairs(lbl:GetChildren()) do
                    if ch:IsA("TextLabel") then ch.Visible = false end
                end
            end
        end
    end
end)

-- // ==================== SONG NGU (VI / EN) ====================
local L = {
    VI = {
        LoadingTitle   = "DEE KAA HUB · ĐANG KHỞI TẠO",
        LoadingSub     = "Tác giả: " .. CONFIG.Author .. " · Độc lập 100%",
        TabStatus      = "Thông Tin",
        TabFarm        = "Cày Cuốc",
        TabCombat      = "Nhân Vật",
        TabFruit       = "Trái & Raid",
        TabTeleport    = "Dịch Chuyển",
        TabMisc        = "Cài Đặt",
        SeaLabel       = "Biển Hiện Tại",
        LevelLabel     = "Cấp Độ",
        BeliLabel      = "Beli / Frag",
        MoonLabel      = "Trạng Thái Trăng",
        ServerCtrl     = "Điều Khiển Máy Chủ",
        Rejoin         = "Vào Lại Server",
        HopServer      = "Đổi Server Ngẫu Nhiên",
        HopLow         = "Đổi Server Ít Người",
        CopyJob        = "Sao Chép Job ID",
        RedeemCodes    = "Nhập Tất Cả Code",
        FarmMain       = "Tự Động Cày Cấp & Quái",
        AutoFarmLvl    = "Tự Động Cày Cấp (Auto Farm Level)",
        AutoFarmNear   = "Tự Động Đánh Quái Gần Nhất",
        AutoFarmChest  = "Tự Động Nhặt Rương",
        AutoFarmBoss   = "Tự Động Săn Boss Gần",
        BringMobs      = "Gom Quái (Bring Mobs)",
        FastAttack     = "Đánh Nhanh (Fast Attack)",
        AutoHaki       = "Tự Động Bật Haki Vũ Trang",
        WeaponSelect   = "Loại Vũ Khí",
        TweenSpeed     = "Tốc Độ Di Chuyển (Tween)",
        BringRadius    = "Bán Kính Gom Quái",
        PlayerMods     = "Chỉnh Sửa Nhân Vật",
        EnableSpeed    = "Bật Chạy Nhanh",
        EnableFly      = "Bật Bay (Fly)",
        NoClip         = "Xuyên Tường (NoClip)",
        WalkWater      = "Đi Trên Mặt Nước",
        InfEnergy      = "Năng Lượng Vô Hạn",
        StatsAuto      = "Tự Động Cộng Chỉ Số",
        StatTarget     = "Chỉ Số Mục Tiêu",
        FruitSection   = "Trái Ác Quỷ & Thức Tỉnh",
        AutoRandom     = "Tự Động Quay Trái",
        AutoStore      = "Tự Động Cất Trái Vào Kho",
        AutoCollect    = "Tự Động Nhặt Trái Rơi",
        OpenAwaken     = "Mở Chuyên Gia Thức Tỉnh",
        RainFruits     = "Mưa Trái Ác Quỷ (Hiệu Ứng)",
        EspSection     = "Hiển Thị (ESP)",
        EspPlayer      = "ESP Người Chơi",
        EspFruit       = "ESP Trái Ác Quỷ",
        EspChest       = "ESP Rương Báu",
        TpSection      = "Dịch Chuyển Biển & Đảo",
        TpSea1         = "Đến Sea 1 (Old World)",
        TpSea2         = "Đến Sea 2 (New World)",
        TpSea3         = "Đến Sea 3 (Third Sea)",
        MiscSection    = "Đồ Họa & Hệ Thống",
        FullBright     = "Sáng Tối Đa (Full Bright)",
        NoFog          = "Xóa Sương Mù",
        BoostFPS       = "Tối Ưu FPS / Giảm Lag",
        AntiAFK        = "Chống Treo Máy (Anti-AFK)",
        Unload         = "Gỡ Script (Unload)",
        AuthorNote     = "Tác giả: Dee Kaa · Phím tắt: RightShift",
    },
    EN = {
        LoadingTitle   = "DEE KAA HUB · INITIALIZING",
        LoadingSub     = "Author: " .. CONFIG.Author .. " · 100% Standalone",
        TabStatus      = "Status",
        TabFarm        = "Farming",
        TabCombat      = "Player",
        TabFruit       = "Fruit & Raid",
        TabTeleport    = "Teleport",
        TabMisc        = "Settings",
        SeaLabel       = "Current Sea",
        LevelLabel     = "Level",
        BeliLabel      = "Beli / Frag",
        MoonLabel      = "Moon Phase",
        ServerCtrl     = "Server Controls",
        Rejoin         = "Rejoin Server",
        HopServer      = "Hop Random Server",
        HopLow         = "Hop Lowest Players",
        CopyJob        = "Copy Job ID",
        RedeemCodes    = "Redeem All Codes",
        FarmMain       = "Auto Farm & Mobs",
        AutoFarmLvl    = "Auto Farm Level",
        AutoFarmNear   = "Auto Farm Nearest Mob",
        AutoFarmChest  = "Auto Farm Chests",
        AutoFarmBoss   = "Auto Farm Nearby Boss",
        BringMobs      = "Bring Mobs",
        FastAttack     = "Fast Attack",
        AutoHaki       = "Auto Buso Haki",
        WeaponSelect   = "Weapon Category",
        TweenSpeed     = "Tween Speed",
        BringRadius    = "Bring Radius",
        PlayerMods     = "Local Player Mods",
        EnableSpeed    = "Enable WalkSpeed",
        EnableFly      = "Enable Fly",
        NoClip         = "Enable NoClip",
        WalkWater      = "Walk on Water",
        InfEnergy      = "Infinite Energy",
        StatsAuto      = "Auto Add Stats",
        StatTarget     = "Target Stat",
        FruitSection   = "Devil Fruit & Raid",
        AutoRandom     = "Auto Random Fruit",
        AutoStore      = "Auto Store Fruit",
        AutoCollect    = "Auto Collect Dropped Fruit",
        OpenAwaken     = "Open Awakening Expert",
        RainFruits     = "Rain Fruits (Client Visual)",
        EspSection     = "ESP Visuals",
        EspPlayer      = "ESP Players",
        EspFruit       = "ESP Fruits",
        EspChest       = "ESP Chests",
        TpSection      = "Sea & Island Teleport",
        TpSea1         = "Travel to Sea 1",
        TpSea2         = "Travel to Sea 2",
        TpSea3         = "Travel to Sea 3",
        MiscSection    = "Graphics & System",
        FullBright     = "Full Bright",
        NoFog          = "Remove Sky Fog",
        BoostFPS       = "Boost FPS / Low CPU",
        AntiAFK        = "Anti-AFK",
        Unload         = "Unload Script",
        AuthorNote     = "Author: Dee Kaa · Toggle Key: RightShift",
    }
}

local TextBindings = {}
local function T(key)
    return (L[Lang] and L[Lang][key]) or L.EN[key] or key
end
local function bindText(obj, key, prefix)
    table.insert(TextBindings, {obj = obj, key = key, prefix = prefix or ""})
    obj.Text = (prefix or "") .. T(key)
end
local function refreshLanguage()
    for _, item in ipairs(TextBindings) do
        if item.obj and item.obj.Parent then
            item.obj.Text = item.prefix .. T(item.key)
        end
    end
end

-- // ==================== GAME HELPERS (BLOX FRUITS) ====================
local function getSea()
    local pid = game.PlaceId
    if pid == 2753915549 then return 1, "Sea 1 (First Sea)"
    elseif pid == 4442272183 then return 2, "Sea 2 (Second Sea)"
    elseif pid == 7449423635 then return 3, "Sea 3 (Third Sea)"
    end
    return 0, "PlaceId: " .. tostring(pid)
end

local function invokeCommF(...)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local comm = remotes and remotes:FindFirstChild("CommF_")
    if comm then
        return pcall(function(...)
            return comm:InvokeServer(...)
        end, ...)
    end
    return false, "No CommF_"
end

local function getChar()
    local ch = LocalPlayer.Character
    if not ch then return nil end
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.Health > 0 then
        return ch, hrp, hum
    end
    return nil
end

local function stopTweens()
    for _, tw in pairs(ActiveTweens) do
        pcall(function() tw:Cancel() end)
    end
    table.clear(ActiveTweens)
end

local function tweenTo(targetCFrame)
    local _, hrp = getChar()
    if not hrp then return end
    local dist = (hrp.Position - targetCFrame.Position).Magnitude
    if dist < 12 then
        hrp.CFrame = targetCFrame
        return
    end
    local speed = math.max(80, State.TweenSpeed)
    local duration = math.clamp(dist / speed, 0.08, 12)
    stopTweens()
    local tw = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = targetCFrame})
    table.insert(ActiveTweens, tw)
    tw:Play()
end

local function equipWeapon()
    local ch, _, hum = getChar()
    if not ch or not hum then return end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if not bp then return end
    local want = State.WeaponType
    for _, tool in ipairs(ch:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == want then return end
    end
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") and (tool.ToolTip == want or (want == "Melee" and tool.ToolTip == "")) then
            pcall(function() hum:EquipTool(tool) end)
            return
        end
    end
    -- Fallback: bat ky tool nao
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") then
            pcall(function() hum:EquipTool(tool) end)
            return
        end
    end
end

local function doFastAttack()
    local net = ReplicatedStorage:FindFirstChild("Modules")
    net = net and net:FindFirstChild("Net")
    local regAtk = net and net:FindFirstChild("RE/RegisterAttack")
    local regHit = net and net:FindFirstChild("RE/RegisterHit")
    local didHit = false
    if regAtk and regHit then
        local enemies = workspace:FindFirstChild("Enemies")
        local _, hrp = getChar()
        if enemies and hrp then
            local hits = {}
            local mainTarget = nil
            for _, mob in ipairs(enemies:GetChildren()) do
                local mHrp = mob:FindFirstChild("HumanoidRootPart")
                local mHum = mob:FindFirstChildOfClass("Humanoid")
                if mHrp and mHum and mHum.Health > 0 and (mHrp.Position - hrp.Position).Magnitude <= 75 then
                    if not mainTarget then mainTarget = mHrp end
                    table.insert(hits, {mob, mHrp})
                end
            end
            if mainTarget then
                pcall(function()
                    regAtk:FireServer(0.05)
                    regHit:FireServer(mainTarget, hits)
                    didHit = true
                end)
            end
        end
    end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(Vector2.new(640, 360))
    end)
end

local function bringMobsNear(anchorPos)
    if not State.BringMobs then return end
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return end
    pcall(function()
        if type(sethiddenproperty) == "function" then
            sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
        end
    end)
    for _, mob in ipairs(enemies:GetChildren()) do
        local mHrp = mob:FindFirstChild("HumanoidRootPart")
        local mHum = mob:FindFirstChildOfClass("Humanoid")
        if mHrp and mHum and mHum.Health > 0 then
            if (mHrp.Position - anchorPos).Magnitude <= State.BringRadius then
                pcall(function()
                    mHrp.CFrame = CFrame.new(anchorPos)
                    mHrp.Velocity = Vector3.zero
                    mHrp.CanCollide = false
                    mHrp.Size = Vector3.new(22, 22, 22)
                    mHum.WalkSpeed = 0
                    mHum.JumpPower = 0
                    mHum.PlatformStand = true
                end)
            end
        end
    end
end

-- Bang Quest Level theo tung Sea (tuong thich ca Sea 1, 2, 3)
local function getQuestDataForLevel(lvl)
    local sea = getSea()
    if sea == 1 then
        if lvl < 10 then return "BanditQuest1", 1, "Bandit", CFrame.new(1060, 17, 1547)
        elseif lvl < 15 then return "JungleQuest", 1, "Monkey", CFrame.new(-1598, 37, 153)
        elseif lvl < 30 then return "JungleQuest", 2, "Gorilla", CFrame.new(-1598, 37, 153)
        elseif lvl < 40 then return "BuggyQuest1", 1, "Pirate", CFrame.new(-1140, 4, 3829)
        elseif lvl < 60 then return "BuggyQuest1", 2, "Brute", CFrame.new(-1140, 4, 3829)
        elseif lvl < 75 then return "DesertQuest", 1, "Desert Bandit", CFrame.new(894, 7, 4392)
        elseif lvl < 90 then return "DesertQuest", 2, "Desert Officer", CFrame.new(894, 7, 4392)
        elseif lvl < 100 then return "SnowQuest", 1, "Snow Bandit", CFrame.new(1389, 87, -1298)
        elseif lvl < 120 then return "SnowQuest", 2, "Snowman", CFrame.new(1389, 87, -1298)
        elseif lvl < 150 then return "MarineQuest2", 1, "Chief Petty Officer", CFrame.new(-5039, 29, 4324)
        elseif lvl < 175 then return "SkyQuest", 1, "Sky Bandit", CFrame.new(-4839, 717, -2619)
        elseif lvl < 190 then return "SkyQuest", 2, "Dark Master", CFrame.new(-4839, 717, -2619)
        elseif lvl < 210 then return "PrisonerQuest", 1, "Prisoner", CFrame.new(5308, 2, 474)
        elseif lvl < 250 then return "PrisonerQuest", 2, "Dangerous Prisoner", CFrame.new(5308, 2, 474)
        elseif lvl < 300 then return "ColosseumQuest", 1, "Toga Warrior", CFrame.new(-1580, 7, -2987)
        elseif lvl < 375 then return "MagmaQuest", 1, "Military Soldier", CFrame.new(-5313, 12, 8515)
        elseif lvl < 450 then return "FishmanQuest", 1, "Fishman Warrior", CFrame.new(61122, 18, 1569)
        elseif lvl < 525 then return "SkyExp1Quest", 1, "God's Guard", CFrame.new(-4721, 845, -1953)
        elseif lvl < 625 then return "SkyExp2Quest", 1, "Royal Squad", CFrame.new(-7902, 5636, -1411)
        else return "FountainQuest", 1, "Galley Pirate", CFrame.new(5259, 39, 4050)
        end
    elseif sea == 2 then
        if lvl < 775 then return "Area1Quest", 1, "Raider", CFrame.new(-429, 73, 1836)
        elseif lvl < 875 then return "Area2Quest", 1, "Swan Pirate", CFrame.new(635, 73, 918)
        elseif lvl < 950 then return "MarineQuest3", 1, "Marine Lieutenant", CFrame.new(-2440, 73, -3216)
        elseif lvl < 1050 then return "ZombieQuest", 1, "Zombie", CFrame.new(-5497, 48, -795)
        elseif lvl < 1175 then return "SnowMountainQuest", 1, "Snow Trooper", CFrame.new(609, 401, -5372)
        elseif lvl < 1250 then return "IceSideQuest", 1, "Lab Subordinate", CFrame.new(-6064, 16, -4902)
        elseif lvl < 1350 then return "FireSideQuest", 1, "Magma Ninja", CFrame.new(-5428, 16, -5299)
        else return "ForgottenQuest", 1, "Sea Soldier", CFrame.new(-3054, 239, -10142)
        end
    elseif sea == 3 then
        if lvl < 1575 then return "PiratePortQuest", 1, "Pirate Millionaire", CFrame.new(-290, 44, 5580)
        elseif lvl < 1700 then return "AmazonQuest", 1, "Female Islander", CFrame.new(5832, 52, -1106)
        elseif lvl < 1825 then return "MarineTreeIsland", 1, "Marine Commodore", CFrame.new(2180, 29, -6737)
        elseif lvl < 1975 then return "DeepForestIsland3", 1, "Fishman Raider", CFrame.new(-10581, 332, -8761)
        elseif lvl < 2125 then return "HauntedQuest1", 1, "Reborn Skeleton", CFrame.new(-9479, 142, 5566)
        elseif lvl < 2250 then return "NutIslandQuest", 1, "Peanut Scout", CFrame.new(-2104, 38, -10194)
        elseif lvl < 2400 then return "ChocQuest1", 1, "Cocoa Warrior", CFrame.new(233, 25, -12200)
        else return "TikiQuest1", 1, "Isle Outlaw", CFrame.new(-16547, 56, -173)
        end
    end
    return nil
end

local function findClosestEnemy(nameFilter)
    local enemies = workspace:FindFirstChild("Enemies")
    local _, hrp = getChar()
    if not enemies or not hrp then return nil end
    local best, bestDist = nil, math.huge
    for _, mob in ipairs(enemies:GetChildren()) do
        local mHrp = mob:FindFirstChild("HumanoidRootPart")
        local mHum = mob:FindFirstChildOfClass("Humanoid")
        if mHrp and mHum and mHum.Health > 0 then
            if not nameFilter or mob.Name:find(nameFilter, 1, true) then
                local d = (mHrp.Position - hrp.Position).Magnitude
                if d < bestDist then
                    best = mob
                    bestDist = d
                end
            end
        end
    end
    return best
end

-- // ==================== XAY DUNG UI (LOGO HUD + MENU) ====================
local Palette = {
    BgDark     = Color3.fromRGB(13, 18, 30),
    BgCard     = Color3.fromRGB(20, 28, 46),
    BgInput    = Color3.fromRGB(28, 39, 64),
    Accent     = Color3.fromRGB(30, 128, 255),
    AccentGlow = Color3.fromRGB(79, 195, 255),
    TextWhite  = Color3.fromRGB(242, 247, 255),
    TextMuted  = Color3.fromRGB(148, 170, 205),
    Success    = Color3.fromRGB(46, 204, 113),
    Danger     = Color3.fromRGB(231, 76, 60),
}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DeeKaaHubUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = getUiParent()

local function corner(inst, r)
    local c = Instance.new("UICorner", inst)
    c.CornerRadius = UDim.new(0, r)
    return c
end

local function stroke(inst, color, thick, trans)
    local s = Instance.new("UIStroke", inst)
    s.Color = color or Palette.Accent
    s.Thickness = thick or 1.5
    s.Transparency = trans or 0.25
    return s
end

-- 0) KEY VERIFICATION GATE (Quan ly qua keys.json tren GitHub)
local function verifyKeyOnline(rawKey)
    local k = (tostring(rawKey or "")):match("^%s*(.-)%s*$")
    if k == "" then
        return false, (Lang == "VI") and "Vui lòng nhập Key." or "Please enter a key.", nil
    end
    local ok, raw = pcall(function()
        return game:HttpGet(CONFIG.KeysUrl .. "?t=" .. tostring(os.time()))
    end)
    if not ok or type(raw) ~= "string" or raw == "" then
        return false, (Lang == "VI") and "Không kết nối được máy chủ Key." or "Failed to reach key server.", nil
    end
    local dok, db = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not dok or type(db) ~= "table" or type(db.keys) ~= "table" then
        return false, (Lang == "VI") and "Dữ liệu Key không hợp lệ." or "Invalid key database.", nil
    end
    local today = (type(os.date) == "function" and os.date("!%Y-%m-%d")) or "2026-01-01"
    for _, entry in ipairs(db.keys) do
        if type(entry) == "table" and tostring(entry.key) == k then
            if entry.active ~= true then
                return false, (Lang == "VI") and "Key này đã bị khóa bởi Admin." or "Key has been disabled.", db
            end
            local exp = tostring(entry.expires or "lifetime")
            if exp ~= "" and exp ~= "lifetime" and today > exp then
                return false, (Lang == "VI") and ("Key đã hết hạn (" .. exp .. ").") or ("Key expired (" .. exp .. ")."), db
            end
            if type(writefile) == "function" then
                pcall(function()
                    if type(makefolder) == "function" then pcall(makefolder, "DeeKaaHub") end
                    writefile(CONFIG.SavedKeyPath, k)
                end)
            end
            return true, "OK", db
        end
    end
    return false, (Lang == "VI") and "Key không tồn tại hoặc sai." or "Invalid key.", db
end

local function runKeyGate()
    if not CONFIG.RequireKey then return true end

    -- Thu tu dong kiem tra script_key hoac key da luu
    local preset = (env and env.script_key) or _G.script_key
    if type(preset) == "string" and preset ~= "" then
        local pass = verifyKeyOnline(preset)
        if pass then return true end
    end
    if type(readfile) == "function" and type(isfile) == "function" and isfile(CONFIG.SavedKeyPath) then
        local okRead, saved = pcall(readfile, CONFIG.SavedKeyPath)
        if okRead and type(saved) == "string" and saved ~= "" then
            local pass = verifyKeyOnline(saved)
            if pass then return true end
        end
    end

    local unlocked = false
    local aborted = false
    local cachedGetKeyUrl = "https://github.com/gtakhia49-afk/DeeKaaRolboxFuit"
    pcall(function()
        local raw = game:HttpGet(CONFIG.KeysUrl .. "?t=" .. tostring(os.time()))
        local db = HttpService:JSONDecode(raw)
        if type(db) == "table" and type(db.getkey_url) == "string" and db.getkey_url ~= "" then
            cachedGetKeyUrl = db.getkey_url
        end
    end)

    local KeyCard = Instance.new("Frame", ScreenGui)
    KeyCard.Size = UDim2.fromOffset(390, 220)
    KeyCard.AnchorPoint = Vector2.new(0.5, 0.5)
    KeyCard.Position = UDim2.fromScale(0.5, 0.5)
    KeyCard.BackgroundColor3 = Palette.BgDark
    KeyCard.BorderSizePixel = 0
    corner(KeyCard, 16)
    stroke(KeyCard, Palette.AccentGlow, 2, 0.1)

    local kLogo = Instance.new("ImageLabel", KeyCard)
    kLogo.Position = UDim2.fromOffset(16, 14)
    kLogo.Size = UDim2.fromOffset(48, 48)
    kLogo.BackgroundTransparency = 1
    kLogo.ScaleType = Enum.ScaleType.Fit
    applyLogo(kLogo)
    if ResolvedLogo then
        kLogo.Image = ResolvedLogo
    else
        kLogo.ImageTransparency = 1
        local dk = Instance.new("TextLabel", kLogo)
        dk.Size = UDim2.fromScale(1, 1); dk.BackgroundTransparency = 1; dk.Text = "DK"
        dk.Font = Enum.Font.GothamBlack; dk.TextSize = 20; dk.TextColor3 = Palette.AccentGlow
    end

    local kTitle = Instance.new("TextLabel", KeyCard)
    kTitle.Position = UDim2.fromOffset(74, 16)
    kTitle.Size = UDim2.fromOffset(270, 22)
    kTitle.BackgroundTransparency = 1
    kTitle.Text = "DEE KAA HUB · KEY SYSTEM"
    kTitle.Font = Enum.Font.GothamBlack
    kTitle.TextSize = 15
    kTitle.TextColor3 = Palette.AccentGlow
    kTitle.TextXAlignment = Enum.TextXAlignment.Left

    local kSub = Instance.new("TextLabel", KeyCard)
    kSub.Position = UDim2.fromOffset(74, 38)
    kSub.Size = UDim2.fromOffset(270, 18)
    kSub.BackgroundTransparency = 1
    kSub.Text = "Tác giả: " .. CONFIG.Author
    kSub.Font = Enum.Font.Gotham
    kSub.TextSize = 11
    kSub.TextColor3 = Palette.TextMuted
    kSub.TextXAlignment = Enum.TextXAlignment.Left

    local kClose = Instance.new("TextButton", KeyCard)
    kClose.Position = UDim2.new(1, -38, 0, 12)
    kClose.Size = UDim2.fromOffset(26, 26)
    kClose.BackgroundColor3 = Palette.BgInput
    kClose.Text = "×"
    kClose.Font = Enum.Font.GothamBold
    kClose.TextSize = 16
    kClose.TextColor3 = Palette.TextWhite
    kClose.AutoButtonColor = false
    corner(kClose, 7)

    local kBox = Instance.new("TextBox", KeyCard)
    kBox.Position = UDim2.fromOffset(18, 78)
    kBox.Size = UDim2.new(1, -36, 0, 38)
    kBox.BackgroundColor3 = Palette.BgInput
    kBox.BorderSizePixel = 0
    kBox.Text = ""
    kBox.PlaceholderText = (Lang == "VI") and "Nhập Key kích hoạt..." or "Enter license key..."
    kBox.ClearTextOnFocus = false
    kBox.Font = Enum.Font.GothamMedium
    kBox.TextSize = 13
    kBox.TextColor3 = Palette.TextWhite
    corner(kBox, 9)

    local kStatus = Instance.new("TextLabel", KeyCard)
    kStatus.Position = UDim2.fromOffset(18, 122)
    kStatus.Size = UDim2.new(1, -36, 0, 22)
    kStatus.BackgroundTransparency = 1
    kStatus.Text = (Lang == "VI") and "Vui lòng nhập Key để mở khóa Hub." or "Enter key to unlock Hub."
    kStatus.Font = Enum.Font.Gotham
    kStatus.TextSize = 11
    kStatus.TextColor3 = Palette.TextMuted
    kStatus.TextXAlignment = Enum.TextXAlignment.Left

    local kVerify = Instance.new("TextButton", KeyCard)
    kVerify.Position = UDim2.fromOffset(18, 156)
    kVerify.Size = UDim2.new(0.5, -24, 0, 38)
    kVerify.BackgroundColor3 = Palette.Accent
    kVerify.BorderSizePixel = 0
    kVerify.Text = (Lang == "VI") and "Xác Nhận Key" or "Verify Key"
    kVerify.Font = Enum.Font.GothamBold
    kVerify.TextSize = 13
    kVerify.TextColor3 = Palette.TextWhite
    kVerify.AutoButtonColor = false
    corner(kVerify, 9)

    local kGet = Instance.new("TextButton", KeyCard)
    kGet.Position = UDim2.new(0.5, 6, 0, 156)
    kGet.Size = UDim2.new(0.5, -24, 0, 38)
    kGet.BackgroundColor3 = Palette.BgCard
    kGet.BorderSizePixel = 0
    kGet.Text = "Get Key"
    kGet.Font = Enum.Font.GothamBold
    kGet.TextSize = 13
    kGet.TextColor3 = Palette.AccentGlow
    kGet.AutoButtonColor = false
    corner(kGet, 9)
    stroke(kGet, Palette.Accent, 1, 0.35)

    local busy = false
    kVerify.Activated:Connect(function()
        if busy then return end
        busy = true
        kStatus.TextColor3 = Palette.AccentGlow
        kStatus.Text = (Lang == "VI") and "Đang kiểm tra Key..." or "Checking key..."
        local ok, msg, db = verifyKeyOnline(kBox.Text)
        if db and type(db.getkey_url) == "string" and db.getkey_url ~= "" then
            cachedGetKeyUrl = db.getkey_url
        end
        if ok then
            kStatus.TextColor3 = Palette.Success
            kStatus.Text = (Lang == "VI") and "Key hợp lệ! Đang tải Hub..." or "Key valid! Loading..."
            unlocked = true
        else
            kStatus.TextColor3 = Palette.Danger
            kStatus.Text = msg
        end
        busy = false
    end)

    kGet.Activated:Connect(function()
        if type(setclipboard) == "function" then
            setclipboard(cachedGetKeyUrl)
            kStatus.TextColor3 = Palette.AccentGlow
            kStatus.Text = (Lang == "VI") and "Đã sao chép link Get Key!" or "Copied Get Key link!"
        else
            kStatus.Text = cachedGetKeyUrl
        end
    end)

    kClose.Activated:Connect(function()
        aborted = true
    end)

    while not unlocked and not aborted and Alive do
        task.wait(0.1)
    end
    KeyCard:Destroy()
    if aborted or not Alive then
        return false
    end
    return true
end

if not runKeyGate() then
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    env[CLEANUP_KEY] = nil
    return
end

-- 1) LOADING BANNER (Cung logo Dee Kaa)
local LoadCard = Instance.new("Frame", ScreenGui)
LoadCard.Size = UDim2.fromOffset(360, 130)
LoadCard.AnchorPoint = Vector2.new(0.5, 0.5)
LoadCard.Position = UDim2.fromScale(0.5, 0.5)
LoadCard.BackgroundColor3 = Palette.BgDark
LoadCard.BorderSizePixel = 0
corner(LoadCard, 16)
stroke(LoadCard, Palette.AccentGlow, 2, 0.1)

local LoadLogo = Instance.new("ImageLabel", LoadCard)
LoadLogo.Size = UDim2.fromOffset(72, 72)
LoadLogo.Position = UDim2.fromOffset(18, 18)
LoadLogo.BackgroundColor3 = Palette.BgCard
LoadLogo.ScaleType = Enum.ScaleType.Fit
corner(LoadLogo, 12)
applyLogo(LoadLogo)
if ResolvedLogo then
    LoadLogo.Image = ResolvedLogo
    LoadLogo.BackgroundTransparency = 1
else
    LoadLogo.ImageTransparency = 1
    local dkTxt = Instance.new("TextLabel", LoadLogo)
    dkTxt.Size = UDim2.fromScale(1, 1)
    dkTxt.BackgroundTransparency = 1
    dkTxt.Text = "DK"
    dkTxt.Font = Enum.Font.GothamBlack
    dkTxt.TextSize = 26
    dkTxt.TextColor3 = Palette.AccentGlow
end

local LoadTitle = Instance.new("TextLabel", LoadCard)
LoadTitle.Position = UDim2.fromOffset(102, 24)
LoadTitle.Size = UDim2.fromOffset(240, 26)
LoadTitle.BackgroundTransparency = 1
LoadTitle.Font = Enum.Font.GothamBold
LoadTitle.TextSize = 15
LoadTitle.TextColor3 = Palette.AccentGlow
LoadTitle.TextXAlignment = Enum.TextXAlignment.Left
bindText(LoadTitle, "LoadingTitle")

local LoadSub = Instance.new("TextLabel", LoadCard)
LoadSub.Position = UDim2.fromOffset(102, 52)
LoadSub.Size = UDim2.fromOffset(240, 22)
LoadSub.BackgroundTransparency = 1
LoadSub.Font = Enum.Font.Gotham
LoadSub.TextSize = 12
LoadSub.TextColor3 = Palette.TextMuted
LoadSub.TextXAlignment = Enum.TextXAlignment.Left
bindText(LoadSub, "LoadingSub")

local BarBg = Instance.new("Frame", LoadCard)
BarBg.Position = UDim2.fromOffset(18, 102)
BarBg.Size = UDim2.fromOffset(324, 8)
BarBg.BackgroundColor3 = Palette.BgInput
BarBg.BorderSizePixel = 0
corner(BarBg, 4)

local BarFill = Instance.new("Frame", BarBg)
BarFill.Size = UDim2.fromScale(0, 1)
BarFill.BackgroundColor3 = Palette.AccentGlow
BarFill.BorderSizePixel = 0
corner(BarFill, 4)
TweenService:Create(BarFill, TweenInfo.new(1.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.fromScale(1, 1)}):Play()

-- 2) FLOATING LOGO HUD BUTTON (Keo tha duoc, bam de mo/dong Menu)
local LogoHud = Instance.new("ImageButton", ScreenGui)
LogoHud.Name = "DeeKaaLogoHUD"
LogoHud.Size = UDim2.fromOffset(64, 64)
LogoHud.Position = UDim2.new(0, 22, 0.5, -32)
LogoHud.BackgroundColor3 = Palette.BgDark
LogoHud.BorderSizePixel = 0
LogoHud.AutoButtonColor = false
LogoHud.ScaleType = Enum.ScaleType.Fit
corner(LogoHud, 18)
stroke(LogoHud, Palette.AccentGlow, 2, 0.15)

applyLogo(LogoHud)
if ResolvedLogo then
    LogoHud.Image = ResolvedLogo
else
    LogoHud.ImageTransparency = 1
    local badge = Instance.new("TextLabel", LogoHud)
    badge.Size = UDim2.fromScale(1, 1)
    badge.BackgroundTransparency = 1
    badge.Text = "DEE\nKAA"
    badge.Font = Enum.Font.GothamBlack
    badge.TextSize = 16
    badge.TextColor3 = Palette.AccentGlow
end

-- Keo tha LogoHUD
do
    local dragging, dragStart, startPos, moved = false, nil, nil, false
    bind(LogoHud.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = inp.Position
            startPos = LogoHud.Position
        end
    end)
    bind(UserInputService.InputChanged, function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            if delta.Magnitude > 5 then moved = true end
            LogoHud.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    bind(UserInputService.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    LogoHud:SetAttribute("WasDragged", false)
    bind(LogoHud.MouseButton1Up, function()
        LogoHud:SetAttribute("WasDragged", moved)
    end)
end

-- 3) MAIN HUB WINDOW
local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Name = "DeeKaaMain"
MainFrame.Size = UDim2.fromOffset(650, 430)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.fromScale(0.5, 0.5)
MainFrame.BackgroundColor3 = Palette.BgDark
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
corner(MainFrame, 16)
stroke(MainFrame, Palette.Accent, 2, 0.2)

-- Topbar (Keo tha duoc)
local TopBar = Instance.new("Frame", MainFrame)
TopBar.Size = UDim2.new(1, 0, 0, 52)
TopBar.BackgroundColor3 = Palette.BgCard
TopBar.BorderSizePixel = 0
corner(TopBar, 16)

local TopMask = Instance.new("Frame", TopBar)
TopMask.Position = UDim2.new(0, 0, 1, -14)
TopMask.Size = UDim2.new(1, 0, 0, 14)
TopMask.BackgroundColor3 = Palette.BgCard
TopMask.BorderSizePixel = 0

do
    local dragging, dragStart, startPos = false, nil, nil
    bind(TopBar.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = MainFrame.Position
        end
    end)
    bind(UserInputService.InputChanged, function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    bind(UserInputService.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local TopLogo = Instance.new("ImageLabel", TopBar)
TopLogo.Position = UDim2.fromOffset(14, 6)
TopLogo.Size = UDim2.fromOffset(40, 40)
TopLogo.BackgroundTransparency = 1
TopLogo.ScaleType = Enum.ScaleType.Fit
applyLogo(TopLogo)
if ResolvedLogo then
    TopLogo.Image = ResolvedLogo
else
    TopLogo.ImageTransparency = 1
    local t = Instance.new("TextLabel", TopLogo)
    t.Size = UDim2.fromScale(1, 1)
    t.BackgroundTransparency = 1
    t.Text = "DK"
    t.Font = Enum.Font.GothamBlack
    t.TextSize = 18
    t.TextColor3 = Palette.AccentGlow
end

local HubTitle = Instance.new("TextLabel", TopBar)
HubTitle.Position = UDim2.fromOffset(62, 6)
HubTitle.Size = UDim2.fromOffset(250, 22)
HubTitle.BackgroundTransparency = 1
HubTitle.Text = "DEE KAA HUB"
HubTitle.Font = Enum.Font.GothamBlack
HubTitle.TextSize = 16
HubTitle.TextColor3 = Palette.TextWhite
HubTitle.TextXAlignment = Enum.TextXAlignment.Left

local HubSub = Instance.new("TextLabel", TopBar)
HubSub.Position = UDim2.fromOffset(62, 28)
HubSub.Size = UDim2.fromOffset(300, 18)
HubSub.BackgroundTransparency = 1
HubSub.Font = Enum.Font.Gotham
HubSub.TextSize = 11
HubSub.TextColor3 = Palette.AccentGlow
HubSub.TextXAlignment = Enum.TextXAlignment.Left
bindText(HubSub, "AuthorNote")

-- Nut chuyen VI / EN
local LangBtn = Instance.new("TextButton", TopBar)
LangBtn.Position = UDim2.new(1, -110, 0.5, -14)
LangBtn.Size = UDim2.fromOffset(58, 28)
LangBtn.BackgroundColor3 = Palette.BgInput
LangBtn.Text = Lang
LangBtn.Font = Enum.Font.GothamBold
LangBtn.TextSize = 12
LangBtn.TextColor3 = Palette.AccentGlow
LangBtn.AutoButtonColor = false
corner(LangBtn, 8)
stroke(LangBtn, Palette.Accent, 1, 0.3)

bind(LangBtn.Activated, function()
    Lang = (Lang == "VI") and "EN" or "VI"
    LangBtn.Text = Lang
    refreshLanguage()
end)

local MinBtn = Instance.new("TextButton", TopBar)
MinBtn.Position = UDim2.new(1, -42, 0.5, -14)
MinBtn.Size = UDim2.fromOffset(28, 28)
MinBtn.BackgroundColor3 = Palette.BgInput
MinBtn.Text = "-"
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 18
MinBtn.TextColor3 = Palette.TextWhite
MinBtn.AutoButtonColor = false
corner(MinBtn, 8)

local function toggleMenu()
    MainFrame.Visible = not MainFrame.Visible
end
bind(MinBtn.Activated, toggleMenu)
bind(LogoHud.Activated, function()
    if not LogoHud:GetAttribute("WasDragged") then
        toggleMenu()
    end
end)
bind(UserInputService.InputBegan, function(inp, gp)
    if not gp and inp.KeyCode == CONFIG.ToggleKey then
        toggleMenu()
    end
end)

-- Sidebar + Content Container
local SideBar = Instance.new("Frame", MainFrame)
SideBar.Position = UDim2.fromOffset(10, 62)
SideBar.Size = UDim2.new(0, 146, 1, -72)
SideBar.BackgroundColor3 = Palette.BgCard
SideBar.BorderSizePixel = 0
corner(SideBar, 12)

local SideLayout = Instance.new("UIListLayout", SideBar)
SideLayout.Padding = UDim.new(0, 6)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
local SidePad = Instance.new("UIPadding", SideBar)
SidePad.PaddingTop = UDim.new(0, 8)

local PagesHolder = Instance.new("Frame", MainFrame)
PagesHolder.Position = UDim2.fromOffset(166, 62)
PagesHolder.Size = UDim2.new(1, -176, 1, -72)
PagesHolder.BackgroundColor3 = Palette.BgCard
PagesHolder.BorderSizePixel = 0
corner(PagesHolder, 12)

local Tabs = {}
local CurrentTab = nil

local function createTab(langKey)
    local btn = Instance.new("TextButton", SideBar)
    btn.Size = UDim2.fromOffset(130, 36)
    btn.BackgroundColor3 = Palette.BgDark
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = Palette.TextMuted
    btn.AutoButtonColor = false
    corner(btn, 9)
    bindText(btn, langKey)

    local page = Instance.new("ScrollingFrame", PagesHolder)
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = Palette.Accent
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.fromOffset(0, 0)
    page.Visible = false

    local layout = Instance.new("UIListLayout", page)
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    local pad = Instance.new("UIPadding", page)
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)

    local tabObj = {btn = btn, page = page}
    table.insert(Tabs, tabObj)

    local function selectThis()
        for _, t in ipairs(Tabs) do
            t.page.Visible = false
            t.btn.BackgroundColor3 = Palette.BgDark
            t.btn.TextColor3 = Palette.TextMuted
        end
        page.Visible = true
        btn.BackgroundColor3 = Palette.Accent
        btn.TextColor3 = Palette.TextWhite
        CurrentTab = tabObj
    end

    bind(btn.Activated, selectThis)
    if not CurrentTab then selectThis() end
    return page
end

-- UI Component Builders
local function addSection(page, langKey)
    local lbl = Instance.new("TextLabel", page)
    lbl.Size = UDim2.new(1, 0, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextColor3 = Palette.AccentGlow
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    bindText(lbl, langKey)
    return lbl
end

local function addInfoRow(page, langKey, initVal)
    local row = Instance.new("Frame", page)
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3 = Palette.BgDark
    row.BorderSizePixel = 0
    corner(row, 8)

    local left = Instance.new("TextLabel", row)
    left.Position = UDim2.fromOffset(12, 0)
    left.Size = UDim2.new(0.48, 0, 1, 0)
    left.BackgroundTransparency = 1
    left.Font = Enum.Font.GothamMedium
    left.TextSize = 12
    left.TextColor3 = Palette.TextMuted
    left.TextXAlignment = Enum.TextXAlignment.Left
    bindText(left, langKey)

    local right = Instance.new("TextLabel", row)
    right.Position = UDim2.new(0.48, 0, 0, 0)
    right.Size = UDim2.new(0.5, -12, 1, 0)
    right.BackgroundTransparency = 1
    right.Font = Enum.Font.GothamBold
    right.TextSize = 12
    right.TextColor3 = Palette.TextWhite
    right.TextXAlignment = Enum.TextXAlignment.Right
    right.Text = initVal or "..."
    return right
end

local function addToggle(page, langKey, stateKey, onChange)
    local row = Instance.new("TextButton", page)
    row.Size = UDim2.new(1, 0, 0, 36)
    row.BackgroundColor3 = Palette.BgDark
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    corner(row, 9)

    local lbl = Instance.new("TextLabel", row)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.Size = UDim2.new(1, -72, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextColor3 = Palette.TextWhite
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    bindText(lbl, langKey)

    local pill = Instance.new("Frame", row)
    pill.Position = UDim2.new(1, -54, 0.5, -11)
    pill.Size = UDim2.fromOffset(42, 22)
    pill.BorderSizePixel = 0
    corner(pill, 11)

    local knob = Instance.new("Frame", pill)
    knob.Size = UDim2.fromOffset(16, 16)
    knob.BackgroundColor3 = Palette.TextWhite
    knob.BorderSizePixel = 0
    corner(knob, 8)

    local function sync()
        local on = State[stateKey]
        pill.BackgroundColor3 = on and Palette.Accent or Palette.BgInput
        knob.Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
    end
    sync()

    bind(row.Activated, function()
        State[stateKey] = not State[stateKey]
        sync()
        if onChange then pcall(onChange, State[stateKey]) end
    end)
end

local function addButton(page, langKey, callback, danger)
    local btn = Instance.new("TextButton", page)
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = danger and Palette.Danger or Palette.BgInput
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = Palette.TextWhite
    btn.AutoButtonColor = false
    corner(btn, 9)
    bindText(btn, langKey)
    bind(btn.Activated, function()
        if callback then pcall(callback) end
    end)
    return btn
end

local function addCycle(page, langKey, stateKey, options, onChange)
    local row = Instance.new("TextButton", page)
    row.Size = UDim2.new(1, 0, 0, 36)
    row.BackgroundColor3 = Palette.BgDark
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    corner(row, 9)

    local lbl = Instance.new("TextLabel", row)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.Size = UDim2.new(0.55, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextColor3 = Palette.TextWhite
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    bindText(lbl, langKey)

    local valLbl = Instance.new("TextLabel", row)
    valLbl.Position = UDim2.new(0.55, 0, 0, 0)
    valLbl.Size = UDim2.new(0.45, -12, 1, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 12
    valLbl.TextColor3 = Palette.AccentGlow
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Text = tostring(State[stateKey])

    local idx = 1
    for i, v in ipairs(options) do
        if v == State[stateKey] then idx = i break end
    end

    bind(row.Activated, function()
        idx = (idx % #options) + 1
        State[stateKey] = options[idx]
        valLbl.Text = tostring(State[stateKey])
        if onChange then pcall(onChange, State[stateKey]) end
    end)
end

-- // ==================== XAY DUNG CAC TAB ====================
local pStatus = createTab("TabStatus")
local pFarm   = createTab("TabFarm")
local pCombat = createTab("TabCombat")
local pFruit  = createTab("TabFruit")
local pTp     = createTab("TabTeleport")
local pMisc   = createTab("TabMisc")

-- TAB STATUS
local _, seaName = getSea()
local vSea   = addInfoRow(pStatus, "SeaLabel", seaName)
local vLevel = addInfoRow(pStatus, "LevelLabel", "...")
local vBeli  = addInfoRow(pStatus, "BeliLabel", "...")
local vMoon  = addInfoRow(pStatus, "MoonLabel", "...")
addSection(pStatus, "ServerCtrl")
addButton(pStatus, "Rejoin", function()
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end)
addButton(pStatus, "HopServer", function()
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
    local data = HttpService:JSONDecode(game:HttpGet(url))
    for _, srv in ipairs(data.data or {}) do
        if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
            break
        end
    end
end)
addButton(pStatus, "HopLow", function()
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
    local data = HttpService:JSONDecode(game:HttpGet(url))
    local best, minP = nil, math.huge
    for _, srv in ipairs(data.data or {}) do
        if srv.id ~= game.JobId and srv.playing < minP and srv.playing > 0 then
            minP = srv.playing
            best = srv.id
        end
    end
    if best then TeleportService:TeleportToPlaceInstance(game.PlaceId, best, LocalPlayer) end
end)
addButton(pStatus, "CopyJob", function()
    if type(setclipboard) == "function" then setclipboard(game.JobId) end
end)
addButton(pStatus, "RedeemCodes", function()
    local codes = {
        "KITT_RESET", "SUB2CAPTAINMAUI", "SUB2FER999", "ENYU_IS_PRO", "MAGICBUS",
        "JCWK", "STARCODEHEO", "BLUXY", "FUDD10_V2", "FUDD10", "BIGNEWS",
        "THEGREATACE", "SUB2GAMERROBOT_EXP1", "SUB2NOOBMASTER123", "SUB2DAIGROCK",
        "AXIORE", "TANTAIGAMING", "STRAWHATMAINE", "SUB2OFFICIALNOOBIE", "KITTGAMING"
    }
    local rem = ReplicatedStorage:FindFirstChild("Remotes")
    local redeem = rem and rem:FindFirstChild("Redeem")
    if redeem then
        for _, c in ipairs(codes) do
            pcall(function() redeem:InvokeServer(c) end)
            task.wait(0.1)
        end
    end
end)

-- TAB FARMING
addSection(pFarm, "FarmMain")
addToggle(pFarm, "AutoFarmLvl", "AutoFarmLevel", function(v) if not v then stopTweens() end end)
addToggle(pFarm, "AutoFarmNear", "AutoFarmNearest", function(v) if not v then stopTweens() end end)
addToggle(pFarm, "AutoFarmChest", "AutoFarmChest", function(v) if not v then stopTweens() end end)
addToggle(pFarm, "AutoFarmBoss", "AutoFarmBoss", function(v) if not v then stopTweens() end end)
addToggle(pFarm, "BringMobs", "BringMobs")
addToggle(pFarm, "FastAttack", "FastAttack")
addToggle(pFarm, "AutoHaki", "AutoHaki")
addCycle(pFarm, "WeaponSelect", "WeaponType", {"Melee", "Sword", "Blox Fruit"})
addCycle(pFarm, "TweenSpeed", "TweenSpeed", {220, 280, 320, 380, 450})
addCycle(pFarm, "BringRadius", "BringRadius", {180, 260, 350, 500})

-- TAB PLAYER & COMBAT
addSection(pCombat, "PlayerMods")
addToggle(pCombat, "EnableSpeed", "EnableSpeed", function(on)
    local _, _, hum = getChar()
    if hum then hum.WalkSpeed = on and 48 or 16 end
end)
addToggle(pCombat, "EnableFly", "Fly")
addToggle(pCombat, "NoClip", "NoClip")
addToggle(pCombat, "WalkWater", "WalkOnWater")
addToggle(pCombat, "InfEnergy", "InfEnergy")
addSection(pCombat, "StatsAuto")
addToggle(pCombat, "StatsAuto", "AutoStats")
addCycle(pCombat, "StatTarget", "StatTarget", {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"})

-- TAB FRUIT & RAID
addSection(pFruit, "FruitSection")
addToggle(pFruit, "AutoRandom", "AutoRandomFruit")
addToggle(pFruit, "AutoStore", "AutoStoreFruit")
addToggle(pFruit, "AutoCollect", "AutoCollectFruit")
addButton(pFruit, "OpenAwaken", function()
    invokeCommF("AwakeningChanger", "Check")
end)
addButton(pFruit, "RainFruits", function()
    local _, hrp = getChar()
    if not hrp then return end
    for i = 1, 14 do
        local p = Instance.new("Part", workspace)
        p.Size = Vector3.new(2, 2, 2)
        p.Shape = Enum.PartType.Ball
        p.Material = Enum.Material.Neon
        p.Color = Color3.fromHSV(math.random(), 0.9, 1)
        p.Position = hrp.Position + Vector3.new(math.random(-35, 35), 45 + math.random(0, 20), math.random(-35, 35))
        game:GetService("Debris"):AddItem(p, 5)
    end
end)

-- TAB TELEPORT & ESP
addSection(pTp, "EspSection")
addToggle(pTp, "EspPlayer", "EspPlayer")
addToggle(pTp, "EspFruit", "EspFruit")
addToggle(pTp, "EspChest", "EspChest")
addSection(pTp, "TpSection")
addButton(pTp, "TpSea1", function() invokeCommF("TravelMain") end)
addButton(pTp, "TpSea2", function() invokeCommF("TravelDressrosa") end)
addButton(pTp, "TpSea3", function() invokeCommF("TravelZou") end)

-- TAB MISC
addSection(pMisc, "MiscSection")
addToggle(pMisc, "FullBright", "FullBright", function(on)
    if on then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
    else
        Lighting.GlobalShadows = true
    end
end)
addToggle(pMisc, "NoFog", "NoFog", function(on)
    Lighting.FogEnd = on and 1e6 or 2500
end)
addButton(pMisc, "BoostFPS", function()
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") then
            v.Enabled = false
        elseif v:IsA("BasePart") then
            v.Material = Enum.Material.SmoothPlastic
        end
    end
end)
addToggle(pMisc, "AntiAFK", "AntiAFK")
addButton(pMisc, "Unload", function()
    if type(env[CLEANUP_KEY]) == "function" then
        env[CLEANUP_KEY]()
    end
end, true)

-- // ==================== BACKGROUND RUNTIME LOOPS ====================
-- Cap nhat thong tin Status
task.spawn(function()
    while Alive do
        pcall(function()
            local data = LocalPlayer:FindFirstChild("Data")
            if data then
                local lvl = data:FindFirstChild("Level")
                local beli = data:FindFirstChild("Beli")
                local frag = data:FindFirstChild("Fragments")
                if lvl then vLevel.Text = tostring(lvl.Value) end
                if beli and frag then vBeli.Text = tostring(beli.Value) .. " / " .. tostring(frag.Value) end
            end
            local sky = Lighting:FindFirstChildOfClass("Sky")
            local moonId = sky and sky.MoonTextureId or ""
            vMoon.Text = moonId:find("9709149431", 1, true) and "FULL MOON" or ("Time: " .. string.format("%.1f", Lighting.ClockTime))
        end)
        task.wait(1.5)
    end
end)

-- Giu nhan vat lo lung khong bi roi xuong dau quai
local farmBV = nil
local function setFarmHover(enable)
    local _, hrp = getChar()
    if enable and hrp then
        if not farmBV or farmBV.Parent ~= hrp then
            if farmBV then pcall(function() farmBV:Destroy() end) end
            farmBV = Instance.new("BodyVelocity")
            farmBV.Name = "DeeKaaFarmHover"
            farmBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
            farmBV.Velocity = Vector3.zero
            farmBV.Parent = hrp
        end
    elseif farmBV then
        pcall(function() farmBV:Destroy() end)
        farmBV = nil
    end
end

-- Vong lap Auto Farm (Level / Nearest / Chest / Boss) + SafeMode chong chet
local healingRetreat = false
task.spawn(function()
    while Alive do
        task.wait(0.08)
        local isFarming = State.AutoFarmLevel or State.AutoFarmNearest or State.AutoFarmBoss or State.AutoFarmChest
        setFarmHover(isFarming)

        if State.AutoHaki and isFarming then
            pcall(function()
                local ch = LocalPlayer.Character
                if ch and not ch:FindFirstChild("HasBuso") then
                    invokeCommF("Buso")
                end
            end)
        end

        -- SafeMode: HP < 30% bay len cao hoi mau len > 65%
        if State.SafeMode and (State.AutoFarmLevel or State.AutoFarmNearest or State.AutoFarmBoss) then
            local _, hrp, hum = getChar()
            if hrp and hum and hum.MaxHealth > 0 then
                local pct = hum.Health / hum.MaxHealth
                if pct < 0.30 then healingRetreat = true
                elseif pct > 0.65 then healingRetreat = false end
                if healingRetreat then
                    stopTweens()
                    hrp.CFrame = CFrame.new(hrp.Position.X, math.max(hrp.Position.Y, 320), hrp.Position.Z)
                    continue
                end
            end
        else
            healingRetreat = false
        end

        if State.AutoFarmLevel then
            pcall(function()
                local data = LocalPlayer:FindFirstChild("Data")
                local lvl = data and data:FindFirstChild("Level") and data.Level.Value or 1
                local qName, qIdx, mobName, npcCF = getQuestDataForLevel(lvl)
                local qGui = PlayerGui:FindFirstChild("Main")
                qGui = qGui and qGui:FindFirstChild("Quest")
                if qName and qGui and not qGui.Visible then
                    tweenTo(npcCF)
                    local _, hrp = getChar()
                    if hrp and (hrp.Position - npcCF.Position).Magnitude < 20 then
                        invokeCommF("StartQuest", qName, qIdx)
                    end
                else
                    local target = findClosestEnemy(mobName) or findClosestEnemy(nil)
                    if target and target:FindFirstChild("HumanoidRootPart") then
                        local tPos = target.HumanoidRootPart.Position
                        bringMobsNear(tPos)
                        local hoverCF = CFrame.new(tPos + Vector3.new(0, State.FarmHeight, 0)) * CFrame.Angles(-math.rad(90), 0, 0)
                        tweenTo(hoverCF)
                        equipWeapon()
                        if State.FastAttack then doFastAttack() end
                    end
                end
            end)
        elseif State.AutoFarmNearest then
            pcall(function()
                local target = findClosestEnemy(nil)
                if target and target:FindFirstChild("HumanoidRootPart") then
                    local tPos = target.HumanoidRootPart.Position
                    bringMobsNear(tPos)
                    local hoverCF = CFrame.new(tPos + Vector3.new(0, State.FarmHeight, 0)) * CFrame.Angles(-math.rad(90), 0, 0)
                    tweenTo(hoverCF)
                    equipWeapon()
                    if State.FastAttack then doFastAttack() end
                end
            end)
        elseif State.AutoFarmBoss then
            pcall(function()
                local enemies = workspace:FindFirstChild("Enemies")
                if enemies then
                    for _, mob in ipairs(enemies:GetChildren()) do
                        local hum = mob:FindFirstChildOfClass("Humanoid")
                        local mHrp = mob:FindFirstChild("HumanoidRootPart")
                        if hum and mHrp and hum.Health > 0 and hum.MaxHealth >= 8000 then
                            local hoverCF = CFrame.new(mHrp.Position + Vector3.new(0, State.FarmHeight + 6, 0)) * CFrame.Angles(-math.rad(90), 0, 0)
                            tweenTo(hoverCF)
                            equipWeapon()
                            if State.FastAttack then doFastAttack() end
                            break
                        end
                    end
                end
            end)
        elseif State.AutoFarmChest then
            pcall(function()
                local _, hrp = getChar()
                if not hrp then return end
                local bestChest, bestD = nil, math.huge
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and (obj.Name == "Chest1" or obj.Name == "Chest2" or obj.Name == "Chest3") then
                        local d = (obj.Position - hrp.Position).Magnitude
                        if d < bestD then bestD = d; bestChest = obj end
                    end
                end
                if bestChest then tweenTo(bestChest.CFrame) end
            end)
        end
    end
end)

-- Vong lap Player Mods (Speed, Fly, NoClip, Water, InfEnergy, Stats, Fruit)
local flyBV = nil
bind(RunService.Stepped, function()
    if not Alive then return end
    local ch, hrp, hum = getChar()
    if not ch then return end

    if State.NoClip or State.AutoFarmLevel or State.AutoFarmNearest or State.AutoFarmBoss then
        for _, part in ipairs(ch:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end

    if State.EnableSpeed then
        hum.WalkSpeed = 48
    end

    if State.InfEnergy then
        local en = ch:FindFirstChild("Energy")
        if en and en:IsA("NumberValue") then en.Value = en.MaxValue end
    end

    if State.WalkOnWater then
        local map = workspace:FindFirstChild("Map")
        local wb = map and map:FindFirstChild("WaterBase-Plane")
        if wb and wb:IsA("BasePart") then
            wb.Size = Vector3.new(2000, 112, 2000)
        end
    end

    if State.Fly then
        if not flyBV or not flyBV.Parent then
            flyBV = Instance.new("BodyVelocity", hrp)
            flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        end
        local cam = workspace.CurrentCamera
        local dir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
        flyBV.Velocity = dir.Magnitude > 0 and (dir.Unit * State.FlySpeed) or Vector3.zero
    elseif flyBV then
        flyBV:Destroy()
        flyBV = nil
    end
end)

task.spawn(function()
    while Alive do
        task.wait(0.8)
        if State.AutoStats then
            invokeCommF("AddPoint", State.StatTarget, State.StatAmount)
        end
        if State.AutoRandomFruit then
            invokeCommF("Cousin", "Buy")
        end
        if State.AutoStoreFruit then
            pcall(function()
                local bp = LocalPlayer:FindFirstChild("Backpack")
                local ch = LocalPlayer.Character
                for _, container in ipairs({bp, ch}) do
                    if container then
                        for _, item in ipairs(container:GetChildren()) do
                            if item:IsA("Tool") and item.Name:find("Fruit", 1, true) then
                                local fname = item:GetAttribute("OriginalName") or item.Name
                                invokeCommF("StoreFruit", fname, item)
                            end
                        end
                    end
                end
            end)
        end
        if State.AutoCollectFruit then
            pcall(function()
                for _, obj in ipairs(workspace:GetChildren()) do
                    if obj:IsA("Tool") and obj.Name:find("Fruit", 1, true) and obj:FindFirstChild("Handle") then
                        tweenTo(obj.Handle.CFrame)
                        break
                    end
                end
            end)
        end
    end
end)

-- ESP Manager
local function clearEsp()
    for _, g in ipairs(EspObjects) do
        pcall(function() g:Destroy() end)
    end
    table.clear(EspObjects)
end

local function makeTag(adornee, text, color)
    if not adornee or adornee:FindFirstChild("DeeKaaESP") then return end
    local bb = Instance.new("BillboardGui", adornee)
    bb.Name = "DeeKaaESP"
    bb.Size = UDim2.fromOffset(140, 26)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    local tl = Instance.new("TextLabel", bb)
    tl.Size = UDim2.fromScale(1, 1)
    tl.BackgroundTransparency = 1
    tl.Text = text
    tl.Font = Enum.Font.GothamBold
    tl.TextSize = 11
    tl.TextColor3 = color
    tl.TextStrokeTransparency = 0.3
    table.insert(EspObjects, bb)
end

task.spawn(function()
    while Alive do
        task.wait(2)
        clearEsp()
        if State.EspPlayer then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                    makeTag(p.Character.Head, p.Name, Palette.AccentGlow)
                end
            end
        end
        if State.EspFruit then
            for _, obj in ipairs(workspace:GetChildren()) do
                if obj:IsA("Tool") and obj.Name:find("Fruit", 1, true) and obj:FindFirstChild("Handle") then
                    makeTag(obj.Handle, "[FRUIT] " .. obj.Name, Color3.fromRGB(255, 190, 60))
                end
            end
        end
        if State.EspChest then
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") and (obj.Name == "Chest1" or obj.Name == "Chest2" or obj.Name == "Chest3") then
                    makeTag(obj, "[CHEST]", Color3.fromRGB(80, 255, 140))
                end
            end
        end
    end
end)

-- Anti-AFK
bind(LocalPlayer.Idled, function()
    if State.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- Hien thi Menu sau khi Loading xong
task.delay(1.5, function()
    if Alive and LoadCard and LoadCard.Parent then
        LoadCard:Destroy()
        MainFrame.Visible = true
    end
end)

-- // ==================== CLEANUP HANDLER ====================
env[CLEANUP_KEY] = function()
    Alive = false
    stopTweens()
    clearEsp()
    if flyBV then pcall(function() flyBV:Destroy() end) end
    if farmBV then pcall(function() farmBV:Destroy() end) end
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    table.clear(Connections)
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    env[CLEANUP_KEY] = nil
end
