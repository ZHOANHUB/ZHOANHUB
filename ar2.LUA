local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local WS = workspace
local LP = Players.LocalPlayer
local PG = LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui", 5)
if getgenv().ZhoanHubKill then pcall(getgenv().ZhoanHubKill) end
for _, obj in ipairs(PG:GetChildren()) do if obj.Name == "ZHOAN_Hub" then obj:Destroy() end end
local St = {conns={},draws={},cleanups={},esp={},skel={},corpseEsp={},vehEsp={},mapMarkers={Players={},Vehicles={}},cache={},lastDragBin=nil}
local function addDraw(d) table.insert(St.draws,d); return d end
local function conn(s,f) local c=s:Connect(f); table.insert(St.conns,c); return c end
local function onClean(f) table.insert(St.cleanups,f) end
local WB_LOG = {}
local AR2_VERSION = "v2.7-gapfix"
local function wbLog(fmt, ...)
    local s = string.format(fmt, ...)
    local line = string.format("[%s] %s", os.date("%H:%M:%S"), s)
    WB_LOG[#WB_LOG+1] = line
    if #WB_LOG > 400 then table.remove(WB_LOG, 1) end
    print("[WB] "..s)
end
local FIXED_PRED_STRENGTH = 0.8
local FIXED_BULLET_SPEED  = 2000
local FIXED_AIM_SMOOTH    = 100
local FOV_EPSILON         = 2
local CFG = {
    espEnabled=true,espBox=true,espName=true,espDist=true,espWeapon=true,
    espRainbow=false,espTracer=false,espTracerThickness=1,espTracerPos="Bottom",espMaxDist=2500,
    espTeamCheck=true,espBoxThick=1,
    espEnemyColor=Color3.fromRGB(255,60,60),espTeamColor=Color3.fromRGB(60,255,60),espTracerColor=Color3.fromRGB(255,255,255),
    skelEnabled=false,skelColor=Color3.fromRGB(255,255,255),skelThick=1,skelTeamColor=false,
    corpseEsp=false,corpseColor=Color3.fromRGB(255,180,0),
    corpseMaxDist=1500,corpseShowName=true,corpseShowDist=true,
    aimEnabled=false,aimKey="E",aimFOV=140,aimSmooth=FIXED_AIM_SMOOTH,aimTarget="UpperTorso",
    aimWallCheck=false,aimTeamCheck=true,aimMode="Hold",aimPriority="FOV",
    aimShowFOV=true,aimPrediction=false,aimPredStrength=FIXED_PRED_STRENGTH,aimBulletSpeed=FIXED_BULLET_SPEED,aimFOVColor=Color3.fromRGB(255,53,53),
    silentEnabled=true,silentMode="Always",silentKey="F",
    silentFOV=350,silentTarget="Head",silentPriority="FOV",
    silentHitChance=100,silentTeamCheck=true,silentWallCheck=false,
    silentTargetZombies=false,silentMaxDistance=1000,silentMaxAngle=360,
    silentPrediction=true,silentShowFOV=true,silentFOVColor=Color3.fromRGB(255,0,0),
    silentNoSpread=false,silentPredStrength=1,
    wbEnabled=true,wbOffset=0.5,wbMaxDist=2000,wbMinDist=4,wbMinGap=0.5,wbMaxShift=500,wbDebug=true,
    chamsEnabled=true,chamsEnemyColor=Color3.fromRGB(255,0,0),chamsTeamColor=Color3.fromRGB(0,255,0),chamsFillTrans=0.5,
    dashHotkey="G",dashDistance=35,dashAirHeight=0,
    mjEnabled=false,mjJumps=2,
    tbEnabled=false,tbMaxDist=150,tbRequireLock=true,tbRaycast=true,
    mapEnabled=false,mapPlayers=false,mapVehicles=false,
    mapPlayerDist=2000,mapVehDist=2000,
    mapShowNames=true,mapShowWeapons=true,mapShowVehNames=true,
    mapPlayerColor=Color3.fromRGB(255,0,0),mapVehColor=Color3.fromRGB(0,200,255),
    vehEsp=false,vehDist=2000,vehName=true,
    fullbright=false,noFog=false,
}
local function wbExportLog()
    local hdr = string.format(
        "AR2 WALLBANG LOG %s | on=%s off=%.2f gap=%.2f maxDist=%.0f shiftCap=%.0f | silent=%s | righe=%d\n%s\n",
        AR2_VERSION, tostring(CFG.wbEnabled), CFG.wbOffset or 0, CFG.wbMinGap or 0, CFG.wbMaxDist or 0,
        CFG.wbMaxShift or 0, tostring(CFG.silentEnabled), #WB_LOG,
        string.rep("-", 70))
    local txt = hdr .. table.concat(WB_LOG, "\n")
    local copied = false
    if type(setclipboard) == "function" then copied = pcall(setclipboard, txt) end
    if type(writefile) == "function" then pcall(writefile, "AR2_wallbang_log.txt", txt) end
    return txt, copied
end
local CONFIG_FOLDER = "ZHOANHUB"
local CONFIG_FILE = CONFIG_FOLDER .. "/AR2_Config.json"
local function encodeValue(v) if typeof(v) == "Color3" then return {__type="Color3",R=v.R,G=v.G,B=v.B} end return v end
local function decodeValue(v) if type(v) == "table" and v.__type == "Color3" then return Color3.new(math.clamp(tonumber(v.R) or 0,0,1),math.clamp(tonumber(v.G) or 0,0,1),math.clamp(tonumber(v.B) or 0,0,1)) end return v end
local function saveConfig()
    if not (writefile and makefolder and isfolder) then return false end
    if not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end
    local data = {}
    for k,v in pairs(CFG) do if type(v)=="boolean" or type(v)=="number" or type(v)=="string" or typeof(v)=="Color3" then data[k] = encodeValue(v) end end
    return pcall(function() writefile(CONFIG_FILE, HttpService:JSONEncode(data)) end)
end
local function loadConfig()
    if not (readfile and isfile and isfile(CONFIG_FILE)) then return false end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
    if not ok or type(data) ~= "table" then return false end
    for k,v in pairs(data) do if CFG[k] ~= nil then local d = decodeValue(v); if typeof(CFG[k]) == typeof(d) then CFG[k] = d end end end
    return true
end
loadConfig()
-- MIGRAZIONE: i config salvati prima avevano wallbang OFF e cap shift 3 (= non funzionava).
CFG.wbEnabled = true
if (tonumber(CFG.wbMaxShift) or 0) < 100 then CFG.wbMaxShift = 500 end
if (tonumber(CFG.wbMaxDist) or 0) < 1000 then CFG.wbMaxDist = 2000 end
CFG.wbDebug = true
-- offset e gap devono stare piccoli: con 6+3 servono 9 stud dal muro e il 90% dei colpi viene annullato.
if (tonumber(CFG.wbOffset) or 0) > 1.5 then CFG.wbOffset = 0.5 end
if (tonumber(CFG.wbMinGap) or 0) > 0.75 then CFG.wbMinGap = 0.5 end
task.spawn(function() while task.wait(2) do pcall(saveConfig) end end)
local squadSet = {}
local function refreshSquadSet()
    local set = {}
    local plGui = LP:FindFirstChild("PlayerGui")
    local pl = plGui and plGui:FindFirstChild("PlayerList")
    local main = pl and pl:FindFirstChild("MainList")
    local sl = main and main:FindFirstChild("SquadList")
    local sf = sl and (sl:FindFirstChild("ScrollingFrame") or sl)
    if sf then for _, c in ipairs(sf:GetChildren()) do if c:IsA("GuiObject") and c.Name:sub(1,1) ~= "_" then for _, lbl in ipairs(c:GetDescendants()) do if lbl:IsA("TextLabel") and lbl.Name == "NameLabel" and lbl.Text ~= "" then set[lbl.Text] = true; break end end end end end
    squadSet = set
end
local function isSameTeam(p) if p == LP then return true end return squadSet[p.Name] == true or squadSet[p.DisplayName] == true end
local function isVisible(part)
    if not part then return false end
    local cam = WS.CurrentCamera; if not cam then return false end
    local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {LP.Character}
    local r = WS:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, rp)
    return (not r) or r.Instance:IsDescendantOf(part.Parent)
end
local function rainbow(t) return Color3.fromHSV((t*0.3)%1,1,1) end
local function resolveInput(name)
    if name=="RightMouse" then return nil, Enum.UserInputType.MouseButton2 end
    if name=="LeftMouse" then return nil, Enum.UserInputType.MouseButton1 end
    if name=="MiddleMouse" then return nil, Enum.UserInputType.MouseButton3 end
    local ok1, kc = pcall(function() return Enum.KeyCode[name] end); if ok1 and kc then return kc, nil end
    local ok2, ut = pcall(function() return Enum.UserInputType[name] end); if ok2 and ut then return nil, ut end
    return nil, nil
end
local function inputToString(input)
    if input.UserInputType == Enum.UserInputType.Keyboard then return input.KeyCode.Name end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then return "LeftMouse" end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then return "RightMouse" end
    if input.UserInputType == Enum.UserInputType.MouseButton3 then return "MiddleMouse" end
    return nil
end
local function cacheChar(p)
    if not p or not p.Character then return end
    local ch = p.Character
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    if hum and hrp then St.cache[p] = {ch=ch,hum=hum,hrp=hrp} end
end
local function hookPlayer(p) if p.Character then cacheChar(p) end; conn(p.CharacterAdded, function() task.wait(0.3); cacheChar(p) end) end
for _,p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
conn(Players.PlayerAdded, hookPlayer)
conn(Players.PlayerRemoving, function(p)
    St.cache[p] = nil
    local e = St.esp[p]; if e then for _,d in pairs(e) do pcall(function() d:Remove() end) end; St.esp[p]=nil end
    local s = St.skel[p]; if s then for _,d in ipairs(s.lines) do pcall(function() d:Remove() end) end; St.skel[p]=nil end
end)
local function makeESP(p)
    local e = {}
    e.box = addDraw(Drawing.new("Square")); e.box.Thickness=1; e.box.Filled=false; e.box.Visible=false
    e.name = addDraw(Drawing.new("Text")); e.name.Size=14; e.name.Center=true; e.name.Outline=true; e.name.Visible=false
    e.dist = addDraw(Drawing.new("Text")); e.dist.Size=12; e.dist.Center=true; e.dist.Outline=true; e.dist.Visible=false
    e.weap = addDraw(Drawing.new("Text")); e.weap.Size=12; e.weap.Center=true; e.weap.Outline=true; e.weap.Visible=false
    e.tracer = addDraw(Drawing.new("Line")); e.tracer.Thickness=1; e.tracer.Visible=false
    St.esp[p]=e; return e
end
local function hideESP(e) e.box.Visible=false; e.name.Visible=false; e.dist.Visible=false; e.weap.Visible=false; e.tracer.Visible=false end
local SKEL_R15 = {{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
local SKEL_R6 = {{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}
local function detectRigType(ch)
    if not ch then return nil end
    if ch:FindFirstChild("UpperTorso") and ch:FindFirstChild("LowerTorso") then return "R15" end
    if ch:FindFirstChild("Torso") and ch:FindFirstChild("Head") then return "R6" end
    return nil
end
local function buildSkeleton(rigType)
    local pairs_ = (rigType == "R15") and SKEL_R15 or SKEL_R6
    local lines = {}
    for i = 1, #pairs_ do local l = addDraw(Drawing.new("Line")); l.Thickness = 1; l.Visible = false; lines[i] = l end
    return {rigType = rigType, pairs = pairs_, lines = lines}
end
local function updateSkeleton()
    if not CFG.skelEnabled then for _, s in pairs(St.skel) do for _, l in ipairs(s.lines) do l.Visible = false end end return end
    local cam = WS.CurrentCamera; if not cam then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local c = St.cache[p]
            if c and c.hum.Health > 0 and c.ch then
                local skel = St.skel[p]; local rt = detectRigType(c.ch)
                if not rt then if skel then for _, l in ipairs(skel.lines) do l.Visible = false end end
                else
                    if skel and skel.rigType ~= rt then for _, l in ipairs(skel.lines) do pcall(function() l:Remove() end) end; St.skel[p] = nil; skel = nil end
                    if not skel then skel = buildSkeleton(rt); St.skel[p] = skel end
                    local col = CFG.skelColor
                    if CFG.skelTeamColor then col = isSameTeam(p) and CFG.espTeamColor or CFG.espEnemyColor end
                    for i, pair in ipairs(skel.pairs) do
                        local pA = c.ch:FindFirstChild(pair[1]); local pB = c.ch:FindFirstChild(pair[2]); local l = skel.lines[i]
                        if pA and pB then
                            local sA, oA = cam:WorldToViewportPoint(pA.Position); local sB, oB = cam:WorldToViewportPoint(pB.Position)
                            if oA and oB then l.From = Vector2.new(sA.X, sA.Y); l.To = Vector2.new(sB.X, sB.Y); l.Color = col; l.Thickness = CFG.skelThick; l.Visible = true else l.Visible = false end
                        else l.Visible = false end
                    end
                end
            else local skel = St.skel[p]; if skel then for _, l in ipairs(skel.lines) do l.Visible = false end end end
        end
    end
end
local function isPlayerCorpse(c) return type(c:GetAttribute("InspectKey")) == "string" and c:GetAttribute("InspectKey"):sub(1,7) == "Player " end
local function isSearchableCorpse(c) return c:GetAttribute("UseText") == "Search Corpse" end
local function updateCorpseESP()
    if not CFG.corpseEsp then for _, e in pairs(St.corpseEsp) do if e.box then pcall(function() e.box:Remove() end) end; if e.name then pcall(function() e.name:Remove() end) end; if e.dist then pcall(function() e.dist:Remove() end) end end; St.corpseEsp = {}; return end
    local cam = WS.CurrentCamera; if not cam then return end
    local mc = St.cache[LP]; if not mc or not mc.hrp then return end
    local folder = WS:FindFirstChild("Corpses"); if not folder then return end
    local seen = {}
    for _, c in ipairs(folder:GetChildren()) do
        if c:IsA("Model") and isPlayerCorpse(c) then
            local hrp = c:FindFirstChild("HumanoidRootPart"); local head = c:FindFirstChild("Head") or hrp
            if hrp and head then
                local dist = (hrp.Position - mc.hrp.Position).Magnitude
                if dist <= CFG.corpseMaxDist then
                    seen[c] = true; local e = St.corpseEsp[c]
                    if not e then local box = addDraw(Drawing.new("Square")); box.Thickness=1; box.Filled=false; box.Visible=false; local name = addDraw(Drawing.new("Text")); name.Size=13; name.Center=true; name.Outline=true; name.Visible=false; local distLbl = addDraw(Drawing.new("Text")); distLbl.Size=11; distLbl.Center=true; distLbl.Outline=true; distLbl.Visible=false; e = {box=box, name=name, dist=distLbl}; St.corpseEsp[c] = e end
                    local topSp, onTop = cam:WorldToViewportPoint(head.Position + Vector3.new(0,0.8,0)); local botSp, onBot = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0,-1.5,0))
                    if onTop and onBot then
                        local h = math.abs(topSp.Y - botSp.Y); local w = h*0.7; local cx = (topSp.X + botSp.X)/2; local x = cx - w/2; local y = math.min(topSp.Y, botSp.Y); local col = CFG.corpseColor
                        e.box.Position = Vector2.new(x,y); e.box.Size = Vector2.new(w,h); e.box.Color = col; e.box.Visible = true
                        local label = c.Name; if isSearchableCorpse(c) then label = label .. " [S]" end
                        local dstr = math.floor(dist+0.5).."m"
                        if CFG.corpseShowName and CFG.corpseShowDist then e.name.Text=label; e.name.Position=Vector2.new(cx,y-16); e.name.Color=col; e.name.Visible=true; e.dist.Text=dstr; e.dist.Position=Vector2.new(cx,y+h+2); e.dist.Color=col; e.dist.Visible=true
                        elseif CFG.corpseShowName then e.name.Text=label; e.name.Position=Vector2.new(cx,y-16); e.name.Color=col; e.name.Visible=true; e.dist.Visible=false
                        elseif CFG.corpseShowDist then e.name.Text=dstr; e.name.Position=Vector2.new(cx,y-16); e.name.Color=col; e.name.Visible=true; e.dist.Visible=false
                        else e.name.Visible=false; e.dist.Visible=false end
                    else e.box.Visible=false; e.name.Visible=false; e.dist.Visible=false end
                end
            end
        end
    end
    for c, e in pairs(St.corpseEsp) do if not seen[c] then if e.box then pcall(function() e.box:Remove() end) end; if e.name then pcall(function() e.name:Remove() end) end; if e.dist then pcall(function() e.dist:Remove() end) end; St.corpseEsp[c] = nil end end
end
local function getWeaponFromChar(ch)
    if not ch then return "" end
    local anim = ch:FindFirstChild("Animator"); local eq = anim and anim:FindFirstChild("EquippedItem")
    if not eq or not eq:IsA("StringValue") then return "" end
    local raw = eq.Value; if raw == "" or raw == "nil" then return "" end
    local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok and type(data) == "table" and data.ItemName then return tostring(data.ItemName) end
    return ""
end
local function updateESP(t)
    local cam = WS.CurrentCamera; if not cam then return end
    if not CFG.espEnabled then for _,e in pairs(St.esp) do hideESP(e) end return end
    local mc = St.cache[LP]; if not mc or not mc.hrp then for _,e in pairs(St.esp) do hideESP(e) end return end
    local vp = cam.ViewportSize
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local e = St.esp[p] or makeESP(p); local c = St.cache[p]
            if c and c.hum.Health > 0 and c.hrp then
                local dist = (c.hrp.Position - mc.hrp.Position).Magnitude; local same = isSameTeam(p)
                if dist <= CFG.espMaxDist and not (CFG.espTeamCheck and same) then
                    local col = same and CFG.espTeamColor or CFG.espEnemyColor; if CFG.espRainbow then col = rainbow(t) end
                    local head = c.ch:FindFirstChild("Head")
                    local topSp, onTop = cam:WorldToViewportPoint((head and head.Position or c.hrp.Position) + Vector3.new(0,1,0))
                    local botSp, onBot = cam:WorldToViewportPoint(c.hrp.Position + Vector3.new(0,-2.8,0))
                    if onTop or onBot then
                        local h = math.abs(topSp.Y-botSp.Y); local w = h*0.6; local cx = (topSp.X+botSp.X)/2; local x = cx-w/2; local y = math.min(topSp.Y,botSp.Y)
                        e.box.Position=Vector2.new(x,y); e.box.Size=Vector2.new(w,h); e.box.Color=col; e.box.Thickness=CFG.espBoxThick; e.box.Visible=CFG.espBox
                        e.name.Text=p.Name; e.name.Position=Vector2.new(cx,y-16); e.name.Color=col; e.name.Visible=CFG.espName
                        e.dist.Text=tostring(math.floor(dist+0.5)).."m"; e.dist.Position=Vector2.new(cx,y+h+2); e.dist.Color=col; e.dist.Visible=CFG.espDist
                        if CFG.espWeapon then local wn = getWeaponFromChar(c.ch); if wn ~= "" then e.weap.Text=wn; e.weap.Position=Vector2.new(cx,y-30); e.weap.Color=Color3.fromRGB(220,220,120); e.weap.Visible=true else e.weap.Visible=false end else e.weap.Visible=false end
                        if CFG.espTracer then
                            local fromP, toP
                            if CFG.espTracerPos == "Top" then fromP=Vector2.new(vp.X/2,0); toP=Vector2.new(cx,y)
                            elseif CFG.espTracerPos == "Middle" then fromP=Vector2.new(vp.X/2,vp.Y/2); toP=Vector2.new(cx,y+h/2)
                            else fromP=Vector2.new(vp.X/2,vp.Y); toP=Vector2.new(cx,y+h) end
                            e.tracer.From=fromP; e.tracer.To=toP; e.tracer.Color=CFG.espTracerColor; e.tracer.Thickness=CFG.espTracerThickness; e.tracer.Visible=true
                        else e.tracer.Visible=false end
                    else hideESP(e) end
                else hideESP(e) end
            else hideESP(e) end
        end
    end
end
local aimFOVC = addDraw(Drawing.new("Circle")); aimFOVC.Thickness=1; aimFOVC.Filled=false; aimFOVC.Visible=false
local aimToggleState = false
local aimLockedPart = nil
local aimArmed = false
local listeningForKey = false
local listeningForSilentKey = false
local listeningForDashKey = false
local function targetValid(part)
    if not part or not part.Parent then return false end
    local ch = part.Parent; local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local plr = Players:GetPlayerFromCharacter(ch)
    if plr and CFG.aimTeamCheck and isSameTeam(plr) then return false end
    if CFG.aimWallCheck and not isVisible(part) then return false end
    local cam = WS.CurrentCamera
    if cam then local sp, on = cam:WorldToViewportPoint(part.Position); if not on then return false end; local mouse = UIS:GetMouseLocation(); local d = math.sqrt((sp.X-mouse.X)^2 + (sp.Y-mouse.Y)^2); if d > CFG.aimFOV + FOV_EPSILON then return false end end
    return true
end
local function selectTarget()
    local cam = WS.CurrentCamera; if not cam then return nil end
    local mouse = UIS:GetMouseLocation(); local cx,cy = mouse.X, mouse.Y
    local mc = St.cache[LP]; if not mc or not mc.hrp then return nil end
    local best,bestScore = nil,math.huge
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= LP then local c = St.cache[p]
            if c and c.hum.Health > 0 and c.ch and c.ch.Parent then
                if not (CFG.aimTeamCheck and isSameTeam(p)) then
                    local part = c.ch:FindFirstChild(CFG.aimTarget) or c.ch:FindFirstChild("Head") or c.ch:FindFirstChild("UpperTorso")
                    if part then if CFG.aimWallCheck and not isVisible(part) then continue end; local sp, on = cam:WorldToViewportPoint(part.Position); if on then local d = math.sqrt((sp.X-cx)^2 + (sp.Y-cy)^2); if d <= CFG.aimFOV + FOV_EPSILON then local score = (CFG.aimPriority=="Distance") and (part.Position-mc.hrp.Position).Magnitude or d; if score < bestScore then bestScore = score; best = part end end end end
                end
            end
        end
    end
    return best
end
local function aimbotStep()
    local cam = WS.CurrentCamera; if not cam then return end
    local mouse = UIS:GetMouseLocation(); local cx,cy = mouse.X, mouse.Y
    if CFG.aimEnabled and CFG.aimShowFOV then aimFOVC.Position = Vector2.new(cx,cy); aimFOVC.Radius = CFG.aimFOV; aimFOVC.Color = CFG.aimFOVColor; aimFOVC.Visible = true else aimFOVC.Visible = false end
    if not CFG.aimEnabled then aimLockedPart=nil; aimArmed=false; if CFG.aimMode == "Toggle" then aimToggleState = false end; return end
    local held = false
    if CFG.aimMode == "Toggle" then held = aimToggleState else local kc,ut = resolveInput(CFG.aimKey); if kc then held = UIS:IsKeyDown(kc) elseif ut then held = UIS:IsMouseButtonPressed(ut) end end
    if not held then aimLockedPart=nil; aimArmed=false; return end
    if not aimArmed then local t0 = selectTarget(); if t0 then aimArmed = true; aimLockedPart = t0 else if CFG.aimMode == "Toggle" then aimToggleState = false end; return end end
    if not targetValid(aimLockedPart) then aimArmed = false; aimLockedPart = nil; if CFG.aimMode == "Toggle" then aimToggleState = false end; return end
    local target = aimLockedPart; local pos = target.Position; local mc = St.cache[LP]
    if CFG.aimPrediction and mc and mc.hrp then local vel = target.AssemblyLinearVelocity; if vel and vel.X==vel.X and vel.Magnitude > 0.1 then local tt = (pos - mc.hrp.Position).Magnitude / CFG.aimBulletSpeed; pos = pos + vel * tt * CFG.aimPredStrength end end
    local sp, on = cam:WorldToViewportPoint(pos)
    if on then local a = CFG.aimSmooth / 100; pcall(mousemoverel, (sp.X-cx)*a, (sp.Y-cy)*a) end
end
local lastFire = 0
local function triggerbotStep()
    if not CFG.tbEnabled then return end
    if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
    local cam = WS.CurrentCamera; if not cam then return end
    local target = CFG.tbRequireLock and aimLockedPart or selectTarget(); if not target then return end
    local mc = St.cache[LP]; if not mc or not mc.hrp then return end
    local dist = (target.Position - mc.hrp.Position).Magnitude; if dist > CFG.tbMaxDist then return end
    if CFG.tbRaycast then local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {LP.Character}; local r = WS:Raycast(cam.CFrame.Position, (target.Position - cam.CFrame.Position).Unit*(dist+5), rp); if not (r and r.Instance:IsDescendantOf(target.Parent)) then return end end
    if tick() - lastFire < 0.1 then return end; lastFire = tick(); pcall(function() if mouse1press and mouse1release then mouse1press(); task.wait(0.05); mouse1release() elseif mouse1click then mouse1click() end end)
end
-- SILENT AIM FIXED INTEGRATO
local silentFOVC = addDraw(Drawing.new("Circle")); silentFOVC.Thickness=1; silentFOVC.Filled=false; silentFOVC.Visible=false
local silentBullets, silentOrigFire = nil, nil
local function silentSetFOVCircle()
    local cam = WS.CurrentCamera; if not cam then silentFOVC.Visible=false; return end
    if CFG.silentEnabled and CFG.silentShowFOV then local cx,cy = cam.ViewportSize.X/2, cam.ViewportSize.Y/2; silentFOVC.Position = Vector2.new(cx,cy); silentFOVC.Radius = CFG.silentFOV; silentFOVC.Color = CFG.silentFOVColor; silentFOVC.Visible = true else silentFOVC.Visible = false end
end
local function silentGetPart(ch, name)
    if name == "Closest" then local best,bd = nil, math.huge; for _,n in ipairs({"Head","UpperTorso","LowerTorso","HumanoidRootPart"}) do local part = ch:FindFirstChild(n); if part and part:IsA("BasePart") then local d=(part.Position-WS.CurrentCamera.CFrame.Position).Magnitude; if d<bd then bd=d; best=part end end end; return best end
    return ch:FindFirstChild(name) or ch:FindFirstChild("Head") or ch:FindFirstChild("UpperTorso")
end
local silentG = {grav=Vector3.new(0,-31.392,0), mod=1, maxDist=2000}
local silentTrack = setmetatable({}, {__mode="k"})
local function silentTrackStep()
    local now = os.clock()
    for _,p in ipairs(Players:GetPlayers()) do
        local ch = p.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if root then
            local s = silentTrack[root]; if not s then s = {hist={}, vel=Vector3.zero, accel=Vector3.zero}; silentTrack[root] = s end
            local hist = s.hist
            hist[#hist+1] = {t=now, p=root.Position}
            while #hist > 3 and now - hist[1].t > 0.25 do table.remove(hist, 1) end
            if #hist >= 2 then
                local a, b = hist[1], hist[#hist]; local dt = b.t - a.t
                if dt >= 0.03 and dt <= 0.3 then
                    local nv = (b.p - a.p) / dt
                    if nv.Magnitude < 200 then
                        local smooth = s.vel:Lerp(nv, 0.6)
                        local na = (smooth - s.vel) / dt
                        if na.Magnitude < 500 then s.accel = s.accel:Lerp(na, 0.4) end
                        s.vel = smooth
                    end
                end
            end
        end
    end
end
conn(RunService.Heartbeat, function() pcall(silentTrackStep) end)
local function silentTargetVel(root)
    local s = silentTrack[root]
    if s and s.vel.Magnitude > 0.1 then return s.vel, s.accel end
    local v = root.AssemblyLinearVelocity
    if v.X ~= v.X or v.Magnitude > 200 then return Vector3.zero, Vector3.zero end
    return v, Vector3.zero
end
local function silentSolve(origin, pos, vel, acc, speed)
    local grav = silentG.grav
    local predStrength = CFG.silentPredStrength or 1
    local dist = (pos - origin).Magnitude
    local travel = math.min(dist / speed, 0.5)
    local total = travel
    local dir = (pos - origin).Unit
    for _ = 1, 4 do
        local pred = pos + vel * total * predStrength + acc * 0.5 * total * total * predStrength
        local toPred = pred - origin
        local raw = (toPred - grav * (total * total)) / (speed * total)
        if raw.Magnitude > 0.001 then dir = raw.Unit end
        local newTravel = math.min(toPred.Magnitude / speed, 0.5)
        total = newTravel
    end
    if speed * total > silentG.maxDist then return nil end
    return dir, total
end
local function silentArcClear(origin, dir, speed, tt, model)
    if not CFG.silentWallCheck then return true end
    local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {LP.Character}; rp.IgnoreWater = true
    local prev = origin
    for i = 1, 8 do
        local t = tt * i / 8
        local p = origin + dir*(speed*t) + silentG.grav*(t*t)
        local r = WS:Raycast(prev, p - prev, rp)
        if r and r.Instance and not r.Instance:IsDescendantOf(model) then return false end
        prev = p
    end
    return true
end
local function silentPickTarget(origin, camDir, speed)
    local cam = WS.CurrentCamera; if not cam then return nil end
    local best, bestScore, bestDir, bestPos, bestState = nil, math.huge, nil, nil, nil
    local cx, cy = cam.ViewportSize.X/2, cam.ViewportSize.Y/2
    local function consider(p, ch)
        if not ch or not ch.Parent then return end
        local hum = ch:FindFirstChildOfClass("Humanoid"); if not hum or hum.Health <= 0 then return end
        if CFG.silentTeamCheck and p and isSameTeam(p) then return end
        local part = silentGetPart(ch, CFG.silentTarget); if not part then return end
        local cur = part.Position
        local dist = (cur - origin).Magnitude; if dist > CFG.silentMaxDistance or dist < 1 then return end
        local vel, acc = Vector3.zero, Vector3.zero
        if CFG.silentPrediction then
            local root = ch:FindFirstChild("HumanoidRootPart")
            if root then vel, acc = silentTargetVel(root) end
            if hum.FloorMaterial == Enum.Material.Air and not hum.SeatPart then acc = Vector3.new(0, -WS.Gravity, 0) end
        end
        local d, tt = silentSolve(origin, cur, vel, acc, speed); if not d then return end
        local predPos = cur + vel * tt * (CFG.silentPredStrength or 1)
        local angle = math.deg(math.acos(math.clamp(camDir:Dot(d), -1, 1))); if angle > CFG.silentMaxAngle then return end
        local sp, on = cam:WorldToViewportPoint(predPos); if not on then return end
        local fovDist = math.sqrt((sp.X-cx)^2 + (sp.Y-cy)^2); if fovDist > CFG.silentFOV + FOV_EPSILON then return end
        if not silentArcClear(origin, d, speed, tt, ch) then return end
        local score = (CFG.silentPriority == "Distance") and dist or fovDist
        if score < bestScore then bestScore, best, bestDir, bestPos, bestState = score, part, d, predPos, {cur=cur, vel=vel, acc=acc, speed=speed} end
    end
    for _,p in ipairs(Players:GetPlayers()) do if p ~= LP and p.Character then consider(p, p.Character) end end
    if CFG.silentTargetZombies then local zb = WS:FindFirstChild("Zombies"); if zb then for _,m in ipairs(zb:GetChildren()) do consider(nil, m) end end end
    return best, bestDir, bestPos, bestState
end
-- WALLBANG: sposta l'origine del proiettile oltre il muro piu' vicino al target.
-- Non tocca mai la geometria dei personaggi: nessuna Size, nessun hitbox riscalato.
-- Restituisce solo la nuova origine; la direzione viene ricalcolata dal chiamante
-- con silentSolve sulla nuova origine (lead time corretto).
local function wallbangSolve(origin, targetPos, targetPart)
    if not CFG.wbEnabled or typeof(targetPos) ~= "Vector3" then return origin end
    local total = (targetPos - origin).Magnitude
    if total < (CFG.wbMinDist or 4) then return origin end
    if total > (CFG.wbMaxDist or 2000) then
        if CFG.wbDebug then wbLog("skip: dist %.0f oltre max %.0f", total, CFG.wbMaxDist) end
        return origin
    end
    local filter = {LP.Character}
    if targetPart and targetPart.Parent then filter[#filter+1] = targetPart.Parent end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = filter
    rp.IgnoreWater = true
    -- Dal target verso la camera: il primo hit e' la superficie interna del muro piu' vicino.
    local r = WS:Raycast(targetPos, origin - targetPos, rp)
    if not r then
        if CFG.wbDebug then wbLog("linea libera (nessun muro) -> %.0f stud, tiro normale", total) end
        return origin
    end
    if LP.Character and r.Instance:IsDescendantOf(LP.Character) then
        if CFG.wbDebug then wbLog("hit sul proprio personaggio, annullo") end
        return origin
    end
    local off = math.clamp(CFG.wbOffset or 1, 0.25, 6)
    local toT = targetPos - r.Position
    local gap = toT.Magnitude
    if gap <= off + (CFG.wbMinGap or 3) then
        if CFG.wbDebug then wbLog("cancel: bersaglio a %.2f dal muro (gap minimo %.2f)", gap, off + (CFG.wbMinGap or 3)) end
        return origin
    end
    local newOrigin = r.Position + toT.Unit * off
    local shift = (newOrigin - origin).Magnitude
    if shift > (CFG.wbMaxShift or 500) then
        if CFG.wbDebug then wbLog("cancel: shift %.0f oltre il tetto %.0f", shift, CFG.wbMaxShift) end
        return origin
    end
    if CFG.wbDebug then
        wbLog("SHIFT %.1f stud | tgt=%s | dist=%.0f | muro=%s | muro-dal-tgt=%.1f | offset=%.2f",
            shift, tostring(targetPart and targetPart.Name), total, r.Instance.Name, gap, off)
    end
    return newOrigin
end
local function silentInstall()
    if silentOrigFire then return true end
    local ok, fw = pcall(function() return require(game:GetService("ReplicatedFirst").Framework) end); if not ok or not fw then return false end
    local ok2, bullets = pcall(function() return fw.require("Libraries","Bullets") end); if not ok2 or not bullets or not bullets.Fire then return false end
    pcall(function() local prev = getgenv().__ZhoanSilent; if prev and prev.b and prev.b.Fire == prev.w then prev.b.Fire = prev.o end end)
    pcall(function() local G = fw.require("Configs","Globals"); silentG.grav = Vector3.new(0, G.ProjectileGravity, 0); silentG.mod = G.MuzzleVelocityMod or 1; silentG.maxDist = G.ShotMaxDistance or 2000 end)
    silentBullets = bullets; silentOrigFire = bullets.Fire
    if CFG.silentNoSpread then pcall(function() debug.setupvalue(silentOrigFire, 3, function() return 0 end) end) end
    bullets.Fire = function(self, a2, a3, a4, a5, a6, a7)
        if CFG.silentEnabled and typeof(a5)=="Vector3" and typeof(a6)=="Vector3" then
            local active = true
            if CFG.silentMode == "HoldKey" then local kc,ut = resolveInput(CFG.silentKey); if kc then active = UIS:IsKeyDown(kc) elseif ut then active = UIS:IsMouseButtonPressed(ut) end
            elseif CFG.silentMode == "OnAim" then active = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
            if active and math.random(1,100) <= CFG.silentHitChance then
                local mv = a4 and a4.FireConfig and a4.FireConfig.MuzzleVelocity
                if mv then
                    if CFG.silentNoSpread then pcall(function() debug.setupvalue(silentOrigFire, 2, 0) end) end
                    local ok3, tgt, dir, tpos, tstate = pcall(silentPickTarget, a5, a6, mv * silentG.mod)
                    if ok3 and dir then
                        local useO, useD = a5, dir
                        local changed = false
                        if CFG.wbEnabled and tpos and tstate then
                            local okw, newO = pcall(wallbangSolve, a5, tpos, tgt)
                            if okw and typeof(newO)=="Vector3" and newO ~= a5 then
                                local nd = silentSolve(newO, tstate.cur, tstate.vel, tstate.acc, tstate.speed)
                                if nd then useO, useD, changed = newO, nd, true end
                            elseif not okw then wbLog("ERROR: "..tostring(newO)) end
                        end
                        if CFG.wbDebug then
                            wbLog("FIRE changed=%s target=%s origin=(%.1f,%.1f,%.1f) -> dir=(%.3f,%.3f,%.3f)",
                                tostring(changed), tostring(tgt and tgt.Name),
                                useO.X, useO.Y, useO.Z, useD.X, useD.Y, useD.Z)
                        end
                        return silentOrigFire(self, a2, a3, a4, useO, useD, a7)
                    elseif CFG.wbDebug then
                        wbLog("FIRE no-target (FOV/team/range) -> tiro originale")
                    end
                end
            end
        end
        return silentOrigFire(self, a2, a3, a4, a5, a6, a7)
    end
    getgenv().__ZhoanSilent = {b = bullets, o = silentOrigFire, w = bullets.Fire}
    return true
end
task.spawn(function() while true do if silentInstall() then print("[SilentAim FIXED] HOOK OK - ballistic+nospread | FOV="..tostring(CFG.silentFOV).." Part="..tostring(CFG.silentTarget)); break end; task.wait(2) end end)
onClean(function() if silentBullets and silentOrigFire then pcall(function() if silentBullets.Fire ~= silentOrigFire then silentBullets.Fire = silentOrigFire end end) end; silentOrigFire = nil; getgenv().__ZhoanSilent = nil end)
conn(RunService.RenderStepped, function() pcall(silentSetFOVCircle) end)
-- CHAMS (kept)
local chamsMap = {}
local function updateChams()
    for _, p in ipairs(Players:GetPlayers()) do
        local ch = p.Character; local hl = chamsMap[p]
        if CFG.chamsEnabled and ch and ch.Parent and p ~= LP then
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and not (CFG.espTeamCheck and isSameTeam(p)) then
                if not hl or hl.Parent ~= ch then if hl then pcall(function() hl:Destroy() end) end; hl = Instance.new("Highlight"); hl.Name = "ZHOAN_Chams"; hl.Adornee = ch; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent = ch; chamsMap[p] = hl end
                local isTeam = isSameTeam(p); hl.FillColor = isTeam and CFG.chamsTeamColor or CFG.chamsEnemyColor; hl.OutlineColor = hl.FillColor; hl.FillTransparency = CFG.chamsFillTrans; hl.OutlineTransparency = 0; hl.Enabled = true
            else if hl then pcall(function() hl:Destroy() end); chamsMap[p]=nil end end
        else if hl then pcall(function() hl:Destroy() end); chamsMap[p]=nil end end
    end
end
conn(RunService.RenderStepped, function() pcall(updateChams) end)
onClean(function() for _,hl in pairs(chamsMap) do pcall(function() hl:Destroy() end) end end)
-- DASH FORWARD (only movement kept, in Misc)
local dashBusy = false
local function dashForward()
    if dashBusy then return end; dashBusy = true
    local ch = LP.Character; if not ch then dashBusy=false; return end
    local hrp = ch:FindFirstChild("HumanoidRootPart"); if not hrp then dashBusy=false; return end
    local hum = ch:FindFirstChildOfClass("Humanoid"); local cam = WS.CurrentCamera; if not cam then dashBusy=false; return end
    local dir = cam.CFrame.LookVector; dir = Vector3.new(dir.X, 0, dir.Z).Unit
    local dest = hrp.Position + dir * math.clamp(CFG.dashDistance or 35, 10, 35) + Vector3.new(0, CFG.dashAirHeight or 0, 0)
    local target = CFrame.new(dest, dest + dir)
    task.spawn(function() pcall(function() if hum then hum.PlatformStand = true end end); for i=1,8 do pcall(function() ch:PivotTo(target); hrp.CFrame = target; hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end); task.wait(0.03) end; pcall(function() if hum then hum.PlatformStand = false end end); dashBusy = false end)
end
getgenv().AR2_DASH = { Forward = dashForward }
conn(UIS.InputBegan, function(input, gpe)
    if listeningForDashKey then local k = inputToString(input); if k then CFG.dashHotkey = k; listeningForDashKey = false; if getgenv()._ZhoanNotify then getgenv()._ZhoanNotify("Dash Hotkey: "..k) end end; return end
    local kc, ut = resolveInput(CFG.dashHotkey); if kc and input.KeyCode == kc then dashForward(); return end; if ut and input.UserInputType == ut then dashForward(); return end
end)
-- MULTI JUMP (Misc): Space in air = extra jump, 1..4 total
local mjUsed = 0
local mjChar, mjHum
local MJ_GROUNDED = {
    [Enum.HumanoidStateType.Running]=true, [Enum.HumanoidStateType.RunningNoPhysics]=true,
    [Enum.HumanoidStateType.Landed]=true, [Enum.HumanoidStateType.Seated]=true,
    [Enum.HumanoidStateType.Swimming]=true, [Enum.HumanoidStateType.Climbing]=true,
}
local function mjBindCharacter(ch)
    mjChar = ch; mjUsed = 0
    local h = ch:WaitForChild("Humanoid", 10); if not h then return end
    mjHum = h
    conn(h.StateChanged, function(_, new)
        if new == Enum.HumanoidStateType.Freefall then if mjUsed == 0 then mjUsed = 1 end
        elseif MJ_GROUNDED[new] then mjUsed = 0 end
    end)
end
if LP.Character then mjBindCharacter(LP.Character) end
conn(LP.CharacterAdded, mjBindCharacter)
local function multiJumpStep()
    local h = mjHum; if not h or h.Health <= 0 then return end
    local root = mjChar and mjChar:FindFirstChild("HumanoidRootPart"); if not root then return end
    -- freefall only: a grounded press belongs to the game's own jump
    if h:GetState() ~= Enum.HumanoidStateType.Freefall then mjUsed = 1; return end
    if mjUsed == 0 then mjUsed = 1 end
    local maxJ = math.clamp(math.floor(CFG.mjJumps or 2), 1, 4)
    if mjUsed >= maxJ then return end
    mjUsed += 1
    local power = h.UseJumpPower and h.JumpPower or math.sqrt(2 * WS.Gravity * h.JumpHeight)
    h:ChangeState(Enum.HumanoidStateType.Jumping)
    local v = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z)
end
conn(UIS.InputBegan, function(input, processed)
    if processed or not CFG.mjEnabled then return end
    if input.KeyCode ~= Enum.KeyCode.Space then return end
    multiJumpStep()
end)
conn(UIS.InputBegan, function(input, processed)
    if listeningForSilentKey then local k = inputToString(input); if k then CFG.silentKey = k; listeningForSilentKey = false; if getgenv()._ZhoanNotify then getgenv()._ZhoanNotify("Silent key: "..k) end end; return end
    if listeningForKey then local k = inputToString(input); if k then CFG.aimKey = k; listeningForKey = false; if getgenv()._ZhoanNotify then getgenv()._ZhoanNotify("Aim key: "..k) end end; return end
    if processed then return end; if CFG.aimMode ~= "Toggle" then return end
    local kc,ut = resolveInput(CFG.aimKey)
    if (kc and input.KeyCode==kc) or (ut and input.UserInputType==ut) then aimToggleState = not aimToggleState; if not aimToggleState then aimLockedPart = nil; aimArmed = false else local t0 = selectTarget(); if t0 then aimArmed = true; aimLockedPart = t0 else aimToggleState = false end end end
end)

-- ============================================================
-- GUNS MOD (integrato da no recoil ar2) - ESCLUSI InstaReload e InfiniteAmmo
-- ============================================================
local gunFlags = {NoRecoil=false, NoSpread=false, NoSway=false, NoCrosshair=false, NoFlinch=false, InstantEquip=false, NoBulletDrop=false}
local gunOriginals = {}
local gunNilKeys = {}
local function gunSaveAndApply(t, k, want, override)
  if type(t) ~= 'table' then return end
  if not gunOriginals[t] then gunOriginals[t] = {} end
  if not gunNilKeys[t] then gunNilKeys[t] = {} end
  if gunOriginals[t][k] == nil and gunNilKeys[t][k] == nil then
    if t[k] == nil then gunNilKeys[t][k] = true else gunOriginals[t][k] = t[k] end
  end
  if want then
    pcall(function() t[k] = override end)
  else
    if gunNilKeys[t][k] then pcall(function() t[k] = nil end)
    elseif gunOriginals[t][k] ~= nil then pcall(function() t[k] = gunOriginals[t][k] end) end
  end
end
local function gunUnfreezeDeep(t, depth, seen)
  if type(t) ~= 'table' or depth <= 0 then return end
  if not seen then seen = {} end
  if seen[t] then return end
  seen[t] = true
  pcall(function() if isreadonly(t) then setreadonly(t, false) end end)
  for _, v in pairs(t) do if type(v) == 'table' then gunUnfreezeDeep(v, depth - 1, seen) end end
end
local function gunFreezeDeep(t, depth, seen)
  if type(t) ~= 'table' or depth <= 0 then return end
  if not seen then seen = {} end
  if seen[t] then return end
  seen[t] = true
  for _, v in pairs(t) do if type(v) == 'table' then gunFreezeDeep(v, depth - 1, seen) end end
  pcall(function() setreadonly(t, true) end)
end
local function gunApplyRecoilData(rd)
  if type(rd) ~= 'table' then return end
  gunUnfreezeDeep(rd, 2, {})
  local wantNR = gunFlags.NoRecoil
  local wantNS = gunFlags.NoSpread or gunFlags.NoRecoil
  local keys = {}
  for k, _ in pairs(rd) do table.insert(keys, k) end
  for _, k in ipairs(keys) do
    if type(k) == 'string' then
      if string.find(k, 'Force') or string.find(k, 'Influence') or string.find(k, 'Bias') or k == 'ShiftRoll' then
        gunSaveAndApply(rd, k, wantNR, 0)
      elseif string.find(k, 'Spread') then
        gunSaveAndApply(rd, k, wantNS, 0)
      end
    end
  end
  local forceKeys = {'SpreadAddFalling','SpreadBase','SpreadAddFPSHip','SpreadAddFPSZoom','SpreadAddTPSHip','SpreadAddTPSZoom'}
  for _, k in ipairs(forceKeys) do gunSaveAndApply(rd, k, wantNS, 0) end
  gunFreezeDeep(rd, 2, {})
end
local function gunApplyFireConfig(fc)
  if type(fc) ~= 'table' then return end
  gunUnfreezeDeep(fc, 2, {})
  gunSaveAndApply(fc, 'RecoilModifier', gunFlags.NoRecoil, 0)
  gunSaveAndApply(fc, 'FlinchForce', gunFlags.NoFlinch, 0)
  gunSaveAndApply(fc, 'MuzzleVelocity', gunFlags.NoBulletDrop, 100000)
  gunFreezeDeep(fc, 2, {})
end
local function gunApplyHandling(h)
  if type(h) ~= 'table' then return end
  gunUnfreezeDeep(h, 2, {})
  if h.IdleWobbles then gunSaveAndApply(h.IdleWobbles, 1, gunFlags.NoSway, 0) end
  if h.AimSpeed then gunSaveAndApply(h.AimSpeed, 1, gunFlags.NoSway, 100) end
  if h.StatePose then gunSaveAndApply(h.StatePose, 1, gunFlags.NoSway, 100) end
  if h.StanceChange then gunSaveAndApply(h.StanceChange, 1, gunFlags.NoSway, 100) end
  if h.CameraZoom then gunSaveAndApply(h.CameraZoom, 1, gunFlags.NoSway, 100) end
  gunSaveAndApply(h, 'EquipFade', gunFlags.InstantEquip, 0)
  gunFreezeDeep(h, 2, {})
end
local function gunApplyCrosshair(c)
  if type(c) ~= 'table' then return end
  gunUnfreezeDeep(c, 1, {})
  gunSaveAndApply(c, 'DynamicScale', gunFlags.NoCrosshair, 0)
  gunFreezeDeep(c, 1, {})
end
local function gunRefresh()
  local F = require(game:GetService('ReplicatedFirst').Framework)
  local ItemData = F.require('Configs','ItemData')
  local n = 0
  for _, gun in pairs(ItemData) do
    if type(gun) == 'table' and gun.RecoilData then
      n = n + 1
      gunApplyRecoilData(gun.RecoilData)
      if gun.RecoilDataCrouched then gunApplyRecoilData(gun.RecoilDataCrouched) end
      if gun.FireConfig then gunApplyFireConfig(gun.FireConfig) end
      if gun.Handling then gunApplyHandling(gun.Handling) end
      if gun.CrosshairConfig then gunApplyCrosshair(gun.CrosshairConfig) end
    end
  end
  return n
end
local function gunApplyFlag(key, val)
  gunFlags[key] = val
  local ok, n = pcall(gunRefresh)
  if ok then
    if getgenv()._ZhoanNotify then getgenv()._ZhoanNotify(tostring(key)..": "..(val and "ON" or "OFF"), val and Color3.fromRGB(95,205,145) or Color3.fromRGB(220,70,70)) end
  else
    if getgenv()._ZhoanNotify then getgenv()._ZhoanNotify("Framework non pronto, riprova", Color3.fromRGB(220,70,70)) end
  end
end
onClean(function()
  for k in pairs(gunFlags) do gunFlags[k] = false end
  pcall(gunRefresh)
end)
-- ============================================================
-- END GUNS MOD
-- ============================================================

local MAP_CF = CFrame.new(Vector3.new(-7349.5498046875,0,-6187.35009765625), Vector3.new(-7349.5498046875,0,-6186.35009765625))
local MAP_SCALE = Vector3.new(-13499.068359375,0,-12386.18359375)
local function w2m(wp) local o = MAP_CF:PointToObjectSpace(wp); local s = o / MAP_SCALE; return Vector2.new(s.X, s.Z) end
local VEH_SPEEDS = {["Speed Boat"]=80,["Corvette"]=70,["Patrol Boat"]=70,["Mustang"]=65,["Police Car"]=60,["Rubber Dinghy"]=55,["Swing Keel Boat"]=55,["Police CUV"]=54,["Ambulance"]=52,["Delivery Van"]=52,["Fishing Boat"]=52,["Humvee"]=52,["Caprice"]=50,["Cargo Van Soviet"]=50,["Jeep"]=50,["Military Pickup"]=50,["Sedan"]=50,["Station Wagon"]=50,["Aluminum Boat"]=47,["Chevy Blazer"]=46,["Chevy Suburban"]=46,["Pickup Truck"]=46,["Utility Truck"]=46,["Tractor"]=45,["Cargo Van"]=44,["Quad"]=44,["Box Truck"]=42,["Semi Truck"]=40,["Lifeboat"]=35,["StepVan"]=48,["Firetruck"]=42}
local THUMB_CACHE = {}
local function prefetchThumb(userId) if THUMB_CACHE[userId] ~= nil then return end; THUMB_CACHE[userId] = false; task.spawn(function() local ok, img = pcall(function() return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48) end); if ok and img then THUMB_CACHE[userId] = img else THUMB_CACHE[userId] = nil end end) end
local cachedDragBin, cachedMapGui = nil, nil
local function getDragBin() if cachedDragBin and cachedDragBin.Parent and cachedMapGui and cachedMapGui.Parent then return cachedDragBin, cachedMapGui end; local m = PG:FindFirstChild("Map"); local cb = m and m:FindFirstChild("ClipBin"); cachedMapGui = m; cachedDragBin = cb and cb:FindFirstChild("DragBin"); return cachedDragBin, cachedMapGui end
local function makePlayerMarker(userId)
    local holder = Instance.new("Frame"); holder.Name = "P_"..tostring(userId); holder.Size = UDim2.new(0,20,0,20); holder.AnchorPoint = Vector2.new(0.5,0.5); holder.BackgroundTransparency = 1; holder.BorderSizePixel = 0; holder.ZIndex = 200
    local img = Instance.new("ImageLabel", holder); img.Size = UDim2.new(1,0,1,0); img.BackgroundColor3 = Color3.fromRGB(30,30,30); img.BackgroundTransparency = 0.2; img.BorderSizePixel = 2; img.BorderColor3 = Color3.fromRGB(255,255,255); img.ZIndex = 200; img.ScaleType = Enum.ScaleType.Crop; Instance.new("UICorner", img).CornerRadius = UDim.new(1,0)
    local cached = THUMB_CACHE[userId]; if cached and cached ~= false then img.Image = cached end
    local lbl = Instance.new("TextLabel", holder); lbl.Size = UDim2.new(0,120,0,30); lbl.Position = UDim2.new(0.5,0,1,2); lbl.AnchorPoint = Vector2.new(0.5,0); lbl.BackgroundTransparency = 1; lbl.TextColor3 = Color3.fromRGB(255,255,255); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 10; lbl.TextStrokeTransparency = 0.3; lbl.ZIndex = 201; lbl.Text = ""; lbl.Visible = false
    return {holder=holder, img=img, label=lbl, user=userId}
end
local function makeVehicleMarker(name, color)
    local holder = Instance.new("Frame"); holder.Name = "V_"..name.."_"..tostring(math.random(1,100000)); holder.Size = UDim2.new(0,12,0,12); holder.AnchorPoint = Vector2.new(0.5,0.5); holder.BackgroundColor3 = color; holder.BackgroundTransparency = 0.2; holder.BorderSizePixel = 2; holder.BorderColor3 = Color3.fromRGB(255,255,255); holder.ZIndex = 200; Instance.new("UICorner", holder).CornerRadius = UDim.new(1,0)
    local lbl = Instance.new("TextLabel", holder); lbl.Size = UDim2.new(0,120,0,20); lbl.Position = UDim2.new(0.5,0,1,2); lbl.AnchorPoint = Vector2.new(0.5,0); lbl.BackgroundTransparency = 1; lbl.TextColor3 = color; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 10; lbl.TextStrokeTransparency = 0.3; lbl.ZIndex = 201; lbl.Text = name; lbl.Visible = false
    return {holder=holder, label=lbl}
end
local function clearMarkers() for k,v in pairs(St.mapMarkers.Players) do pcall(function() v.holder:Destroy() end); St.mapMarkers.Players[k]=nil end; for k,v in pairs(St.mapMarkers.Vehicles) do pcall(function() v.holder:Destroy() end); St.mapMarkers.Vehicles[k]=nil end; St.lastDragBin = nil end
local function updateMapESP()
    local dragBin, mapGui = getDragBin(); local mapOpen = dragBin and mapGui and mapGui.Enabled; local mc = St.cache[LP]; local myHRP = mc and mc.hrp
    if not CFG.mapEnabled or not mapOpen or not myHRP then clearMarkers(); return end
    if St.lastDragBin ~= dragBin then for k,v in pairs(St.mapMarkers.Players) do pcall(function() v.holder:Destroy() end); St.mapMarkers.Players[k]=nil end; for k,v in pairs(St.mapMarkers.Vehicles) do pcall(function() v.holder:Destroy() end); St.mapMarkers.Vehicles[k]=nil end; St.lastDragBin = dragBin end
    local seenP, seenV = {}, {}
    if CFG.mapPlayers then for _,p in ipairs(Players:GetPlayers()) do if p ~= LP then local c = St.cache[p]; if c and c.hum.Health > 0 and c.hrp then local dist = (c.hrp.Position - myHRP.Position).Magnitude; if dist <= CFG.mapPlayerDist then seenP[p] = true; local m = St.mapMarkers.Players[p]; if m and (m.holder.Parent == nil) then m = nil; St.mapMarkers.Players[p] = nil end; if not m then prefetchThumb(p.UserId); m = makePlayerMarker(p.UserId); m.holder.Parent = dragBin; St.mapMarkers.Players[p] = m end; local mp = w2m(c.hrp.Position); m.holder.Position = UDim2.fromScale(mp.X, mp.Y); m.holder.Visible = true; local cached = THUMB_CACHE[p.UserId]; if cached and cached ~= false and m.img.Image ~= cached then m.img.Image = cached end; local nameStr = CFG.mapShowNames and p.Name or ""; local weapStr = ""; if CFG.mapShowWeapons then local w = getWeaponFromChar(c.ch); if w ~= "" then weapStr = w end end; local combined = nameStr; if nameStr ~= "" and weapStr ~= "" then combined = nameStr.."\n"..weapStr elseif weapStr ~= "" then combined = weapStr end; m.label.Text = combined; m.label.Visible = combined ~= "" end end end end end
    for p, m in pairs(St.mapMarkers.Players) do if not seenP[p] then pcall(function() m.holder:Destroy() end); St.mapMarkers.Players[p]=nil end end
    if CFG.mapVehicles then local vf = WS:FindFirstChild("Vehicles"); if vf then for _,veh in ipairs(vf:GetChildren()) do if veh:IsA("Model") and VEH_SPEEDS[veh.Name] then local pp = veh.PrimaryPart or veh:FindFirstChild("Base") or veh:FindFirstChildWhichIsA("Part"); if pp then local dist = (pp.Position - myHRP.Position).Magnitude; if dist <= CFG.mapVehDist then seenV[veh] = true; local m = St.mapMarkers.Vehicles[veh]; if m and m.holder.Parent == nil then m = nil; St.mapMarkers.Vehicles[veh] = nil end; if not m then m = makeVehicleMarker(veh.Name, CFG.mapVehColor); m.holder.Parent = dragBin; St.mapMarkers.Vehicles[veh] = m end; local mp = w2m(pp.Position); m.holder.Position = UDim2.fromScale(mp.X, mp.Y); m.holder.Visible = true; m.label.Text = veh.Name; m.label.Visible = CFG.mapShowVehNames end end end end end end
    for veh, m in pairs(St.mapMarkers.Vehicles) do if not seenV[veh] then pcall(function() m.holder:Destroy() end); St.mapMarkers.Vehicles[veh]=nil end end
end
local function updateVehESP()
    if not CFG.vehEsp then for _,d in pairs(St.vehEsp) do if d.bb then pcall(function() d.bb:Destroy() end) end end; St.vehEsp = {}; return end
    local mc = St.cache[LP]; if not mc or not mc.hrp then return end; local vf = WS:FindFirstChild("Vehicles"); if not vf then return end; local seen = {}
    for _,veh in ipairs(vf:GetChildren()) do if veh:IsA("Model") and VEH_SPEEDS[veh.Name] then local pp = veh.PrimaryPart or veh:FindFirstChild("Base") or veh:FindFirstChildWhichIsA("Part"); if pp then local dist = (pp.Position - mc.hrp.Position).Magnitude; if dist <= CFG.vehDist then seen[veh] = true; local d = St.vehEsp[veh]; if not d then local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0,140,0,32); bb.StudsOffset = Vector3.new(0,3,0); bb.AlwaysOnTop = true; bb.LightInfluence = 0; local bg = Instance.new("Frame", bb); bg.Size = UDim2.new(1,0,1,0); bg.BackgroundColor3 = Color3.new(0,0,0); bg.BackgroundTransparency = 0.4; bg.BorderSizePixel = 0; Instance.new("UICorner",bg).CornerRadius = UDim.new(0,4); local nm = Instance.new("TextLabel", bg); nm.Size = UDim2.new(1,-8,0.5,0); nm.Position = UDim2.new(0,4,0,0); nm.BackgroundTransparency = 1; nm.TextColor3 = Color3.new(1,1,1); nm.Font = Enum.Font.GothamBold; nm.TextSize = 12; nm.TextXAlignment = Enum.TextXAlignment.Left; nm.Text = veh.Name; local dl = Instance.new("TextLabel", bg); dl.Size = UDim2.new(1,-8,0.5,0); dl.Position = UDim2.new(0,4,0.5,0); dl.BackgroundTransparency = 1; dl.TextColor3 = Color3.fromRGB(180,180,190); dl.Font = Enum.Font.Gotham; dl.TextSize = 10; dl.TextXAlignment = Enum.TextXAlignment.Left; bb.Adornee = pp; bb.Parent = PG; d = {bb=bb, name=nm, dist=dl, adornee=pp}; St.vehEsp[veh] = d end; if d.bb then d.bb.Adornee = pp; d.bb.Enabled = true; d.dist.Text = tostring(math.floor(dist)).." m" end end end end end
    for veh, d in pairs(St.vehEsp) do if not seen[veh] then pcall(function() if d.bb then d.bb:Destroy() end end); St.vehEsp[veh]=nil end end
end
local savedLight = {Brightness=Lighting.Brightness,OutdoorAmbient=Lighting.OutdoorAmbient,Ambient=Lighting.Ambient,ClockTime=Lighting.ClockTime,FogStart=Lighting.FogStart,FogEnd=Lighting.FogEnd,GlobalShadows=Lighting.GlobalShadows,EnvironmentDiffuseScale=Lighting.EnvironmentDiffuseScale,EnvironmentSpecularScale=Lighting.EnvironmentSpecularScale}
local savedAtm = nil; local atm0 = Lighting:FindFirstChildOfClass("Atmosphere"); if atm0 then savedAtm = {Density=atm0.Density, Offset=atm0.Offset, Color=atm0.Color, Decay=atm0.Decay} end
local FB_COLOR = Color3.fromRGB(255,255,255); local FB_AMB = Color3.fromRGB(220,220,220)
local function applyVisuals()
    if CFG.fullbright then if Lighting.Brightness ~= 2 then Lighting.Brightness = 2 end; if Lighting.OutdoorAmbient ~= FB_COLOR then Lighting.OutdoorAmbient = FB_COLOR end; if Lighting.Ambient ~= FB_AMB then Lighting.Ambient = FB_AMB end; if Lighting.ClockTime ~= 14 then Lighting.ClockTime = 14 end; if Lighting.GlobalShadows then Lighting.GlobalShadows = false end; if Lighting.EnvironmentDiffuseScale ~= 0 then Lighting.EnvironmentDiffuseScale = 0 end; if Lighting.EnvironmentSpecularScale ~= 0 then Lighting.EnvironmentSpecularScale = 0 end; local a = Lighting:FindFirstChildOfClass("Atmosphere"); if a then if a.Density > 0 then a.Density = 0 end; if a.Offset ~= 0 then a.Offset = 0 end end
    else if Lighting.Brightness ~= savedLight.Brightness then Lighting.Brightness = savedLight.Brightness end; if Lighting.OutdoorAmbient ~= savedLight.OutdoorAmbient then Lighting.OutdoorAmbient = savedLight.OutdoorAmbient end; if Lighting.Ambient ~= savedLight.Ambient then Lighting.Ambient = savedLight.Ambient end; if Lighting.ClockTime ~= savedLight.ClockTime then Lighting.ClockTime = savedLight.ClockTime end; if Lighting.GlobalShadows ~= savedLight.GlobalShadows then Lighting.GlobalShadows = savedLight.GlobalShadows end; if Lighting.EnvironmentDiffuseScale ~= savedLight.EnvironmentDiffuseScale then Lighting.EnvironmentDiffuseScale = savedLight.EnvironmentDiffuseScale end; if Lighting.EnvironmentSpecularScale ~= savedLight.EnvironmentSpecularScale then Lighting.EnvironmentSpecularScale = savedLight.EnvironmentSpecularScale end; if savedAtm then local a = Lighting:FindFirstChildOfClass("Atmosphere"); if a then if a.Density ~= savedAtm.Density then a.Density = savedAtm.Density end; if a.Offset ~= savedAtm.Offset then a.Offset = savedAtm.Offset end end end end
    if CFG.noFog then if Lighting.FogStart ~= 1e6 then Lighting.FogStart = 1e6 end; if Lighting.FogEnd ~= 1e6 then Lighting.FogEnd = 1e6 end; local a = Lighting:FindFirstChildOfClass("Atmosphere"); if a and a.Density > 0 then a.Density = 0 end else if Lighting.FogStart ~= savedLight.FogStart then Lighting.FogStart = savedLight.FogStart end; if Lighting.FogEnd ~= savedLight.FogEnd then Lighting.FogEnd = savedLight.FogEnd end end
end
onClean(function() CFG.fullbright=false; CFG.noFog=false; pcall(applyVisuals) end)
pcall(function() Lighting:GetPropertyChangedSignal("Brightness"):Connect(function() if CFG.fullbright then applyVisuals() end end); Lighting:GetPropertyChangedSignal("Ambient"):Connect(function() if CFG.fullbright then applyVisuals() end end); Lighting:GetPropertyChangedSignal("OutdoorAmbient"):Connect(function() if CFG.fullbright then applyVisuals() end end); Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function() if CFG.fullbright then applyVisuals() end end); Lighting:GetPropertyChangedSignal("GlobalShadows"):Connect(function() if CFG.fullbright then applyVisuals() end end); Lighting:GetPropertyChangedSignal("FogStart"):Connect(function() if CFG.noFog then applyVisuals() end end); Lighting:GetPropertyChangedSignal("FogEnd"):Connect(function() if CFG.noFog then applyVisuals() end end) end)
local startT = tick()
conn(RunService.Heartbeat, function() pcall(refreshSquadSet); local t = tick() - startT; pcall(updateESP, t); pcall(updateSkeleton); pcall(updateCorpseESP) end)
conn(RunService.Heartbeat, function() pcall(applyVisuals) end)
conn(RunService.Heartbeat, function() pcall(triggerbotStep) end)
local lastMapUpdate, lastVehUpdate = 0, 0
conn(RunService.Heartbeat, function() local now = tick(); if now - lastMapUpdate >= 0.1 then lastMapUpdate = now; pcall(updateMapESP) end end)
conn(RunService.Heartbeat, function() local now = tick(); if now - lastVehUpdate >= 0.1 then lastVehUpdate = now; pcall(updateVehESP) end end)
RunService:BindToRenderStep("BetaMapAimV3", Enum.RenderPriority.Camera.Value+1, function() pcall(aimbotStep) end)
onClean(function() pcall(function() RunService:UnbindFromRenderStep("BetaMapAimV3") end) end)
-- CUSTOM UI (compact, same API as your hub)
local Theme = {BG=Color3.fromRGB(8,8,10),Panel=Color3.fromRGB(18,18,22),Track=Color3.fromRGB(30,30,35),Accent=Color3.fromRGB(212,175,90),AccentBright=Color3.fromRGB(245,215,140),Text=Color3.fromRGB(240,240,245),TextDim=Color3.fromRGB(140,140,150),Stroke=Color3.fromRGB(45,45,55),Red=Color3.fromRGB(220,70,70),Green=Color3.fromRGB(95,205,145)}
local function new(cls,props) local i=Instance.new(cls); for k,v in pairs(props or {}) do if k~="Parent" then pcall(function() i[k]=v end) end end; if props and props.Parent then i.Parent=props.Parent end; return i end
local function corner(o,r) return new("UICorner",{CornerRadius=UDim.new(0,r or 8),Parent=o}) end
local function stroke(o,c,t) return new("UIStroke",{Color=c or Theme.Stroke,Thickness=t or 1,Transparency=0.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=o}) end
local RealUI={}
function RealUI:Window(titleText,subText)
 local screen=new("ScreenGui",{Name="ZHOAN_Hub",IgnoreGuiInset=true,DisplayOrder=999,ZIndexBehavior=Enum.ZIndexBehavior.Global,ResetOnSpawn=false,Parent=PG})
 local window=new("Frame",{Name="Window",Size=UDim2.fromOffset(700,500),Position=UDim2.new(0.5,0,0.5,0),AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=Theme.BG,BorderSizePixel=0,ClipsDescendants=true,Parent=screen}); corner(window,14); stroke(window,Theme.Accent,1)
 local top=new("Frame",{Size=UDim2.new(1,0,0,50),BackgroundTransparency=1,Parent=window})
 new("TextLabel",{Text=string.format('<font color="#D4AF5A">%s</font> <font color="#F2F2F5">%s</font>',titleText,subText),RichText=true,Font=Enum.Font.GothamBold,TextSize=16,TextColor3=Theme.Text,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(0,220,1,0),Position=UDim2.new(0,20,0,0),Parent=top})
 local performance=new("TextLabel",{Text="FPS: 00  |  MS: 00.0",Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=Theme.Accent,TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=1,Size=UDim2.new(0,190,1,0),Position=UDim2.new(0.5,-95,0,0),Parent=top})
 local clock=new("TextLabel",{Text="00:00:00",Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=Theme.TextDim,TextXAlignment=Enum.TextXAlignment.Right,BackgroundTransparency=1,Size=UDim2.new(0,100,1,0),Position=UDim2.new(1,-155,0,0),Parent=top})
 local close=new("TextButton",{Text="x",Font=Enum.Font.GothamBold,TextSize=20,TextColor3=Theme.TextDim,BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromOffset(28,28),Position=UDim2.new(1,-15,0,11),AnchorPoint=Vector2.new(1,0),AutoButtonColor=false,Parent=top})
 close.MouseButton1Click:Connect(function() screen:Destroy() end)
 local sidebar=new("Frame",{Size=UDim2.new(0,180,1,-75),Position=UDim2.new(0,15,0,60),BackgroundTransparency=1,Parent=window})
 local sideList=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Parent=sidebar}); new("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,Parent=sideList})
 local content=new("Frame",{Size=UDim2.new(1,-215,1,-75),Position=UDim2.new(0,200,0,60),BackgroundTransparency=1,Parent=window})
 local function notify(msg,color)
  local toast=new("TextLabel",{Text=msg,Font=Enum.Font.GothamBold,TextSize=12,TextColor3=color or Theme.Text,BackgroundColor3=Theme.Panel,BackgroundTransparency=0.15,Size=UDim2.new(0,250,0,34),Position=UDim2.new(1,-20,1,-30),AnchorPoint=Vector2.new(1,1),Parent=screen,ZIndex=100}); corner(toast,6)
  task.delay(2.5,function() if toast and toast.Parent then toast:Destroy() end end)
 end
 getgenv()._ZhoanNotify=notify
 local dragging,dragInput,dragStart,startPosition=false,nil,nil,nil
 top.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=input.Position; startPosition=window.Position; input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end) end end)
 top.InputChanged:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then dragInput=input end end)
 local dragConnection=UIS.InputChanged:Connect(function(input) if dragging and input==dragInput then local d=input.Position-dragStart; window.Position=UDim2.new(startPosition.X.Scale,startPosition.X.Offset+d.X,startPosition.Y.Scale,startPosition.Y.Offset+d.Y) end end)
 local tabs={}; local activeTab
 local function makeTab(name)
  local button=new("TextButton",{Text="",BackgroundColor3=Theme.Panel,BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.new(1,0,0,38),AutoButtonColor=false,Parent=sideList}); corner(button,8)
  local label=new("TextLabel",{Text=name:upper(),Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Theme.TextDim,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,-20,1,0),Position=UDim2.new(0,15,0,0),Parent=button})
  local page=new("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,ScrollBarThickness=2,ScrollBarImageColor3=Theme.Stroke,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,BorderSizePixel=0,Parent=content})
  new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,Parent=page}); new("UIPadding",{PaddingRight=UDim.new(0,10),PaddingBottom=UDim.new(0,8),Parent=page})
  local tab={button=button,label=label,page=page}
  local function activate() if activeTab then activeTab.button.BackgroundTransparency=1; activeTab.label.TextColor3=Theme.TextDim; activeTab.page.Visible=false end; activeTab=tab; button.BackgroundTransparency=0.35; button.BackgroundColor3=Theme.Panel; label.TextColor3=Theme.Text; page.Visible=true end
  button.MouseButton1Click:Connect(activate); tabs[name]=tab; if not activeTab then activate() end; return tab
 end
 local api={ScreenGui=screen,Window=window,Tabs=tabs,Notify=notify}
 local function baseElement(page,height) local e=new("Frame",{Size=UDim2.new(1,0,0,height),BackgroundColor3=Theme.Panel,BackgroundTransparency=0.35,BorderSizePixel=0,Parent=page}); corner(e,8); stroke(e); return e end
 function api:AddTab(name) return makeTab(name) end
 function api:AddSection(page,title,desc) local h=new("Frame",{Size=UDim2.new(1,0,0,42),BackgroundTransparency=1,BorderSizePixel=0,Parent=page}); new("TextLabel",{Text=title,Font=Enum.Font.GothamBold,TextSize=14,TextColor3=Theme.Text,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,0,0,20),Parent=h}); new("TextLabel",{Text=desc or "",Font=Enum.Font.GothamMedium,TextSize=10,TextColor3=Theme.TextDim,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,0,0,15),Position=UDim2.new(0,0,0,21),Parent=h}); return h end
 function api:AddToggle(page,text,default,callback)
  local e=baseElement(page,40); new("TextLabel",{Text=text,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Theme.Text,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,-70,1,0),Position=UDim2.new(0,15,0,0),Parent=e})
  local track=new("Frame",{Size=UDim2.fromOffset(36,20),Position=UDim2.new(1,-15,0.5,0),AnchorPoint=Vector2.new(1,0.5),BackgroundColor3=Theme.Track,BorderSizePixel=0,Parent=e}); corner(track,10)
  local knob=new("Frame",{Size=UDim2.fromOffset(14,14),Position=UDim2.new(0,3,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=Theme.TextDim,BorderSizePixel=0,Parent=track}); corner(knob,7)
  local state=default and true or false
  local function render() if state then track.BackgroundColor3=Theme.Accent; knob.Position=UDim2.new(1,-17,0.5,0); knob.BackgroundColor3=Theme.Text else track.BackgroundColor3=Theme.Track; knob.Position=UDim2.new(0,3,0.5,0); knob.BackgroundColor3=Theme.TextDim end end; render()
  new("TextButton",{Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Parent=e}).MouseButton1Click:Connect(function() state=not state; render(); if callback then callback(state) end end)
  return {Set=function(_,v) state=v and true or false; render(); if callback then callback(state) end end, Get=function() return state end}
 end
 function api:AddSlider(page,text,minimum,maximum,default,callback,options)
  options=options or {}; local suffix=options.Suffix or ""; local increment=options.Increment or 0
  local e=baseElement(page,56); new("TextLabel",{Text=text,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Theme.Text,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,-80,0,20),Position=UDim2.new(0,15,0,6),Parent=e})
  local valueLabel=new("TextLabel",{Text=tostring(default)..suffix,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=Theme.Accent,TextXAlignment=Enum.TextXAlignment.Right,BackgroundTransparency=1,Size=UDim2.new(0,60,0,20),Position=UDim2.new(1,-15,0,6),AnchorPoint=Vector2.new(1,0),Parent=e})
  local track=new("Frame",{Size=UDim2.new(1,-30,0,4),Position=UDim2.new(0,15,0,38),BackgroundColor3=Theme.Track,BorderSizePixel=0,Parent=e}); corner(track,2)
  local fill=new("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=Theme.Accent,BorderSizePixel=0,Parent=track}); corner(fill,2)
  local knob=new("Frame",{Size=UDim2.fromOffset(12,12),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0,0,0.5,0),BackgroundColor3=Theme.Text,BorderSizePixel=0,Parent=track}); corner(knob,6)
  local current=default
  local function setValue(v,doCb) v=math.clamp(v,minimum,maximum); if increment>0 then v=math.floor(v/increment+0.5)*increment end; current=v; local pct=(v-minimum)/(maximum-minimum); fill.Size=UDim2.new(pct,0,1,0); knob.Position=UDim2.new(pct,0,0.5,0); valueLabel.Text=tostring(math.floor(v*10)/10)..suffix; if doCb~=false and callback then callback(current) end end; setValue(default,false)
  local isDragging=false
  local function upd(mx) if track.AbsoluteSize.X<=0 then return end; local rel=(mx-track.AbsolutePosition.X)/track.AbsoluteSize.X; setValue(minimum+(maximum-minimum)*math.clamp(rel,0,1),true) end
  track.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then isDragging=true; upd(input.Position.X) end end)
  UIS.InputChanged:Connect(function(input) if isDragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then upd(input.Position.X) end end)
  UIS.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then isDragging=false end end)
  return {Set=function(_,v) setValue(v,true) end, Get=function() return current end}
 end
 function api:AddButton(page,text,callback)
  local e=baseElement(page,40); e.BackgroundTransparency=0.45
  local label=new("TextLabel",{Text=text,Font=Enum.Font.GothamBold,TextSize=12,TextColor3=Theme.Accent,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Parent=e})
  new("TextButton",{Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Parent=e}).MouseButton1Click:Connect(function() if callback then callback() end end)
  return e
 end
 function api:AddDropdown(page,text,options,default,callback)
  local e=baseElement(page,40); new("TextLabel",{Text=text,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Theme.Text,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,-150,1,0),Position=UDim2.new(0,15,0,0),Parent=e})
  local dropButton=new("TextButton",{Text=tostring(default or ""),Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=Theme.Text,BackgroundColor3=Theme.Track,BorderSizePixel=0,Size=UDim2.new(0,120,0,26),Position=UDim2.new(1,-15,0.5,0),AnchorPoint=Vector2.new(1,0.5),AutoButtonColor=false,Parent=e}); corner(dropButton,6)
  local list=new("Frame",{Size=UDim2.new(0,120,0,0),Position=UDim2.new(1,-15,0,42),AnchorPoint=Vector2.new(1,0),BackgroundColor3=Theme.Panel,BorderSizePixel=0,Visible=false,ZIndex=20,Parent=e}); corner(list,6); new("UIListLayout",{Padding=UDim.new(0,2),SortOrder=Enum.SortOrder.LayoutOrder,Parent=list})
  local current=default; local isOpen=false
  local function closeList() isOpen=false; list.Visible=false end
  local function openList() isOpen=true; list.Visible=true; list.Size=UDim2.new(0,120,0,#options*26+8) end
  dropButton.MouseButton1Click:Connect(function() if isOpen then closeList() else openList() end end)
  for _,option in ipairs(options) do local ob=new("TextButton",{Text=tostring(option),Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=Theme.TextDim,BackgroundColor3=Theme.Panel,BackgroundTransparency=0.5,BorderSizePixel=0,Size=UDim2.new(1,0,0,24),AutoButtonColor=false,ZIndex=21,Parent=list}); corner(ob,4); ob.MouseButton1Click:Connect(function() current=option; dropButton.Text=tostring(option); if callback then callback(option) end; closeList() end) end
  return {Get=function() return current end, Set=function(_,v) current=v; dropButton.Text=tostring(v); if callback then callback(v) end end}
 end
 function api:AddColorPicker(page,text,default,callback)
  local e=baseElement(page,110); local current=default or Color3.new(1,1,1); local r,g,b=current.R,current.G,current.B
  new("TextLabel",{Text=text,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Theme.Text,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,-70,0,20),Position=UDim2.new(0,15,0,6),Parent=e})
  local preview=new("Frame",{Size=UDim2.fromOffset(36,20),Position=UDim2.new(1,-15,0,6),AnchorPoint=Vector2.new(1,0),BackgroundColor3=current,BorderSizePixel=0,Parent=e}); corner(preview,4)
  local function apply(rv,gv,bv) r,g,b=rv,gv,bv; current=Color3.new(r,g,b); preview.BackgroundColor3=current; if callback then callback(current) end end
  local function makeChannel(lbl,idx,yOff)
   local val=({r,g,b})[idx]
   new("TextLabel",{Text=lbl,Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Theme.TextDim,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.fromOffset(12,16),Position=UDim2.new(0,15,0,yOff),Parent=e})
   local valLbl=new("TextLabel",{Text=tostring(math.floor(val*255)),Font=Enum.Font.GothamMedium,TextSize=10,TextColor3=Theme.Accent,TextXAlignment=Enum.TextXAlignment.Right,BackgroundTransparency=1,Size=UDim2.fromOffset(30,16),Position=UDim2.new(1,-15,0,yOff),AnchorPoint=Vector2.new(1,0),Parent=e})
   local track=new("Frame",{Size=UDim2.new(1,-85,0,4),Position=UDim2.new(0,36,0,yOff+6),BackgroundColor3=Theme.Track,BorderSizePixel=0,Parent=e}); corner(track,2)
   local fill=new("Frame",{Size=UDim2.new(val,0,1,0),BackgroundColor3=Theme.Accent,BorderSizePixel=0,Parent=track}); corner(fill,2)
   local knob=new("Frame",{Size=UDim2.fromOffset(10,10),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(val,0,0.5,0),BackgroundColor3=Theme.Text,BorderSizePixel=0,Parent=track}); corner(knob,5)
   local isDragging=false
   local function upd(mx) if track.AbsoluteSize.X<=0 then return end; local rel=math.clamp((mx-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1); fill.Size=UDim2.new(rel,0,1,0); knob.Position=UDim2.new(rel,0,0.5,0); valLbl.Text=tostring(math.floor(rel*255)); if idx==1 then apply(rel,g,b) elseif idx==2 then apply(r,rel,b) else apply(r,g,rel) end end
   track.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then isDragging=true; upd(input.Position.X) end end)
   UIS.InputChanged:Connect(function(input) if isDragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then upd(input.Position.X) end end)
   UIS.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then isDragging=false end end)
  end
  makeChannel("R",1,32); makeChannel("G",2,54); makeChannel("B",3,76)
  return {Get=function() return current end, Set=function(_,v) r,g,b=v.R,v.G,v.B; current=v; preview.BackgroundColor3=v; if callback then callback(v) end end}
 end
 return api, {Performance=performance, Clock=clock, Screen=screen, Window=window, DragConnection=dragConnection}
end
local gui, internal = RealUI:Window("ZHOAN", "HUB")
local TabESP  = gui:AddTab("ESP")
local TabAim  = gui:AddTab("Aimbot")
local TabMap  = gui:AddTab("Map ESP")
local TabMisc = gui:AddTab("Misc")
local TabGuns = gui:AddTab("Guns Mod")
gui:AddSection(TabESP.page, "MAIN")
gui:AddToggle(TabESP.page, "ESP Enabled", CFG.espEnabled, function(v) CFG.espEnabled = v end)
gui:AddSlider(TabESP.page, "Max Distance", 100, 10000, CFG.espMaxDist, function(v) CFG.espMaxDist = v end, {Suffix="m", Increment=100})
gui:AddSection(TabESP.page, "BOX")
gui:AddToggle(TabESP.page, "Box 2D", CFG.espBox, function(v) CFG.espBox = v end)
gui:AddSlider(TabESP.page, "Box Thickness", 1, 5, CFG.espBoxThick, function(v) CFG.espBoxThick = v end, {Increment=1})
gui:AddSection(TabESP.page, "INFO")
gui:AddToggle(TabESP.page, "Name", CFG.espName, function(v) CFG.espName = v end)
gui:AddToggle(TabESP.page, "Distance", CFG.espDist, function(v) CFG.espDist = v end)
gui:AddToggle(TabESP.page, "Weapon", CFG.espWeapon, function(v) CFG.espWeapon = v end)
gui:AddSection(TabESP.page, "TRACER")
gui:AddToggle(TabESP.page, "Tracer", CFG.espTracer, function(v) CFG.espTracer = v end)
gui:AddDropdown(TabESP.page, "Tracer Position", {"Bottom","Middle","Top"}, CFG.espTracerPos, function(o) CFG.espTracerPos = o end)
gui:AddSlider(TabESP.page, "Tracer Thickness", 1, 5, CFG.espTracerThickness, function(v) CFG.espTracerThickness = v end, {Increment=1})
gui:AddColorPicker(TabESP.page, "Tracer Color", CFG.espTracerColor, function(c) CFG.espTracerColor = c end)
gui:AddSection(TabESP.page, "COLORS")
gui:AddToggle(TabESP.page, "Team Check", CFG.espTeamCheck, function(v) CFG.espTeamCheck = v end)
gui:AddColorPicker(TabESP.page, "Enemy Color", CFG.espEnemyColor, function(c) CFG.espEnemyColor = c end)
gui:AddColorPicker(TabESP.page, "Team Color", CFG.espTeamColor, function(c) CFG.espTeamColor = c end)
gui:AddToggle(TabESP.page, "Rainbow ESP", CFG.espRainbow, function(v) CFG.espRainbow = v end)
gui:AddSection(TabESP.page, "SKELETON")
gui:AddToggle(TabESP.page, "Skeleton ESP", CFG.skelEnabled, function(v) CFG.skelEnabled = v end)
gui:AddColorPicker(TabESP.page, "Skeleton Color", CFG.skelColor, function(c) CFG.skelColor = c end)
gui:AddToggle(TabESP.page, "Use Team Color", CFG.skelTeamColor, function(v) CFG.skelTeamColor = v end)
gui:AddSlider(TabESP.page, "Skeleton Thickness", 1, 5, CFG.skelThick, function(v) CFG.skelThick = v end, {Increment=1})
gui:AddSection(TabESP.page, "CHAMS")
gui:AddToggle(TabESP.page, "Chams Enabled", CFG.chamsEnabled, function(v) CFG.chamsEnabled = v end)
gui:AddColorPicker(TabESP.page, "Chams Enemy Color", CFG.chamsEnemyColor, function(c) CFG.chamsEnemyColor = c end)
gui:AddColorPicker(TabESP.page, "Chams Team Color", CFG.chamsTeamColor, function(c) CFG.chamsTeamColor = c end)
gui:AddSlider(TabESP.page, "Chams Transparency", 0, 0.9, CFG.chamsFillTrans, function(v) CFG.chamsFillTrans = v end, {Increment=0.1})
gui:AddSection(TabESP.page, "DEAD BODY ESP (players only)")
gui:AddToggle(TabESP.page, "Dead Body ESP", CFG.corpseEsp, function(v) CFG.corpseEsp = v end)
gui:AddSlider(TabESP.page, "Max Distance", 100, 5000, CFG.corpseMaxDist, function(v) CFG.corpseMaxDist = v end, {Suffix="m", Increment=100})
gui:AddToggle(TabESP.page, "Show Name", CFG.corpseShowName, function(v) CFG.corpseShowName = v end)
gui:AddToggle(TabESP.page, "Show Distance", CFG.corpseShowDist, function(v) CFG.corpseShowDist = v end)
gui:AddColorPicker(TabESP.page, "Corpse Color", CFG.corpseColor, function(c) CFG.corpseColor = c end)
gui:AddSection(TabESP.page, "VEHICLE ESP")
gui:AddToggle(TabESP.page, "Vehicle ESP", CFG.vehEsp, function(v) CFG.vehEsp = v end)
gui:AddSlider(TabESP.page, "Vehicle ESP Distance", 100, 10000, CFG.vehDist, function(v) CFG.vehDist = v end, {Suffix="m", Increment=100})
gui:AddSection(TabAim.page, "MAIN")
gui:AddToggle(TabAim.page, "Aimbot Enabled", CFG.aimEnabled, function(v) CFG.aimEnabled = v end)
gui:AddButton(TabAim.page, "CAPTURE AIM KEY (press any key/mouse)", function() task.delay(0.2, function() listeningForKey = true; gui.Notify("Press any key or mouse button...", Theme.Accent) end) end)
gui:AddDropdown(TabAim.page, "Aim Mode", {"Hold","Toggle"}, CFG.aimMode, function(o) CFG.aimMode = o; aimToggleState = false end)
gui:AddSection(TabAim.page, "TARGET")
gui:AddDropdown(TabAim.page, "Aim Part", {"Head","UpperTorso","LowerTorso","HumanoidRootPart"}, CFG.aimTarget, function(o) CFG.aimTarget = o end)
gui:AddDropdown(TabAim.page, "Priority", {"FOV","Distance"}, CFG.aimPriority, function(o) CFG.aimPriority = o end)
gui:AddSlider(TabAim.page, "FOV Radius", 10, 600, CFG.aimFOV, function(v) CFG.aimFOV = v end, {Suffix="px", Increment=5})
gui:AddToggle(TabAim.page, "Show FOV", CFG.aimShowFOV, function(v) CFG.aimShowFOV = v end)
gui:AddSection(TabAim.page, "CHECKS")
gui:AddToggle(TabAim.page, "Team Check", CFG.aimTeamCheck, function(v) CFG.aimTeamCheck = v end)
gui:AddToggle(TabAim.page, "Wall Check", CFG.aimWallCheck, function(v) CFG.aimWallCheck = v end)
gui:AddSection(TabAim.page, "PREDICTION")
gui:AddToggle(TabAim.page, "Prediction", CFG.aimPrediction, function(v) CFG.aimPrediction = v end)
gui:AddSection(TabAim.page, "SILENT AIM (RAGE by default)")
gui:AddToggle(TabAim.page, "Silent Aim Enabled", CFG.silentEnabled, function(v) CFG.silentEnabled = v end)
gui:AddDropdown(TabAim.page, "Silent Mode", {"Always","HoldKey","OnAim"}, CFG.silentMode, function(o) CFG.silentMode = o end)
gui:AddButton(TabAim.page, "CAPTURE SILENT KEY (press any key/mouse)", function() task.delay(0.2, function() listeningForSilentKey = true; gui.Notify("Press any key or mouse button for Silent Aim...", Theme.Accent) end) end)
gui:AddDropdown(TabAim.page, "Silent Part", {"Head","UpperTorso","LowerTorso","HumanoidRootPart","Closest"}, CFG.silentTarget, function(o) CFG.silentTarget = o end)
gui:AddDropdown(TabAim.page, "Silent Priority", {"FOV","Distance"}, CFG.silentPriority, function(o) CFG.silentPriority = o end)
gui:AddSlider(TabAim.page, "Silent FOV Radius", 10, 800, CFG.silentFOV, function(v) CFG.silentFOV = v end, {Suffix="px", Increment=5})
gui:AddSlider(TabAim.page, "Silent Hit Chance", 10, 100, CFG.silentHitChance, function(v) CFG.silentHitChance = v end, {Suffix="%", Increment=5})
gui:AddSlider(TabAim.page, "Silent Max Angle", 10, 360, CFG.silentMaxAngle, function(v) CFG.silentMaxAngle = v end, {Suffix="deg", Increment=5})
gui:AddSlider(TabAim.page, "Silent Max Distance", 50, 2000, CFG.silentMaxDistance, function(v) CFG.silentMaxDistance = v end, {Suffix="m", Increment=50})
gui:AddToggle(TabAim.page, "Silent Team Check", CFG.silentTeamCheck, function(v) CFG.silentTeamCheck = v end)
gui:AddToggle(TabAim.page, "Silent Wall Check", CFG.silentWallCheck, function(v) CFG.silentWallCheck = v end)
gui:AddToggle(TabAim.page, "Silent Prediction", CFG.silentPrediction, function(v) CFG.silentPrediction = v end)
gui:AddToggle(TabAim.page, "Silent Target Zombies", CFG.silentTargetZombies, function(v) CFG.silentTargetZombies = v end)
gui:AddToggle(TabAim.page, "Silent Show FOV", CFG.silentShowFOV, function(v) CFG.silentShowFOV = v end)
gui:AddColorPicker(TabAim.page, "Silent FOV Color", CFG.silentFOVColor, function(c) CFG.silentFOVColor = c end)
gui:AddButton(TabAim.page, "SILENT: PRESET RAGE", function() CFG.silentFOV=350; CFG.silentHitChance=100; CFG.silentTarget="Head"; CFG.silentWallCheck=false; CFG.silentMaxAngle=360; CFG.silentMaxDistance=1000; CFG.silentFOVColor=Color3.fromRGB(255,0,0); gui.Notify("Silent Aim: RAGE", Theme.Accent) end)
gui:AddButton(TabAim.page, "SILENT: PRESET LEGIT", function() CFG.silentFOV=100; CFG.silentHitChance=80; CFG.silentTarget="UpperTorso"; CFG.silentWallCheck=true; CFG.silentMaxAngle=25; CFG.silentMaxDistance=500; CFG.silentFOVColor=Color3.fromRGB(255,255,255); gui.Notify("Silent Aim: LEGIT", Theme.Accent) end)
gui:AddSection(TabAim.page, "TRIGGERBOT")
gui:AddToggle(TabAim.page, "Triggerbot", CFG.tbEnabled, function(v) CFG.tbEnabled = v end)
gui:AddSlider(TabAim.page, "Max Distance", 10, 1000, CFG.tbMaxDist, function(v) CFG.tbMaxDist = v end, {Suffix="m", Increment=10})
gui:AddToggle(TabAim.page, "Require Lock", CFG.tbRequireLock, function(v) CFG.tbRequireLock = v end)
gui:AddToggle(TabAim.page, "Raycast Check", CFG.tbRaycast, function(v) CFG.tbRaycast = v end)
gui:AddSection(TabAim.page, "WALLBANG (origin rewrite)")
gui:AddToggle(TabAim.page, "Wallbang Enabled", CFG.wbEnabled, function(v) CFG.wbEnabled = v; wbLog("enabled=%s", tostring(v)) end)
gui:AddSlider(TabAim.page, "Origin Offset", 0.25, 6, CFG.wbOffset, function(v) CFG.wbOffset = v end, {Suffix=" studs", Increment=0.25})
gui:AddSlider(TabAim.page, "Min Gap (muro->target)", 0.25, 6, CFG.wbMinGap, function(v) CFG.wbMinGap = v end, {Suffix=" studs", Increment=0.25})
gui:AddSlider(TabAim.page, "Max Origin Shift", 5, 2000, CFG.wbMaxShift, function(v) CFG.wbMaxShift = v end, {Suffix=" studs", Increment=5})
gui:AddSlider(TabAim.page, "Wallbang Max Distance", 50, 3000, CFG.wbMaxDist, function(v) CFG.wbMaxDist = v end, {Suffix=" studs", Increment=50})
gui:AddButton(TabAim.page, "WALLBANG LONG RANGE PRESET", function() CFG.wbEnabled=true; CFG.wbOffset=0.5; CFG.wbMinGap=0.5; CFG.wbMaxShift=500; CFG.wbMaxDist=2500; CFG.silentWallCheck=false; CFG.silentMaxDistance=3000; CFG.silentHitChance=100; CFG.silentMaxAngle=360; CFG.silentFOV=350; CFG.silentTeamCheck=false; CFG.wbDebug=true; wbLog("preset long range: off=0.5 gap=0.5 cap=500 maxDist=2500 silentMax=3000"); gui.Notify("Wallbang LONG RANGE", Theme.Green) end)
gui:AddButton(TabAim.page, "WALLBANG TEST MAX (tutto aperto)", function()
    CFG.wbEnabled=true; CFG.wbOffset=0.5; CFG.wbMinGap=0.5; CFG.wbMaxShift=2500; CFG.wbMaxDist=3000; CFG.wbDebug=true
    CFG.silentEnabled=true; CFG.silentMode="Always"; CFG.silentHitChance=100; CFG.silentMaxAngle=360; CFG.silentFOV=360
    CFG.silentMaxDistance=3000; CFG.silentTeamCheck=false; CFG.silentWallCheck=false; CFG.silentTarget="Head"; CFG.silentPrediction=true
    wbLog("TEST MAX: off=0.5 gap=0.5 cap=2500 maxDist=3000 silentMax=3000 FOV=360 always")
    gui.Notify("WALLBANG TEST MAX: spara dietro un muro", Theme.Accent)
end)
gui:AddToggle(TabAim.page, "Wallbang Debug (console)", CFG.wbDebug, function(v) CFG.wbDebug = v end)
gui:AddButton(TabAim.page, "COPY WALLBANG LOG (clipboard+file)", function()
    local txt, copied = wbExportLog()
    gui.Notify(copied and ("Log copiato ("..#WB_LOG.." righe)") or ("Log scritto in AR2_wallbang_log.txt ("..#WB_LOG.." righe)"), copied and Theme.Green or Theme.Accent)
end)
gui:AddButton(TabAim.page, "CLEAR WALLBANG LOG", function() WB_LOG = {}; gui.Notify("Log wallbang pulito", Theme.Accent) end)
gui:AddSection(TabMap.page, "MAIN")
gui:AddToggle(TabMap.page, "Map ESP Enabled", CFG.mapEnabled, function(v) CFG.mapEnabled = v end)
gui:AddSection(TabMap.page, "PLAYERS")
gui:AddToggle(TabMap.page, "Show Players", CFG.mapPlayers, function(v) CFG.mapPlayers = v end)
gui:AddSlider(TabMap.page, "Player Distance", 100, 10000, CFG.mapPlayerDist, function(v) CFG.mapPlayerDist = v end, {Suffix="m", Increment=100})
gui:AddToggle(TabMap.page, "Show Player Names", CFG.mapShowNames, function(v) CFG.mapShowNames = v end)
gui:AddToggle(TabMap.page, "Show Player Weapons", CFG.mapShowWeapons, function(v) CFG.mapShowWeapons = v end)
gui:AddSection(TabMap.page, "VEHICLES")
gui:AddToggle(TabMap.page, "Show Vehicles", CFG.mapVehicles, function(v) CFG.mapVehicles = v end)
gui:AddSlider(TabMap.page, "Vehicle Distance", 100, 10000, CFG.mapVehDist, function(v) CFG.mapVehDist = v end, {Suffix="m", Increment=100})
gui:AddToggle(TabMap.page, "Show Vehicle Names", CFG.mapShowVehNames, function(v) CFG.mapShowVehNames = v end)
gui:AddColorPicker(TabMap.page, "Vehicle Color", CFG.mapVehColor, function(c) CFG.mapVehColor = c end)
gui:AddSection(TabMisc.page, "VISUALS")
gui:AddToggle(TabMisc.page, "Fullbright (loop)", CFG.fullbright, function(v) CFG.fullbright = v; applyVisuals() end)
gui:AddToggle(TabMisc.page, "No Fog", CFG.noFog, function(v) CFG.noFog = v; applyVisuals() end)
gui:AddSection(TabMisc.page, "DASH - FORWARD")
gui:AddButton(TabMisc.page, "CAPTURE DASH HOTKEY (default G)", function() task.delay(0.2, function() listeningForDashKey = true; gui.Notify("Press the key for Dash...", Theme.Accent) end) end)
gui:AddSlider(TabMisc.page, "Dash Distance", 10, 35, CFG.dashDistance, function(v) CFG.dashDistance = v end, {Suffix=" studs", Increment=1})
gui:AddButton(TabMisc.page, "DASH NOW forward", function() dashForward() end)
gui:AddSection(TabMisc.page, "MULTI JUMP")
gui:AddToggle(TabMisc.page, "Multi Jump", CFG.mjEnabled, function(v) CFG.mjEnabled = v; mjUsed = 0 end)
gui:AddSlider(TabMisc.page, "Jumps", 1, 4, CFG.mjJumps, function(v) CFG.mjJumps = v; if mjUsed > v then mjUsed = v end end, {Suffix=" jumps", Increment=1})

-- ============================================================
-- TAB GUNS MOD UI
-- ============================================================
gui:AddSection(TabGuns.page, "RECOIL & SPREAD")
gui:AddToggle(TabGuns.page, "No Recoil", gunFlags.NoRecoil, function(v) gunApplyFlag("NoRecoil", v) end)
gui:AddToggle(TabGuns.page, "No Spread", gunFlags.NoSpread, function(v) gunApplyFlag("NoSpread", v) end)
gui:AddSection(TabGuns.page, "HANDLING")
gui:AddToggle(TabGuns.page, "No Sway", gunFlags.NoSway, function(v) gunApplyFlag("NoSway", v) end)
gui:AddToggle(TabGuns.page, "No Crosshair Expansion", gunFlags.NoCrosshair, function(v) gunApplyFlag("NoCrosshair", v) end)
gui:AddToggle(TabGuns.page, "No Flinch", gunFlags.NoFlinch, function(v) gunApplyFlag("NoFlinch", v) end)
gui:AddToggle(TabGuns.page, "Instant Equip", gunFlags.InstantEquip, function(v) gunApplyFlag("InstantEquip", v) end)
gui:AddSection(TabGuns.page, "PROJECTILE & FIRE")
gui:AddToggle(TabGuns.page, "No Bullet Drop", gunFlags.NoBulletDrop, function(v) gunApplyFlag("NoBulletDrop", v) end)

gui:AddSection(TabMisc.page, "SCRIPT")
gui:AddButton(TabMisc.page, "KILL SCRIPT", function() if getgenv().ZhoanHubKill then getgenv().ZhoanHubKill() end end)
getgenv().ZhoanHubKill = function()
    for _,c in ipairs(St.conns) do pcall(function() c:Disconnect() end) end
    for _,d in ipairs(St.draws) do pcall(function() d:Remove() end) end
    for _,f in ipairs(St.cleanups) do pcall(f) end
    pcall(function() internal.DragConnection:Disconnect() end)
    pcall(function() internal.Screen:Destroy() end)
    clearMarkers()
    for _,d in pairs(St.vehEsp) do if d.bb then pcall(function() d.bb:Destroy() end) end end
    getgenv()._ZhoanNotify = nil
    getgenv().ZhoanHubKill = nil
end
local frameCount, fps, lastFpsUpdate = 0, 60, os.clock()
local fpsConnection = RunService.RenderStepped:Connect(function() frameCount += 1; local now = os.clock(); if now - lastFpsUpdate >= 0.25 then fps = math.floor(frameCount / (now - lastFpsUpdate) + 0.5); frameCount = 0; lastFpsUpdate = now end end)
local alive = true
task.spawn(function() while alive and internal.Screen.Parent do local ping = "00.0"; pcall(function() ping = string.format("%.1f", Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end); internal.Performance.Text = string.format("FPS: %02d  |  MS: %s", fps, ping); local t = os.date("*t"); internal.Clock.Text = string.format("%02d:%02d:%02d", t.hour, t.min, t.sec); task.wait(0.25) end end)
local keyConnection = UIS.InputBegan:Connect(function(input, processed) if not processed and input.KeyCode == Enum.KeyCode.RightControl and internal.Screen.Parent then internal.Window.Visible = not internal.Window.Visible end end)
internal.Screen.Destroying:Connect(function() alive = false; pcall(function() fpsConnection:Disconnect(); keyConnection:Disconnect() end) end)
gui.Notify("AR2 loaded "..AR2_VERSION.." | WB off="..tostring(CFG.wbOffset).." gap="..tostring(CFG.wbMinGap), Theme.Green)
