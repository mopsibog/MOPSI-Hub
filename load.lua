local COLORS = {
	Background = Color3.fromRGB(15, 15, 15),
	Shape = Color3.fromRGB(200, 200, 200),
	TextDefault = Color3.fromRGB(0, 0, 0),
}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MopsiHubLoader_Dark"
screenGui.Parent = playerGui
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(1, 0, 1, 0)
mainFrame.BackgroundColor3 = COLORS.Background
mainFrame.BackgroundTransparency = 1
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Visible = true
mainFrame.Parent = screenGui

local backgroundAnimFrame = Instance.new("Frame")
backgroundAnimFrame.Size = UDim2.new(1, 0, 1, 0)
backgroundAnimFrame.BackgroundTransparency = 1
backgroundAnimFrame.ZIndex = 1
backgroundAnimFrame.Parent = mainFrame

local function createShape()
	local shape = Instance.new("Frame")
	local size = math.random(50, 150)
	shape.Size = UDim2.new(0, size, 0, size)

	local side = math.random(1, 4)
	if side == 1 then
		shape.Position = UDim2.new(-0.2, 0, math.random(), 0)
	elseif side == 2 then
		shape.Position = UDim2.new(1.2, 0, math.random(), 0)
	elseif side == 3 then
		shape.Position = UDim2.new(math.random(), 0, -0.2, 0)
	else
		shape.Position = UDim2.new(math.random(), 0, 1.2, 0)
	end

	shape.BackgroundColor3 = COLORS.Shape
	shape.BackgroundTransparency = 0.9
	shape.BorderSizePixel = 0
	shape.Rotation = math.random(0, 360)

	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, math.random(5, 30))
	uiCorner.Parent = shape

	shape.Parent = backgroundAnimFrame

	local randomTargetX = math.random(20, 80) / 100
	local randomTargetY = math.random(20, 80) / 100
	local tweenInfo = TweenInfo.new(math.random(10, 20), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(shape, tweenInfo, {
		Position = UDim2.new(randomTargetX, 0, randomTargetY, 0),
		Rotation = shape.Rotation + math.random(90, 360),
		BackgroundTransparency = 0.8,
	}):Play()
end

for _ = 1, 5 do
	createShape()
end

local textLabel = Instance.new("TextLabel")
textLabel.Size = UDim2.new(1, 0, 0, 220)
textLabel.Position = UDim2.new(0, 0, 0.5, -110)
textLabel.BackgroundTransparency = 1
textLabel.TextColor3 = COLORS.TextDefault
textLabel.TextStrokeTransparency = 0.3
textLabel.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
textLabel.TextSize = 36
textLabel.Font = Enum.Font.SourceSansBold
textLabel.ZIndex = 2
local function setStatus(msg)
	textLabel.Text = "MOPSI-Hub\nby FAUST\n\n" .. msg
end

textLabel.Text = "MOPSI-Hub\nby FAUST\n\nПроверка версии..."
textLabel.TextTransparency = 1
textLabel.Parent = mainFrame

local blinkConnection = RunService.RenderStepped:Connect(function()
	local val = math.abs(math.sin(tick() * 4)) * 90
	textLabel.TextColor3 = Color3.fromRGB(val, val, val)
end)

TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.15 }):Play()
TweenService:Create(textLabel, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()

local BASE_DIR = "MOPSI-Hub"
local LOCAL_SCRIPT = BASE_DIR .. "/mopsi.lua"
local LOCAL_VERSION = BASE_DIR .. "/version.txt"
local VERSION_URL = "https://raw.githubusercontent.com/mopsibog/MOPSI-Hub/refs/heads/main/version.txt"
local SCRIPT_URL = "https://raw.githubusercontent.com/mopsibog/MOPSI-Hub/refs/heads/main/mopsi.lua"

local function trimVersion(raw)
	if type(raw) ~= "string" then
		return nil
	end
	local clean = raw:gsub("^\239\187\191", ""):gsub("%s+", "")
	if clean == "" or #clean > 64 then
		return nil
	end
	local lower = clean:lower()
	if lower:sub(1, 1) == "<" or lower:find("^404:") then
		return nil
	end
	if not clean:match("^[%w%.%-_]+$") then
		return nil
	end
	return clean
end

local function fetchUrl(url, cacheTag)
	local sep = url:find("?", 1, true) and "&" or "?"
	local fullUrl = url .. sep .. "t=" .. tostring(os.time()) .. (cacheTag and ("&v=" .. tostring(cacheTag)) or "")
	local ok, body = pcall(function()
		return game:HttpGet(fullUrl)
	end)
	if ok and type(body) == "string" and body ~= "" then
		return body
	end
	local req = request or http_request or (syn and syn.request)
	if req then
		local rOk, res = pcall(req, { Url = fullUrl, Method = "GET" })
		if rOk and type(res) == "table" and (res.StatusCode == nil or (res.StatusCode >= 200 and res.StatusCode < 300)) and type(res.Body) == "string" and res.Body ~= "" then
			return res.Body
		end
	end
	return nil
end

local function compileScript(code)
	if type(code) ~= "string" or #code < 200 then
		return nil, "Пустой или слишком короткий файл скрипта"
	end
	local low = code:sub(1, 64):lower()
	if low:find("^%s*<") or low:find("^%s*404:") then
		return nil, "Получена страница ошибки вместо скрипта"
	end
	return loadstring(code)
end

local hasFS = isfolder and makefolder and isfile and readfile and writefile

local success, result = pcall(function()
	setStatus("Проверка версии...")

	local remoteRaw = fetchUrl(VERSION_URL)
	local remoteVer = trimVersion(remoteRaw)

	if hasFS then
		if not isfolder(BASE_DIR) then
			pcall(makefolder, BASE_DIR)
		end

		local hasLocalScript = isfile(LOCAL_SCRIPT)
		local localVer = nil
		if isfile(LOCAL_VERSION) then
			local okVer, rawVer = pcall(readfile, LOCAL_VERSION)
			if okVer then
				localVer = trimVersion(rawVer)
			end
		end

		if remoteVer and hasLocalScript and localVer == remoteVer then
			local okRead, cachedCode = pcall(readfile, LOCAL_SCRIPT)
			local cachedFn = okRead and compileScript(cachedCode) or nil
			if cachedFn then
				setStatus("Запуск (" .. remoteVer .. ")...")
				return cachedFn()
			end
		end

		if remoteVer then
			if hasLocalScript then
				if localVer and localVer ~= "" then
					setStatus("Обновление (" .. localVer .. " -> " .. remoteVer .. ")...")
				else
					setStatus("Обновление (" .. remoteVer .. ")...")
				end
			else
				setStatus("Скачивание (" .. remoteVer .. ")...")
			end

			local newCode = fetchUrl(SCRIPT_URL, remoteVer)
			local compiledFn, compileErr = compileScript(newCode)
			if compiledFn then
				if hasLocalScript and delfile then
					pcall(delfile, LOCAL_SCRIPT)
				end
				pcall(writefile, LOCAL_SCRIPT, newCode)
				pcall(writefile, LOCAL_VERSION, remoteVer)
				setStatus("Запуск...")
				return compiledFn()
			elseif hasLocalScript then
				local okRead, cachedCode = pcall(readfile, LOCAL_SCRIPT)
				local fallbackFn = okRead and compileScript(cachedCode) or nil
				if fallbackFn then
					setStatus("Ошибка обновления, запуск кэша...")
					return fallbackFn()
				end
				error(compileErr or "Не удалось загрузить обновление")
			else
				error(compileErr or "Не удалось скачать скрипт")
			end
		else
			if hasLocalScript then
				local okRead, cachedCode = pcall(readfile, LOCAL_SCRIPT)
				local cachedFn = okRead and compileScript(cachedCode) or nil
				if cachedFn then
					setStatus("Офлайн-запуск" .. (localVer and (" (" .. localVer .. ")") or "") .. "...")
					return cachedFn()
				end
			end

			setStatus("Загрузка...")
			local directCode = fetchUrl(SCRIPT_URL)
			local directFn, directErr = compileScript(directCode)
			if not directFn then
				error(directErr or "Не удалось подключиться к GitHub")
			end
			pcall(writefile, LOCAL_SCRIPT, directCode)
			return directFn()
		end
	else
		setStatus("Загрузка" .. (remoteVer and (" (" .. remoteVer .. ")") or "") .. "...")
		local content = fetchUrl(SCRIPT_URL, remoteVer)
		local fn, compileErr = compileScript(content)
		if not fn then
			error(compileErr or "Не удалось загрузить скрипт")
		end
		return fn()
	end
end)

if success then
	setStatus("Загружено успешно!")
else
	setStatus("Ошибка загрузки скрипта!")
	textLabel.TextStrokeColor3 = Color3.fromRGB(255, 0, 0)
	warn("Mopsi Loader Ошибка: " .. tostring(result))
end

task.wait(success and 0.45 or 1.8)

TweenService:Create(textLabel, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
local fadeOut = TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
fadeOut:Play()
fadeOut.Completed:Connect(function()
	blinkConnection:Disconnect()
	screenGui:Destroy()
end)
