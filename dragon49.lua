--// UI สไตล์ Linoria ภาษาไทย (ทำตามรูป)
--// ฟังก์ชันที่ใช้งานได้: Crosshair, Color Correction, Bloom, Gun/Hand Chams, Visualize LocalPlayer
--// (ทั้งหมดเป็นเอฟเฟกต์บนจอของตัวเองเท่านั้น)

local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

--// แก้ปัญหา "กดอะไรไม่ได้" บนมือถือ:
--// Linoria ดั้งเดิมรับแค่ MouseButton1 แต่การแตะจอเป็น Touch จึงกดไม่ติด
--// เลยแพตช์ซอร์สให้นับ Touch เป็นการคลิกด้วย (ก่อน loadstring)
local UIS = game:GetService("UserInputService")
local env = (getgenv and getgenv()) or _G
local __DragonActiveTouches = {}
local function __DragonRefreshTouchState()
    env.__DragonTouchDown = next(__DragonActiveTouches) ~= nil
end
UIS.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch then
        __DragonActiveTouches[i] = true
        __DragonRefreshTouchState()
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch then
        __DragonActiveTouches[i] = nil
        __DragonRefreshTouchState()
    end
end)

local function loadLinoria()
    local src = game:HttpGet(repo .. "Library.lua")
    local patched = src
    -- X.UserInputType == MouseButton1  ->  (… หรือ Touch)
    patched = patched:gsub("([%w_%.]+)%.UserInputType == Enum%.UserInputType%.MouseButton1", function(v)
        return "(" .. v .. ".UserInputType == Enum.UserInputType.MouseButton1 or "
            .. v .. ".UserInputType == Enum.UserInputType.Touch)"
    end)
    -- สไลเดอร์/ลากที่ใช้ IsMouseButtonPressed
    patched = patched:gsub("([%w_]+):IsMouseButtonPressed%(Enum%.UserInputType%.MouseButton1%)", function(v)
        return "(" .. v .. ":IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or getgenv().__DragonTouchDown)"
    end)
    -- เคอร์เซอร์เมาส์: ให้ใช้สีที่เราตั้งเอง (env.__DragonCursorColor) ถ้าไม่มีก็ใช้สีหลักของ UI
    local cursorPatched
    patched, cursorPatched = patched:gsub("Cursor%.Color = Library%.AccentColor",
        "Cursor.Color = (getgenv().__DragonCursorColor or Library.AccentColor)")
    env.__DragonCursorPatched = cursorPatched > 0
    local fn = loadstring(patched)
    if not fn then fn = loadstring(src) end   -- ถ้าแพตช์พัง ใช้ของเดิม
    return fn()
end

local Library = loadLinoria()

local Toggles = getgenv().Toggles or Library.Toggles
local Options = getgenv().Options or Library.Options

local Players          = game:GetService("Players")
local Lighting         = game:GetService("Lighting")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

-- ฟอนต์ที่แสดงภาษาไทยได้
Library.Font = Enum.Font.SourceSans

--------------------------------------------------
-- หน้าต่างหลัก
--------------------------------------------------
-- ปิดระบบลากของ Linoria ชั่วคราวตอนสร้างหน้าต่าง
-- (ไม่งั้นจะมี 2 ระบบลากแย่งกันตั้งตำแหน่ง -> UI เด้งไปมา)
local _origMakeDraggable = Library.MakeDraggable
Library.MakeDraggable = function() end

local Window = Library:CreateWindow({
    Title = "DRAGON HUB",
    Center = true,
    AutoShow = false,   -- ไม่โชว์ UI ตอนรัน ต้องเรียกเอง (แตะ 3 นิ้ว 2 ครั้ง)
    TabPadding = 3,    -- ระยะห่างระหว่างแท็บ (เดิม 8) แท็บมี 9 อันต้องบีบให้พอดีความกว้าง
    MenuFadeTime = 0,   -- เปิด/ปิดเมนูทันที ไม่มีเฟด
})

Library.MakeDraggable = _origMakeDraggable

--------------------------------------------------
-- ขยายขนาด UI (ปรับตัวเลขได้ที่ UI_SCALE: 1 = ขนาดเดิม, 1.25 = ใหญ่ขึ้น)
--------------------------------------------------
local UI_SCALE = 1.7   -- ขนาดสูงสุดตอนปรับอัตโนมัติ (ปรับเองได้ที่แท็บ การตั้งค่า)
local WIN_H_MAX = 400    -- ความสูงหน้าต่างสูงสุด (หน่วยก่อนขยาย) ไม่ให้ยาวเต็มจอ เนื้อหาในแท็บเลื่อนขึ้นลงเอง
local WIN_H_MIN = 220
local tabsWidth = 640    -- ความกว้างที่แถบแท็บต้องใช้ (คำนวณใหม่จากชื่อแท็บจริงหลังสร้างแท็บ)
local uiScale = 1
local defaultScale = 1
local scaleObj
local fitWindow = function() end
local autoScale = function() return 1 end
do
    local holder = Window.Holder
    if holder then
        -- ขนาดอัตโนมัติ: ใหญ่เท่าที่ "ทั้งความสูงและความกว้าง" ของจอรับได้
        -- (เดิมคิดจากความสูงอย่างเดียว และให้หน้าต่างสูงเต็มจอ จึงยาวมาก และแท็บทางขวาโดนตัด)
        autoScale = function()
            local vp = workspace.CurrentCamera.ViewportSize
            return math.clamp(math.min((vp.Y - 40) / WIN_H_MAX, (vp.X * 0.98) / tabsWidth), 0.6, UI_SCALE)
        end
        uiScale = autoScale()
        defaultScale = uiScale
        local s = Instance.new("UIScale")
        s.Name = "DRAGON_Scale"
        s.Scale = uiScale
        s.Parent = holder
        scaleObj = s
        fitWindow = function(scale)
            local v = workspace.CurrentCamera.ViewportSize
            local w = math.clamp((v.X * 0.98) / scale, 300, math.max(300, tabsWidth))
            local h = math.clamp((v.Y - 30) / scale, WIN_H_MIN, WIN_H_MAX)
            holder.Size = UDim2.fromOffset(w, h)
        end
        fitWindow(uiScale)
        -- ให้ขยาย/ย่อจากกึ่งกลางจอ (ไม่งั้นหน้าต่างจะเลื่อนไปมุมขวาล่าง)
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.Position = UDim2.fromScale(0.5, 0.5)
    end
end

--------------------------------------------------
-- ลากย้ายหน้าต่าง (เมาส์ + นิ้ว) : ลากที่แถบชื่อด้านบน
--  ทำให้ลื่นขึ้น:
--   - คำนวณขนาด/ขอบเขตของหน้าต่าง "ครั้งเดียวตอนเริ่มลาก" (เดิมอ่านขนาดใหม่ทุกครั้งที่นิ้วขยับ
--     ทำให้เอนจินต้องจัดเลย์เอาต์ทั้งหน้าต่างใหม่ทุกครั้ง = สะดุด)
--   - ตอนนิ้วขยับแค่จดตำแหน่งเป้าหมาย แล้วขยับหน้าต่างจริง "ครั้งเดียวต่อเฟรม"
--------------------------------------------------
do
    local holder = Window.Holder
    if holder then
        local TITLE_H = 30
        local dragging, startInput, startPos, startMouse
        local x0, x1, y0, y1                 -- ขอบเขตตำแหน่ง (คำนวณตอนเริ่มลาก)
        local targetX, targetY, dirty = 0, 0, false

        local function isPress(i)
            return i.UserInputType == Enum.UserInputType.MouseButton1
                or i.UserInputType == Enum.UserInputType.Touch
        end

        holder.InputBegan:Connect(function(i)
            if not isPress(i) or dragging then return end
            if Toggles.LockUI and Toggles.LockUI.Value then return end
            local rel = i.Position.Y - holder.AbsolutePosition.Y
            if rel > TITLE_H * uiScale then return end
            dragging, startInput = true, i
            -- เก็บตำแหน่งเป็นพิกเซลล้วน (ไม่ผสม Scale) จะได้ไม่กระโดดตอนเริ่มลาก
            local par = holder.Parent
            local hasPar = par and par:IsA("GuiBase2d")
            local origin = hasPar and par.AbsolutePosition or Vector2.zero
            local vp = hasPar and par.AbsoluteSize or workspace.CurrentCamera.ViewportSize
            local sz, ap = holder.AbsoluteSize, holder.AnchorPoint
            local abs = holder.AbsolutePosition - origin + sz * ap
            startPos = Vector2.new(abs.X, abs.Y)
            startMouse = Vector2.new(i.Position.X, i.Position.Y)
            -- ขอบเขตกันหน้าต่างหลุดขอบจอ (คิดครั้งเดียว)
            x0, x1 = sz.X * ap.X, math.max(sz.X * ap.X, vp.X - sz.X * (1 - ap.X))
            y0, y1 = sz.Y * ap.Y, math.max(sz.Y * ap.Y, vp.Y - sz.Y * (1 - ap.Y))
            dirty = false
        end)

        UserInputService.InputChanged:Connect(function(i)
            if not dragging then return end
            if Toggles.LockUI and Toggles.LockUI.Value then dragging = false return end
            -- รับเฉพาะนิ้ว/เมาส์ตัวเดียวกับที่เริ่มลาก (กันนิ้วอื่นหรือเมาส์จำลองมาแทรก)
            if startInput.UserInputType == Enum.UserInputType.Touch then
                if i ~= startInput then return end
            elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            targetX = math.clamp(startPos.X + (i.Position.X - startMouse.X), x0, x1)
            targetY = math.clamp(startPos.Y + (i.Position.Y - startMouse.Y), y0, y1)
            dirty = true
        end)

        UserInputService.InputEnded:Connect(function(i)
            if not dragging then return end
            if i == startInput or i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
                if dirty then   -- ปล่อยนิ้วแล้ว ขยับครั้งสุดท้ายให้ถึงจุดที่ปล่อย
                    holder.Position = UDim2.fromOffset(targetX, targetY)
                    dirty = false
                end
            end
        end)

        local dragStep = RunService.RenderStepped:Connect(function()
            if dragging and dirty then
                holder.Position = UDim2.fromOffset(targetX, targetY)
                dirty = false
            end
        end)
        Library:OnUnload(function() dragStep:Disconnect() end)
    end
end

local Tabs = {
    Legit    = Window:AddTab("หน้าหลัก"),
    ESP      = Window:AddTab("ESP"),
    Teleport = Window:AddTab("เทเลพอร์ต"),
    Help     = Window:AddTab("ช่วยเหลือ"),
    Visuals  = Window:AddTab("ภาพ"),
    Rage     = Window:AddTab("ความโกรธ"),
    KnifeSpawn = Window:AddTab("เสกดาบ"),
    Outfit     = Window:AddTab("การแต่งตัว"),
    Misc     = Window:AddTab("เบ็ดเตล็ด"),
    Settings = Window:AddTab("การตั้งค่า"),
}

-- วัดความกว้างที่แถบแท็บต้องใช้จากชื่อแท็บจริง แล้วปรับขนาดหน้าต่าง/สเกลใหม่ให้แท็บครบทุกอัน
do
    local names = {}
    for _, t in pairs({ "หน้าหลัก", "ESP", "เทเลพอร์ต", "ช่วยเหลือ", "ภาพ", "ความโกรธ", "เสกดาบ", "การแต่งตัว", "เบ็ดเตล็ด", "การตั้งค่า" }) do
        table.insert(names, t)
    end
    local TextService = game:GetService("TextService")
    local sum = 0
    for _, nm in ipairs(names) do
        local ok, sz = pcall(function()
            return TextService:GetTextSize(nm, 16, Library.Font, Vector2.new(1000, 100))
        end)
        sum += (ok and sz.X or 70) + 12 + 3   -- ตัวหนังสือ + ขอบปุ่ม + ระยะห่างแท็บ
    end
    tabsWidth = math.max(520, math.floor(sum + 40))   -- เผื่อขอบหน้าต่าง
    uiScale = autoScale()
    defaultScale = uiScale
    if scaleObj then scaleObj.Scale = uiScale end
    fitWindow(uiScale)

    -- วัดความกว้างแถบแท็บ "ของจริง" (ค่าประมาณจากชื่อแท็บสั้นไป ทำให้แท็บขวาสุดล้นขอบหน้าต่าง)
    local function fitTabsReal()
        pcall(function()
            local holder = Window.Holder
            if not holder then return end
            local area, lay
            for _, d in ipairs(holder:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text == "การตั้งค่า" then
                    local a = d.Parent and d.Parent.Parent
                    local l = a and a:FindFirstChildOfClass("UIListLayout")
                    if l then area, lay = a, l break end
                end
            end
            if not area then return end
            local pad = lay.Padding.Offset
            local sum = 0
            for _, c in ipairs(area:GetChildren()) do
                if c:IsA("GuiObject") and c.Size.X.Offset > 0 then sum += c.Size.X.Offset + pad end
            end
            local real = math.max(sum, lay.AbsoluteContentSize.X / math.max(uiScale, 0.1))
            local need = math.floor(real + math.abs(area.Position.X.Offset) * 2 + 40)
            if need > tabsWidth then
                tabsWidth = need
                uiScale = autoScale()
                defaultScale = uiScale
                if scaleObj then scaleObj.Scale = uiScale end
                fitWindow(uiScale)
            end
        end)
    end
    fitTabsReal()
    task.delay(0.6, fitTabsReal)   -- วัดซ้ำหลังเมนูจัดเลย์เอาต์เสร็จ
end

-- เก็บกล่องฟังก์ชันทุกกล่อง (ยกเว้นแท็บ ภาพ ที่เป็นแค่หน้าตา) ไว้ขยายปุ่ม/ตัวหนังสือทีหลัง
local BigBoxes = {}
for name, tab in pairs(Tabs) do
    if name ~= "Visuals" then
        for _, fn in ipairs({ "AddLeftGroupbox", "AddRightGroupbox" }) do
            local orig = tab[fn]
            if type(orig) == "function" then
                tab[fn] = function(self, ...)
                    local g = orig(self, ...)
                    if g then table.insert(BigBoxes, g) end
                    return g
                end
            end
        end
    end
end

--------------------------------------------------
-- แท็บ ESP : มองบทบาทผู้เล่น (มองทะลุกำแพง)
--  - บทบาทอ่านจาก Attribute "TeamID" ของผู้เล่น (Killer / Survivor) และ "Downed" ของคนล้ม
--  - ผู้รอดชีวิต = น้ำเงิน / นักฆ่า = แดง / คนที่โดนฟันล้ม = เหลือง
--  - ไฮไลท์เฉพาะฝั่งเครื่องเรา ไม่ส่งผลกับผู้เล่นอื่น  ปิดสวิตช์แล้วลบไฮไลท์ทั้งหมด
--------------------------------------------------
local ESPMainBox = Tabs.ESP:AddLeftGroupbox("ESP")
ESPMainBox:AddToggle("RoleESP", {
    Text = "มองบทบาทผู้เล่น",
    Default = false,
    Tooltip = "มองผู้เล่นทะลุกำแพง: ผู้รอดชีวิต=น้ำเงิน นักฆ่า=แดง คนที่โดนฟันล้ม=เหลือง",
})

--------------------------------------------------
-- ซ้ายบน : [อีเอสพีศัตรู | การตั้งค่าอีเอสพี]  (หน้าตา UI เท่านั้น)
--------------------------------------------------
local EspBox      = Tabs.Visuals:AddLeftTabbox()
local EnemyESP    = EspBox:AddTab("อีเอสพีศัตรู")
local ESPSettings = EspBox:AddTab("การตั้งค่าอีเอสพี")

EnemyESP:AddToggle("Nametags", { Text = "ป้ายชื่อ", Default = false })
    :AddColorPicker("NametagsColor", { Default = Color3.fromRGB(255, 255, 255), Title = "ป้ายชื่อ" })

EnemyESP:AddToggle("DisplayDistance", { Text = "แสดงระยะทาง", Default = false })

EnemyESP:AddToggle("Boxes", { Text = "กล่อง", Default = false })
    :AddColorPicker("BoxesColor", { Default = Color3.fromRGB(255, 255, 255), Title = "กล่อง" })
    :AddColorPicker("BoxesOutline", { Default = Color3.fromRGB(255, 255, 255), Title = "ขอบกล่อง" })

EnemyESP:AddToggle("Healthbars", { Text = "แถบสุขภาพ", Default = false })
    :AddColorPicker("HealthbarsColor", { Default = Color3.fromRGB(140, 170, 255), Title = "แถบสุขภาพ" })

EnemyESP:AddToggle("OffscreenArrows", { Text = "ลูกศรนอกจอ", Default = false })
    :AddColorPicker("OffscreenArrowsColor", { Default = Color3.fromRGB(255, 0, 255), Title = "ลูกศรนอกจอ" })

--------------------------------------------------
-- ซ้ายล่าง : [ท้องถิ่น | ศัตรู]
--------------------------------------------------
local ChamsBox = Tabs.Visuals:AddLeftTabbox()
local LocalTab = ChamsBox:AddTab("ท้องถิ่น")
local EnemyTab = ChamsBox:AddTab("ศัตรู")

LocalTab:AddToggle("GunChams", { Text = "กัน ชัมส์", Default = false })
    :AddColorPicker("GunChamsColor", { Default = Color3.fromRGB(110, 40, 255), Title = "กัน ชัมส์" })
LocalTab:AddSlider("GunChamsTransparency", {
    Text = "ความโปร่งใสของ Gun Chams", Default = 33, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

LocalTab:AddToggle("HandChams", { Text = "จามมือ", Default = false })
    :AddColorPicker("HandChamsColor", { Default = Color3.fromRGB(80, 30, 255), Title = "จามมือ" })
LocalTab:AddSlider("HandChamsTransparency", {
    Text = "ความโปร่งใสของ Hand Chams", Default = 33, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

LocalTab:AddToggle("VisualizeLocalPlayer", { Text = "เห็นภาพ LocalPlayer", Default = false })
    :AddColorPicker("VisualizeLocalPlayerColor", { Default = Color3.fromRGB(80, 30, 255), Title = "LocalPlayer" })
LocalTab:AddSlider("LocalPlayerTransparency", {
    Text = "ความโปร่งใสของ LocalPlayer", Default = 78, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

LocalTab:AddToggle("UseCustomCharacterModel", { Text = "ใช้โมเดลตัวละครแบบกำหนดเอง", Default = false })
LocalTab:AddDropdown("SelectedCharacterModel", {
    Text = "โมเดลตัวละครที่เลือก",
    Values = { "เสื้อคลุม (กำหนดเอง)" },
    Default = 1,
    Multi = false,
})
LocalTab:AddSlider("CharacterModelTransparency", {
    Text = "ความโปร่งใสของโมเดลตัวละคร", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

--------------------------------------------------
-- ขวาบน : ครอสแฮร์
--------------------------------------------------
local Crosshair = Tabs.Visuals:AddRightGroupbox("ครอสแฮร์")

Crosshair:AddToggle("EnableCrosshair", { Text = "เปิดใช้งาน Crosshair", Default = false })
    :AddColorPicker("CrosshairColor", { Default = Color3.fromRGB(140, 0, 255), Title = "Crosshair" })
Crosshair:AddToggle("AttachToMouse", { Text = "แนบไปกับเมาส์", Default = false })
Crosshair:AddToggle("ShowCrosshairDot", { Text = "แสดงจุดเล็ง", Default = false })
Crosshair:AddSlider("CrosshairSize", {
    Text = "ขนาดเป้าเล็ง", Default = 7, Min = 0, Max = 100, Rounding = 0, Suffix = "px",
})
Crosshair:AddSlider("CrosshairSpacing", {
    Text = "ระยะห่างของ Crosshair", Default = 2, Min = 0, Max = 20, Rounding = 0, Suffix = "px",
})

--------------------------------------------------
-- ขวาล่าง : [เรนเดอร์ | โลก]
--------------------------------------------------
local WorldBox  = Tabs.Visuals:AddRightTabbox()
local RenderTab = WorldBox:AddTab("เรนเดอร์")
local WorldTab  = WorldBox:AddTab("โลก")

RenderTab:AddToggle("ColorCorrection", { Text = "การแก้ไขสี", Default = false })
    :AddColorPicker("ColorCorrectionColor", { Default = Color3.fromRGB(170, 150, 220), Title = "การแก้ไขสี" })
RenderTab:AddSlider("Brightness", {
    Text = "ความสว่าง", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})
RenderTab:AddSlider("Contrast", {
    Text = "ตัดกัน", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})
RenderTab:AddSlider("Saturation", {
    Text = "ความอิ่มตัว", Default = 65, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
})

RenderTab:AddToggle("Bloom", { Text = "บลูม", Default = false })
RenderTab:AddSlider("BloomIntensity", { Text = "ความเข้ม", Default = 12, Min = 0, Max = 40, Rounding = 0 })
RenderTab:AddSlider("BloomSize",      { Text = "ขนาด",     Default = 24, Min = 0, Max = 56, Rounding = 0 })
RenderTab:AddSlider("BloomThreshold", { Text = "เกณฑ์",    Default = 8,  Min = 0, Max = 40, Rounding = 0 })

--------------------------------------------------
-- แท็บ การตั้งค่า : ล็อก UI + ปรับขนาด UI
--------------------------------------------------
local UIGroup = Tabs.Settings:AddLeftGroupbox("ตั้งค่า UI")

-- แผ่นโปร่งใสคลุมแถบชื่อ เพื่อกันการลากย้ายของ Linoria ตอนล็อก
local lockOverlay = Instance.new("TextButton")
lockOverlay.Name = "DRAGON_LockOverlay"
lockOverlay.Size = UDim2.new(1, 0, 0, 26)
lockOverlay.BackgroundTransparency = 1
lockOverlay.Text = ""
lockOverlay.AutoButtonColor = false
lockOverlay.Active = true
lockOverlay.ZIndex = 1000
lockOverlay.Visible = false
if Window.Holder then lockOverlay.Parent = Window.Holder end

UIGroup:AddToggle("LockUI", { Text = "ล็อก UI (กันเผลอลากย้าย)", Default = false })
Toggles.LockUI:OnChanged(function()
    lockOverlay.Visible = Toggles.LockUI.Value
end)

UIGroup:AddSlider("UISize", {
    Text = "ขนาด UI", Default = uiScale, Min = 0.6, Max = 2.5, Rounding = 2, Suffix = "x",
})
Options.UISize:OnChanged(function()
    uiScale = Options.UISize.Value
    if scaleObj then scaleObj.Scale = uiScale end
    fitWindow(uiScale)
end)

UIGroup:AddButton({
    Text = "รีเซ็ตขนาด / ตำแหน่ง",
    Func = function()
        Options.UISize:SetValue(defaultScale)
        if Window.Holder then Window.Holder.Position = UDim2.fromScale(0.5, 0.5) end
    end,
})

--==================================================
-- ฟังก์ชันการทำงาน
--==================================================
local connections, cleanups = {}, {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end

--------------------------------------------------
-- Crosshair (ใช้ Drawing API)
--------------------------------------------------
local lines = {}
for i = 1, 4 do
    local l = Drawing.new("Line")
    l.Thickness = 1.5
    l.Visible = false
    lines[i] = l
end
local dot = Drawing.new("Circle")
dot.Radius = 2
dot.Filled = true
dot.NumSides = 16
dot.Visible = false

local crossHidden = false
connect(RunService.RenderStepped, function()
    if not Toggles.EnableCrosshair.Value then
        -- ซ่อนครั้งเดียว ไม่ตั้งค่าซ้ำทุกเฟรม
        if not crossHidden then
            for _, l in ipairs(lines) do l.Visible = false end
            dot.Visible = false
            crossHidden = true
        end
        return
    end
    crossHidden = false

    local center = Toggles.AttachToMouse.Value
        and UserInputService:GetMouseLocation()
        or (Camera.ViewportSize / 2)

    local size  = Options.CrosshairSize.Value
    local gap   = Options.CrosshairSpacing.Value
    local color = Options.CrosshairColor.Value

    local dirs = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }
    for i, d in ipairs(dirs) do
        local l = lines[i]
        l.From = center + d * gap
        l.To   = center + d * (gap + size)
        l.Color = color
        l.Visible = size > 0
    end

    dot.Position = center
    dot.Color = color
    dot.Visible = Toggles.ShowCrosshairDot.Value
end)

table.insert(cleanups, function()
    for _, l in ipairs(lines) do l:Remove() end
    dot:Remove()
end)

--------------------------------------------------
-- Color Correction + Bloom (Lighting)
--------------------------------------------------
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "UI_ColorCorrection"
cc.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "UI_Bloom"
bloom.Parent = Lighting

local function updateRender()
    cc.Enabled = Toggles.ColorCorrection.Value
    cc.Brightness = Options.Brightness.Value / 100
    cc.Contrast   = Options.Contrast.Value / 100
    cc.Saturation = Options.Saturation.Value / 100
    cc.TintColor  = Options.ColorCorrectionColor.Value

    bloom.Enabled   = Toggles.Bloom.Value
    bloom.Intensity = Options.BloomIntensity.Value / 10
    bloom.Size      = Options.BloomSize.Value
    bloom.Threshold = Options.BloomThreshold.Value / 10
end

for _, id in ipairs({ "ColorCorrection", "Bloom" }) do
    Toggles[id]:OnChanged(updateRender)
end
for _, id in ipairs({ "Brightness", "Contrast", "Saturation", "ColorCorrectionColor",
                      "BloomIntensity", "BloomSize", "BloomThreshold" }) do
    Options[id]:OnChanged(updateRender)
end
updateRender()

table.insert(cleanups, function()
    cc:Destroy()
    bloom:Destroy()
end)

--------------------------------------------------
-- Gun Chams / Hand Chams (viewmodel ของตัวเองบน Camera)
--------------------------------------------------
local original = setmetatable({}, { __mode = "k" })

local function isHandPart(part)
    local m = part:FindFirstAncestorWhichIsA("Model")
    while m do
        if m.Name:lower():find("arm") or m.Name:lower():find("hand") then return true end
        m = m:FindFirstAncestorWhichIsA("Model")
    end
    return false
end

local function paint(part, enabled, color, transparency)
    if enabled then
        if not original[part] then
            original[part] = { part.Material, part.Color, part.Transparency }
        end
        part.Material = Enum.Material.ForceField
        part.Color = color
        part.Transparency = transparency
    elseif original[part] then
        local o = original[part]
        part.Material, part.Color, part.Transparency = o[1], o[2], o[3]
        original[part] = nil
    end
end

connect(RunService.RenderStepped, function()
    -- ปิดทั้งคู่และไม่มีอะไรค้างอยู่ = ไม่ต้องไล่ทุกชิ้นส่วนทุกเฟรม (ช่วยให้ลื่นขึ้น)
    if not Toggles.HandChams.Value and not Toggles.GunChams.Value and next(original) == nil then return end
    for _, obj in ipairs(Camera:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
            if isHandPart(obj) then
                paint(obj, Toggles.HandChams.Value,
                    Options.HandChamsColor.Value, Options.HandChamsTransparency.Value / 100)
            else
                paint(obj, Toggles.GunChams.Value,
                    Options.GunChamsColor.Value, Options.GunChamsTransparency.Value / 100)
            end
        end
    end
end)

table.insert(cleanups, function()
    for part, o in pairs(original) do
        if part and part.Parent then
            part.Material, part.Color, part.Transparency = o[1], o[2], o[3]
        end
    end
end)

--------------------------------------------------
-- Visualize LocalPlayer (Highlight บนตัวละครตัวเอง)
--------------------------------------------------
local hl = Instance.new("Highlight")
hl.Name = "UI_LocalHighlight"
hl.DepthMode = Enum.HighlightDepthMode.Occluded
hl.OutlineTransparency = 1

connect(RunService.RenderStepped, function()
    local char = LocalPlayer.Character
    if Toggles.VisualizeLocalPlayer.Value and char then
        hl.Adornee = char
        hl.Parent = char
        hl.FillColor = Options.VisualizeLocalPlayerColor.Value
        hl.FillTransparency = Options.LocalPlayerTransparency.Value / 100
        hl.Enabled = true
    elseif hl.Enabled then
        hl.Enabled = false
    end
end)
table.insert(cleanups, function() hl:Destroy() end)

--------------------------------------------------
-- หน้าหลัก : วิ่งเร็ว (พิมพ์ความเร็ว 1-1000)
--------------------------------------------------
do
    local SpeedBox = Tabs.Legit:AddLeftGroupbox("วิ่งเร็ว")
    SpeedBox:AddToggle("SpeedOn", {
        Text = "วิ่งเร็ว",
        Default = false,
        Tooltip = "ติ๊กเพื่อเปิดวิ่งเร็ว ความเร็วปกติของเกมประมาณ 16 (ความเร็วสูงมากอาจโดนเซิร์ฟเวอร์ดึงกลับ ลองลดลงถ้าตัวกระตุก)",
    })
    -- Finished = false: ค่าที่พิมพ์มีผลทันทีที่พิมพ์ ไม่ต้องกด Enter/ตกลง
    -- (เดิม Finished = true ถ้าพิมพ์แล้วปิดคีย์บอร์ดด้วยการแตะที่อื่น ค่าจะไม่ถูกบันทึก
    --  ช่องโชว์ 22 แต่ความเร็วจริงยังเป็นค่าเริ่มต้น 50 จึงรู้สึกว่า 22 เร็วเกินไป)
    SpeedBox:AddInput("SpeedValue", {
        Default = "50",
        Numeric = true,
        Finished = false,
        Text = "ความเร็ว (1-1000)",
        Placeholder = "พิมพ์ความเร็ว 1-1000 (มีผลทันที)",
    })

    local function getSpeed()
        local n = tonumber(Options.SpeedValue.Value) or 16
        return math.clamp(n, 1, 1000)
    end

    local origSpeed = setmetatable({}, { __mode = "k" })
    local function humanoid()
        local c = LocalPlayer.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end

    -- ทำไมเดิมตั้ง 1000 แล้วยังช้า: เกมมักตั้ง WalkSpeed ทับกลับเป็นค่าปกติทุกเฟรม (ก่อนฟิสิกส์คำนวณ)
    -- เราตั้งค่าหลังฟิสิกส์ (Heartbeat) จึงแพ้ทุกเฟรม  วิธีใหม่ไม่พึ่ง WalkSpeed อย่างเดียว:
    -- ตั้ง WalkSpeed ไว้ตามเดิม และ "ใส่ความเร็วให้ตัวละครตรง ๆ" ตามทิศที่เรากดเดิน (MoveDirection)
    -- จึงได้ความเร็วตามที่พิมพ์จริง ไม่ว่าเกมจะตั้ง WalkSpeed ทับหรือไม่
    --  - ปล่อยจอยแล้วหยุดทันที ไม่ไถลต่อ
    --  - แกนแนวตั้ง (กระโดด/ตก) ไม่แตะ จึงกระโดดและตกตามปกติ
    local boosting = false
    connect(RunService.Heartbeat, function()
        local h = humanoid()
        if not h then return end
        if Toggles.SpeedOn.Value then
            if origSpeed[h] == nil then origSpeed[h] = h.WalkSpeed end
            local sp = getSpeed()
            if h.WalkSpeed ~= sp then h.WalkSpeed = sp end

            local root = h.RootPart
            if root and h.Health > 0 and not h.Sit then
                local dir = h.MoveDirection
                local v = root.AssemblyLinearVelocity
                if dir.Magnitude > 0.05 then
                    local d = dir * sp   -- จอยดันไม่สุด = ช้าลงตามสัดส่วน
                    root.AssemblyLinearVelocity = Vector3.new(d.X, v.Y, d.Z)
                    boosting = true
                elseif boosting then
                    root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
                    boosting = false
                end
            end
        elseif origSpeed[h] ~= nil then
            h.WalkSpeed = origSpeed[h]
            origSpeed[h] = nil
            boosting = false
        end
    end)

    table.insert(cleanups, function()
        local h = humanoid()
        if h and origSpeed[h] ~= nil then h.WalkSpeed = origSpeed[h] end
    end)
end

--------------------------------------------------
-- หน้าหลัก : กระโดด2ครั้ง (เหมือนซื้อเกมพาส Double Jump ของเกมจริง)
--  ระบบกระโดด 2 ครั้งของเกมอยู่ฝั่งเครื่องเรา (ClientMovement) และจะทำงานเมื่อ
--  LocalPlayer.Settings มี Attribute "double_jump" เป็นจริง (ค่าที่เซิร์ฟเวอร์ตั้งให้คนที่ซื้อเกมพาส)
--  จึงเปิดค่านี้ให้เรา แล้วให้ "โค้ดของเกมเอง" ทำงานต่อ = ได้ของจริงทั้งชุด:
--    - กระโดดครั้งที่ 2 สูงตามค่าของเกม (DOUBLE_JUMP_HEIGHT)
--    - เล่นท่าตีลังกา (front_flip) ตอนกระโดดครั้งที่ 2
--    - ลงพื้นแล้วนับใหม่  ตอนเป็นนักฆ่าเกมจะไม่ให้กระโดด 2 ครั้ง (กฎเดียวกับของจริง)
--  หลังเปิดสวิตช์ ต้องลงพื้นหนึ่งครั้งก่อน ถึงจะกระโดดได้ 2 ครั้ง (เกมรีเซ็ตจำนวนครั้งตอนลงพื้น)
--  ปิดสวิตช์ = คืนค่าเดิมของเกม
--------------------------------------------------
do
    local JumpBox = Tabs.Legit:AddLeftGroupbox("กระโดด2ครั้ง")
    JumpBox:AddToggle("DoubleJumpGame", {
        Text = "กระโดด2ครั้ง",
        Default = false,
        Tooltip = "กระโดดซ้ำกลางอากาศ + ตีลังกา เหมือนซื้อเกมพาสของเกม (เปิดแล้วต้องลงพื้นก่อน 1 ครั้ง)",
    })

    local conn
    local captured = false
    local original

    local function getSettings()
        return LocalPlayer:FindFirstChild("Settings")
    end

    local function apply()
        local st = getSettings()
        if st and st:GetAttribute("double_jump") ~= true then
            st:SetAttribute("double_jump", true)
        end
    end

    local function release()
        if conn then conn:Disconnect() conn = nil end
        local st = getSettings()
        if st and captured then
            st:SetAttribute("double_jump", original)   -- คืนค่าเดิมที่เซิร์ฟเวอร์ตั้งไว้
        end
        captured = false
    end

    Toggles.DoubleJumpGame:OnChanged(function()
        if Toggles.DoubleJumpGame.Value then
            local st = getSettings()
            if not st then
                pcall(function() Library:Notify("ไม่พบ Settings ของผู้เล่น ใช้ไม่ได้ในเกมนี้", 4) end)
                return
            end
            if not captured then
                original = st:GetAttribute("double_jump")
                captured = true
            end
            apply()
            if conn then conn:Disconnect() end
            -- เซิร์ฟเวอร์ตั้งค่ากลับ (เช่น ซิงก์ข้อมูลเกมพาส) -> ตั้งใหม่ให้เป็นจริงเสมอตอนเปิดอยู่
            conn = st:GetAttributeChangedSignal("double_jump"):Connect(function()
                if Toggles.DoubleJumpGame.Value and st:GetAttribute("double_jump") ~= true then
                    task.defer(apply)
                end
            end)
        else
            release()
        end
    end)

    table.insert(cleanups, release)
end

--------------------------------------------------
-- หน้าหลัก : เดินทะลุ
--  - ปิดการชน (CanCollide) ของทุกชิ้นส่วนตัวละครทุกเฟรมฟิสิกส์ (Stepped)
--    เพราะเกม/Humanoid ชอบเปิดการชนคืนเอง
--  - จำค่าเดิมของแต่ละชิ้นไว้ ปิดสวิตช์แล้วคืนให้เหมือนเดิม
--    (ไม่ใช่เปิดชนทุกชิ้นมั่ว ๆ)
--  - ยังยืนบนพื้นได้ปกติ ไม่ตกแมพ (Humanoid ตรวจพื้นด้วยการยิงเรย์
--    ไม่ได้ใช้การชนของตัวละคร)
--------------------------------------------------
do
    local WalkBox = Tabs.Legit:AddLeftGroupbox("เดินทะลุ")
    WalkBox:AddToggle("WalkThrough", {
        Text = "เดินทะลุ",
        Default = false,
        Tooltip = "เดินทะลุกำแพงและสิ่งของได้ ปิดแล้วกลับมาชนตามปกติ",
    })

    local saved = {}      -- [BasePart] = ค่า CanCollide เดิม
    local active = false

    local function restore()
        for part, was in pairs(saved) do
            if part and part.Parent then part.CanCollide = was end
            saved[part] = nil
        end
        active = false
    end

    -- จดรายชื่อชิ้นส่วนตัวละครไว้ใช้ซ้ำ ทำใหม่ทุก 0.5 วิ (เดิมไล่ GetDescendants ทุกเฟรมฟิสิกส์ = กินเครื่อง)
    local parts, partsChar, partsAt = {}, nil, 0
    connect(RunService.Stepped, function()
        local char = LocalPlayer.Character
        if Toggles.WalkThrough.Value and char then
            active = true
            local now = os.clock()
            if partsChar ~= char or now >= partsAt then
                parts, partsChar, partsAt = {}, char, now + 0.5
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then parts[#parts + 1] = part end
                end
            end
            for k = 1, #parts do
                local part = parts[k]
                if part.Parent and part.CanCollide then
                    if saved[part] == nil then saved[part] = true end
                    part.CanCollide = false
                elseif part.Parent and saved[part] == nil then
                    saved[part] = false
                end
            end
        elseif active then
            restore()
            parts, partsChar = {}, nil
        end
    end)

    table.insert(cleanups, restore)
end

--------------------------------------------------
-- หน้าหลัก : กระโดดไม่จำกัด
--  - กดปุ่มกระโดดกี่ครั้งก็ได้ แม้อยู่กลางอากาศ (ไม่ต้องลงพื้น)
--  - ใช้ JumpRequest (ปุ่มกระโดดบนจอ/Space) แล้วดันตัวขึ้นด้วยความสูงกระโดดปกติของตัวละคร
--  - ไม่แตะระบบกระโดดของเกม จึงใช้ร่วมกับ กระโดด2ครั้ง ได้
--------------------------------------------------
do
    local InfJumpBox = Tabs.Legit:AddLeftGroupbox("กระโดดไม่จำกัด")
    InfJumpBox:AddToggle("InfiniteJump", {
        Text = "กระโดดไม่จำกัด",
        Default = false,
        Tooltip = "กดปุ่มกระโดดซ้ำกลางอากาศได้เรื่อยๆ ไม่ต้องลงพื้น",
    })

    connect(UserInputService.JumpRequest, function()
        if not Toggles.InfiniteJump.Value then return end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and root) or hum.Health <= 0 or hum.Sit then return end

        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)

        -- ดันขึ้นตรงๆ ด้วยความเร็วเท่ากระโดดปกติ (เผื่อเกมไม่ยอมให้กระโดดกลางอากาศ)
        local up
        if hum.UseJumpPower then
            up = hum.JumpPower
        else
            up = math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
        end
        local v = root.AssemblyLinearVelocity
        if v.Y < up then
            root.AssemblyLinearVelocity = Vector3.new(v.X, up, v.Z)
        end
    end)
end

--------------------------------------------------
-- หน้าหลัก (คอลัมน์ขวา) : บิน
--  - ทิศบิน = ทิศที่กล้องหัน x ทิศที่ดันจอยเดิน (ดันหน้า = บินไปทางที่กล้องมอง รวมก้ม/เงย, ดันข้าง = เลื่อนข้าง)
--  - กดปุ่มกระโดดค้าง (หรือ Space) = พุ่งขึ้น / Ctrl ซ้าย = ลง / ปล่อยจอยแล้วลอยนิ่ง
--  - เลื่อนตัวด้วย CFrame ทุกเฟรม ตั้งความเร็วฟิสิกส์เป็น 0 ไม่ให้แรงโน้มถ่วงดึง
--  - เปิด PlatformStand ระหว่างบิน ปิดสวิตช์แล้วคืนให้เอง
--------------------------------------------------
do
    local FlyBox = Tabs.Legit:AddRightGroupbox("บิน")
    FlyBox:AddToggle("FlyMode", {
        Text = "บิน",
        Default = false,
        Tooltip = "บินไปตามทิศที่กล้องหันและจอยเดิน (ดันจอยไปข้างหน้าแล้วเงยกล้องขึ้น = บินขึ้น) กดปุ่มกระโดดค้างเพื่อพุ่งขึ้น",
    })
    -- ช่องพิมพ์ตัวเลขเอง (ไม่ใช้แถบเลื่อน) ช่วง 1-1000 มีผลทันทีที่พิมพ์
    FlyBox:AddInput("FlySpeedValue", {
        Default = "60",
        Numeric = true,
        Finished = false,
        Text = "ความเร็วบิน (พิมพ์ 1-1000)",
        Placeholder = "พิมพ์ตัวเลข 1-1000",
        Tooltip = "หน่วยเป็น studs ต่อวินาที เกิน 1000 จะถูกจำกัดที่ 1000 ถ้าบินเร็วแล้วโดนดึงกลับให้ลดลง",
    })

    local lastValid = 60
    local flyingHum

    local function flySpeedValue()
        local n = tonumber(Options.FlySpeedValue and Options.FlySpeedValue.Value)
        if n then lastValid = math.clamp(n, 1, 1000) end
        return lastValid
    end

    local function stopFlying()
        if flyingHum and flyingHum.Parent then
            flyingHum.PlatformStand = false
        end
        flyingHum = nil
    end

    connect(RunService.Heartbeat, function(dt)
        dt = math.min(dt, 0.1)

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum  = char and char:FindFirstChildOfClass("Humanoid")

        local active = Toggles.FlyMode.Value
            and root and hum and hum.Health > 0
            and not LocalPlayer:GetAttribute("Downed")
            and not LocalPlayer:GetAttribute("IsTrapped")
            and not LocalPlayer:GetAttribute("HeldByPlayer")

        if not active then
            if flyingHum then stopFlying() end
            return
        end

        if flyingHum ~= hum then
            if flyingHum then stopFlying() end     -- ตัวละครใหม่ (รีสปอน)
            flyingHum = hum
        end
        hum.PlatformStand = true

        local cam = workspace.CurrentCamera
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local dir = Vector3.zero

        local md = hum.MoveDirection
        if md.Magnitude > 0.05 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 and flatRight.Magnitude > 0.01 then
                local fwd  = md:Dot(flatLook.Unit)
                local side = md:Dot(flatRight.Unit)
                dir = look * fwd + right * side
            end
        end

        if hum.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            dir += Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            dir -= Vector3.new(0, 1, 0)
        end

        if dir.Magnitude > 1 then dir = dir.Unit end

        local keepRot = root.CFrame - root.CFrame.Position
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if dir.Magnitude > 0.01 then
            root.CFrame = CFrame.new(root.Position + dir * flySpeedValue() * dt) * keepRot
        end
    end)

    table.insert(cleanups, stopFlying)
end

--------------------------------------------------
-- มองบทบาทผู้เล่น (ฟังก์ชันของแท็บ ESP)
--------------------------------------------------
do
    local COLOR_SURVIVOR = Color3.fromRGB(0, 110, 255)
    local COLOR_KILLER   = Color3.fromRGB(255, 40, 40)
    local COLOR_DOWNED   = Color3.fromRGB(255, 220, 0)

    local folder
    local highlights = {}   -- [Player] = Highlight
    local acc = 0

    local function getFolder()
        if folder and folder.Parent then return folder end
        local f = Instance.new("Folder")
        f.Name = "DragonRoleESP"
        local ok = pcall(function()
            f.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not f.Parent then
            f.Parent = LocalPlayer:WaitForChild("PlayerGui")
        end
        folder = f
        return f
    end

    local function dropOne(p)
        local h = highlights[p]
        highlights[p] = nil
        if h then pcall(function() h:Destroy() end) end
    end

    local function clearAll()
        for p in pairs(highlights) do dropOne(p) end
        if folder then
            pcall(function() folder:Destroy() end)
            folder = nil
        end
    end

    local function roleColor(p)
        local team = p:GetAttribute("TeamID") or (p.Team and p.Team.Name)
        if team == "Killer" then return COLOR_KILLER end
        if team == "Survivor" then
            if p:GetAttribute("Downed") then return COLOR_DOWNED end
            return COLOR_SURVIVOR
        end
        return nil   -- ล็อบบี้/ผู้ชม/อื่นๆ ไม่ไฮไลท์
    end

    connect(RunService.Heartbeat, function(dt)
        acc += dt
        if acc < 0.2 then return end
        acc = 0

        if not Toggles.RoleESP.Value then
            if next(highlights) or folder then clearAll() end
            return
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local char = p.Character
                local color = char and char.Parent and roleColor(p)
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if color and hum and hum.Health > 0 then
                    local h = highlights[p]
                    if not h or not h.Parent then
                        h = Instance.new("Highlight")
                        h.Name = "RoleESP"
                        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        h.FillTransparency = 0.5
                        h.OutlineTransparency = 0
                        h.Parent = getFolder()
                        highlights[p] = h
                    end
                    if h.Adornee ~= char then h.Adornee = char end
                    if h.FillColor ~= color then
                        h.FillColor = color
                        h.OutlineColor = color
                    end
                else
                    dropOne(p)
                end
            end
        end
        -- ผู้เล่นที่ออกจากเกมไปแล้ว
        for p in pairs(highlights) do
            if not p.Parent then dropOne(p) end
        end
    end)

    table.insert(cleanups, clearAll)
end

--------------------------------------------------
-- แท็บ เทเลพอร์ต : วาปเก็บของ
--  - ของในเกมคือโมเดลแท็ก "Loot" ที่มีพาร์ท "Border" (เกมนับว่าเก็บเมื่อตัวละครแตะ Border)
--  - วาปไปที่ Border ของชิ้นที่ใกล้ที่สุดทีละชิ้น แล้วไปชิ้นถัดไปทันที
--  - ความเร็ว 1-1000 = จำนวนครั้งที่วาปต่อวินาที (พิมพ์ตัวเลขเอง)
--  - ชิ้นที่วาปไปแล้วแต่ยังเก็บไม่ติด จะเว้น 1.5 วิแล้วค่อยลองใหม่
--  - ใช้ได้เฉพาะตอนเป็นผู้รอดชีวิต ไม่วาปตอนล้ม/ติดกับดัก/โดนอุ้ม
--------------------------------------------------
do
    local CollectionService = game:GetService("CollectionService")
    local LootBox = Tabs.Teleport:AddLeftGroupbox("วาปเก็บของ")
    LootBox:AddToggle("TPLoot", {
        Text = "วาปเก็บของ",
        Default = false,
        Tooltip = "วาปไปเก็บของ/ไอเท็มในด่านทีละชิ้นจนหมด ใช้ตอนเป็นผู้รอดชีวิต",
    })
    LootBox:AddInput("TPLootSpeed", {
        Default = "5",
        Numeric = true,
        Finished = false,
        Text = "ความเร็วการวาป (1-1000)",
        Placeholder = "พิมพ์ 1-1000 (ครั้งต่อวินาที)",
        Tooltip = "จำนวนชิ้นที่วาปไปเก็บต่อวินาที ยิ่งสูงยิ่งเร็ว ถ้าโดนเซิร์ฟเวอร์ดึงกลับให้ลดลง",
    })

    local function getSpeed()
        local n = tonumber(Options.TPLootSpeed.Value) or 5
        return math.clamp(n, 1, 1000)
    end

    local skip = {}   -- [Border] = เวลาที่ลองใหม่ได้
    local function pickTarget(root)
        local best, bestDist
        for _, loot in ipairs(CollectionService:GetTagged("Loot")) do
            if loot:IsA("Model") and loot:IsDescendantOf(workspace)
                and not loot:GetAttribute("CollectedLocally") then
                local border = loot:FindFirstChild("Border")
                if border and border:IsA("BasePart") and (skip[border] or 0) <= os.clock() then
                    local d = (border.Position - root.Position).Magnitude
                    if not bestDist or d < bestDist then best, bestDist = border, d end
                end
            end
        end
        return best
    end

    local running, token = false, 0
    local function start()
        token += 1
        local my = token
        if running then return end
        running = true
        task.spawn(function()
            local emptyNoted = false
            while Toggles.TPLoot.Value and my == token do
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                local ok = root and hum and hum.Health > 0
                    and (LocalPlayer:GetAttribute("TeamID") ~= "Killer")
                    and not LocalPlayer:GetAttribute("Downed")
                    and not LocalPlayer:GetAttribute("IsTrapped")
                    and not LocalPlayer:GetAttribute("HeldByPlayer")
                local waitT = 0.3
                if ok then
                    local b = pickTarget(root)
                    if b then
                        emptyNoted = false
                        skip[b] = os.clock() + 1.5
                        root.AssemblyLinearVelocity = Vector3.zero
                        local cf = CFrame.new(b.Position) * (root.CFrame - root.CFrame.Position)
                        pcall(function() char:PivotTo(cf) end)
                        root.CFrame = cf
                        if firetouchinterest then
                            pcall(function()
                                firetouchinterest(root, b, 0)
                                firetouchinterest(root, b, 1)
                            end)
                        end
                        waitT = 1 / getSpeed()
                    elseif not emptyNoted then
                        emptyNoted = true
                        pcall(function() Library:Notify("ไม่มีของให้เก็บแล้ว (จะคอยเช็กต่อ)", 3) end)
                    end
                end
                task.wait(waitT)
            end
            if my == token then running = false end
        end)
    end

    Toggles.TPLoot:OnChanged(function()
        if Toggles.TPLoot.Value then
            start()
        else
            token += 1
            running = false
        end
    end)

    table.insert(cleanups, function() token += 1 running = false end)
end

--------------------------------------------------
-- แท็บ เทเลพอร์ต (คอลัมน์ขวา) : วาปเพื่อชนะ
--  - ติ๊กค้างไว้ พอประตูทางออกเปิด (attribute "Open") จะวาปไปที่พาร์ท Trigger ของประตูเพื่อหนีออกจากแมพ
--  - เลือกประตูที่เปิดอยู่และไกลนักฆ่าที่สุด (ไม่มีนักฆ่า = ประตูที่ใกล้ตัวเรา)
--  - ใช้ได้เฉพาะตอนเป็นผู้รอดชีวิต
--------------------------------------------------
do
    local CollectionService = game:GetService("CollectionService")
    local WinBox = Tabs.Teleport:AddRightGroupbox("วาปเพื่อชนะ")
    WinBox:AddToggle("TPWin", {
        Text = "วาปเพื่อชนะ",
        Default = false,
        Tooltip = "ติ๊กค้างไว้ พอประตูทางออกเปิดจะวาปออกจากแมพทันที (ถ้าเปิดอยู่แล้วตอนติ๊กก็ออกเลย) ใช้ตอนเป็นผู้รอดชีวิต",
    })
    WinBox:AddToggle("TPDoorFront", {
        Text = "วาปไปหน้าประตู",
        Default = false,
        Tooltip = "วาปไปยืนหน้าประตูทางออกที่ไกลนักฆ่าที่สุด (ไม่เข้าประตู) ติ๊กครั้งเดียววาปครั้งเดียวแล้วสวิตช์ปิดเอง",
    })

    local function note(msg) pcall(function() Library:Notify(msg, 4) end) end
    local function myRoot()
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and h and h.Health > 0 then return r end
    end
    local function isKiller(p)
        return (p:GetAttribute("TeamID") or (p.Team and p.Team.Name)) == "Killer"
    end
    local function killerPositions()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isKiller(p) then
                local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if r then table.insert(list, r.Position) end
            end
        end
        return list
    end
    local function bestOpenTrigger(me)
        local killers = killerPositions()
        local best, bestScore
        for _, m in ipairs(CollectionService:GetTagged("Exit")) do
            if m:GetAttribute("Open") then
                local t = m:FindFirstChild("Trigger", true)
                if t and t:IsA("BasePart") then
                    local score
                    if #killers > 0 then
                        score = math.huge
                        for _, kp in ipairs(killers) do score = math.min(score, (kp - t.Position).Magnitude) end
                    else
                        score = -(me.Position - t.Position).Magnitude
                    end
                    if not bestScore or score > bestScore then best, bestScore = t, score end
                end
            end
        end
        return best
    end
    local function escapeNow(trigger)
        for _ = 1, 20 do
            local r = myRoot()
            if not r or LocalPlayer:GetAttribute("Escaped") then return end
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            local cf = CFrame.new(trigger.Position) * (r.CFrame - r.CFrame.Position)
            pcall(function() r.Parent:PivotTo(cf) end)
            r.CFrame = cf
            if firetouchinterest then
                pcall(function() firetouchinterest(r, trigger, 0) end)
                pcall(function() firetouchinterest(r, trigger, 1) end)
            end
            RunService.Heartbeat:Wait()
        end
    end

    -- วาปไปหน้าประตู (เขียนใหม่ ทำงานแบบในวิดีโอ: กดแล้วไปยืนอยู่หน้าประตูทางออกเลย ไม่เข้าประตู)
    --  - ประตูทางออก = โมเดลแท็ก "Exit" ที่มีพาร์ท "Trigger" (พาร์ทที่แตะแล้วหนีออก ห้ามเหยียบ)
    --  - เลือกประตูที่ไกลนักฆ่าที่สุด (ไม่มีนักฆ่า = ประตูที่ใกล้ตัวเรา) ไม่สนว่าเปิดหรือยัง
    --  - จุดยืน = ห่างขอบ Trigger ออกมา 6 studs ในทิศที่โล่ง (ลอง 4 ทิศรอบ Trigger เช็กพื้น + กำแพงกั้น)
    --    แล้วหันหน้าเข้าหาประตู
    --  - ติ๊กครั้งเดียววาปครั้งเดียว สวิตช์ปิดเอง  ถ้าเกมดึงตัวกลับ (ช่วงนับถอยหลัง) จะรอแล้วลองใหม่
    local FRONT_GAP = 6

    local function doorList()
        local list = {}
        for _, m in ipairs(CollectionService:GetTagged("Exit")) do
            if m:IsDescendantOf(workspace) then
                local t = m:FindFirstChild("Trigger", true)
                if t and t:IsA("BasePart") then table.insert(list, { model = m, trig = t }) end
            end
        end
        return list
    end

    local function pickDoor(me)
        local killers = killerPositions()
        local best, bestScore
        for _, d in ipairs(doorList()) do
            local score
            if #killers > 0 then
                score = math.huge
                for _, kp in ipairs(killers) do score = math.min(score, (kp - d.trig.Position).Magnitude) end
            else
                score = -(me.Position - d.trig.Position).Magnitude
            end
            if not bestScore or score > bestScore then best, bestScore = d, score end
        end
        return best
    end

    -- จุดยืนหน้าประตู: เลือกทิศที่มีพื้นรองรับ ไม่มีกำแพงกั้นระหว่างประตูกับจุดยืน และใกล้ตัวเราที่สุด
    local function frontCFrame(d, me)
        local t = d.trig
        local cf, size = t.CFrame, t.Size
        local filter = { d.model }
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then table.insert(filter, p.Character) end
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = filter

        local best, bestScore
        for _, v in ipairs({ cf.LookVector, -cf.LookVector, cf.RightVector, -cf.RightVector }) do
            local dir = Vector3.new(v.X, 0, v.Z)
            if dir.Magnitude > 0.01 then
                dir = dir.Unit
                local half = (math.abs(dir:Dot(cf.RightVector)) * size.X
                    + math.abs(dir:Dot(cf.UpVector)) * size.Y
                    + math.abs(dir:Dot(cf.LookVector)) * size.Z) / 2
                local xz = Vector3.new(t.Position.X, 0, t.Position.Z) + dir * (math.max(half, 3) + FRONT_GAP)
                -- ระดับพื้นหน้าประตู = ขอบล่างของ Trigger
                -- (เดิมยิงเรย์ลงจากสูงกว่า Trigger 25 studs จึงไปโดนหลังคา/ชั้นบน แล้วพาไปยืนข้างบนประตู)
                -- ตอนนี้ยิงจากสูงกว่าพื้นหน้าประตูแค่ 6 studs และรับเฉพาะพื้นที่ระดับเดียวกับประตู (±8 studs)
                local baseY = t.Position.Y - math.min(size.Y / 2, 8)
                local g = workspace:Raycast(Vector3.new(xz.X, baseY + 6, xz.Z), Vector3.new(0, -40, 0), params)
                if g and math.abs(g.Position.Y - baseY) > 8 then g = nil end
                if g then
                    local stand = Vector3.new(xz.X, g.Position.Y + 3.5, xz.Z)
                    local from = Vector3.new(t.Position.X, g.Position.Y + 3, t.Position.Z)
                    local wall = workspace:Raycast(from, Vector3.new(stand.X - from.X, 0, stand.Z - from.Z), params)
                    local ahead = workspace:Raycast(stand, dir * 5, params)
                    local score = (wall and -1000 or 0) + (ahead and -200 or 0) - (me - stand).Magnitude * 0.01
                    if not bestScore or score > bestScore then
                        best = CFrame.lookAt(stand, Vector3.new(t.Position.X, stand.Y, t.Position.Z))
                        bestScore = score
                    end
                end
            end
        end
        if not best then
            -- ไม่เจอพื้นรองรับทุกด้าน: ยืนที่ระดับพื้นหน้าประตู ด้านที่ไม่มีกำแพงกั้น (ไม่ปล่อยให้ไปอยู่ข้างบน)
            local baseY = t.Position.Y - math.min(size.Y / 2, 8)
            for _, v in ipairs({ cf.LookVector, -cf.LookVector, cf.RightVector, -cf.RightVector }) do
                local dir = Vector3.new(v.X, 0, v.Z)
                if dir.Magnitude > 0.01 then
                    dir = dir.Unit
                    local stand = Vector3.new(t.Position.X, baseY + 3.5, t.Position.Z) + dir * (4 + FRONT_GAP)
                    local from = Vector3.new(t.Position.X, baseY + 3, t.Position.Z)
                    local wall = workspace:Raycast(from, Vector3.new(stand.X - from.X, 0, stand.Z - from.Z), params)
                    if not wall then
                        best = CFrame.lookAt(stand, Vector3.new(t.Position.X, stand.Y, t.Position.Z))
                        break
                    end
                end
            end
        end
        return best
    end

    -- กดแล้ววาปทันที (ไม่มีข้อความแจ้งเตือน) แล้วสวิตช์ปิดเอง
    -- ถ้าเกมดึงตัวกลับ (ช่วงนับถอยหลัง) จะวาปซ้ำเงียบ ๆ สูงสุด 5 ครั้ง
    local frontToken = 0
    Toggles.TPDoorFront:OnChanged(function()
        frontToken += 1
        local my = frontToken
        if not Toggles.TPDoorFront.Value then return end
        task.spawn(function()
            local tries = 0
            while Toggles.TPDoorFront.Value and my == frontToken do
                if isKiller(LocalPlayer) then break end
                local root = myRoot()
                local d = root and pickDoor(root)
                local cf = d and frontCFrame(d, root.Position)
                if cf then
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    pcall(function() LocalPlayer.Character:PivotTo(cf) end)
                    task.wait(0.5)
                    local r2 = myRoot()
                    if r2 and (r2.Position - cf.Position).Magnitude < 15 then break end
                    tries += 1
                    if tries >= 5 then break end
                else
                    task.wait(0.2)
                    tries += 1
                    if tries >= 25 then break end   -- ไม่พบประตู (รอโหลดได้ ~5 วิ)
                end
            end
            if my == frontToken then
                pcall(function() Toggles.TPDoorFront:SetValue(false) end)
            end
        end)
    end)

    local token = 0
    Toggles.TPWin:OnChanged(function()
        token += 1
        local my = token
        if not Toggles.TPWin.Value then return end
        task.spawn(function()
            local waited = false
            while Toggles.TPWin.Value and my == token do
                local r = myRoot()
                if r and not isKiller(LocalPlayer) and not LocalPlayer:GetAttribute("Escaped") then
                    local t = bestOpenTrigger(r)
                    if t then
                        note("ประตูเปิดแล้ว วาปออก")
                        escapeNow(t)
                        waited = false
                        task.wait(1)
                    elseif not waited then
                        waited = true
                        note("รอประตูทางออกเปิด...")
                    end
                end
                task.wait(0.3)
            end
        end)
    end)

    table.insert(cleanups, function()
        token += 1
        frontToken += 1
    end)
end

--------------------------------------------------
-- แท็บ การตั้งค่า (คอลัมน์ขวา) : สี UI / สีเคอร์เซอร์เมาส์
--  - ช่องเลือกสีเลือกได้ทุกสี (ลากเลือกโทนสี/ความเข้ม) + สวิตช์สีสายรุ้ง (วนสีตลอด)
--  - สีของ UI = สีหลักของเมนู (เส้นฟ้า, ช่องติ๊ก ฯลฯ)  สีพื้นหลัง = พื้นเมนู
--  - สีเคอร์เซอร์แยกจากสี UI (ต้องแพตช์ซอร์ส Linoria ตอนโหลดสำเร็จ ถ้าแพตช์ไม่ติด เคอร์เซอร์จะตามสี UI แทน)
--------------------------------------------------
do
    local ColorBox = Tabs.Settings:AddRightGroupbox("สี UI / เคอร์เซอร์")
    local baseAccent, baseMain = Library.AccentColor, Library.MainColor

    ColorBox:AddLabel("สีของ UI (เลือกได้ทุกสี)"):AddColorPicker("UIAccentColor", { Default = baseAccent, Title = "สีของ UI" })
    ColorBox:AddToggle("UIRainbow", { Text = "สีของ UI : สายรุ้ง", Default = false })
    ColorBox:AddLabel("สีพื้นหลัง UI"):AddColorPicker("UIBackColor", { Default = baseMain, Title = "สีพื้นหลัง UI" })
    ColorBox:AddLabel("สีเคอร์เซอร์เมาส์"):AddColorPicker("CursorColor", { Default = baseAccent, Title = "สีเคอร์เซอร์เมาส์" })
    ColorBox:AddToggle("CursorRainbow", { Text = "เคอร์เซอร์ : สายรุ้ง", Default = false })
    ColorBox:AddInput("RainbowSpeed", {
        Default = "20",
        Numeric = true,
        Finished = false,
        Text = "ความเร็วสายรุ้ง (1-100)",
        Placeholder = "พิมพ์ 1-100",
    })

    local function setAccent(c)
        Library.AccentColor = c
        pcall(function() Library.AccentColorDark = Library:GetDarkerColor(c) end)
    end
    local function refresh()
        pcall(function() Library:UpdateColorsUsingRegistry() end)
    end
    local function speed()
        return math.clamp(tonumber(Options.RainbowSpeed.Value) or 20, 1, 100)
    end

    local function applyUI()
        if not Toggles.UIRainbow.Value then setAccent(Options.UIAccentColor.Value) end
        local m = Options.UIBackColor.Value
        Library.MainColor = m
        Library.BackgroundColor = Color3.new(m.R * 0.72, m.G * 0.72, m.B * 0.72)
        refresh()
    end
    Options.UIAccentColor:OnChanged(applyUI)
    Options.UIBackColor:OnChanged(applyUI)
    Toggles.UIRainbow:OnChanged(applyUI)

    local ready, warned = false, false
    local function applyCursor()
        if not Toggles.CursorRainbow.Value then env.__DragonCursorColor = Options.CursorColor.Value end
        if ready and not warned and env.__DragonCursorPatched == false then
            warned = true
            pcall(function() Library:Notify("เปลี่ยนสีเคอร์เซอร์แยกไม่ได้ในเวอร์ชันนี้ เคอร์เซอร์จะตามสี UI แทน", 5) end)
        end
    end
    Options.CursorColor:OnChanged(applyCursor)
    Toggles.CursorRainbow:OnChanged(applyCursor)
    ready = true

    -- ทำไมสายรุ้งของ UI เคยกระตุก: ทุก 0.08 วิ มันสั่ง UpdateColorsUsingRegistry ซึ่งไล่ตั้งสีให้ "ทุกชิ้น" ของ UI
    -- (ตอนนี้มีหลายร้อยชิ้น) บนมือถือหนักมาก  วิธีใหม่:
    --  1) ไล่เฉพาะชิ้นที่ใช้สีหลัก (AccentColor) หรือสีที่คำนวณตามสถานะ เท่านั้น (รายการจดไว้ ไม่ต้องไล่ใหม่ทุกครั้ง)
    --  2) ตอนเมนูซ่อนอยู่ ไม่ไล่อัปเดต UI เลย (เปิดเมนูอีกทีค่อยอัปเดตรอบเดียว)
    local fastList, fastCount, fastAt = {}, -1, 0
    local function rebuildFast()
        fastList = {}
        for _, obj in next, Library.Registry do
            local props = obj.Properties
            if props then
                for _, v in next, props do
                    if v == "AccentColor" or v == "AccentColorDark" or type(v) == "function" then
                        fastList[#fastList + 1] = obj
                        break
                    end
                end
            end
        end
        fastCount, fastAt = #Library.Registry, os.clock()
    end
    local function fastRefresh()
        local ok = pcall(function()
            if fastCount ~= #Library.Registry or os.clock() - fastAt > 2 then rebuildFast() end
            for _, obj in ipairs(fastList) do
                local inst = obj.Instance
                if inst then
                    for prop, idx in next, obj.Properties do
                        if type(idx) == "string" then
                            inst[prop] = Library[idx]
                        elseif type(idx) == "function" then
                            inst[prop] = idx()
                        end
                    end
                end
            end
        end)
        if not ok then refresh() end   -- ถ้าโครงสร้าง Linoria ไม่ตรง ใช้วิธีเดิมแทน
    end

    local acc, dirty = 0, false
    connect(RunService.RenderStepped, function(dt)
        local ui, cur = Toggles.UIRainbow.Value, Toggles.CursorRainbow.Value
        if not ui and not cur then return end
        local col = Color3.fromHSV((os.clock() * speed() * 0.01) % 1, 1, 1)
        if cur then env.__DragonCursorColor = col end
        if ui then
            acc += dt
            if acc >= 0.07 then
                acc = 0
                setAccent(col)
                if Library.Toggled then
                    if dirty then dirty = false refresh() else fastRefresh() end
                else
                    dirty = true       -- เมนูซ่อนอยู่: จดไว้ก่อน ยังไม่อัปเดตชิ้นส่วน UI
                end
            end
        end
    end)

    ColorBox:AddButton({
        Text = "รีเซ็ตสี",
        Func = function()
            Toggles.UIRainbow:SetValue(false)
            Toggles.CursorRainbow:SetValue(false)
            pcall(function() Options.UIAccentColor:SetValueRGB(baseAccent) end)
            pcall(function() Options.UIBackColor:SetValueRGB(baseMain) end)
            pcall(function() Options.CursorColor:SetValueRGB(baseAccent) end)
        end,
    })

    table.insert(cleanups, function() env.__DragonCursorColor = nil end)
end

--------------------------------------------------
-- แท็บ ESP (คอลัมน์ขวา) : ลบหมอก
--  - ลบหมอกถาวรตราบที่สวิตช์เปิดอยู่ (เปิดไว้ตั้งแต่เริ่ม): ดันระยะหมอกให้ไกลสุด และปิดชั้นหมอกของ
--    Atmosphere ทุกอัน (Density/Haze = 0)
--  - เกมตั้งหมอกกลับมาเมื่อไหร่ก็ตาม (เริ่มรอบ/เปลี่ยนฉาก/เพิ่ม Atmosphere ใหม่) จะถูกลบซ้ำทันที
--    ผ่านสัญญาณเปลี่ยนค่า + ตรวจซ้ำทุก 0.25 วิ
--  - ปิดสวิตช์ = คืนค่าเดิมของเกม
--------------------------------------------------
do
    local FogBox = Tabs.ESP:AddRightGroupbox("ลบหมอก")
    FogBox:AddToggle("NoFog", {
        Text = "ลบหมอก",
        Default = true,
        Tooltip = "ลบหมอกถาวร เกมตั้งกลับมากี่ครั้งก็ลบซ้ำทันที (ปิดสวิตช์ = คืนหมอกเดิม)",
    })

    local FOG_START, FOG_END = 8e8, 9e8
    local origFog                      -- { start, finish }
    local origAtmo = setmetatable({}, { __mode = "k" })   -- [Atmosphere] = { Density, Haze }
    local watched = setmetatable({}, { __mode = "k" })    -- Atmosphere ที่ผูกสัญญาณแล้ว
    local conns = {}

    local function clearAtmo(a)
        if origAtmo[a] == nil then origAtmo[a] = { Density = a.Density, Haze = a.Haze } end
        if a.Density ~= 0 then a.Density = 0 end
        if a.Haze ~= 0 then a.Haze = 0 end
    end

    local function apply()
        if not Toggles.NoFog.Value then return end
        if not origFog then origFog = { Lighting.FogStart, Lighting.FogEnd } end
        if Lighting.FogEnd ~= FOG_END then Lighting.FogEnd = FOG_END end
        if Lighting.FogStart ~= FOG_START then Lighting.FogStart = FOG_START end
        for _, c in ipairs(Lighting:GetChildren()) do
            if c:IsA("Atmosphere") then
                clearAtmo(c)
                if not watched[c] then
                    watched[c] = true
                    table.insert(conns, c:GetPropertyChangedSignal("Density"):Connect(apply))
                    table.insert(conns, c:GetPropertyChangedSignal("Haze"):Connect(apply))
                end
            end
        end
    end

    local function restore()
        if origFog then
            Lighting.FogStart, Lighting.FogEnd = origFog[1], origFog[2]
            origFog = nil
        end
        for a, o in pairs(origAtmo) do
            if a and a.Parent then a.Density, a.Haze = o.Density, o.Haze end
            origAtmo[a] = nil
        end
    end

    table.insert(conns, Lighting:GetPropertyChangedSignal("FogEnd"):Connect(apply))
    table.insert(conns, Lighting:GetPropertyChangedSignal("FogStart"):Connect(apply))
    table.insert(conns, Lighting.ChildAdded:Connect(function() task.defer(apply) end))

    local acc = 0
    table.insert(conns, RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.25 then return end
        acc = 0
        apply()
    end))

    Toggles.NoFog:OnChanged(function()
        if Toggles.NoFog.Value then apply() else restore() end
    end)
    apply()   -- เปิดไว้ตั้งแต่เริ่ม

    table.insert(cleanups, function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        restore()
    end)
end

--------------------------------------------------
-- แท็บ ESP (คอลัมน์ขวา) : แสงสว่าง
--  - เพิ่มแสงในแมพ ปรับระดับได้ด้วยการพิมพ์ 0-10 (มีผลทันทีที่พิมพ์ ไม่ต้องกดตกลง)
--  - ระดับแสง = เพิ่ม Brightness + ทำให้แสงรอบตัว (Ambient/OutdoorAmbient) ขาวขึ้นตามสัดส่วน
--    + เปิดรับแสง (ExposureCompensation) เล็กน้อย  10 = สว่างเต็มที่ เห็นชัดทุกมุม
--  - เกมตั้งแสงกลับ จะถูกตั้งทับทันที  ปิดสวิตช์ = คืนค่าเดิม
--------------------------------------------------
do
    local BrightBox = Tabs.ESP:AddRightGroupbox("แสงสว่าง")
    BrightBox:AddToggle("Bright", {
        Text = "แสงสว่าง",
        Default = false,
        Tooltip = "เพิ่มแสงสว่างในแมพ ปรับระดับด้านล่าง",
    })
    BrightBox:AddInput("BrightLevel", {
        Default = "5",
        Numeric = true,
        Finished = false,
        Text = "ระดับแสง (0-10)",
        Placeholder = "พิมพ์ 0-10 (มีผลทันที)",
    })

    local orig        -- ค่าเดิมของเกม (จดตอนเปิดครั้งแรก)
    local WHITE = Color3.new(1, 1, 1)
    local conns = {}

    local function level()
        return math.clamp(tonumber(Options.BrightLevel.Value) or 5, 0, 10)
    end

    local function apply()
        if not Toggles.Bright.Value then return end
        if not orig then
            orig = {
                Brightness = Lighting.Brightness,
                Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
                Exposure = Lighting.ExposureCompensation,
            }
        end
        local L = level()
        local t = L / 10
        local want = {
            Brightness = orig.Brightness + L,
            Ambient = orig.Ambient:Lerp(WHITE, t),
            OutdoorAmbient = orig.OutdoorAmbient:Lerp(WHITE, t),
            ExposureCompensation = orig.Exposure + t * 1.5,
        }
        for prop, v in pairs(want) do
            if Lighting[prop] ~= v then Lighting[prop] = v end
        end
    end

    local function restore()
        if orig then
            Lighting.Brightness = orig.Brightness
            Lighting.Ambient = orig.Ambient
            Lighting.OutdoorAmbient = orig.OutdoorAmbient
            Lighting.ExposureCompensation = orig.Exposure
            orig = nil
        end
    end

    for _, prop in ipairs({ "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation" }) do
        table.insert(conns, Lighting:GetPropertyChangedSignal(prop):Connect(apply))
    end

    local acc = 0
    table.insert(conns, RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.25 then return end
        acc = 0
        apply()
    end))

    Toggles.Bright:OnChanged(function()
        if Toggles.Bright.Value then apply() else restore() end
    end)
    Options.BrightLevel:OnChanged(apply)

    table.insert(cleanups, function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        restore()
    end)
end

--------------------------------------------------
-- แท็บ ESP (คอลัมน์ขวา) : ลบจอแดง
--  - เกมทำให้หน้าจอเป็นสีแดงเวลานักฆ่าเข้าใกล้ ผ่าน ColorCorrectionEffect ชื่อ "ScreenTint" ใน Lighting
--    (ปรับ TintColor ทุกเฟรม) เราบังคับ TintColor ให้เป็นสีขาว (= ไม่ย้อมสี) หลังเกมตั้งค่าทุกเฟรม
--  - มีผลเฉพาะฝั่งเครื่องเรา  ปิดสวิตช์ = เกมกลับมาย้อมจอแดงตามเดิม
--------------------------------------------------
do
    local RedBox = Tabs.ESP:AddRightGroupbox("ลบจอแดง")
    RedBox:AddToggle("NoRedScreen", {
        Text = "ลบจอแดง",
        Default = false,
        Tooltip = "ไม่ให้หน้าจอเป็นสีแดงเวลานักฆ่าเข้าใกล้ (เห็นฉากปกติ)",
    })

    local WHITE = Color3.new(1, 1, 1)
    local function fix()
        if not Toggles.NoRedScreen.Value then return end
        local st = Lighting:FindFirstChild("ScreenTint")
        if st and st:IsA("ColorCorrectionEffect") and st.TintColor ~= WHITE then
            st.TintColor = WHITE
        end
    end

    local conns = {}
    local watched
    local function watch()
        local st = Lighting:FindFirstChild("ScreenTint")
        if st and st ~= watched then
            watched = st
            table.insert(conns, st:GetPropertyChangedSignal("TintColor"):Connect(fix))
        end
    end
    table.insert(conns, Lighting.ChildAdded:Connect(function() watch() fix() end))
    watch()

    -- ทำงานหลังสคริปต์ของเกมทุกเฟรม (ลำดับท้ายสุดก่อนวาดภาพ)
    local ok = pcall(function()
        RunService:BindToRenderStep("DragonNoRedScreen", 2000, function() watch() fix() end)
    end)
    if not ok then
        table.insert(conns, RunService.RenderStepped:Connect(function() watch() fix() end))
    end

    Toggles.NoRedScreen:OnChanged(fix)

    table.insert(cleanups, function()
        pcall(function() RunService:UnbindFromRenderStep("DragonNoRedScreen") end)
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    end)
end

--------------------------------------------------
-- แท็บ ช่วยเหลือ : วาปไปชุบผู้เล่น
--  - ผู้เล่นที่โดนฟันล้ม = Attribute "Downed" เป็นจริง (เกมเรียก "ช่วยฉันด้วย!")
--    เกมชุบให้เองฝั่งเซิร์ฟเวอร์เมื่อผู้รอดชีวิตยืนใกล้คนล้ม (ระยะ SURVIVOR_REVIVE_DISTANCE = 10 studs)
--    เราจึงแค่วาปไปยืนข้างคนล้ม (ห่างประมาณ 3 studs) รอจนเขาลุก แล้ววาปกลับจุดเดิมที่ยืนอยู่ก่อนวาป
--  - ถ้านักฆ่าเข้ามาใกล้ตัวเรา (ตามระยะที่พิมพ์) -> วาปกลับจุดเดิมทันที และเว้นคนล้มคนนั้นสักพัก
--  - ไม่เลือกคนล้มที่มีนักฆ่าอยู่ใกล้ / คนที่โดนอุ้ม / คนที่อยู่ลึกใต้แมพ
--  - ติ๊กค้างไว้ = ไปชุบคนล้มคนถัดไปเรื่อยๆ  ใช้ได้เฉพาะตอนเป็นผู้รอดชีวิต
--------------------------------------------------
do
    local HelpBox = Tabs.Help:AddLeftGroupbox("ชุบผู้เล่น")
    HelpBox:AddToggle("HelpRevive", {
        Text = "วาปไปชุบผู้เล่น",
        Default = false,
        Tooltip = "วาปไปยืนข้างผู้เล่นที่ล้ม รอจนเขาลุก แล้ววาปกลับที่เดิม ถ้านักฆ่าเข้าใกล้จะวาปกลับทันที",
    })
    HelpBox:AddInput("HelpKillerDist", {
        Default = "40",
        Numeric = true,
        Finished = false,
        Text = "นักฆ่าใกล้กี่ studs ให้วาปกลับ",
        Placeholder = "พิมพ์ระยะ เช่น 40",
        Tooltip = "นักฆ่าเข้ามาใกล้ตัวเราน้อยกว่าระยะนี้ = วาปกลับจุดเดิม (ยิ่งมากยิ่งปลอดภัย)",
    })

    local function note(msg) pcall(function() Library:Notify(msg, 3) end) end
    local function teamOf(p) return p:GetAttribute("TeamID") or (p.Team and p.Team.Name) end
    local function rootOf(p)
        local c = p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and h and h.Health > 0 then return r end
    end
    local function killerDist()
        return math.clamp(tonumber(Options.HelpKillerDist.Value) or 40, 5, 500)
    end
    local function nearestKillerTo(pos)
        local best
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and teamOf(p) == "Killer" then
                local r = rootOf(p)
                if r then
                    local d = (r.Position - pos).Magnitude
                    if not best or d < best then best = d end
                end
            end
        end
        return best
    end
    local function isDowned(p)
        return p:GetAttribute("Downed") and teamOf(p) == "Survivor" and not p:GetAttribute("HeldByPlayer")
    end
    local function goto_(cf)
        local r = rootOf(LocalPlayer)
        if not r then return end
        r.AssemblyLinearVelocity = Vector3.zero
        r.AssemblyAngularVelocity = Vector3.zero
        pcall(function() r.Parent:PivotTo(cf) end)
    end

    local skipUntil = {}   -- [Player] = เวลาที่จะลองชุบคนนี้ใหม่
    local token = 0
    local fallY = workspace.FallenPartsDestroyHeight + 30

    local function pickTarget(me, home)
        local best, bestD
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isDowned(p) and (skipUntil[p] or 0) <= os.clock() then
                local r = rootOf(p)
                if r and r.Position.Y > fallY and r.Position.Y > home.Y - 150 then
                    local kd = nearestKillerTo(r.Position)
                    if not kd or kd > killerDist() then
                        local d = (r.Position - me.Position).Magnitude
                        if not bestD or d < bestD then best, bestD = p, d end
                    end
                end
            end
        end
        return best
    end

    local function run(my)
        local notedIdle = false
        while Toggles.HelpRevive.Value and my == token do
            local me = rootOf(LocalPlayer)
            local ok = me and teamOf(LocalPlayer) == "Survivor"
                and not LocalPlayer:GetAttribute("Downed")
                and not LocalPlayer:GetAttribute("IsTrapped")
                and not LocalPlayer:GetAttribute("HeldByPlayer")
            local target = ok and pickTarget(me, me.Position) or nil
            if target then
                notedIdle = false
                local home = me.CFrame
                local t0 = os.clock()
                local reason
                local tr = rootOf(target)
                if tr then
                    goto_(CFrame.new(tr.Position + Vector3.new(3, 0, 0)) * (me.CFrame - me.CFrame.Position))
                    note("วาปไปชุบ " .. target.DisplayName)
                end
                while Toggles.HelpRevive.Value and my == token do
                    task.wait(0.1)
                    local m = rootOf(LocalPlayer)
                    local r = rootOf(target)
                    if not m then reason = "dead" break end
                    if not r or not target:GetAttribute("Downed") or target:GetAttribute("HeldByPlayer") then
                        reason = "done" break
                    end
                    local kd = nearestKillerTo(m.Position)
                    if kd and kd < killerDist() then reason = "killer" break end
                    if os.clock() - t0 > 15 then reason = "timeout" break end
                    -- ถ้าโดนดึงออกห่างคนล้ม ให้กลับไปยืนข้างเขาอีกที
                    if (m.Position - r.Position).Magnitude > 6 then
                        goto_(CFrame.new(r.Position + Vector3.new(3, 0, 0)) * (m.CFrame - m.CFrame.Position))
                    end
                end
                -- วาปกลับจุดเดิม (ถ้ายังมีตัวละครอยู่)
                if reason ~= "dead" and rootOf(LocalPlayer) then goto_(home) end
                if reason == "killer" then
                    skipUntil[target] = os.clock() + 8
                    note("นักฆ่าเข้าใกล้ วาปกลับแล้ว")
                elseif reason == "timeout" then
                    skipUntil[target] = os.clock() + 10
                    note("ชุบไม่สำเร็จ วาปกลับแล้ว")
                elseif reason == "done" then
                    note("ชุบเสร็จ วาปกลับแล้ว")
                end
                task.wait(0.5)
            else
                if ok and not notedIdle then
                    notedIdle = true
                    note("ยังไม่มีผู้เล่นที่ล้ม (รออยู่)")
                end
                task.wait(0.4)
            end
        end
    end

    Toggles.HelpRevive:OnChanged(function()
        token += 1
        if Toggles.HelpRevive.Value then
            local my = token
            task.spawn(run, my)
        end
    end)

    table.insert(cleanups, function() token += 1 end)
end

--------------------------------------------------
-- แท็บ ช่วยเหลือ (คอลัมน์ขวา) : วาปไปให้คนชุบ
--  - ตอนเราล้ม (Attribute "Downed" ของเราเป็นจริง) วาปไปนอนข้างผู้รอดชีวิตที่ยังไม่ล้ม
--    เพื่อให้เขาชุบเรา (เกมชุบเมื่อมีคนยืนใกล้คนล้มภายใน 10 studs)
--  - เลือกคนที่นักฆ่าอยู่ไกลที่สุด (ไม่มีนักฆ่า = คนที่ใกล้ตัวเรา) ไม่เลือกคนที่ล้ม/โดนอุ้ม
--  - ถ้าเขาเดินหนี จะวาปตามไปติดตัวเขาอีก  ถ้าเขาล้มหรือหายไปจะเปลี่ยนไปหาคนอื่น
--  - ติ๊กค้างไว้ได้ ทำงานเฉพาะตอนที่เราล้ม  ไม่ทำตอนเราโดนอุ้ม/ติดกับดัก
--------------------------------------------------
do
    local RBox = Tabs.Help:AddRightGroupbox("วาปไปให้คนชุบ")
    RBox:AddToggle("GoToRevivers", {
        Text = "วาปไปให้คนชุบ",
        Default = false,
        Tooltip = "ตอนเราล้ม วาปไปนอนข้างผู้รอดชีวิตที่ไกลนักฆ่าที่สุด เพื่อให้เขาชุบเรา (ติ๊กค้างไว้ก่อนล้มได้)",
    })

    local function note(msg) pcall(function() Library:Notify(msg, 3) end) end
    local function teamOf(p) return p:GetAttribute("TeamID") or (p.Team and p.Team.Name) end
    local function rootOf(p)
        local c = p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and h and h.Health > 0 then return r end
    end
    local function killerGap(pos)
        local best
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and teamOf(p) == "Killer" then
                local r = rootOf(p)
                if r then
                    local d = (r.Position - pos).Magnitude
                    if not best or d < best then best = d end
                end
            end
        end
        return best   -- nil = ไม่มีนักฆ่า
    end

    local fallY = workspace.FallenPartsDestroyHeight + 30
    local function pickHelper(me)
        local best, bestScore
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and teamOf(p) == "Survivor"
                and not p:GetAttribute("Downed") and not p:GetAttribute("HeldByPlayer")
                and not p:GetAttribute("IsTrapped") and not p:GetAttribute("Escaped") then
                local r = rootOf(p)
                if r and r.Position.Y > fallY and r.Position.Y > me.Position.Y - 150 then
                    local kg = killerGap(r.Position)
                    local score = kg or (1e6 - (r.Position - me.Position).Magnitude)
                    if not bestScore or score > bestScore then best, bestScore = p, score end
                end
            end
        end
        return best
    end

    local function goBeside(r)
        local m = rootOf(LocalPlayer)
        if not m then return end
        m.AssemblyLinearVelocity = Vector3.zero
        m.AssemblyAngularVelocity = Vector3.zero
        local cf = CFrame.new(r.Position + Vector3.new(3, 0, 0)) * (m.CFrame - m.CFrame.Position)
        pcall(function() m.Parent:PivotTo(cf) end)
    end

    local token = 0
    local function run(my)
        local target, noted = nil, false
        while Toggles.GoToRevivers.Value and my == token do
            local me = rootOf(LocalPlayer)
            local active = me and LocalPlayer:GetAttribute("Downed")
                and not LocalPlayer:GetAttribute("HeldByPlayer")
                and not LocalPlayer:GetAttribute("IsTrapped")
            if active then
                local tr = target and rootOf(target)
                local valid = tr and not target:GetAttribute("Downed") and not target:GetAttribute("HeldByPlayer")
                if not valid then
                    target = pickHelper(me)
                    tr = target and rootOf(target)
                    if target and tr then
                        note("วาปไปหา " .. target.DisplayName .. " ให้ชุบ")
                        goBeside(tr)
                    elseif not noted then
                        noted = true
                        note("ไม่มีผู้รอดชีวิตให้ไปหา")
                    end
                elseif (me.Position - tr.Position).Magnitude > 8 then
                    goBeside(tr)        -- เขาเดินหนี/เราโดนดึงออก -> ตามไปติดตัว
                end
            else
                target, noted = nil, false
            end
            task.wait(0.3)
        end
    end

    Toggles.GoToRevivers:OnChanged(function()
        token += 1
        if Toggles.GoToRevivers.Value then task.spawn(run, token) end
    end)
    table.insert(cleanups, function() token += 1 end)
end

--------------------------------------------------
-- หน้าหลัก (คอลัมน์ขวา) : ลบกับดัก
--  - เวลาติดกับดัก (Attribute "IsTrapped" ของเราเป็นจริง) เกมให้แตะรัว ๆ ที่แถบ "หลุดพ้น!" แตะละ +4 ครบ 100 ถึงหลุด
--    พอครบ 100 โค้ดเกมจะยิง ReplicatedStorage.BreakFree:FireServer() ให้เซิร์ฟเวอร์ปลดกับดัก
--  - ฟังก์ชันนี้ยิง BreakFree เองหลังติดกับดักประมาณ 1 วินาที (ไม่ต้องแตะรัว) ถ้ายังไม่หลุดจะยิงซ้ำทุก 0.5 วิ
--  - เซิร์ฟเวอร์อาจมีเวลาขั้นต่ำของมันเอง ถ้าหลุดช้ากว่า 1 วิ แปลว่าเซิร์ฟเวอร์ไม่ยอมให้เร็วกว่านั้น
--------------------------------------------------
do
    local TrapBox = Tabs.Legit:AddRightGroupbox("ลบกับดัก")
    TrapBox:AddToggle("NoTrap", {
        Text = "ลบกับดัก",
        Default = false,
        Tooltip = "ติดกับดักแล้วหลุดภายใน 1 วินาทีโดยไม่ต้องแตะรัว",
    })

    local token = 0
    local function release(my)
        task.wait(1)                      -- รอ 1 วินาทีหลังติดกับดัก
        local remote = game:GetService("ReplicatedStorage"):FindFirstChild("BreakFree")
        while my == token and Toggles.NoTrap.Value and LocalPlayer:GetAttribute("IsTrapped") do
            if remote then pcall(function() remote:FireServer() end) end
            task.wait(0.5)
        end
    end

    local function onTrapped()
        token += 1
        if Toggles.NoTrap.Value and LocalPlayer:GetAttribute("IsTrapped") then
            task.spawn(release, token)
        end
    end
    connect(LocalPlayer:GetAttributeChangedSignal("IsTrapped"), onTrapped)
    Toggles.NoTrap:OnChanged(onTrapped)   -- ติ๊กตอนที่ติดกับดักอยู่แล้ว ก็เริ่มปลดทันที
    table.insert(cleanups, function() token += 1 end)
end

--------------------------------------------------
-- แท็บ ความโกรธ : วาปเพื่อฆ่า (ใช้ตอนเป็นนักฆ่า)
--  - ฟันในเกม = มีดของนักฆ่า (ในตัวละครชื่อ "Knife") ยิง RemoteEvent "KnifeSlashEvent":FireServer()
--    (โค้ดเกมเรียกคำสั่งนี้ทุกครั้งที่กดปุ่มฟัน เซิร์ฟเวอร์เป็นคนตรวจว่าโดนใครตามระยะ/ทิศ)
--  - ทำงานวนซ้ำ: เลือกผู้รอดชีวิตที่ยังไม่ล้มและอยู่ใกล้ที่สุด -> วาปไปยืนด้านหลังเขาห่าง ~2.5 studs หันหน้าเข้าหาเขา
--    -> ยิงฟัน -> รอตามความเร็ว -> ทำซ้ำ จนไม่เหลือผู้รอดชีวิตที่ยังไม่ล้ม
--  - ความเร็ว (พิมพ์ 1-1000) = จำนวนรอบ (วาป+ฟัน) ต่อวินาที  เซิร์ฟเวอร์มีเวลาพักของมีดอยู่แล้ว เร็วเกินจะฟันไม่ติดทุกรอบ
--  - ใช้ได้เฉพาะตอนเป็นนักฆ่า
--------------------------------------------------
do
    local RageBox = Tabs.Rage:AddLeftGroupbox("วาปเพื่อฆ่า")
    RageBox:AddToggle("KillTP", {
        Text = "วาปเพื่อฆ่า",
        Default = false,
        Tooltip = "ตอนเป็นนักฆ่า: วาปไปฟันผู้รอดชีวิตทีละคนอัตโนมัติ",
    })
    RageBox:AddInput("KillTPSpeed", {
        Default = "5",
        Numeric = true,
        Finished = false,
        Text = "ความเร็วการวาป (1-1000)",
        Placeholder = "พิมพ์ 1-1000 (รอบต่อวินาที)",
        Tooltip = "จำนวนรอบวาป+ฟันต่อวินาที ยิ่งสูงยิ่งเร็ว (เซิร์ฟเวอร์อาจจำกัดความถี่การฟัน)",
    })

    local function note(msg) pcall(function() Library:Notify(msg, 3) end) end
    local function teamOf(p) return p:GetAttribute("TeamID") or (p.Team and p.Team.Name) end
    local function rootOf(p)
        local c = p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and h and h.Health > 0 then return r end
    end
    local function speed()
        return math.clamp(tonumber(Options.KillTPSpeed.Value) or 5, 1, 1000)
    end

    local fallY = workspace.FallenPartsDestroyHeight + 30
    local CS = game:GetService("CollectionService")

    -- รายการตู้ (แคช 2 วินาที): แท็ก "Locker" ก่อน ไม่มีแท็กก็หาโมเดลชื่อมี locker
    local lockerCache, lockerAt = {}, 0
    local function lockers()
        if os.clock() - lockerAt < 2 then return lockerCache end
        lockerAt = os.clock()
        local list = CS:GetTagged("Locker")
        if #list == 0 then
            list = {}
            for _, inst in ipairs(workspace:GetDescendants()) do
                if inst:IsA("Model") and inst.Name:lower():find("locker", 1, true)
                    and inst:FindFirstChildWhichIsA("ProximityPrompt", true) then
                    list[#list + 1] = inst
                end
            end
        end
        lockerCache = list
        return list
    end

    -- ผู้รอดที่ซ่อนอยู่ในตู้ไหน: ดูแอตทริบิวต์ของตู้ที่มีชื่อ/ไอดีผู้เล่นนั้น หรือตัวอยู่ติดตู้
    local function lockerOf(p, root)
        local best, bestD
        for _, l in ipairs(lockers()) do
            if l.Parent then
                local ok, attrs = pcall(function() return l:GetAttributes() end)
                if ok then
                    for _, v in pairs(attrs) do
                        if v == p.Name or v == p.UserId or v == p.DisplayName then return l end
                    end
                end
                if root then
                    local d = (l:GetPivot().Position - root.Position).Magnitude
                    if d < 4 and (not bestD or d < bestD) then best, bestD = l, d end
                end
            end
        end
        return best
    end

    -- เลือกเป้า: ใกล้สุด (รวมคนที่ซ่อนในตู้) -> { root=, locker=, player= }
    local function nearestTarget(me)
        local best, bestD
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and teamOf(p) == "Survivor"
                and not p:GetAttribute("Downed") and not p:GetAttribute("Escaped")
                and not p:GetAttribute("HeldByPlayer") then
                local r = rootOf(p)
                local l = lockerOf(p, r)
                local pos
                if l then
                    pos = l:GetPivot().Position
                elseif r and r.Position.Y > fallY then
                    pos = r.Position
                end
                if pos then
                    local d = (pos - me.Position).Magnitude
                    if not bestD or d < bestD then best, bestD = { root = r, locker = l, player = p }, d end
                end
            end
        end
        return best
    end

    -- โจมตีคนในตู้: ไปยืนรอบตู้ทีละด้าน กดปุ่มของตู้ แล้วฟัน
    local function strikeLocker(char, me, knife, l)
        local cf = l:GetPivot()
        local center = cf.Position
        for _, pr in ipairs(l:GetDescendants()) do
            if pr:IsA("ProximityPrompt") then
                pcall(function() pr.HoldDuration = 0 end)
                pcall(function() fireproximityprompt(pr) end)
            end
        end
        local dirs = { cf.LookVector, -cf.LookVector, cf.RightVector, -cf.RightVector }
        for _, dv in ipairs(dirs) do
            local pos = center + dv * 3.2
            me.AssemblyLinearVelocity = Vector3.zero
            pcall(function() char:PivotTo(CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))) end)
            pcall(function() knife.KnifeSlashEvent:FireServer() end)
            task.wait(0.06)
        end
    end

    local function getKnife(char)
        local k = char:FindFirstChild("Knife")
        if k and k:FindFirstChild("KnifeSlashEvent") then return k end
        -- ยังไม่ได้ถือมีด: ลองหยิบจากกระเป๋า
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        local tool = bp and bp:FindFirstChild("Knife")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if tool and hum then pcall(function() hum:EquipTool(tool) end) end
        k = char:FindFirstChild("Knife")
        if k and k:FindFirstChild("KnifeSlashEvent") then return k end
    end

    local token = 0
    local function run(my)
        local notedKiller, notedNone, notedKnife = false, false, false
        while Toggles.KillTP.Value and my == token do
            local char = LocalPlayer.Character
            local me = rootOf(LocalPlayer)
            local wait_ = 0.3
            if me and teamOf(LocalPlayer) ~= "Killer" then
                if not notedKiller then
                    notedKiller = true
                    note("ใช้ได้เฉพาะตอนเป็นนักฆ่า (รออยู่)")
                end
            elseif me and char then
                notedKiller = false
                local tgt = nearestTarget(me)
                local tr = tgt and (tgt.root or tgt.locker)
                if tr then
                    notedNone = false
                    local knife = getKnife(char)
                    if knife then
                        notedKnife = false
                        if tgt.locker then
                            strikeLocker(char, me, knife, tgt.locker)
                        else
                            local r = tgt.root
                            local behind = r.Position - r.CFrame.LookVector * 2.5
                            local pos = Vector3.new(behind.X, r.Position.Y, behind.Z)
                            me.AssemblyLinearVelocity = Vector3.zero
                            pcall(function() char:PivotTo(CFrame.lookAt(pos, r.Position)) end)
                            pcall(function() knife.KnifeSlashEvent:FireServer() end)
                        end
                        wait_ = 1 / speed()
                    elseif not notedKnife then
                        notedKnife = true
                        note("ไม่พบมีดในตัวละคร")
                    end
                elseif not notedNone then
                    notedNone = true
                    note("ไม่เหลือผู้รอดชีวิตที่ยังไม่ล้ม (รออยู่)")
                end
            end
            task.wait(wait_)
        end
    end

    Toggles.KillTP:OnChanged(function()
        token += 1
        if Toggles.KillTP.Value then task.spawn(run, token) end
    end)
    table.insert(cleanups, function() token += 1 end)
end

--------------------------------------------------
-- แท็บ ความโกรธ (คอลัมน์ขวา) : ฮิตบล็อบ (ขยายระยะการฟัน)
--  - เกมตัดสินว่าฟันโดนใครที่ "เซิร์ฟเวอร์" (ฝั่งเราส่งแค่ KnifeSlashEvent:FireServer() ไม่มีข้อมูลขนาดฮิตบ็อกซ์ส่งไป)
--    การขยายขนาดฮิตบ็อกซ์ฝั่งเครื่องเราจึงไม่มีผล  วิธีที่ใช้ได้จริง = "ขยายระยะด้วยการวาป":
--    ตอนฟัน ถ้ามีผู้รอดชีวิตที่ยังไม่ล้มอยู่ในระยะที่พิมพ์ (แต่ไกลเกินระยะฟันปกติ) จะวาปไปยืนด้านหลังเขา -> ยิงฟัน -> วาปกลับที่เดิมทันที
--  - ไม่ใช้ hookmetamethod (ไม่ต้องพึ่งความสามารถพิเศษของ executor)
--    ทริกเกอร์ 2 แบบ: (1) กดฟันเองตามปกติ (ดักจาก Knife.Activated)  (2) ติ๊ก "ฟันอัตโนมัติ" ให้ฟันเองเมื่อมีคนอยู่ในระยะ
--  - ใช้ได้เฉพาะตอนเป็นนักฆ่า  คนที่อยู่ใกล้พอฟันปกติได้ (<= 8 studs) จะปล่อยให้เกมฟันตามปกติ
--------------------------------------------------
do
    local HitBox = Tabs.Rage:AddRightGroupbox("ฮิตบล็อบ")
    HitBox:AddToggle("HitBlob", {
        Text = "ฮิตบล็อบ",
        Default = false,
        Tooltip = "ขยายระยะการฟัน: ตอนฟัน จะวาปไปฟันคนที่อยู่ในระยะที่ตั้ง แล้ววาปกลับที่เดิม (ต้องเป็นนักฆ่า)",
    })
    HitBox:AddInput("HitBlobRange", {
        Default = "50",
        Numeric = true,
        Finished = false,
        Text = "ระยะการฟัน (1-1000000)",
        Placeholder = "พิมพ์ 1-1000000 (studs)",
        Tooltip = "ผู้รอดชีวิตที่อยู่ภายในระยะนี้จะโดนฟัน",
    })
    HitBox:AddToggle("HitBlobShow", {
        Text = "แสดงวงระยะฟัน",
        Default = true,
        Tooltip = "วาดวงแดงรอบตัวตามระยะที่ตั้ง (เห็นแค่ฝั่งเรา)",
    })
    HitBox:AddToggle("HitBlobAuto", {
        Text = "ฟันอัตโนมัติเมื่อมีคนในระยะ",
        Default = true,
        Tooltip = "ไม่ต้องกดฟันเอง: พอมีผู้รอดชีวิตอยู่ในระยะก็วาปไปฟันให้ (ต้องติ๊ก ฮิตบล็อบ ด้วย)",
    })

    local NORMAL = 8   -- ใกล้กว่านี้ฟันปกติได้อยู่แล้ว (เกมใช้ ~7 studs)
    local busy = false
    local fallY = workspace.FallenPartsDestroyHeight + 30

    local function teamOf(p) return p:GetAttribute("TeamID") or (p.Team and p.Team.Name) end
    local function rootOf(p)
        local c = p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and h and h.Health > 0 then return r end
    end
    local function range()
        return math.clamp(tonumber(Options.HitBlobRange.Value) or 50, 1, 1000000)
    end

    local function nearestInRange(me)
        local best, bestD
        local R = range()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and teamOf(p) == "Survivor"
                and not p:GetAttribute("Downed") and not p:GetAttribute("Escaped")
                and not p:GetAttribute("HeldByPlayer") then
                local r = rootOf(p)
                if r and r.Position.Y > fallY then
                    local d = (r.Position - me.Position).Magnitude
                    if d <= R and (not bestD or d < bestD) then best, bestD = r, d end
                end
            end
        end
        return best, bestD
    end

    local function strike()
        if busy or not Toggles.HitBlob.Value then return end
        local char = LocalPlayer.Character
        local me = rootOf(LocalPlayer)
        if not (char and me) or teamOf(LocalPlayer) ~= "Killer" then return end
        local knife = char:FindFirstChild("Knife")
        if not (knife and knife:FindFirstChild("KnifeSlashEvent")) then return end
        local tr, d = nearestInRange(me)
        if not tr or d <= NORMAL then return end
        busy = true
        task.spawn(function()
            local home = me.CFrame
            local behind = tr.Position - tr.CFrame.LookVector * 2.5
            local pos = Vector3.new(behind.X, tr.Position.Y, behind.Z)
            me.AssemblyLinearVelocity = Vector3.zero
            pcall(function() char:PivotTo(CFrame.lookAt(pos, tr.Position)) end)
            task.wait(0.12)                                   -- ให้ตำแหน่งใหม่ไปถึงเซิร์ฟเวอร์ก่อนฟัน
            pcall(function() knife.KnifeSlashEvent:FireServer() end)
            task.wait(0.1)
            if rootOf(LocalPlayer) then pcall(function() char:PivotTo(home) end) end
            busy = false
        end)
    end

    -- ทริกเกอร์ 1: กดฟันเอง (ดักจากมีดที่ถืออยู่)
    local hooked = setmetatable({}, { __mode = "k" })
    local function hookTool(tool)
        if tool:IsA("Tool") and tool.Name == "Knife" and not hooked[tool] then
            hooked[tool] = true
            connect(tool.Activated, strike)
        end
    end
    local function watch(container)
        for _, c in ipairs(container:GetChildren()) do hookTool(c) end
        connect(container.ChildAdded, hookTool)
    end
    local function watchChar(char) if char then watch(char) end end
    watchChar(LocalPlayer.Character)
    connect(LocalPlayer.CharacterAdded, watchChar)
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then watch(bp) end
    connect(LocalPlayer.ChildAdded, function(c) if c:IsA("Backpack") then watch(c) end end)

    -- วงแสดงระยะฟัน (วงแบนบนพื้นรอบตัว เห็นแค่ฝั่งเรา)
    local ring
    local function killRing() if ring then pcall(function() ring:Destroy() end) ring = nil end end
    connect(game:GetService("RunService").Heartbeat, function()
        local r = rootOf(LocalPlayer)
        if Toggles.HitBlob.Value and Toggles.HitBlobShow.Value and r then
            if not (ring and ring.Parent) then
                ring = Instance.new("Part")
                ring.Name = "DragonHitRing"
                ring.Shape = Enum.PartType.Cylinder
                ring.Anchored = true
                ring.CanCollide = false
                ring.CanQuery = false
                ring.CanTouch = false
                ring.CastShadow = false
                ring.Material = Enum.Material.Neon
                ring.Color = Color3.fromRGB(255, 40, 40)
                ring.Transparency = 0.65
                ring.Parent = workspace.CurrentCamera
            end
            local dia = math.clamp(range() * 2, 2, 2000)
            ring.Size = Vector3.new(0.2, dia, dia)
            ring.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90))
        else
            killRing()
        end
    end)
    table.insert(cleanups, killRing)

    -- ทริกเกอร์ 2: ฟันอัตโนมัติ (ไม่ทำงานซ้อนกับ วาปเพื่อฆ่า)
    local token = 0
    local function autoLoop(my)
        while Toggles.HitBlobAuto.Value and my == token do
            if Toggles.HitBlob.Value and not (Toggles.KillTP and Toggles.KillTP.Value) then
                local char, me = LocalPlayer.Character, rootOf(LocalPlayer)
                local knife = char and char:FindFirstChild("Knife")
                if me and knife and knife:FindFirstChild("KnifeSlashEvent") and teamOf(LocalPlayer) == "Killer" then
                    local tr, d = nearestInRange(me)
                    if tr then
                        if d <= NORMAL then
                            pcall(function() knife.KnifeSlashEvent:FireServer() end)
                        else
                            strike()
                        end
                    end
                end
            end
            task.wait(0.25)
        end
    end
    Toggles.HitBlobAuto:OnChanged(function()
        token += 1
        if Toggles.HitBlobAuto.Value then task.spawn(autoLoop, token) end
    end)
    table.insert(cleanups, function() token += 1 end)
end

--------------------------------------------------
-- เสกดาบ (เห็นเฉพาะในเครื่องเรา)
--  - ดาบจริงอยู่ฝั่งเซิร์ฟเวอร์ ฝั่งเราเสกให้ "ได้จริง" ไม่ได้ ทำได้แค่เปลี่ยนหน้าตาดาบในมือ/หลังเรา
--  - ดึง "ทุกดาบ" ที่เกมมีโมเดลให้ไคลเอนต์ (ReplicatedStorage.Assets.Game.Knives ทุกชนิด/ทุกโฟลเดอร์ย่อย)
--    รวมเอฟเฟคที่ติดมากับโมเดล ดาบที่มีเอฟเฟคมี ✨ นำหน้าและเรียงไว้บนสุด
--  - ตอนเสก จะซ่อนดาบเดิมของเราให้หมด (ในมือ + สะพายหลัง + เอฟเฟคของมัน) เฉพาะฝั่งเรา
--------------------------------------------------
do
    local RS = game:GetService("ReplicatedStorage")
    local KBox = Tabs.KnifeSpawn:AddLeftGroupbox("เสกดาบ")
    table.insert(BigBoxes, KBox)

    local assets = RS:FindFirstChild("Assets")
    local gameAssets = assets and assets:FindFirstChild("Game")
    local knifeFolder = gameAssets and gameAssets:FindFirstChild("Knives")

    local EFFECT = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true,
        Sparkles = true, PointLight = true, SpotLight = true, SurfaceLight = true }
    local function hasEffect(obj)
        for _, d in ipairs(obj:GetDescendants()) do
            if EFFECT[d.ClassName] then return true end
        end
        return false
    end
    local function hasPart(obj)
        if obj:IsA("BasePart") then return true end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("BasePart") then return true end
        end
        return false
    end

    local displayNames = {}
    local dbInfo = {}        -- [id] = ข้อมูลของดาบในฐานข้อมูลเกม (Name, Rarity ...)
    local dbCount = 0        -- จำนวนดาบทั้งหมดที่ฐานข้อมูลเกมมี
    local rarityName = {}    -- [ค่าใน Enums.Rarity] = ชื่อระดับ เช่น "Artifact"
    pcall(function()
        local dbs = RS:FindFirstChild("ItemDatabases")
        local mod = dbs and dbs:FindFirstChild("Knives")
        if mod and mod:IsA("ModuleScript") then
            local db = require(mod)
            if type(db) == "table" then
                for id, info in pairs(db) do
                    if type(id) == "string" and type(info) == "table" then
                        dbCount += 1
                        dbInfo[id] = info
                        if type(info.Name) == "string" then displayNames[id] = info.Name end
                    end
                end
            end
        end
    end)
    pcall(function()
        local load = RS:FindFirstChild("Load")
        local enums = load and require(load)("Enums")
        if enums and enums.Rarity then
            for name, val in pairs(enums.Rarity) do rarityName[val] = name end
        end
    end)

    -- ลำดับความหายาก (มาก = โหด) ใช้เรียงดาบโหดไว้บนสุด
    local RANK = { Default = 1, Legacy = 2, Common = 3, Uncommon = 4, Rare = 5, Limited = 6,
        Epic = 7, Legendary = 8, Spectrum = 9, Artifact = 10, Reaper = 11 }
    -- ดาบของแอดมิน/ผู้พัฒนา/รางวัลพิเศษ (ตามฐานข้อมูลเกม) + จับจากชื่อที่มีคำเหล่านี้
    local ADMIN_IDS = { anthony_knife = true, anthony_knife2 = true, anthony_knife3 = true,
        zach_knife = true, ban_hammer = true, exclusive_slycer = true }
    local function isAdminKnife(e)
        if ADMIN_IDS[e.id] then return true end
        local n = string.lower(e.name)
        return (string.find(n, "admin", 1, true) or string.find(n, "dev_", 1, true)
            or string.find(n, "developer", 1, true) or string.find(n, "ban hammer", 1, true)
            or string.find(n, "moderator", 1, true) or string.find(n, "owner", 1, true)) and true or false
    end

    -- เก็บทุกดาบ: ลูกตรงๆ ทุกชนิด (พาร์ท/โมเดล/ทูล) และเข้าไปในโฟลเดอร์ย่อยด้วย
    local entries = {}   -- {obj, fx, id, name, rarity, rank}
    local function collect(folder, depth)
        for _, obj in ipairs(folder:GetChildren()) do
            if obj.Name ~= "KnifeToolTemplate" then
                if obj:IsA("Folder") and depth < 3 then
                    collect(obj, depth + 1)
                elseif hasPart(obj) then
                    local id = obj.Name
                    local info = dbInfo[id]
                    local rname = info and rarityName[info.Rarity]
                    entries[#entries + 1] = {
                        obj = obj, fx = hasEffect(obj), id = id,
                        name = displayNames[id] or id,
                        rarity = rname, rank = rname and RANK[rname] or 0,
                    }
                end
            end
        end
    end
    if knifeFolder then collect(knifeFolder, 0) end
    -- เรียง: ระดับสูงก่อน -> มีเอฟเฟคก่อน -> ชื่อ
    table.sort(entries, function(a, b)
        if a.rank ~= b.rank then return a.rank > b.rank end
        if a.fx ~= b.fx then return a.fx end
        return a.name < b.name
    end)

    local CATS = { "ทั้งหมด", "ดาบโหดสุด (Reaper/Artifact)", "ดาบระดับสูง (Legendary ขึ้นไป)", "ดาบแอดมิน/ผู้พัฒนา" }
    local MAX_SHOW = 80   -- รายการในเมนูมีปุ่มละอัน ถ้าใส่หลายร้อยอันเมนูจะอืดมาก จึงโชว์แค่ชุดแรก ใช้ช่องค้นหาแคบลง
    local labelToObj = {}
    local function buildLabels(onlyFx, cat, query)
        local list, total = {}, 0
        labelToObj = {}
        local q = string.lower(query or "")
        for _, e in ipairs(entries) do
            local okCat = true
            if cat == 2 then okCat = e.rank >= 10
            elseif cat == 3 then okCat = e.rank >= 8
            elseif cat == 4 then okCat = isAdminKnife(e) end
            if okCat and ((not onlyFx) or e.fx)
                and (q == "" or string.find(string.lower(e.name), q, 1, true) or string.find(e.id, q, 1, true)) then
                total += 1
                if #list < MAX_SHOW then
                    local label = (e.fx and "✨ " or "") .. (e.rarity and ("[" .. e.rarity .. "] ") or "") .. e.name
                    local n = 1
                    local base = label
                    while labelToObj[label] do n += 1; label = base .. " #" .. n end
                    labelToObj[label] = e.obj
                    list[#list + 1] = label
                end
            end
        end
        if #list == 0 then list = { "(ไม่พบดาบตามที่กรอง)" } end
        return list, total
    end

    local fakeKnife, fakeTarget = nil, nil
    local hidden = {}     -- [instance] = ค่าเดิม (Transparency หรือ Enabled)
    local token = 0

    local function restoreKnife()
        if fakeKnife then pcall(function() fakeKnife:Destroy() end) end
        fakeKnife, fakeTarget = nil, nil
        for inst, old in pairs(hidden) do
            if inst.Parent then
                pcall(function()
                    if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
                        or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles")
                        or inst:IsA("Light") then
                        inst.Enabled = old
                    else
                        inst.Transparency = old
                    end
                end)
            end
        end
        hidden = {}
    end

    local function hideOne(d)
        if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
            if hidden[d] == nil then hidden[d] = d.Transparency end
            if d.Transparency < 1 then d.Transparency = 1 end
        elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
            or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Light") then
            if hidden[d] == nil then hidden[d] = d.Enabled end
            if d.Enabled then d.Enabled = false end
        end
    end

    -- ซ่อนดาบเดิมทั้งหมดของเรา: ทูลชื่อ Knife + ทุกอย่างที่ชื่อมีคำว่า Knife (เช่น KnifeAttachment สะพายหลัง)
    local function hideOriginals(char)
        for _, d in ipairs(char:GetDescendants()) do
            if not (fakeKnife and (d == fakeKnife or d:IsDescendantOf(fakeKnife))) then
                local n = string.lower(d.Name)
                if string.find(n, "knife", 1, true) and not string.find(n, "dragonfake", 1, true) then
                    hideOne(d)
                    for _, c in ipairs(d:GetDescendants()) do hideOne(c) end
                end
            end
        end
        local tool = char:FindFirstChild("Knife")
        if tool and tool:IsA("Tool") then
            for _, c in ipairs(tool:GetDescendants()) do
                if not (fakeKnife and c:IsDescendantOf(fakeKnife)) then hideOne(c) end
            end
        end
    end

    -- ที่ให้ดาบปลอมเกาะ: ดาบในมือ (Handle) ก่อน ไม่มีก็ใช้ดาบสะพายหลัง
    local function findTarget(char)
        local tool = char:FindFirstChild("Knife")
        if tool and tool:IsA("Tool") then
            local h = tool:FindFirstChild("Handle")
            if h and h:IsA("BasePart") then return h end
            for _, d in ipairs(tool:GetDescendants()) do
                if d:IsA("BasePart") then return d end
            end
        end
        for _, d in ipairs(char:GetDescendants()) do
            if d.Name == "KnifeAttachment" and d:IsA("BasePart") then return d end
        end
        return nil
    end

    local function buildFake(char, target, src)
        if not src then return false end
        local fake = src:Clone()
        fake.Name = "DragonFakeKnife"
        for _, d in ipairs(fake:GetDescendants()) do
            if d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt")
                or d:IsA("ClickDetector") or d:IsA("Sound") then
                d:Destroy()
            end
        end
        local root = fake:IsA("BasePart") and fake
            or (fake:IsA("Model") and fake.PrimaryPart)
            or fake:FindFirstChildWhichIsA("BasePart", true)
        if not root then fake:Destroy() return false end
        for _, d in ipairs(fake:GetDescendants()) do
            if d:IsA("BasePart") and d ~= root then
                local w = Instance.new("WeldConstraint")
                w.Part0 = root
                w.Part1 = d
                w.Parent = d
            end
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = true end
        end
        local function setup(p)
            p.Anchored = false
            p.CanCollide = false
            p.CanQuery = false
            p.CanTouch = false
            p.Massless = true
        end
        setup(root)
        for _, d in ipairs(fake:GetDescendants()) do
            if d:IsA("BasePart") then setup(d) end
        end
        local realGrip = target:FindFirstChild("Grip")
        local fakeGrip = root:FindFirstChild("Grip")
        local weld = Instance.new("Weld")
        weld.Name = "DragonFakeKnifeWeld"
        weld.Part0 = target
        weld.Part1 = root
        weld.C0 = (realGrip and realGrip:IsA("Attachment")) and realGrip.CFrame or CFrame.new()
        weld.C1 = (fakeGrip and fakeGrip:IsA("Attachment")) and fakeGrip.CFrame or CFrame.new()
        weld.Parent = root
        fake.Parent = char
        fakeKnife, fakeTarget = fake, target
        return true
    end

    local function currentSrc()
        local v = Options.KnifeChoice and Options.KnifeChoice.Value
        return v and labelToObj[v]
    end

    local function loop(my)
        local lastSrc = nil
        while my == token do
            local char = LocalPlayer.Character
            local target = char and findTarget(char)
            local src = currentSrc()
            if target and src then
                local need = (fakeKnife == nil) or (fakeKnife.Parent == nil)
                    or (fakeTarget ~= target) or (lastSrc ~= src)
                if need then
                    if fakeKnife then
                        pcall(function() fakeKnife:Destroy() end)
                        fakeKnife, fakeTarget = nil, nil
                    end
                    buildFake(char, target, src)
                    lastSrc = src
                end
                if fakeKnife then pcall(hideOriginals, char) end
            end
            task.wait(0.25)
        end
        restoreKnife()
    end

    KBox:AddToggle("KnifeSpawnOn", { Text = "เสกดาบ", Default = false,
        Tooltip = "เปลี่ยนหน้าตาดาบของเราเป็นดาบที่เลือก (เห็นแค่ฝั่งเรา ไม่ใช่ดาบจริง)" })
    KBox:AddToggle("KnifeOnlyFx", { Text = "แสดงเฉพาะดาบที่มีเอฟเฟค ✨", Default = false })
    KBox:AddDropdown("KnifeCategory", { Text = "หมวดดาบ", Values = CATS, Default = 1, Multi = false })
    KBox:AddInput("KnifeSearch", { Default = "", Numeric = false, Finished = false,
        Text = "ค้นหาชื่อดาบ", Placeholder = "พิมพ์ชื่อ เช่น ban, slycer, dev" })
    KBox:AddDropdown("KnifeChoice", { Text = "เลือกดาบ", Values = (buildLabels(false, 1, "")), Default = 1, Multi = false })
    local infoLabel = KBox:AddLabel("", true)

    local function catIndex()
        local v = Options.KnifeCategory and Options.KnifeCategory.Value
        for i, name in ipairs(CATS) do
            if name == v then return i end
        end
        return 1
    end

    local function refreshList()
        local list, total = buildLabels(Toggles.KnifeOnlyFx.Value, catIndex(), Options.KnifeSearch.Value)
        pcall(function() Options.KnifeChoice:SetValues(list) end)
        pcall(function() Options.KnifeChoice:SetValue(list[1]) end)
        local text
        if #entries == 0 then
            text = "ไม่พบโมเดลดาบในเกมนี้"
        elseif total == 0 then
            text = "ไม่พบดาบตามที่กรอง (เกมไม่ส่งโมเดลดาบบางเล่มมาให้ฝั่งเรา เสกได้เฉพาะที่มีโมเดลในเครื่อง)"
        else
            text = string.format("พบ %d เล่ม (โชว์ %d เล่มแรก) | มีโมเดลในเครื่อง %d จากทั้งเกม %d เล่ม | ✨ = มีเอฟเฟค",
                total, math.min(total, MAX_SHOW), #entries, dbCount)
            if total > MAX_SHOW then text = text .. " | พิมพ์ชื่อในช่องค้นหาเพื่อแคบลง" end
        end
        pcall(function() infoLabel:SetText(text) end)
    end

    local searchToken = 0
    Toggles.KnifeOnlyFx:OnChanged(refreshList)
    Options.KnifeCategory:OnChanged(refreshList)
    Options.KnifeSearch:OnChanged(function()
        -- รอให้หยุดพิมพ์ 0.4 วิก่อนค่อยสร้างรายการใหม่ (กันเมนูอืดตอนพิมพ์)
        searchToken += 1
        local t = searchToken
        task.delay(0.4, function()
            if t == searchToken then refreshList() end
        end)
    end)
    refreshList()

    Toggles.KnifeSpawnOn:OnChanged(function()
        token += 1
        if Toggles.KnifeSpawnOn.Value then
            if #entries == 0 then
                Toggles.KnifeSpawnOn:SetValue(false)
                pcall(function() Library:Notify("ไม่พบโมเดลดาบในเกมนี้", 3) end)
                return
            end
            task.spawn(loop, token)
        end
    end)
    table.insert(cleanups, function() token += 1 end)
end

--------------------------------------------------
-- ขยายปุ่มติ๊ก/ตัวหนังสือในกล่องฟังก์ชัน ให้กดง่ายและอ่านง่ายขึ้น (ทำหลังสร้างทุกกล่องเสร็จ)
--  - ช่องติ๊ก 13px -> 22px (พื้นที่กดสูงขึ้นตาม) ตัวหนังสือ +2  แล้วคำนวณความสูงกล่องใหม่
--------------------------------------------------
do
    for _, g in ipairs(BigBoxes) do
        pcall(function()
            local c = g.Container
            if not c then return end
            for _, d in ipairs(c:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    d.TextSize = d.TextSize + 2
                end
            end
            for _, ch in ipairs(c:GetChildren()) do
                if ch:IsA("Frame") and ch.Size == UDim2.new(0, 13, 0, 13) then
                    ch.Size = UDim2.new(0, 22, 0, 22)
                    for _, t in ipairs(ch:GetDescendants()) do
                        if t:IsA("TextLabel") then t.TextSize = 18 end
                    end
                end
            end
            g:Resize()
        end)
    end
end

--------------------------------------------------
-- แตะ 3 นิ้ว 2 ครั้ง เพื่อเปิด/ปิดเมนู (มือถือ)
--   ต้องวาง 3 นิ้ว "พร้อมกัน" แล้วยกออกเร็ว ๆ ถึงจะนับ 1 ครั้ง
--   ใช้ได้ขณะเดิน: นิ้วที่ค้างจอยสติ๊กไม่นับ (แตะ 3 นิ้วใหม่ หรือ 2 นิ้วใหม่ + นิ้วเดิน)
--------------------------------------------------
local REQUIRED_FINGERS = 3
local REQUIRED_TAPS    = 2
local SIMUL_WINDOW     = 0.2   -- 3 นิ้วต้องลงจอห่างกันไม่เกินกี่วินาที
local MAX_HOLD         = 0.5   -- แตะค้างได้นานสุดกี่วินาที (นานกว่านี้ไม่นับ)
local TAP_GAP          = 1.0   -- แตะครั้งที่ 2 ต้องตามมาภายในกี่วินาที

local live = {}      -- นิ้วที่แตะจออยู่ตอนนี้ (รวมนิ้วที่ค้างจอยสติ๊ก)
local owner = {}     -- นิ้ว -> กลุ่มแตะที่นิ้วนั้นอยู่
local burst = nil    -- กลุ่มนิ้วที่ลงพร้อมกัน (ไม่นับนิ้วที่ค้างอยู่ก่อน เช่นนิ้วเดิน)
local tapCount, lastTap = 0, 0

local function liveCount()
    local n = 0
    for input in pairs(live) do
        if input.UserInputState == Enum.UserInputState.End
            or input.UserInputState == Enum.UserInputState.Cancel then
            live[input] = nil
        else
            n += 1
        end
    end
    return n
end

-- ครบเงื่อนไข: นิ้วใหม่ 3 นิ้ว หรือ นิ้วค้างอยู่ 1 (เช่นจอยสติ๊ก) + นิ้วใหม่ 2 นิ้ว
local function qualified(b)
    return b.new == REQUIRED_FINGERS or (b.held >= 1 and b.new == REQUIRED_FINGERS - 1)
end

connect(UserInputService.InputBegan, function(input)
    if input.UserInputType ~= Enum.UserInputType.Touch then return end
    local now = os.clock()
    local held = liveCount()          -- นิ้วที่ลงจออยู่ก่อนหน้านิ้วนี้
    live[input] = true

    if not burst or now - burst.start > SIMUL_WINDOW then
        burst = { start = now, held = held, new = 0, set = {}, left = 0 }
    end
    burst.new += 1
    burst.set[input] = true
    burst.left += 1
    owner[input] = burst

    -- แตะครั้งที่ 2: สั่งเปิด/ปิดเมนูทันทีที่นิ้วลงครบ ไม่รอยกนิ้ว
    if tapCount == 1 and not burst.fired and qualified(burst)
        and now - lastTap <= TAP_GAP then
        burst.fired = true
        tapCount = 0
        Library:Toggle()
    end
end)

connect(UserInputService.InputEnded, function(input)
    if input.UserInputType ~= Enum.UserInputType.Touch then return end
    live[input] = nil
    local b = owner[input]
    owner[input] = nil
    if not b then return end          -- นิ้วค้างจอยสติ๊กยกขึ้น ไม่เกี่ยว
    b.left -= 1
    if b.left > 0 then return end     -- รอให้นิ้วในกลุ่มยกครบก่อน

    local now = os.clock()
    if burst == b then burst = nil end
    if b.fired then return end

    if not (qualified(b) and (now - b.start) <= MAX_HOLD) then
        tapCount = 0
        return
    end

    if now - lastTap > TAP_GAP then tapCount = 0 end
    lastTap = now
    tapCount += 1

    if tapCount >= REQUIRED_TAPS then
        tapCount = 0
        Library:Toggle()
    end
end)


--------------------------------------------------
-- ระบบเลื่อนด้วยนิ้วสำหรับมือถือ (แก้รายการ/เมนูที่เลื่อนไม่ไป)
--------------------------------------------------
do
    local holder = Window and Window.Holder
    if holder then
        local scrollFrames = {}
        local activeTouch, activeScroll, lastY
        local function registerScroll(obj)
            if not obj:IsA("ScrollingFrame") or scrollFrames[obj] then return end
            scrollFrames[obj] = true
            obj.Active = true
            obj.ScrollingEnabled = true
            obj.ScrollingDirection = Enum.ScrollingDirection.Y
            if obj.ScrollBarThickness < 5 then
                obj.ScrollBarThickness = 5
            end
        end

        for _, obj in ipairs(holder:GetDescendants()) do
            registerScroll(obj)
        end
        holder.DescendantAdded:Connect(registerScroll)

        local function inside(frame, pos)
            local p, z = frame.AbsolutePosition, frame.AbsoluteSize
            return pos.X >= p.X and pos.X <= p.X + z.X
                and pos.Y >= p.Y and pos.Y <= p.Y + z.Y
        end

        UserInputService.InputBegan:Connect(function(input, processed)
            if input.UserInputType ~= Enum.UserInputType.Touch then return end
            local best, bestArea
            for frame in pairs(scrollFrames) do
                if frame.Parent and frame.Visible and inside(frame, input.Position) then
                    local size = frame.AbsoluteSize
                    local area = size.X * size.Y
                    if not bestArea or area < bestArea then
                        best, bestArea = frame, area
                    end
                end
            end
            if best then
                activeTouch = input
                activeScroll = best
                lastY = input.Position.Y
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if not activeTouch or input ~= activeTouch then return end
            if not activeScroll or not activeScroll.Parent then return end
            local y = input.Position.Y
            local delta = lastY - y
            lastY = y
            local frame = activeScroll
            local maxY = math.max(0, frame.AbsoluteCanvasSize.Y - frame.AbsoluteWindowSize.Y)
            frame.CanvasPosition = Vector2.new(
                frame.CanvasPosition.X,
                math.clamp(frame.CanvasPosition.Y + delta * 1.35, 0, maxY)
            )
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input == activeTouch then
                activeTouch, activeScroll, lastY = nil, nil, nil
            end
        end)
    end
end

--------------------------------------------------
-- เก็บกวาดตอนปิดสคริปต์
--------------------------------------------------
Library:OnUnload(function()
    for _, c in ipairs(connections) do c:Disconnect() end
    for _, f in ipairs(cleanups) do pcall(f) end
end)

--// รวมระบบชุดแต่งตัวเข้ากับแท็บ Outfit ของ Linoria ใน DRAGON HUB
--// ไม่โหลด WindUI ซ้ำ และใช้หน้าต่าง/แท็บหลักของ dragon49.lua

local OutfitBox = Tabs.Outfit:AddLeftGroupbox("ชุดแต่งตัว")
local OutfitRightBox = Tabs.Outfit:AddRightGroupbox("ปรับแต่งร่างกาย")

local OutfitTab = {}
local activeOutfitBox = OutfitBox
local outfitControlId = 0
local function nextOutfitId(prefix)
    outfitControlId += 1
    return "DragonOutfit_" .. prefix .. tostring(outfitControlId)
end

function OutfitTab:Section(cfg)
    local title = tostring(cfg.Title or "")
    if title == "ปรับแต่งร่างกาย" then activeOutfitBox = OutfitRightBox else activeOutfitBox = OutfitBox end
    activeOutfitBox:AddLabel(title)
end

function OutfitTab:Input(cfg)
    local id = nextOutfitId("Input")
    activeOutfitBox:AddInput(id, {
        Text = cfg.Title or "",
        Default = "",
        Numeric = false,
        Finished = true,
        Placeholder = cfg.Placeholder or "",
        Tooltip = cfg.Desc or "",
    })
    if Options[id] and Options[id].OnChanged then
        Options[id]:OnChanged(function(value)
            if cfg.Callback then cfg.Callback(value) end
        end)
    end
end

function OutfitTab:Button(cfg)
    activeOutfitBox:AddButton({
        Text = cfg.Title or "กด",
        Func = function()
            if cfg.Callback then cfg.Callback() end
        end,
        Tooltip = cfg.Desc or "",
    })
end

function OutfitTab:Toggle(cfg)
    local id = nextOutfitId("Toggle")
    activeOutfitBox:AddToggle(id, {
        Text = cfg.Title or "",
        Default = cfg.Default == true,
        Tooltip = cfg.Desc or "",
    })
    if Toggles[id] and Toggles[id].OnChanged then
        Toggles[id]:OnChanged(function(value)
            if cfg.Callback then cfg.Callback(value) end
        end)
    end
end

function OutfitTab:Dropdown(cfg)
    local id = nextOutfitId("Dropdown")
    local control = activeOutfitBox:AddDropdown(id, {
        Text = cfg.Title or "",
        Values = cfg.Values or {},
        Default = cfg.Value,
        Multi = false,
        Tooltip = cfg.Desc or "",
    })
    if Options[id] and Options[id].OnChanged then
        Options[id]:OnChanged(function(value)
            if cfg.Callback then cfg.Callback(value) end
        end)
    end
    return {
        Refresh = function(_, values)
            pcall(function() control:SetValues(values) end)
        end,
        Select = function(_, value)
            pcall(function() control:SetValue(value) end)
        end,
    }
end

    do
        local InsertService      = game:GetService("InsertService")
        local AssetService       = game:GetService("AssetService")
        local MarketplaceService = game:GetService("MarketplaceService")
        local ContentProvider    = game:GetService("ContentProvider")
        local idText = ""
        local busy = false

        local BODY_PROPS = {
            [17] = "Head", [79] = "Head", [27] = "Torso", [28] = "RightArm",
            [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg",
            [11] = "Shirt", [12] = "Pants", [2] = "GraphicTShirt", [18] = "Face",
        }
        local CLASSIC = { [11] = "Shirt", [12] = "Pants", [2] = "ShirtGraphic" }

        -- ปิดการแจ้งเตือนของแท็บชุดแต่งตัวทั้งหมด (ฟังก์ชันว่าง)
        local function outfitNotify(text)
        end

        -- แจ้งเหตุผลเวลาใส่ไม่ได้ (เปิด/ปิดได้ที่สวิตช์ "แสดงเหตุผลที่ใส่ไม่ได้")
        local debugOn = true
        local function dbg(text)
            if not debugOn then return end
            pcall(function()
                Library:Notify({ Title = "DRAGON", Description = tostring(text), Time = 6 })
            end)
        end

        -- เรียกฟังก์ชันพร้อมเวลาสูงสุด กันค้างตอนโหลดไอเท็ม (ไม่งั้น busy ค้างแล้วใส่อะไรไม่ได้อีก)
        local function callTimeout(sec, fn)
            local done, ok, res = false, false, nil
            task.spawn(function()
                ok, res = pcall(fn)
                done = true
            end)
            local t = 0
            while not done and t < sec do
                task.wait(0.1)
                t += 0.1
            end
            if not done then return false, "timeout" end
            return ok, res
        end

        local function getHumanoid()
            local char = Players.LocalPlayer.Character
            return char and char:FindFirstChildOfClass("Humanoid")
        end

        -- โหลดโมเดลจากไอดี: GetObjects ก่อน (ฝั่งไคลเอนต์ใช้ได้ดีกว่า) ถ้าไม่ได้ลอง LoadAsset
        local function loadModel(id)
            local ok, objs = callTimeout(10, function()
                return game:GetObjects("rbxassetid://" .. id)
            end)
            if ok and type(objs) == "table" and objs[1] then
                local holder = Instance.new("Model")
                for _, o in ipairs(objs) do o.Parent = holder end
                return holder
            end
            local ok2, model = callTimeout(10, function() return InsertService:LoadAsset(id) end)
            if ok2 and typeof(model) == "Instance" then return model end
            return nil
        end

        -- หาหน้า (Decal) ที่แปะอยู่บนหัวตอนนี้
        local function findFaceDecal()
            local char = Players.LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            if not head then return nil end
            for _, d in ipairs(head:GetChildren()) do
                if d:IsA("Decal") and d.Name:lower() == "face" then return d end
            end
            return nil
        end

        -- เช็กว่ารูปของ Decal โหลดขึ้นจริงไหม (false = โหลดไม่ได้แน่ๆ, true = โหลดได้หรือเช็กไม่ได้)
        local function decalLoads(decal)
            local status
            callTimeout(8, function()
                ContentProvider:PreloadAsync({ decal }, function(_, st) status = st end)
            end)
            if status == nil then return true end
            local okE, isOk = pcall(function() return status == Enum.AssetFetchStatus.Success end)
            if not okE then return true end
            return isOk
        end

        -- ไอเท็มขายเงินที่ยังไม่ได้ซื้อ Roblox มักไม่ให้โหลดไปใช้ ใช้บอกเหตุผลให้ชัด
        local function paidHint(info)
            if type(info) == "table" and (tonumber(info.PriceInRobux) or 0) > 0 and not info.IsPublicDomain then
                return " [ไอเท็มนี้ขาย " .. tostring(info.PriceInRobux)
                    .. " Robux ถ้ายังไม่ได้ซื้อ Roblox อาจไม่ให้โหลดไปใช้]"
            end
            return ""
        end

        -- วางหน้าใหม่บนหัว: สร้างแบบโปร่งใสก่อน เช็กว่ารูปโหลดได้ แล้วค่อยลบหน้าเก่า
        -- (โหลดไม่ได้ = ไม่แตะหน้าเดิม ไม่ปล่อยให้หน้าว่างเปล่า) คืน Decal ที่ใส่ หรือ nil + เหตุผล
        local function placeFace(newDecal)
            local char = Players.LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            if not head then
                newDecal:Destroy()
                return nil, "ไม่พบหัวตัวละคร"
            end
            newDecal.Name = "face"
            newDecal.Face = Enum.NormalId.Front
            newDecal.Transparency = 1
            newDecal.Parent = head
            if not decalLoads(newDecal) then
                newDecal:Destroy()
                return nil, "โหลดรูปหน้าไม่ขึ้น"
            end
            for _, d in ipairs(head:GetChildren()) do
                if d ~= newDecal and d:IsA("Decal") and d.Name:lower() == "face" then d:Destroy() end
            end
            newDecal.Transparency = 0
            -- หัว Dynamic Head จะซ่อนหน้าธรรมดา ต้องทำให้หัวแสดง Decal ได้
            pcall(function() head.Transparency = 0 end)
            return newDecal
        end

        -- สำรองสุดท้ายของหน้า: ตั้ง Texture ของ Decal ตรง ๆ ด้วยไอดี (ไม่ต้องโหลดโมเดล)
        local function applyFaceByTexture(id)
            local d = Instance.new("Decal")
            d.Texture = "rbxassetid://" .. id
            return placeFace(d)
        end

        -- ใส่หน้าด้วยมือ: เอา Decal จากโมเดลไปแปะที่หัวตรง ๆ (ใช้ได้แม้ ApplyDescription ไม่ยอมเปลี่ยนหน้า)
        local function applyFaceFromModel(model)
            local src = model and model:FindFirstChildWhichIsA("Decal", true)
            if not src then return nil, "โมเดลหน้าไม่มี Decal" end
            return placeFace(src:Clone())
        end

        -- หา "ชิ้นหัว" ในโมเดลที่โหลดมา โดยไม่พึ่งชื่อหรือ MeshId (หัว Dynamic Head โครงสร้างต่างจากหัวธรรมดา)
        local function findHeadSource(model)
            if not model then return nil end
            local best, bestScore
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("BasePart") and d.Name ~= "Handle" then
                    local score = 1
                    if d:IsA("MeshPart") then score += 2 end
                    if d.Name == "Head" then score += 10 end
                    if d:FindFirstChildWhichIsA("FaceControls") then score += 20 end
                    if d:FindFirstChildWhichIsA("WrapTarget") then score += 5 end
                    if not bestScore or score > bestScore then best, bestScore = d, score end
                end
            end
            return best
        end

        -- สรุปว่าในโมเดลที่โหลดมามีอะไรบ้าง (ไว้แจ้งเวลาใส่หัวไม่ได้ จะได้รู้สาเหตุ)
        local function describeModel(model)
            if not model then return "ไม่มีโมเดล" end
            local out = {}
            for _, d in ipairs(model:GetDescendants()) do
                out[#out + 1] = d.ClassName .. ":" .. d.Name
                if #out >= 8 then break end
            end
            if #out == 0 then return "โมเดลว่างเปล่า" end
            return table.concat(out, ", ")
        end

        -- ใส่หัวด้วยมือ: สลับ "ชิ้นหัว" ทั้งชิ้น (MeshId เขียนทับตรง ๆ ไม่ได้ฝั่งไคลเอนต์)
        -- คืนชิ้นหัวใหม่ หรือ nil + เหตุผล
        local function swapHeadPart(char, src)
            local old = char:FindFirstChild("Head")
            if not (old and src and src:IsA("BasePart")) then
                return nil, "ไม่พบหัวเดิมหรือชิ้นหัวใหม่"
            end
            local newHead = src:Clone()
            if not newHead then return nil, "คัดลอกชิ้นหัวไม่ได้" end
            newHead.Name = "Head"
            newHead.Anchored = false
            newHead.Transparency = 0
            pcall(function() newHead.CanCollide = old.CanCollide end)
            newHead.CFrame = old.CFrame

            -- ย้ายข้อต่อ (คอ) จากหัวเดิม / ย้าย Attachment เดิมมาเฉพาะอันที่หัวใหม่ไม่มี
            local motors = {}
            for _, c in ipairs(old:GetChildren()) do
                if c:IsA("Motor6D") then
                    local dup = newHead:FindFirstChild(c.Name)
                    if dup and dup:IsA("Motor6D") then dup:Destroy() end
                    c.Parent = newHead
                    motors[#motors + 1] = c
                elseif c:IsA("Attachment") and not newHead:FindFirstChild(c.Name) then
                    c.Parent = newHead
                end
            end

            newHead.Parent = char

            -- ผมหมวกที่ติดหัวเดิม: ย้ายมาติดจุดเดียวกันบนหัวใหม่ ให้ตำแหน่งพอดีกับหัวใหม่
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("Weld") and d.Part0 == old and d.Part1 and d.Part1.Name == "Handle" then
                    pcall(function()
                        local att1 = d.Part1:FindFirstChildOfClass("Attachment")
                        local att0 = att1 and newHead:FindFirstChild(att1.Name)
                        if att0 and att0:IsA("Attachment") then
                            d.C0 = att0.CFrame
                            d.C1 = att1.CFrame
                        end
                    end)
                end
            end
            -- ข้อต่อ/ตัวเชื่อมทั้งหมดที่เคยติดหัวเดิม ให้มาติดหัวใหม่ (ต้องทำหลังใส่เข้าตัวละคร ไม่งั้นข้อต่อคอหลุด)
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then
                    if d.Part0 == old then d.Part0 = newHead end
                    if d.Part1 == old then d.Part1 = newHead end
                end
            end
            -- คอ: จัดให้ตรงกับจุดต่อคอของหัวใหม่
            local neckAtt = newHead:FindFirstChild("NeckRigAttachment")
            if neckAtt and neckAtt:IsA("Attachment") then
                for _, m in ipairs(motors) do
                    if m.Name == "Neck" then pcall(function() m.C1 = neckAtt.CFrame end) end
                end
            end
            -- หัว R6 แบบ SpecialMesh ที่ไม่มี Decal: เอา Decal หน้าเดิมมาใส่ (หัวไดนามิกไม่ต้อง)
            if not src:IsA("MeshPart") and not newHead:FindFirstChildWhichIsA("Decal") then
                for _, c in ipairs(old:GetChildren()) do
                    if c:IsA("Decal") then c.Parent = newHead end
                end
            end
            old:Destroy()
            return newHead
        end

        -- ใส่หัวจากชิ้นหัวที่มีอยู่แล้ว คืนหัวใหม่ หรือ nil + เหตุผล
        local function applyHeadPart(src)
            local char = Players.LocalPlayer.Character
            if not (char and src) then return nil, "ไม่พบตัวละครหรือชิ้นหัว" end
            local newHead, why

            local head = char:FindFirstChild("Head")
            if head and src:IsA("MeshPart") and head:IsA("MeshPart") then
                -- ลองเปลี่ยนเมชตรง ๆ ก่อน (บางตัวรันเนอร์ทำได้) แล้วเช็กว่าเปลี่ยนจริง
                pcall(function() head.MeshId = src.MeshId end)
                if src.MeshId ~= "" and head.MeshId == src.MeshId then
                    newHead = head
                    pcall(function() head.TextureID = src.TextureID end)
                    pcall(function() head.Size = src.Size end)
                end
            end
            if not newHead then
                newHead, why = swapHeadPart(char, src)
            end
            if not newHead then return nil, why end

            for _, c in ipairs(src:GetChildren()) do
                if c:IsA("SurfaceAppearance") or c:IsA("FaceControls") or c:IsA("WrapTarget")
                    or c:IsA("WrapLayer") or c:IsA("Decal") then
                    if c.Parent ~= newHead and not newHead:FindFirstChild(c.Name) then
                        for _, o in ipairs(newHead:GetChildren()) do
                            if o.ClassName == c.ClassName then o:Destroy() end
                        end
                        pcall(function() c:Clone().Parent = newHead end)
                    end
                end
            end
            pcall(function() newHead.Transparency = 0 end)
            return newHead
        end

        local function applyHeadFromModel(model)
            local src = findHeadSource(model)
            if not src then return nil, "ไม่พบชิ้นหัวในโมเดลที่โหลดมา" end
            return applyHeadPart(src)
        end

        -- ให้เอนจิน Roblox ประกอบหัวจากไอดีให้เอง (ไม่ต้องพึ่งโครงสร้างโมเดลที่โหลดมา) คืนชิ้นหัว + ตัวจำลอง
        local function headFromEngine(id)
            local hum = getHumanoid()
            local rigType = (hum and hum.RigType) or Enum.HumanoidRigType.R15
            local ok, rig = callTimeout(20, function()
                local d = Instance.new("HumanoidDescription")
                d.Head = id
                return Players:CreateHumanoidModelFromDescription(d, rigType)
            end)
            if ok and typeof(rig) == "Instance" then
                local h = rig:FindFirstChild("Head")
                if h and h:IsA("BasePart") then return h, rig end
                pcall(function() rig:Destroy() end)
                return nil, "สร้างตัวจำลองแล้วไม่มีหัว"
            end
            return nil, tostring(rig)
        end

        -- MoodAnimation (ท่าสีหน้าที่มากับบันเดิลหัว) ใส่ฝั่งเราไม่ได้และไม่จำเป็นต่อรูปหัว จึงข้าม
        local SKIP_MOOD = "ท่าสีหน้า (MoodAnimation) ข้ามไป"

        -- ทางสำรองเมื่อดึงข้อมูลไอเท็มไม่ได้ (404): ลองยัดไอดีเป็น Head / Face ผ่าน ApplyDescription แล้วเช็กผล
        local function blindApply(id)
            local hum = getHumanoid()
            if not hum then return false end
            for _, prop in ipairs({ "Head", "Face" }) do
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    local before = desc[prop]
                    desc[prop] = id
                    callTimeout(12, function() hum:ApplyDescription(desc) end)
                    local okV, applied = pcall(function() return hum:GetAppliedDescription()[prop] end)
                    if okV and applied == id then return true, prop end
                    -- ไม่ติด: คืนค่าเดิม
                    pcall(function()
                        local d2 = hum:GetAppliedDescription()
                        d2[prop] = before
                        hum:ApplyDescription(d2)
                    end)
                end
            end
            return false
        end

        -- ใส่ไอเท็ม 1 ชิ้น คืนค่า true หรือ false + เหตุผล
        local function wearAsset(id, depth)
            depth = depth or 0
            local hum = getHumanoid()
            if not hum then return false, "ไม่พบตัวละคร" end

            -- ใส่ทุกชิ้นในบันเดิล (หัว/หน้า/แขนขา/แอ็กเซสซอรี่) + ชุดสำเร็จรูป (UserOutfit) ถ้ามี
            local function wearBundleItems(details)
                local anyOk, reasons = false, {}
                -- 1) ชุดสำเร็จรูปของบันเดิล (ถ้ามี)
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "UserOutfit" then
                        local okO, d = pcall(function()
                            return Players:GetHumanoidDescriptionFromOutfitId(item.Id)
                        end)
                        if okO and d and pcall(function() hum:ApplyDescription(d) end) then
                            anyOk = true
                        end
                    end
                end
                -- 2) ไอเท็มทีละชิ้น (บันเดิลหัว/หน้ามักเป็นชนิดนี้)
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "Asset" and tonumber(item.Id) then
                        local g, why = wearAsset(tonumber(item.Id), depth + 1)
                        if g then
                            anyOk = true
                        elseif why ~= SKIP_MOOD then
                            table.insert(reasons, tostring(item.Id) .. ": " .. tostring(why))
                        end
                        task.wait(0.2)
                    end
                end
                if anyOk then return true, nil, "body" end
                return false, "ใส่บันเดิลไม่ได้ (" .. table.concat(reasons, " | ") .. ")"
            end

            local okInfo, info = callTimeout(6, function()
                return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
            end)
            local typeId = okInfo and type(info) == "table" and info.AssetTypeId or nil
            if not typeId then
                -- ไอดีนี้ไม่ใช่ไอเท็มเดี่ยว: ลองเป็นบันเดิลก่อน (เร็วกว่าและไม่ลองมั่ว)
                if depth < 2 then
                    local okB0, details0 = callTimeout(8, function()
                        return AssetService:GetBundleDetailsAsync(id)
                    end)
                    if okB0 and type(details0) == "table" and details0.Items then
                        return wearBundleItems(details0)
                    end
                end
                dbg("ดึงประเภทไอเท็ม " .. id .. " ไม่ได้ (" .. tostring(info) .. ") จะลองเดาจากโมเดล")
            end
            if typeId == 78 then return false, SKIP_MOOD end

            -- ส่วนร่างกาย / เสื้อ / กางเกง / หน้า
            local prop = typeId and BODY_PROPS[typeId]
            if prop then
                local d0 = (typeId == 18) and findFaceDecal() or nil
                local faceBefore = d0 and d0.Texture or ""
                local descOk, descVerified, applyErr = false, false, nil
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    desc[prop] = id
                    descOk, applyErr = callTimeout(12, function() hum:ApplyDescription(desc) end)
                    -- เช็กว่าเกมรับค่าจริงไหม
                    pcall(function()
                        descVerified = hum:GetAppliedDescription()[prop] == id
                    end)
                end
                -- หน้า: ถ้า ApplyDescription เปลี่ยนหน้าให้จริง (รูปหน้าบนหัวเปลี่ยน) ใช้เลย
                -- ถ้าไม่เปลี่ยน แปะ Decal เองทีละวิธี และเช็กว่ารูปโหลดขึ้นจริง ไม่รายงานว่าสำเร็จมั่ว
                if typeId == 18 then
                    local d2 = findFaceDecal()
                    if d2 and d2.Texture ~= "" and d2.Texture ~= faceBefore then
                        return true, d2, "body"
                    end
                    local m = loadModel(id)
                    local deco, why1 = nil, nil
                    if m then deco, why1 = applyFaceFromModel(m) end
                    if m then pcall(function() m:Destroy() end) end
                    if deco then return true, deco, "body" end
                    local deco2, why2 = applyFaceByTexture(id)
                    if deco2 then return true, deco2, "body" end
                    return false, "ใส่หน้าไม่ได้ (เกมรับค่า=" .. tostring(descVerified)
                        .. ", โหลดโมเดล=" .. tostring(m ~= nil)
                        .. ", " .. tostring(why1 or why2 or "ไม่ทราบสาเหตุ") .. ")" .. paidHint(info)
                end
                -- หัว: ApplyDescription ผ่านแต่เกมมักไม่เปลี่ยนให้จริง จึงใส่ทับด้วยมืออีกที
                --   วิธี 1 = หาชิ้นหัวในโมเดลที่โหลดมา, วิธี 2 = ให้เอนจินประกอบหัวให้จากไอดี
                if prop == "Head" then
                    local m = loadModel(id)
                    local newHead, why1 = nil, nil
                    if m then newHead, why1 = applyHeadFromModel(m) end
                    local seen = describeModel(m)
                    if m then pcall(function() m:Destroy() end) end
                    local why2
                    if not newHead then
                        local src, rig = headFromEngine(id)
                        if src then
                            newHead, why2 = applyHeadPart(src)
                            pcall(function() rig:Destroy() end)
                        else
                            why2 = rig
                        end
                    end
                    if newHead then return true, newHead, "body" end
                    if descVerified then return true, nil, "body" end
                    return false, "ใส่หัวไม่ได้ (type=" .. tostring(typeId) .. ", apply=" .. tostring(descOk)
                        .. (descOk and "" or (" [" .. tostring(applyErr) .. "]"))
                        .. ", เกมรับค่า=" .. tostring(descVerified) .. ", โหลดโมเดล=" .. tostring(m ~= nil)
                        .. ", ในโมเดล=[" .. seen .. "], เหตุ1=" .. tostring(why1)
                        .. ", เหตุ2=" .. tostring(why2) .. ")"
                end
                if descOk then return true, nil, "body" end
                local cls = CLASSIC[typeId]
                if cls then
                    local m = loadModel(id)
                    local item = m and m:FindFirstChildWhichIsA(cls, true)
                    local char = Players.LocalPlayer.Character
                    if item and char then
                        for _, old in ipairs(char:GetChildren()) do
                            if old:IsA(cls) then old:Destroy() end
                        end
                        item.Parent = char
                        pcall(function() m:Destroy() end)
                        return true, item
                    end
                    if m then pcall(function() m:Destroy() end) end
                end
                return false, "ประเภท " .. tostring(typeId) .. " เกมไม่ให้เปลี่ยน"
            end

            -- แอ็กเซสซอรี่ / เสื้อผ้าเลเยอร์
            local model = loadModel(id)
            if not typeId and not model then
                local okB2, whichProp = blindApply(id)
                if okB2 then return true, nil, "body" end
            end
            local acc = model and model:FindFirstChildWhichIsA("Accessory", true)
            if acc then
                acc.Parent = nil
                local char = Players.LocalPlayer.Character
                local okAdd = pcall(function() hum:AddAccessory(acc) end)
                pcall(function() model:Destroy() end)
                if not okAdd then
                    pcall(function() acc.Parent = char end)
                end
                -- เช็กว่าติดตัวจริงไหม ถ้าไม่ติด (ไม่มี weld) ให้ติดเองด้วยมือ
                task.wait(0.15)
                local handle = acc:FindFirstChild("Handle")
                if not (char and acc:IsDescendantOf(char) and handle) then
                    return false, "ไอเท็มหลุดออกจากตัว (เกมลบทิ้ง)"
                end
                local welded = handle:FindFirstChildWhichIsA("Weld", true)
                    or handle:FindFirstChildWhichIsA("WeldConstraint", true)
                if not welded then
                    local att = handle:FindFirstChildOfClass("Attachment")
                    local target
                    if att then
                        for _, d in ipairs(char:GetDescendants()) do
                            if d:IsA("Attachment") and d.Name == att.Name and d.Parent ~= handle then
                                target = d
                                break
                            end
                        end
                    end
                    if att and target then
                        pcall(function()
                            handle.Anchored = false
                            local w = Instance.new("Weld")
                            w.Name = "AccessoryWeld"
                            w.Part0 = target.Parent
                            w.Part1 = handle
                            w.C0 = target.CFrame
                            w.C1 = att.CFrame
                            w.Parent = handle
                        end)
                    else
                        return false, "ไม่มีจุดติดบนตัว (อาจเป็นเสื้อผ้าเลเยอร์ที่ตัวละครนี้ไม่รองรับ)"
                    end
                end
                pcall(function() handle.Transparency = 0 end)
                return true, acc
            end
            -- ถ้า GetProductInfo พลาดแต่โมเดลเป็น Decal (หน้า) ให้ใส่เป็นหน้า
            if model and model:FindFirstChildWhichIsA("Decal", true) then
                local deco = applyFaceFromModel(model)
                if deco then
                    pcall(function() model:Destroy() end)
                    return true, deco, "body"
                end
            end
            -- ถ้า GetProductInfo พลาดแต่โมเดลมีหัว (MeshPart ชื่อ Head) ให้ใส่เป็นหัว
            if model and model:FindFirstChild("Head", true) and findHeadSource(model) then
                local nh = applyHeadFromModel(model)
                if nh then
                    pcall(function() model:Destroy() end)
                    return true, nh, "body"
                end
            end
            if model then pcall(function() model:Destroy() end) end

            -- ลองเป็นบันเดิล: ใส่ทุกชิ้นข้างใน (หัว/หน้า/แขนขา/แอ็กเซสซอรี่) ไม่ใช่แค่ UserOutfit
            local okB, details = callTimeout(8, function() return AssetService:GetBundleDetailsAsync(id) end)
            if okB and type(details) == "table" and depth < 2 then
                return wearBundleItems(details)
            end
            if not typeId then
                local deco = applyFaceByTexture(id)
                if deco then
                    dbg("ไม่พบข้อมูลไอเท็ม ลองตั้งเป็นรูปหน้าตรง ๆ แล้ว (ถ้าไม่เห็นหน้า แปลว่าไอดีนี้ไม่ใช่ไอดีไอเท็มหน้า/หัว)")
                    return true, deco, "body"
                end
            end
            return false, "ไม่พบไอดีนี้ / โหลดโมเดลไม่ได้ (type=" .. tostring(typeId) .. ", โหลดโมเดล=" .. tostring(model ~= nil) .. ")" .. paidHint(info)
        end

        -- จำชุดที่ใส่สำเร็จไว้ เพื่อใส่ซ้ำเมื่อตาย/เกิดใหม่/ของหลุด
        local wornIds, wornObjs, wornKind = {}, {}, {}
        local keepOn = true

        local function remember(id, obj, kind)
            if not table.find(wornIds, id) then table.insert(wornIds, id) end
            wornObjs[id] = obj
            wornKind[id] = kind
        end

        local function wearAll(textOverride)
            if busy then return end
            local ids = {}
            local source = type(textOverride) == "string" and textOverride or idText
            for num in tostring(source):gmatch("%d+") do
                table.insert(ids, tonumber(num))
            end
            if #ids == 0 then
                outfitNotify("กรุณาใส่ไอดีก่อน")
                return
            end
            busy = true
            local okCount, fails = 0, {}
            local okRun, errRun = pcall(function()
                for _, id in ipairs(ids) do
                    local good, why, kind = wearAsset(id)
                    if good then
                        okCount += 1
                        remember(id, typeof(why) == "Instance" and why or nil, kind)
                    else
                        table.insert(fails, id .. " (" .. tostring(why) .. ")")
                    end
                    task.wait(0.2)
                end
            end)
            busy = false
            if not okRun then
                table.insert(fails, "error: " .. tostring(errRun))
            end
            if #fails == 0 then
                dbg("ใส่แล้ว " .. okCount .. " ชิ้น")
            else
                dbg("ใส่ได้ " .. okCount .. " ชิ้น ไม่ได้: " .. table.concat(fails, ", "))
            end
        end

        -- ใส่ชุดที่จำไว้กลับมา
        --   onlyMissing = false : ใส่ใหม่ทั้งหมด (ใช้ตอนเกิดใหม่)
        --   onlyMissing = true  : ใส่เฉพาะชิ้นที่หลุดออกจากตัว
        local restoring = false
        local function restoreWorn(onlyMissing)
            if restoring or busy or not keepOn or #wornIds == 0 then return nil end
            local char = Players.LocalPlayer.Character
            local hum = getHumanoid()
            if not char or not hum or hum.Health <= 0 then return nil end
            local okN, tryN = 0, 0
            restoring = true
            pcall(function()
            -- ส่วนร่างกาย/บันเดิลต้องมาก่อน ไม่งั้น ApplyDescription จะล้างแอ็กเซสซอรี่ที่เพิ่มไว้
            for pass = 1, 2 do
                for _, id in ipairs(wornIds) do
                    local isBody = wornKind[id] == "body"
                    if (pass == 1) == isBody then
                        local obj = wornObjs[id]
                        local missing = (not obj) or (not obj.Parent) or (not obj:IsDescendantOf(char))
                        if (not onlyMissing and true) or (onlyMissing and obj ~= nil and missing) then
                            tryN += 1
                            local good, ret = wearAsset(id)
                            if good then
                                okN += 1
                                wornObjs[id] = typeof(ret) == "Instance" and ret or nil
                            end
                            task.wait(0.15)
                        end
                    end
                end
            end
            end)
            restoring = false
            return okN, tryN
        end

        -- เกิดใหม่หลังตาย: รอเกมโหลดหน้าตาตัวละครเสร็จ แล้วใส่ชุดกลับให้ + เช็กซ้ำหลายรอบ
        Players.LocalPlayer.CharacterAdded:Connect(function(char)
            if not keepOn or #wornIds == 0 then return end
            task.spawn(function()
                local lp = Players.LocalPlayer
                char:WaitForChild("Humanoid", 10)
                char:WaitForChild("HumanoidRootPart", 10)
                local loaded = false
                local conn = lp.CharacterAppearanceLoaded:Connect(function() loaded = true end)
                local waited = 0
                while not loaded and waited < 3 do
                    task.wait(0.2)
                    waited += 0.2
                end
                conn:Disconnect()
                task.wait(0.3)
                if lp.Character ~= char then return end
                local okN, tryN = restoreWorn(false)
                if okN then
                    outfitNotify("ใส่ชุดกลับแล้ว " .. okN .. "/" .. tryN .. " ชิ้น")
                else
                    outfitNotify("ใส่ชุดกลับไม่ได้ (ระบบกำลังทำงานอยู่ หรือตัวละครยังไม่พร้อม)")
                end
                -- เผื่อเกมใส่ชุดทับ/ลบของทีหลัง ลองเช็กของที่หายอีก 3 รอบ
                for _, delay in ipairs({ 1.5, 2, 3 }) do
                    task.wait(delay)
                    if lp.Character ~= char then return end
                    restoreWorn(true)
                end
            end)
        end)

        -- ตัวเฝ้า: ถ้าของหลุดจากตัวระหว่างเล่น ใส่กลับให้ทุก 2 วินาที
        task.spawn(function()
            while true do
                task.wait(2)
                pcall(restoreWorn, true)
            end
        end)

        OutfitTab:Section({ Title = "ใส่ไอเท็มด้วยไอดี" })

        OutfitTab:Input({
            Title = "ไอดี",
            Desc = "ใส่ไอดีแล้วกด Enter ใส่ทันที (หลายไอดีคั่นด้วยเว้นวรรค)",
            Placeholder = "ID",
            Callback = function(text)
                text = tostring(text or "")
                if text == idText then return end   -- กันใส่ซ้ำเมื่อข้อความไม่เปลี่ยน
                idText = text
                if idText:find("%d") then
                    task.spawn(wearAll)
                end
            end,
        })

        OutfitTab:Button({
            Title = "ใส่เลย",
            Desc = "ใส่ไอดีที่กรอกไว้อีกครั้ง",
            Callback = function()
                task.spawn(wearAll)
            end,
        })

        OutfitTab:Section({ Title = "กันชุดหาย" })

        OutfitTab:Toggle({
            Title = "ใส่ชุดซ้ำอัตโนมัติ",
            Desc = "ตายหรือเกิดใหม่แล้วใส่ชุดกลับให้ และใส่ใหม่ถ้าของหลุดจากตัว",
            Default = true,
            Callback = function(state)
                keepOn = state
            end,
        })

        OutfitTab:Toggle({
            Title = "แสดงเหตุผลที่ใส่ไม่ได้",
            Desc = "ขึ้นข้อความแจ้งผลหลังใส่ (ปิดได้ถ้าไม่ต้องการ)",
            Default = true,
            Callback = function(state)
                debugOn = state
            end,
        })

        OutfitTab:Button({
            Title = "ล้างชุดที่จำไว้",
            Desc = "ลืมชุดที่ใส่ไว้ จะไม่ใส่ซ้ำให้อีก (ของที่ติดตัวอยู่ไม่ถูกถอด)",
            Callback = function()
                wornIds, wornObjs, wornKind = {}, {}, {}
                outfitNotify("ล้างชุดที่จำไว้แล้ว")
            end,
        })

        --------------------------------------------------
        -- ระบบบันทึกชุด: ตั้งชื่อ + เก็บไอดีไว้ในไฟล์ DRAGON_outfits.json
        --------------------------------------------------
        local HttpService = game:GetService("HttpService")
        local SAVE_FILE = "DRAGON_outfits.json"
        local savedOutfits = {}     -- [ชื่อ] = "ไอดี ไอดี ไอดี"
        local nameText = ""
        local selectedName = nil

        pcall(function()
            if isfile and isfile(SAVE_FILE) then
                local data = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(data) == "table" then savedOutfits = data end
            end
        end)

        local function persistOutfits()
            local ok = pcall(function()
                writefile(SAVE_FILE, HttpService:JSONEncode(savedOutfits))
            end)
            return ok
        end

        local function outfitNames()
            local names = {}
            for name in pairs(savedOutfits) do table.insert(names, name) end
            table.sort(names)
            return names
        end

        local EMPTY_LABEL = "(ยังไม่มีชุดที่บันทึก)"
        local function dropdownValues()
            local names = outfitNames()
            if #names == 0 then names = { EMPTY_LABEL } end
            return names
        end

        OutfitTab:Section({ Title = "บันทึกชุด" })

        OutfitTab:Input({
            Title = "ชื่อชุด",
            Desc = "ตั้งชื่อให้ชุดที่จะบันทึก (ชื่อซ้ำจะทับของเดิม)",
            Placeholder = "เช่น เจ้าหญิงไดโน",
            Callback = function(text)
                nameText = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            end,
        })

        local savedDropdown

        local function refreshDropdown(selectName)
            local values = dropdownValues()
            selectedName = selectName or values[1]
            if selectedName == EMPTY_LABEL then selectedName = nil end
            pcall(function() savedDropdown:Refresh(values) end)
            pcall(function() savedDropdown:Select(selectedName or values[1]) end)
        end

        OutfitTab:Button({
            Title = "บันทึกชุด",
            Desc = "เก็บไอดีที่กรอกไว้ในช่อง \"ไอดี\" ด้านบน ไว้ใต้ชื่อนี้",
            Callback = function()
                local ids = {}
                for num in tostring(idText):gmatch("%d+") do table.insert(ids, num) end
                if #ids == 0 then
                    outfitNotify("ยังไม่มีไอดีให้บันทึก ใส่ไอดีในช่อง ไอดี ก่อน")
                    return
                end
                local name = nameText
                if name == "" then
                    local n = #outfitNames() + 1
                    name = "ชุด " .. n
                    while savedOutfits[name] do n += 1; name = "ชุด " .. n end
                end
                local existed = savedOutfits[name] ~= nil
                savedOutfits[name] = table.concat(ids, " ")
                local okSave = persistOutfits()
                refreshDropdown(name)
                outfitNotify((existed and "อัปเดตชุด " or "บันทึกชุด ") .. name
                    .. " (" .. #ids .. " ไอดี)"
                    .. (okSave and "" or " | เก็บในไฟล์ไม่ได้ จะหายเมื่อปิดสคริปต์"))
            end,
        })

        OutfitTab:Section({ Title = "ชุดที่บันทึกไว้" })

        local initial = dropdownValues()
        selectedName = (initial[1] ~= EMPTY_LABEL) and initial[1] or nil
        savedDropdown = OutfitTab:Dropdown({
            Title = "เลือกชุด",
            Desc = "เลือกชุดที่เคยบันทึกไว้",
            Values = initial,
            Value = initial[1],
            Callback = function(option)
                if type(option) == "table" then option = option.Title or option[1] end
                if option == EMPTY_LABEL then option = nil end
                selectedName = option
            end,
        })

        OutfitTab:Button({
            Title = "ใส่ชุดที่เลือก",
            Desc = "ใส่ไอดีทั้งหมดของชุดที่เลือกไว้",
            Callback = function()
                local ids = selectedName and savedOutfits[selectedName]
                if not ids then
                    outfitNotify("ยังไม่ได้เลือกชุด")
                    return
                end
                task.spawn(wearAll, ids)
            end,
        })

        OutfitTab:Button({
            Title = "ลบชุดที่เลือก",
            Desc = "ลบชุดที่เลือกออกจากรายการที่บันทึกไว้",
            Callback = function()
                if not (selectedName and savedOutfits[selectedName]) then
                    outfitNotify("ยังไม่ได้เลือกชุด")
                    return
                end
                local gone = selectedName
                savedOutfits[gone] = nil
                persistOutfits()
                refreshDropdown(nil)
                outfitNotify("ลบชุด " .. gone .. " แล้ว")
            end,
        })

        --------------------------------------------------
        -- หัวหาย (ซ่อนเฉพาะหัวเท่านั้น)
        --  - ซ่อนแค่ชิ้น Head (รวมหน้าที่แปะอยู่บนหัว) เฉพาะในเครื่องเรา
        --  - ไม่แตะส่วนอื่นเลย: ลำตัว แขน ขา คอ ผม หมวก แอ็กเซสซอรี่ ยังอยู่ครบ
        --  - ตั้งซ้ำทุกเฟรมกันเกมรีเซ็ตกลับ และเกิดใหม่/เปลี่ยนชุดแล้วหัวใหม่ก็ถูกซ่อนต่อเอง
        --  - ปิดสวิตช์แล้วหัวกลับมาเหมือนเดิม
        --  - เห็นเฉพาะในเครื่องเรา คนอื่นยังเห็นหัวปกติ
        --------------------------------------------------
        local RunService = game:GetService("RunService")

        local headHideEnabled = false
        local headHideConn
        local hiddenHead   -- ชิ้นหัวที่ถูกซ่อนอยู่ตอนนี้

        local function restoreHead()
            if hiddenHead and hiddenHead.Parent then
                pcall(function() hiddenHead.LocalTransparencyModifier = 0 end)
            end
            hiddenHead = nil
        end

        local function startHeadHide()
            if headHideConn then return end
            headHideConn = RunService.RenderStepped:Connect(function()
                if not headHideEnabled then return end
                local char = Players.LocalPlayer.Character
                local head = char and char:FindFirstChild("Head")
                if not (head and head:IsA("BasePart")) then return end

                -- หัวถูกเปลี่ยนชิ้น (เกิดใหม่ / ใส่หัวใหม่) -> คืนชิ้นเก่า แล้วซ่อนชิ้นใหม่
                if hiddenHead ~= head then
                    restoreHead()
                    hiddenHead = head
                end
                if head.LocalTransparencyModifier ~= 1 then
                    head.LocalTransparencyModifier = 1
                end
            end)
        end

        local function stopHeadHide()
            if headHideConn then
                headHideConn:Disconnect()
                headHideConn = nil
            end
            restoreHead()
        end

        OutfitTab:Section({ Title = "ปรับแต่งร่างกาย" })

        OutfitTab:Toggle({
            Title = "หัวหาย",
            Desc = "ซ่อนเฉพาะหัว ส่วนอื่นอยู่ครบ (เห็นเฉพาะในเครื่องเรา)",
            Default = false,
            Callback = function(state)
                headHideEnabled = state
                if state then
                    startHeadHide()
                else
                    stopHeadHide()
                end
            end,
        })
    end


--------------------------------------------------


--------------------------------------------------
-- MOBILE INPUT FIX (TextBox / touch focus)
-- ให้ช่องกรอกข้อความรับการแตะโดยตรง และรองรับช่องที่ถูกสร้างภายหลัง
--------------------------------------------------
do
    local holder = Window and Window.Holder
    if holder then
        local hookedTextBoxes = {}

        local function enableTextBox(obj)
            if not obj:IsA("TextBox") or hookedTextBoxes[obj] then return end
            hookedTextBoxes[obj] = true
            obj.Active = true
            obj.Selectable = true
            obj.TextEditable = true

            obj.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch then
                    task.defer(function()
                        if obj.Parent and obj.Visible and obj.TextEditable then
                            pcall(function() obj:CaptureFocus() end)
                        end
                    end)
                end
            end)
        end

        for _, obj in ipairs(holder:GetDescendants()) do
            enableTextBox(obj)
        end
        holder.DescendantAdded:Connect(enableTextBox)
    end
end
