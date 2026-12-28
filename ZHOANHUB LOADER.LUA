--[[ ============================================================
  ZHOANHUB LOADER  —  questo è l'UNICO file che sta su GitHub.
  Non contiene logica dell'hub, non contiene chiavi API, non contiene il tuo codice.

  Uso, identico a prima:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/.../ZHOANHUB%20LOADER.LUA"))("LA-TUA-CHIAVE")()

  Contiene il controllo executor: la lista degli executor supportati sta su GitHub
  (executors.json), quindi si cambia lì senza pubblicare una nuova build dell'hub.
  La build dell'hub (payload) resta quella pubblicata sul server, presa come prima.
============================================================ ]]

local API = "https://zhoanhub-api.zhoanhub-bot-worker.workers.dev/hub"
-- La build non è più scritta qui: il loader la chiede al server (action "manifest").
-- Se il server non risponde si usa questo fallback.
local FALLBACK_BUILD = 59

-- Executor supportati: GitHub -> cache locale -> fallback offline.
local EXECUTORS_URL = "https://raw.githubusercontent.com/ZHOANHUB/ZHOANHUB/refs/heads/main/executors.json"
-- v2: ignore the old cache file left on user disks (stale list with Dapper).
local EXECUTORS_CACHE = "zhoanhub_executors_v2.json"
local FALLBACK_EXECUTORS = { "Potassium", "Real", "Volcano", "Madium" }

-- anti doppia esecuzione
if getgenv and getgenv().__zhoan_running then
	return warn("[ZHOAN] hub già in esecuzione")
end
if getgenv then getgenv().__zhoan_running = true end

local function stop(msg)
	if getgenv then getgenv().__zhoan_running = nil end
	warn("[ZHOAN] " .. tostring(msg))
	return nil
end

-- ---------------------------- HTTP ----------------------------
local doRequest =
	(syn and syn.request)
	or (http and http.request)
	or http_request
	or request

if not doRequest then
	return stop("executor senza API HTTP (request)")
end

local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local function post(payload)
	local ok, res = pcall(doRequest, {
		Url = API,
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = HttpService:JSONEncode(payload),
	})
	if not ok or type(res) ~= "table" or not res.Body then
		return nil, "http_failed"
	end
	local okDecode, decoded = pcall(HttpService.JSONDecode, HttpService, res.Body)
	if not okDecode then
		return nil, "bad_response"
	end
	return decoded
end

-- ---------------------------- HWID ----------------------------
local function readHwid()
	local candidates = {
		gethwid and gethwid(),
		syn and syn.get_hwid and syn.get_hwid(),
		getgenv and getgenv().HWID,
	}
	for _, v in ipairs(candidates) do
		if type(v) == "string" and #v > 0 then
			return v
		end
	end
	-- fallback: file locale (persistente per installazione)
	if isfile and readfile and isfile("zhoanhub.hwid") then
		local saved = readfile("zhoanhub.hwid")
		if type(saved) == "string" and #saved > 0 then
			return saved
		end
	end
	local generated = "gen-" .. tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
	if writefile then
		pcall(writefile, "zhoanhub.hwid", generated)
	end
	return generated
end

-- ---------------------------- KEY -----------------------------
-- 1) argomento del loadstring   2) file locale "zhoanhub.key"
local function readKey(arg)
	if type(arg) == "string" and #arg > 0 then
		return arg
	end
	if isfile and readfile and isfile("zhoanhub.key") then
		local saved = readfile("zhoanhub.key")
		if type(saved) == "string" and #saved > 0 then
			return (saved:gsub("%s+", ""))
		end
	end
	return nil
end

-- ------------------------ EXECUTOR CHECK ------------------------
local function getExecutorName()
	local result = "Unknown"

	pcall(function()
		if identifyexecutor then
			result = identifyexecutor()
		elseif getexecutorname then
			result = getexecutorname()
		end
	end)

	if type(result) ~= "string" or result == "" then
		result = "Unknown"
	end

	return result
end

local function normalizeExecutorName(value)
	return (string.lower(tostring(value or "")):gsub("[^%w]", ""))
end

-- Accepts {"supported":[...]} (or "executors"), or a bare array. Entries may be
-- strings or {name = "..."}. Anything malformed returns nil so the caller can
-- fall back instead of treating a broken download as "nobody is supported".
local function parseExecutorList(text)
	if type(text) ~= "string" or text == "" then return nil end

	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	if not ok or type(decoded) ~= "table" then return nil end

	local source = decoded.supported or decoded.executors or decoded
	if type(source) ~= "table" then return nil end

	local list, seen = {}, {}
	for _, item in ipairs(source) do
		local name = type(item) == "table" and item.name or item
		if type(name) == "string" then
			name = name:match("^%s*(.-)%s*$")
			if name ~= "" and #name <= 40 then
				local key = normalizeExecutorName(name)
				if key ~= "" and not seen[key] then
					seen[key] = true
					table.insert(list, name)
					if #list >= 32 then break end
				end
			end
		end
	end

	if #list == 0 then return nil end
	return list
end

-- GitHub first, then the last downloaded copy, then the offline default.
local function loadSupportedExecutors()
	local ok, body = pcall(function()
		return game:HttpGet(EXECUTORS_URL)
	end)

	local remote = ok and parseExecutorList(body) or nil
	if remote then
		if writefile then
			pcall(writefile, EXECUTORS_CACHE, body)
		end
		return remote
	end

	if readfile and isfile then
		local cachedOk, cached = pcall(function()
			if isfile(EXECUTORS_CACHE) then
				return readfile(EXECUTORS_CACHE)
			end
		end)
		local list = cachedOk and parseExecutorList(cached) or nil
		if list then return list end
	end

	return FALLBACK_EXECUTORS
end

local function isExecutorSupported(name, list)
	local wanted = normalizeExecutorName(name)
	if wanted == "" then return false end

	for _, allowed in ipairs(list or FALLBACK_EXECUTORS) do
		local key = normalizeExecutorName(allowed)
		if wanted == key or string.find(wanted, key, 1, true) then
			return true
		end
	end

	return false
end

-- ---------------------- GATE (hub palette) ----------------------
-- Same look as the hub: #111 ground, #141414 panels, #222 chips, white accent
-- (or the accent preset the user picked inside the hub). Language is read from
-- the hub config file too, so the gate speaks the same language as the hub.
local PALETTE = {
	BG = Color3.fromRGB(10, 10, 10),
	Panel = Color3.fromRGB(20, 20, 20),
	PanelHover = Color3.fromRGB(28, 28, 28),
	Track = Color3.fromRGB(34, 34, 34),
	Text = Color3.fromRGB(237, 237, 237),
	TextDim = Color3.fromRGB(122, 122, 122),
	Stroke = Color3.fromRGB(38, 38, 38),
	StrokeHover = Color3.fromRGB(112, 112, 112),
	Red = Color3.fromRGB(224, 92, 92),
}

local ACCENT_PRESETS = {
	mono = { Color3.fromRGB(236, 236, 236), Color3.fromRGB(255, 255, 255) },
	gold = { Color3.fromRGB(212, 175, 90), Color3.fromRGB(245, 215, 140) },
	blue = { Color3.fromRGB(80, 160, 240), Color3.fromRGB(150, 205, 255) },
	purple = { Color3.fromRGB(160, 110, 230), Color3.fromRGB(205, 170, 255) },
	mint = { Color3.fromRGB(60, 190, 170), Color3.fromRGB(130, 230, 210) },
	red = { Color3.fromRGB(225, 85, 85), Color3.fromRGB(250, 150, 150) },
	pink = { Color3.fromRGB(230, 110, 170), Color3.fromRGB(255, 170, 210) },
}

local STRINGS = {
	en = {
		Body = "This executor is not on the supported list. ZHOAN HUB may not work correctly.\nyou could get banned in the game you executed it IF u continue",
		Detected = "DETECTED EXECUTOR",
		Supported = "SUPPORTED EXECUTORS",
		RunAnyway = "RUN ANYWAY",
		Close = "CLOSE",
	},
	it = {
		Body = "Questo executor non è nella lista di quelli supportati. ZHOAN HUB potrebbe non funzionare correttamente.",
		Detected = "EXECUTOR RILEVATO",
		Supported = "EXECUTOR SUPPORTATI",
		RunAnyway = "ESEGUI COMUNQUE",
		Close = "CHIUDI",
	},
	fr = {
		Body = "Cet exécuteur ne figure pas dans la liste des exécuteurs pris en charge. ZHOAN HUB peut ne pas fonctionner correctement.",
		Detected = "EXÉCUTEUR DÉTECTÉ",
		Supported = "EXÉCUTEURS PRIS EN CHARGE",
		RunAnyway = "LANCER QUAND MÊME",
		Close = "FERMER",
	},
	es = {
		Body = "Este executor no está en la lista de ejecutores compatibles. ZHOAN HUB podría no funcionar correctamente.",
		Detected = "EXECUTOR DETECTADO",
		Supported = "EXECUTORES COMPATIBLES",
		RunAnyway = "EJECUTAR IGUAL",
		Close = "CERRAR",
	},
	pt = {
		Body = "Este executor não está na lista de executores suportados. O ZHOAN HUB pode não funcionar corretamente.",
		Detected = "EXECUTOR DETECTADO",
		Supported = "EXECUTORES SUPORTADOS",
		RunAnyway = "EXECUTAR MESMO ASSIM",
		Close = "FECHAR",
	},
}

local function readHubPreferences()
	local prefs = { lang = "en", accent = "mono" }

	local ok, result = pcall(function()
		if not (readfile and isfile) then return nil end
		local player = game:GetService("Players").LocalPlayer
		local name = player and player.Name or ""
		local file = "ZhoanHub_V2_" .. name .. ".json"
		if not isfile(file) then return nil end
		return HttpService:JSONDecode(readfile(file))
	end)

	if ok and type(result) == "table" then
		if type(result.Language) == "string" and STRINGS[result.Language] then
			prefs.lang = result.Language
		end
		if type(result.AccentId) == "string" and ACCENT_PRESETS[result.AccentId] then
			prefs.accent = result.AccentId
		end
	end

	return prefs
end

local function toHex(color)
	return string.format(
		"#%02X%02X%02X",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5)
	)
end

local function new(className, properties)
	local instance = Instance.new(className)

	for key, value in pairs(properties or {}) do
		if key ~= "Parent" then
			pcall(function()
				instance[key] = value
			end)
		end
	end

	if properties and properties.Parent then
		instance.Parent = properties.Parent
	end

	return instance
end

local function corner(object, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 10), Parent = object })
end

local function stroke(object, color, thickness, transparency)
	return new("UIStroke", {
		Color = color or PALETTE.Stroke,
		Thickness = thickness or 1,
		Transparency = transparency == nil and 0.5 or transparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = object,
	})
end

local function tween(object, duration, properties, style)
	if not object or not object.Parent then return end

	local animation = TweenService:Create(
		object,
		TweenInfo.new(duration or 0.2, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		properties
	)

	animation:Play()
	return animation
end

local function attachPress(controller, target, amount)
	local pressScale = new("UIScale", { Scale = 1, Parent = target })

	controller.MouseButton1Down:Connect(function()
		tween(pressScale, 0.09, { Scale = amount or 0.985 })
	end)

	local function release()
		tween(pressScale, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	controller.MouseButton1Up:Connect(release)
	controller.MouseLeave:Connect(release)

	return pressScale
end

local function makeDraggable(handle, target)
	local dragging, dragStart, startPosition = false, nil, nil

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then

			dragging = true
			dragStart = input.Position
			startPosition = target.Position

			local changed
			changed = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					changed:Disconnect()
				end
			end)
		end
	end)

	return UserInputService.InputChanged:Connect(function(input)
		if dragging and (
			input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		) then
			local delta = input.Position - dragStart

			target.Position = UDim2.new(
				startPosition.X.Scale, startPosition.X.Offset + delta.X,
				startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
			)
		end
	end)
end

local function getParentGui()
	local parent = game:GetService("CoreGui")

	pcall(function()
		if gethui then
			parent = gethui()
		end
	end)

	return parent
end

local function showExecutorGate(executorName, supportedList, onConfirm)
	local prefs = readHubPreferences()
	local strings = STRINGS[prefs.lang] or STRINGS.en
	local preset = ACCENT_PRESETS[prefs.accent] or ACCENT_PRESETS.mono

	local Theme = {
		BG = PALETTE.BG,
		Panel = PALETTE.Panel,
		PanelHover = PALETTE.PanelHover,
		Track = PALETTE.Track,
		Text = PALETTE.Text,
		TextDim = PALETTE.TextDim,
		Stroke = PALETTE.Stroke,
		StrokeHover = PALETTE.StrokeHover,
		Red = PALETTE.Red,
		Accent = preset[1],
		AccentBright = preset[2],
	}

	local screen = new("ScreenGui", {
		Name = "ZHOAN_ExecGate",
		IgnoreGuiInset = true,
		DisplayOrder = 10001,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = getParentGui(),
	})

	local shade = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Parent = screen,
	})

	local frame = new("Frame", {
		Size = UDim2.fromOffset(460, 360),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Theme.BG,
		BorderSizePixel = 0,
		Parent = shade,
	})

	corner(frame, 22)
	stroke(frame, Theme.Accent, 1, 0.72)

	local frameScale = new("UIScale", { Scale = 0.92, Parent = frame })
	tween(frameScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)

	-- Header in the same cut as the key gate: brand first, page second.
	new("TextLabel", {
		Text = '<font color="' .. toHex(Theme.Accent) .. '">ZHOAN</font>  /  EXECUTOR',
		RichText = true,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -48, 0, 24),
		Position = UDim2.fromOffset(24, 24),
		Parent = frame,
	})

	new("Frame", {
		Size = UDim2.new(1, -48, 0, 1),
		Position = UDim2.fromOffset(24, 60),
		BackgroundColor3 = Theme.Stroke,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = frame,
	})

	-- Detected executor card.
	local card = new("Frame", {
		Size = UDim2.new(1, -48, 0, 70),
		Position = UDim2.fromOffset(24, 76),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Parent = frame,
	})

	corner(card, 14)
	stroke(card, Theme.Stroke, 1, 0.25)

	new("TextLabel", {
		Text = strings.Detected,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -32, 0, 12),
		Position = UDim2.fromOffset(16, 14),
		Parent = card,
	})

	new("TextLabel", {
		Text = string.upper(tostring(executorName or "Unknown")),
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -56, 0, 22),
		Position = UDim2.fromOffset(16, 32),
		Parent = card,
	})

	local dot = new("Frame", {
		Size = UDim2.fromOffset(8, 8),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		BackgroundColor3 = Theme.Red,
		BorderSizePixel = 0,
		Parent = card,
	})

	corner(dot, 4)

	new("TextLabel", {
		Text = strings.Body,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Theme.Text,
		TextTransparency = 0.1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -48, 0, 42),
		Position = UDim2.fromOffset(24, 160),
		Parent = frame,
	})

	new("TextLabel", {
		Text = strings.Supported,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -48, 0, 12),
		Position = UDim2.fromOffset(24, 210),
		Parent = frame,
	})

	-- Supported executors as chips, pulled from the GitHub list so the on-screen
	-- names always match the check above.
	local chips = new("Frame", {
		Size = UDim2.new(1, -48, 0, 28),
		Position = UDim2.fromOffset(24, 230),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = frame,
	})

	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = chips,
	})

	for index, name in ipairs(supportedList or FALLBACK_EXECUTORS) do
		if index > 6 then break end

		local chip = new("Frame", {
			Size = UDim2.new(0, 0, 0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = index,
			BackgroundColor3 = Theme.Track,
			BorderSizePixel = 0,
			Parent = chips,
		})

		corner(chip, 9)
		stroke(chip, Theme.Stroke, 1, 0.3)

		new("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			Parent = chip,
		})

		new("TextLabel", {
			Text = name,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Center,
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Parent = chip,
		})
	end

	local closeButton = new("TextButton", {
		Text = strings.Close,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(201, 44),
		Position = UDim2.fromOffset(24, 292),
		AutoButtonColor = false,
		Parent = frame,
	})

	corner(closeButton, 12)
	local closeStroke = stroke(closeButton, Theme.Stroke, 1, 0.3)

	local confirmButton = new("TextButton", {
		Text = strings.RunAnyway,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Theme.BG,
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(201, 44),
		Position = UDim2.fromOffset(235, 292),
		AutoButtonColor = false,
		Parent = frame,
	})

	corner(confirmButton, 12)
	attachPress(confirmButton, confirmButton, 0.97)
	attachPress(closeButton, closeButton, 0.97)

	closeButton.MouseEnter:Connect(function()
		tween(closeButton, 0.12, { BackgroundColor3 = Theme.PanelHover })
		tween(closeStroke, 0.12, { Color = Theme.StrokeHover })
	end)

	closeButton.MouseLeave:Connect(function()
		tween(closeButton, 0.12, { BackgroundColor3 = Theme.Panel })
		tween(closeStroke, 0.12, { Color = Theme.Stroke })
	end)

	confirmButton.MouseEnter:Connect(function()
		tween(confirmButton, 0.12, { BackgroundColor3 = Theme.AccentBright })
	end)

	confirmButton.MouseLeave:Connect(function()
		tween(confirmButton, 0.12, { BackgroundColor3 = Theme.Accent })
	end)

	local dragConnection = makeDraggable(frame, frame)

	screen.Destroying:Connect(function()
		if dragConnection then
			dragConnection:Disconnect()
		end
	end)

	local finished = false

	local function dismiss(confirmed)
		if finished then return end
		finished = true

		tween(frameScale, 0.18, { Scale = 0.95 })
		tween(shade, 0.18, { BackgroundTransparency = 1 })

		-- Fade every layer, not just the frame background, so labels and strokes
		-- go out together instead of lingering for a frame.
		for _, item in ipairs(screen:GetDescendants()) do
			if item:IsA("TextLabel") or item:IsA("TextButton") then
				tween(item, 0.18, { TextTransparency = 1 })
			end
			if (item:IsA("Frame") or item:IsA("TextButton")) and item.BackgroundTransparency < 1 then
				tween(item, 0.18, { BackgroundTransparency = 1 })
			end
			if item:IsA("UIStroke") then
				tween(item, 0.18, { Transparency = 1 })
			end
		end

		task.delay(0.22, function()
			if screen.Parent then
				screen:Destroy()
			end

			if confirmed then
				onConfirm()
			else
				-- Let the loader run again without rejoining the server.
				if getgenv then
					getgenv().__zhoan_running = nil
				end
			end
		end)
	end

	closeButton.MouseButton1Click:Connect(function()
		dismiss(false)
	end)

	confirmButton.MouseButton1Click:Connect(function()
		dismiss(true)
	end)
end

-- ---------------------------- HUB RUN ----------------------------
-- The published hub (build 54) still carries its own executor gate at startup.
-- When the user already confirmed here, the first executor lookup the hub makes
-- gets a supported name so the popup does not ask twice; every later lookup
-- returns the real executor name (the hub shows it in its sidebar). If a future
-- hub build drops that internal gate, this shim turns itself off.
local function silenceHubGate(source, supportedName, realName)
	if type(source) ~= "string" or not string.find(source, "showExecutorGate", 1, true) then
		return
	end

	local env = (getgenv and getgenv()) or _G
	local key = env.identifyexecutor ~= nil and "identifyexecutor"
		or (env.getexecutorname ~= nil and "getexecutorname")
		or "identifyexecutor"

	local real = env[key]
	local answered = false

	env[key] = function(...)
		if not answered then
			answered = true
			return supportedName
		end

		if type(real) == "function" then
			local ok, name = pcall(real, ...)
			if ok and type(name) == "string" and name ~= "" then
				return name
			end
		end

		return realName
	end
end

local function runHub(key, bypass)
	local hwid = readHwid()

	-- 1) qual è l'ultima build pubblicata? (niente più numeri da aggiornare a mano)
	local manifest = post({ action = "manifest", hwid = hwid })
	local BUILD = tonumber(manifest and manifest.build) or FALLBACK_BUILD
	if BUILD <= 0 then
		BUILD = FALLBACK_BUILD
	end

	local auth = post({ action = "auth", key = key, hwid = hwid, build = BUILD })
	if not auth then
		return stop("server non raggiungibile")
	end
	if not auth.ok then
		if auth.reason == "outdated" then
			return stop("script non aggiornato (min build " .. tostring(auth.min_build) .. ")")
		end
		if auth.reason == "guild_required" then
			return stop(
				"devi essere nel server Discord ZHOANHUB per usare la chiave"
					.. (auth.join_url and (" -> " .. tostring(auth.join_url)) or "")
			)
		end
		return stop("accesso negato: " .. tostring(auth.reason))
	end

	-- Espone la sessione all'hub: cosi' il hub non richiede la chiave una seconda volta
	-- e usa lo stesso token per scaricare gli script di gioco dal backend.
	if getgenv then
		getgenv().__ZHOAN = {
			token = auth.token,
			exp = tonumber(auth.exp_unix) or (os.time() + 840),
			hwid = hwid,
			build = BUILD,
		}
	end

	local doc = post({ action = "payload", token = auth.token, hwid = hwid, build = BUILD })
	if not doc or not doc.ok or type(doc.source) ~= "string" then
		return stop("payload non disponibile: " .. tostring(doc and doc.reason or "errore"))
	end

	local chunk, err = loadstring(doc.source)
	if not chunk then
		return stop("errore di caricamento: " .. tostring(err))
	end

	if bypass then
		silenceHubGate(doc.source, bypass.supportedName, bypass.realName)
	end

	local ok, runErr = pcall(chunk)
	if not ok then
		return stop("errore in esecuzione: " .. tostring(runErr))
	end
end

-- ---------------------------- BOOT ------------------------------
local function bootstrap(...)
	local key = readKey(...)
	if not key then
		return stop('chiave mancante. Usa: loadstring(...)("LA-TUA-CHIAVE")()')
	end

	-- Executor check before anything touches the network: if the user does not
	-- want to run on an unsupported executor, the key is never sent.
	local supported = loadSupportedExecutors()
	local executorName = getExecutorName()

	if isExecutorSupported(executorName, supported) then
		return runHub(key, nil)
	end

	showExecutorGate(executorName, supported, function()
		runHub(key, {
			supportedName = supported[1] or executorName,
			realName = executorName,
		})
	end)
end

bootstrap(...)
