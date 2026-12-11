--[[ ============================================================
  ZHOANHUB LOADER  ÔÇö  questo ├¿ l'UNICO file che sta su GitHub.
  Non contiene logica, non contiene chiavi API, non contiene il tuo codice.

  Uso, identico a prima:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/.../ZHOANHUB%20LOADER.LUA"))("LA-TUA-CHIAVE")()

  Chi apre il raw vede solo questo file: non vale niente.
  Il codice vero arriva solo dopo auth, gi├á offuscato e con watermark.
============================================================ ]]

local API = "https://hieihwrpclqfbabnelfj.supabase.co/functions/v1/hub"
-- La build non ├¿ pi├╣ scritta qui: il loader la chiede al server (action "manifest").
-- Se il server non risponde si usa questo fallback.
local FALLBACK_BUILD = 42

-- anti doppia esecuzione
if getgenv and getgenv().__zhoan_running then
	return warn("[ZHOAN] hub gi├á in esecuzione")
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

-- ---------------------------- RUN -----------------------------
local function main(...)
	local key = readKey(...)
	if not key then
		return stop('chiave mancante. Usa: loadstring(...)("LA-TUA-CHIAVE")()')
	end

	local hwid = readHwid()

	-- 1) qual ├¿ l'ultima build pubblicata? (niente pi├╣ numeri da aggiornare a mano)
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

	local ok, runErr = pcall(chunk)
	if not ok then
		return stop("errore in esecuzione: " .. tostring(runErr))
	end
end

main(...)
