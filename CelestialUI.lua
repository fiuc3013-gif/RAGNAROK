--[[
	CELESTIALUI v1.0.0 - biblioteca completa em arquivo unico (.lua)
	Inclui: Core, ThemeManager, WindowManager, ElementRegistry, CallbackBridge,
	LayoutManager, Renderer, 10 componentes nativos e adaptadores WindUI, Rayfield e Fluent.
	Nao depende de nenhum outro arquivo do projeto.

	Carregamento no executor:
		local CelestialUI = loadstring(game:HttpGet("<url-raw-do-CelestialUI.lua>"))()

	Uso basico:
		local Window = CelestialUI:CreateWindow({ Name = "Meu Painel" })
		CelestialUI:InstallAdapter("WindUI") -- opcional: "WindUI", "Rayfield" ou "Fluent"
]]

local Modules = {}

Modules["Adapters/Fluent"] = function(require)
--!strict
-- CelestialUI / Adapter Fluent (compatível com a API do Fluent)
-- Permite usar a API do Fluent renderizando na interface do CelestialUI

local Core = require("Core")
local Renderer = require("Renderer")
local Components = require("Components")
local ThemeManager = require("ThemeManager")
local WindowManager = require("WindowManager")
local UserInputService = game:GetService("UserInputService")

local Fluent = {
	Name = "Fluent",
	Version = "1.0.0-adapter",
	Options = {},
	Unloaded = false,
	SupportedElements = { "Button", "Paragraph", "Toggle", "Slider", "Dropdown", "Colorpicker", "Keybind", "Input" },
}

local MOUSE_KEYS: { [string]: Enum.UserInputType } = {
	MB1 = Enum.UserInputType.MouseButton1,
	MB2 = Enum.UserInputType.MouseButton2,
	MB3 = Enum.UserInputType.MouseButton3,
}

local function parseKey(value: any): (Enum.KeyCode?, Enum.UserInputType?, string)
	if typeof(value) == "EnumItem" then
		local okKey, isKey = pcall(function()
			return value.EnumType == Enum.KeyCode
		end)
		if okKey and isKey then
			return value, nil, value.Name
		end
		local okMouse, isMouse = pcall(function()
			return value.EnumType == Enum.UserInputType
		end)
		if okMouse and isMouse then
			local name = "MB1"
			if value == Enum.UserInputType.MouseButton2 then name = "MB2" end
			if value == Enum.UserInputType.MouseButton3 then name = "MB3" end
			return nil, value, name
		end
	end
	if type(value) == "string" then
		local mouse = MOUSE_KEYS[value]
		if mouse then
			return nil, mouse, value
		end
		local ok, key = pcall(function()
			return (Enum.KeyCode :: any)[value]
		end)
		if ok and typeof(key) == "EnumItem" then
			return key, nil, key.Name
		end
	end
	return nil, nil, tostring(value or "")
end

local function registerOption(element: any, name: any)
	local key = name
	if type(key) ~= "string" or key == "" then
		key = Core.GenerateId("Option")
	end
	Fluent.Options[key] = element
	element.OptionName = key
	return key
end

local function attachOnChanged(element: any)
	element._FluentChanged = {}
	element.OnChanged = function(self: any, callback: any)
		if type(callback) ~= "function" then return end
		table.insert(self._FluentChanged, callback)
	end
	element._RunChanged = function(self: any)
		for _, callback in self._FluentChanged do
			pcall(callback, self.Value, self.Transparency)
		end
	end
end

local function makeOnClick(element: any)
	element._FluentClick = {}
	element.OnClick = function(self: any, callback: any)
		if type(callback) ~= "function" then return end
		table.insert(self._FluentClick, callback)
	end
	element._RunClick = function(self: any, ...: any)
		for _, callback in self._FluentClick do
			pcall(callback, ...)
		end
	end
end

local function valueCallback(element: any, original: any)
	return function(...: any)
		if type(original) == "function" then
			task.spawn(original, ...)
		end
		if element._RunChanged then
			task.spawn(element._RunChanged, element)
		end
	end
end

-- ============================================================================
-- ELEMENTOS COMPATÍVEIS
-- ============================================================================

local function addButton(section: any, opts: any)
	opts = opts or {}
	local element: any = Components.Create("Button", section, {
		Title = opts.Title or opts.Name or "Botão",
		Description = opts.Description,
		Callback = opts.Callback,
	})
	if element then
		attachOnChanged(element)
		makeOnClick(element)
		local originalOnClick = element.Callbacks.OnClick
		element.Callbacks.OnClick = function(...: any)
			if type(originalOnClick) == "function" then
				task.spawn(originalOnClick, ...)
			end
			element:_RunClick(...)
		end
		registerOption(element, opts.Name)
	end
	return element
end

local function addParagraph(section: any, opts: any)
	opts = opts or {}
	if type(opts) == "string" then
		opts = { Content = opts }
	end
	local element: any = Components.Create("Paragraph", section, {
		Title = opts.Title,
		Content = opts.Content or "",
	})
	return element
end

local function addToggle(section: any, name: any, opts: any)
	opts = opts or {}
	local element: any = Components.Create("Toggle", section, {
		Title = opts.Title or tostring(name or "Toggle"),
		Description = opts.Description,
		Default = opts.Default == true,
		Callback = nil,
	})
	if not element then return nil end
	attachOnChanged(element)
	element.Value = element:GetValue()
	element.Callback = opts.Callback
	local originalSet = element.SetValue
	element.SetValue = function(self: any, value: any)
		originalSet(self, value)
	end
	element.Callbacks.Changed = function(enabled: any)
		element.Value = enabled == true
		if type(opts.Callback) == "function" then
			task.spawn(opts.Callback, element.Value)
		end
		element:_RunChanged()
	end
	registerOption(element, name)
	return element
end

local function addSlider(section: any, name: any, opts: any)
	opts = opts or {}
	local minV = tonumber(opts.Min) or 0
	local maxV = tonumber(opts.Max) or 100
	local rounding = tonumber(opts.Rounding) or 1
	local step = if rounding > 0 then 1 / (10 ^ (rounding - 1)) else 1
	local element: any = Components.Create("Slider", section, {
		Title = opts.Title or tostring(name or "Slider"),
		Description = opts.Description,
		Min = minV,
		Max = maxV,
		Default = tonumber(opts.Default) or minV,
		Increment = opts.Increment or step,
		Suffix = opts.Suffix,
		Callback = nil,
	})
	if not element then return nil end
	attachOnChanged(element)
	element.Value = element:GetValue()
	element.Callbacks.Changed = function(value: any)
		element.Value = tonumber(value) or element.Value
		if type(opts.Callback) == "function" then
			task.spawn(opts.Callback, element.Value)
		end
		element:_RunChanged()
	end
	registerOption(element, name)
	return element
end

local function addDropdown(section: any, name: any, opts: any)
	opts = opts or {}
	local multi = opts.Multi == true
	local values = opts.Values or {}
	local default = opts.Default
	if multi then
		if type(default) ~= "table" then
			default = {}
		else
			-- Aceita tanto lista quanto mapa { [opcao] = true }
			local list: { string } = {}
			for k, v in default do
				if type(v) == "string" and v ~= "true" and v ~= "false" then
					table.insert(list, v)
				elseif type(v) == "boolean" then
					if v == true and type(k) == "string" then
						table.insert(list, k)
					end
				elseif type(k) == "number" and type(v) == "string" then
					table.insert(list, v)
				end
			end
			default = list
		end
	else
		if type(default) == "number" and values[default] then
			default = values[default]
		end
		if type(default) ~= "string" then
			default = nil
		end
	end

	local element: any = Components.Create("Dropdown", section, {
		Title = opts.Title or tostring(name or "Dropdown"),
		Description = opts.Description,
		Options = values,
		Multi = multi,
		Default = default,
		Callback = nil,
	})
	if not element then return nil end
	attachOnChanged(element)

	local function toMap(list: any): any
		local map: { [string]: boolean } = {}
		if type(list) == "table" then
			for _, item in list do
				if type(item) == "string" then
					map[item] = true
				end
			end
		end
		return map
	end

	local function normalizeIncoming(value: any): any
		if multi then
			if type(value) == "table" then
				-- Mapa ou lista: o componente nativo aceita ambos
				return value
			end
			return {}
		end
		return value
	end

	local nativeSet = element.SetValue
	local nativeGet = element.GetValue

	if multi then
		element.Value = toMap(element:GetValue())
	end

	element.SetValue = function(self: any, value: any)
		nativeSet(self, normalizeIncoming(value))
		if multi then
			self.Value = toMap(nativeGet(self))
		else
			self.Value = nativeGet(self)
		end
	end

	element.GetValue = function(self: any)
		local result = nativeGet(self)
		if multi then
			return toMap(result)
		end
		return result
	end

	element.Callbacks.Changed = function(value: any)
		if multi then
			element.Value = toMap(value)
		else
			element.Value = value
		end
		if type(opts.Callback) == "function" then
			if multi then
				task.spawn(opts.Callback, toMap(value))
			else
				task.spawn(opts.Callback, value)
			end
		end
		element:_RunChanged()
	end

	registerOption(element, name)
	return element
end

local function addColorpicker(section: any, name: any, opts: any)
	opts = opts or {}
	local transparency = opts.Transparency
	local element: any = Components.Create("Colorpicker", section, {
		Title = opts.Title or tostring(name or "Colorpicker"),
		Description = opts.Description,
		Default = opts.Default,
		Transparency = if type(transparency) == "number" then transparency else nil,
		Callback = nil,
	})
	if not element then return nil end
	attachOnChanged(element)
	element.Value = element:GetValue()
	element.Transparency = element.Transparency or 0

	local originalSet = element.SetValue
	element.SetValue = function(self: any, value: any)
		originalSet(self, value)
		self.Value = self:GetValue()
	end
	element.SetValueRGB = element.SetValue

	element.Callbacks.Changed = function(color: any, alpha: any)
		element.Value = color
		element.Transparency = alpha or element.Transparency or 0
		if type(opts.Callback) == "function" then
			task.spawn(opts.Callback, element.Value, element.Transparency)
		end
		element:_RunChanged()
	end
	registerOption(element, name)
	return element
end

local function addInput(section: any, name: any, opts: any)
	opts = opts or {}
	local element: any = Components.Create("Input", section, {
		Title = opts.Title or tostring(name or "Input"),
		Description = opts.Description,
		Default = opts.Default,
		Placeholder = opts.Placeholder,
		Numeric = opts.Numeric == true,
		Callback = nil,
	})
	if not element then return nil end
	attachOnChanged(element)
	element.Value = element:GetValue()
	element.Callbacks.Changed = function(value: any)
		element.Value = tostring(value or "")
		-- O componente Input já emite "Changed" ao perder o foco (compatível com Finished = true)
		if type(opts.Callback) == "function" then
			task.spawn(opts.Callback, element.Value)
		end
		element:_RunChanged()
	end
	registerOption(element, name)
	return element
end

local KEYBIND_MODES = { Toggle = true, Hold = true, Always = true }

local function addKeybind(section: any, name: any, opts: any)
	opts = opts or {}
	local mode = opts.Mode
	if not KEYBIND_MODES[mode] then
		mode = "Toggle"
	end
	local initialKey, initialMouse, keyName = parseKey(opts.Default or "G")

	local state: { mode: string, key: Enum.KeyCode?, mouse: Enum.UserInputType?, name: string, active: boolean, held: boolean } = {
		mode = mode,
		key = initialKey,
		mouse = initialMouse,
		name = keyName,
		active = false,
		held = false,
	}

	local element: any = Components.Create("Keybind", section, {
		Title = opts.Title or tostring(name or "Keybind"),
		Description = opts.Description,
		Default = initialKey or Enum.KeyCode.G,
		Callback = nil,
		ChangedCallback = nil,
	})
	if not element then return nil end
	attachOnChanged(element)
	makeOnClick(element)

	element.Value = state.name
	element.Mode = state.mode

	local function updatePill()
		local pill = element._Refs and element._Refs.Pill
		if pill and pill.Parent then
			pill.Text = state.name
		end
	end

	local function fireCallback(value: boolean)
		if type(opts.Callback) == "function" then
			task.spawn(opts.Callback, value)
		end
	end

	local function isPressed(input: InputObject): boolean
		if input.UserInputType == Enum.UserInputType.Keyboard and state.key and input.KeyCode == state.key then
			return true
		end
		if state.mouse and input.UserInputType == state.mouse then
			return true
		end
		return false
	end

	element.Cleaner:Add(UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if element._Destroyed or gameProcessed then return end
		if not isPressed(input) then return end
		if state.mode == "Toggle" then
			state.active = not state.active
			fireCallback(state.active)
			element:_RunClick(state.active)
		else
			state.held = true
			state.active = true
			fireCallback(true)
			if state.mode == "Always" then
				element:_RunClick(true)
			end
		end
	end))

	element.Cleaner:Add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if element._Destroyed then return end
		if not isPressed(input) then return end
		if state.mode ~= "Toggle" then
			state.held = false
			state.active = false
			fireCallback(false)
			if state.mode == "Always" then
				element:_RunClick(false)
			end
		end
	end))

	local function applyKey(keyCode: Enum.KeyCode?, mouse: Enum.UserInputType?, displayName: string)
		state.key = keyCode
		state.mouse = mouse
		state.name = displayName
		state.active = false
		state.held = false
		element.Value = displayName
		updatePill()
	end

	local nativeSet = element.SetValue
	element.SetValue = function(self: any, value: any, newMode: any)
		local keyCode, mouse, display = parseKey(value)
		if not keyCode and not mouse then return end
		if newMode and KEYBIND_MODES[newMode] then
			state.mode = newMode
			self.Mode = newMode
		end
		if keyCode then
			nativeSet(self, keyCode)
		end
		applyKey(keyCode, mouse, display)
	end

	element.GetValue = function(self: any)
		return state.name
	end

	element.GetState = function(self: any): boolean
		return state.active
	end

	element.Callbacks.Changed = function(newKey: any)
		local code, mouse, display = parseKey(newKey)
		applyKey(code, mouse, display)
		if type(opts.ChangedCallback) == "function" then
			task.spawn(opts.ChangedCallback, newKey)
		end
		element:_RunChanged()
	end

	updatePill()
	registerOption(element, name)
	return element
end

-- ============================================================================
-- JANELA
-- ============================================================================

local FluentAPI = {}
FluentAPI.__index = FluentAPI

function FluentAPI:CreateWindow(settings: any)
	settings = settings or {}
	local size = Vector2.new(720, 460)
	local rawSize = settings.Size
	if typeof(rawSize) == "Vector2" then
		size = rawSize
	elseif typeof(rawSize) == "UDim2" then
		size = Vector2.new(rawSize.X.Offset + (if rawSize.X.Scale > 0 then Core.GetViewportSize().X * rawSize.X.Scale else 0), rawSize.Y.Offset + (if rawSize.Y.Scale > 0 then Core.GetViewportSize().Y * rawSize.Y.Scale else 0))
	end

	local themeName = settings.Theme
	if type(themeName) == "string" then
		if themeName == "Dark" then themeName = "Celestial Dark" end
		if themeName == "Light" then themeName = "Celestial Light" end
	else
		themeName = nil
	end

	local window: any = Renderer:CreateWindow({
		Name = settings.Title or "Fluent",
		Subtitle = settings.SubTitle,
		Size = size,
		Keybind = settings.MinimizeKey or Enum.KeyCode.RightShift,
		FooterText = settings.FooterText,
		Theme = themeName and ThemeManager:GetTheme(themeName) or nil,
	})
	if not window then return nil end

	local nativeSelectTab = window.SelectTab

	function window:AddTab(config: any)
		config = config or {}
		local tab: any = self:CreateTab({
			Title = config.Title or "Aba",
			Icon = config.Icon,
		})
		local section: any = nil
		local function getSection()
			if not section or not section.Frame then
				section = tab:AddSection({ Title = config.Title or "Geral" })
			end
			return section
		end
		function tab:AddButton(opts: any)
			return addButton(getSection(), opts)
		end
		function tab:AddParagraph(opts: any)
			return addParagraph(getSection(), opts)
		end
		function tab:AddToggle(name: any, opts: any)
			return addToggle(getSection(), name, opts)
		end
		function tab:AddSlider(name: any, opts: any)
			return addSlider(getSection(), name, opts)
		end
		function tab:AddDropdown(name: any, opts: any)
			return addDropdown(getSection(), name, opts)
		end
		function tab:AddColorpicker(name: any, opts: any)
			return addColorpicker(getSection(), name, opts)
		end
		function tab:AddInput(name: any, opts: any)
			return addInput(getSection(), name, opts)
		end
		function tab:AddKeybind(name: any, opts: any)
			return addKeybind(getSection(), name, opts)
		end
		return tab
	end

	function window:SelectTab(target: any)
		if type(target) == "number" then
			local tab = self.Tabs[target]
			if tab then
				nativeSelectTab(self, tab)
			end
			return
		end
		nativeSelectTab(self, target)
	end

	function window:Dialog(dialog: any)
		dialog = dialog or {}
		local ui = self._Ui
		if not ui or not self.MainFrame then return end
		local overlayName = "FluentDialog"
		local existing = self.MainFrame:FindFirstChild(overlayName)
		if existing then existing:Destroy() end

		local overlay = Core.Create("Frame", {
			Name = overlayName,
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 100,
		}) :: Frame
		overlay.Parent = self.MainFrame

		local card = Core.Create("Frame", {
			Name = "DialogCard",
			Size = UDim2.new(0, 340, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(30, 24, 14),
			BorderSizePixel = 0,
			ZIndex = 101,
		}) :: Frame
		local theme = self.CurrentTheme or ThemeManager.CurrentTheme
		local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 10) })
		corner.Parent = card
		local stroke = Core.Create("UIStroke", {
			Color = theme.Colors.Border,
			Thickness = 1,
			Transparency = 0.25,
		})
		stroke.Parent = card
		local pad = Core.Create("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 12),
		})
		pad.Parent = card
		local layout = Core.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		})
		layout.Parent = card
		theme = self.CurrentTheme or ThemeManager.CurrentTheme
		ThemeManager:Bind(self, card, "BackgroundColor3", "Panel", "BackgroundTransparency", "Panel")
		ThemeManager:Bind(self, stroke, "Color", "Border")

		local title = Core.Create("TextLabel", {
			Name = "Title",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			Text = dialog.Title or "Diálogo",
			TextXAlignment = Enum.TextXAlignment.Left,
		}) :: TextLabel
		title.Parent = card
		ThemeManager:Bind(self, title, "TextColor3", "Text")

		local content = Core.Create("TextLabel", {
			Name = "Content",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			Text = dialog.Content or "",
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		}) :: TextLabel
		content.Parent = card
		ThemeManager:Bind(self, content, "TextColor3", "SubText")

		local buttonsFrame = Core.Create("Frame", {
			Name = "Buttons",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundTransparency = 1,
		}) :: Frame
		buttonsFrame.Parent = card
		local buttonsLayout = Core.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		})
		buttonsLayout.Parent = buttonsFrame

		local buttons = dialog.Buttons or { { Title = "OK" } }
		for index, info in buttons do
			local button = Core.Create("TextButton", {
				Name = "DialogButton_" .. index,
				Size = UDim2.new(0, 92, 1, 0),
				BackgroundColor3 = theme.Colors.Card,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = tostring(info.Title or "OK"),
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
			}) :: TextButton
			local bCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 7) })
			bCorner.Parent = button
			local bStroke = Core.Create("UIStroke", {
				Color = theme.Colors.Border,
				Thickness = 1,
				Transparency = 0.35,
			})
			bStroke.Parent = button
			ThemeManager:Bind(self, button, "BackgroundColor3", "Card", "BackgroundTransparency", "Card", 0.2)
			ThemeManager:Bind(self, button, "TextColor3", "Text")
			ThemeManager:Bind(self, bStroke, "Color", "Border")
			button.Parent = buttonsFrame
			button.Activated:Connect(function()
				overlay:Destroy()
				if type(info.Callback) == "function" then
					local ok, err = pcall(info.Callback)
					if not ok then
						warn("[CelestialUI/Fluent] Erro no diálogo: " .. tostring(err))
					end
				end
			end)
		end

		card.Parent = overlay
	end

	WindowManager:SetActiveWindow(window)
	return window
end

function FluentAPI:Notify(config: any)
	config = config or {}
	local content = tostring(config.Content or "")
	if config.SubContent and config.SubContent ~= "" then
		content = content .. "\n" .. tostring(config.SubContent)
	end
	Renderer:Notify({
		Title = config.Title or "Fluent",
		Content = content,
		Duration = config.Duration,
	})
end

function FluentAPI:Destroy()
	Fluent.Unloaded = true
	Fluent.Options = {}
	WindowManager:CloseAllWindows()
	Renderer:DestroyNotifications()
end

function Fluent.IsCompatible(detected: any): boolean
	if type(detected) ~= "table" then return false end
	if detected._isCelestialAdapter and detected.Name == "Fluent" then return true end
	if detected.CreateWindow and detected.Notify and detected.Options then return true end
	return false
end

function Fluent.New()
	Fluent.Options = {}
	Fluent.Unloaded = false
	return setmetatable({ _isCelestialAdapter = true, Name = "Fluent", Version = Fluent.Version, Options = Fluent.Options }, FluentAPI)
end

return Fluent
end

Modules["Adapters"] = function(require)
--!strict
-- CelestialUI Adapters / Init
-- Registro e instalação de adaptadores de compatibilidade (WindUI, Rayfield, Fluent)

local Adapters = {}

local Modules = {
	WindUI = require("Adapters/WindUI"),
	Rayfield = require("Adapters/Rayfield"),
	Fluent = require("Adapters/Fluent"),
}

Adapters.Modules = Modules
Adapters.Names = { "WindUI", "Rayfield", "Fluent" }

local function resolveName(name: string): string?
	if type(name) ~= "string" then return nil end
	local lower = string.lower(name)
	for canonical, _ in Modules do
		if string.lower(canonical) == lower then
			return canonical
		end
	end
	if lower == "windui" or lower == "wind" then return "WindUI" end
	if lower == "rayfield" or lower == "ray" then return "Rayfield" end
	if lower == "fluent" then return "Fluent" end
	return nil
end

function Adapters.Get(name: string): any
	local canonical = resolveName(name)
	if not canonical then
		warn("[CelestialUI] Adaptador desconhecido: " .. tostring(name))
		return nil
	end
	return Modules[canonical]
end

local function getSharedEnv(): any
	local ok, env = pcall(function()
		if typeof(getgenv) == "function" then
			return getgenv()
		end
		return nil
	end)
	if ok and type(env) == "table" then
		return env
	end
	return _G
end

local function installGlobal(name: string, value: any)
	local env = getSharedEnv()
	if env then
		local ok = pcall(function()
			rawset(env, name, value)
		end)
		if ok then
			return true
		end
	end
	if env ~= _G then
		local ok = pcall(function()
			rawset(_G, name, value)
		end)
		if ok then
			return true
		end
	end
	return false
end

function Adapters.Install(name: string): any
	local canonical = resolveName(name)
	if not canonical then
		warn("[CelestialUI] Adaptador desconhecido: " .. tostring(name))
		return nil
	end
	local adapter = Modules[canonical]
	if not adapter or type(adapter.New) ~= "function" then
		warn("[CelestialUI] Adaptador inválido: " .. canonical)
		return nil
	end
	local ok, instance = pcall(adapter.New)
	if not ok or not instance then
		warn("[CelestialUI] Falha ao instanciar adaptador " .. canonical .. ": " .. tostring(instance))
		return nil
	end
	installGlobal(canonical, instance)
	return instance
end

function Adapters.InstallAll(): { [string]: any }
	local installed: { [string]: any } = {}
	for _, canonical in Adapters.Names do
		local instance = Adapters.Install(canonical)
		if instance then
			installed[canonical] = instance
		end
	end
	return installed
end

function Adapters.IsInstalled(name: string): boolean
	local canonical = resolveName(name)
	if not canonical then return false end
	local env = getSharedEnv()
	return env ~= nil and type(env[canonical]) == "table"
end

return Adapters
end

Modules["Adapters/Rayfield"] = function(require)
--!strict
-- CelestialUI / Adapter Rayfield (compatível com Rayfield)
-- Permite usar a API do Rayfield renderizando na interface do CelestialUI

local Core = require("Core")
local Renderer = require("Renderer")
local Components = require("Components")
local ThemeManager = require("ThemeManager")
local WindowManager = require("WindowManager")

local Rayfield = {
	Name = "Rayfield",
	Version = "1.0.0-adapter",
	SupportedElements = { "Button", "Toggle", "Slider", "Dropdown", "Input", "Keybind", "Colorpick", "Paragraph", "Label", "Section" },
}

local function rgbToColor3(value: any): Color3?
	if typeof(value) == "Color3" then return value end
	if type(value) == "table" then
		local r = tonumber(value.R or value[1])
		local g = tonumber(value.G or value[2])
		local b = tonumber(value.B or value[3])
		if r and g and b then
			if r <= 1 and g <= 1 and b <= 1 then
				return Color3.new(r, g, b)
			end
			return Color3.fromRGB(r, g, b)
		end
	end
	return nil
end

local function normalizeButton(c: any)
	return { Title = c.Name or c.Title, Callback = c.Callback, Flag = c.Flag, Locked = c.Locked }
end
local function normalizeToggle(c: any)
	return { Title = c.Name or c.Title, Default = c.CurrentValue == true, Callback = c.Callback, Flag = c.Flag }
end
local function normalizeSlider(c: any)
	local range = c.Range
	local minV, maxV = 0, 100
	if type(range) == "table" then
		minV = tonumber(range[1] or range.Min) or 0
		maxV = tonumber(range[2] or range.Max) or 100
	end
	return {
		Title = c.Name or c.Title,
		Min = minV,
		Max = maxV,
		Default = tonumber(c.CurrentValue) or minV,
		Increment = tonumber(c.Increment) or 1,
		Suffix = c.Suffix or "",
		Callback = c.Callback,
		Flag = c.Flag,
	}
end
local function normalizeDropdown(c: any)
	return {
		Title = c.Name or c.Title,
		Options = c.Options or {},
		Default = c.CurrentOption,
		Multi = c.MultipleOptions == true or type(c.MultipleOptions) == "table",
		Callback = c.Callback,
		Flag = c.Flag,
	}
end
local function normalizeInput(c: any)
	return {
		Title = c.Name or c.Title,
		Placeholder = c.PlaceholderText or c.Placeholder,
		Default = c.CurrentValue or "",
		Callback = c.Callback,
		Flag = c.Flag,
	}
end
local function normalizeKeybind(c: any)
	return {
		Title = c.Name or c.Title,
		Default = c.CurrentKeybind or "G",
		Callback = c.Callback,
		Flag = c.Flag,
	}
end
local function normalizeColorpicker(c: any)
	local color = rgbToColor3(c.CurrentColor)
	return {
		Title = c.Name or c.Title,
		Default = color,
		Callback = c.Callback,
		Flag = c.Flag,
	}
end
local function normalizeParagraph(c: any)
	return {
		Title = c.Title or c.Name,
		Content = c.Content or "",
	}
end
local function normalizeLabel(c: any)
	return { Content = c, Title = c }
end

local RayAPI = {}
RayAPI.__index = RayAPI

function RayAPI:CreateWindow(settings: any)
	settings = settings or {}
	local window: any = Renderer:CreateWindow({
		Name = settings.Name or "Rayfield",
		Subtitle = settings.LoadingSubtitle,
		Size = Vector2.new(720, 460),
		Keybind = settings.ToggleKey or Enum.KeyCode.RightShift,
		FooterText = settings.FooterText,
	})
	if not window then return nil end
	local nativeCreateTab = window.CreateTab

	function window:CreateTab(name: string, image: any)
		local tab: any = nativeCreateTab(self, {
			Title = name or "Aba",
			Icon = type(image) == "string" and image or nil,
		})
		local section: any = nil
		local function getSection()
			if not section or not section.Frame then
				section = tab:AddSection({ Title = name or "Aba" })
			end
			return section
		end
		local function ensureSection()
			if not section or not section.Frame then
				section = tab:AddSection({ Title = name or "Aba" })
			end
			return section
		end

		function tab:CreateSection(sectionName: string)
			local newSection: any = tab:AddSection({ Title = sectionName or "Seção" })
			section = newSection
			function newSection:Set(newName: string)
				if self.SetTitle then
					self:SetTitle(newName)
				else
					self.Config.Title = newName
				end
			end
			return newSection
		end

		function tab:CreateButton(cfg: any)
			local element = Components.Create("Button", getSection(), normalizeButton(cfg or {}))
			if element then
				element.SetValue = function(self: any, value: any)
					if type(value) == "string" then
						self:SetTitle(value)
					end
				end
			end
			return element
		end

		function tab:CreateToggle(cfg: any)
			return Components.Create("Toggle", getSection(), normalizeToggle(cfg or {}))
		end

		function tab:CreateSlider(cfg: any)
			return Components.Create("Slider", getSection(), normalizeSlider(cfg or {}))
		end

		function tab:CreateDropdown(cfg: any)
			return Components.Create("Dropdown", getSection(), normalizeDropdown(cfg or {}))
		end

		function tab:CreateInput(cfg: any)
			return Components.Create("Input", getSection(), normalizeInput(cfg or {}))
		end

		function tab:CreateKeybind(cfg: any)
			return Components.Create("Keybind", getSection(), normalizeKeybind(cfg or {}))
		end

		function tab:CreateColorPicker(cfg: any)
			return Components.Create("Colorpicker", getSection(), normalizeColorpicker(cfg or {}))
		end

		function tab:CreateLabel(text: any)
			return Components.Create("Label", ensureSection(), normalizeLabel(text))
		end

		function tab:CreateParagraph(cfg: any)
			local element: any = Components.Create("Paragraph", getSection(), normalizeParagraph(cfg or {}))
			if element then
				element.Set = function(self: any, value: any)
					if type(value) == "table" then
						if value.Title ~= nil then self:SetTitle(tostring(value.Title)) end
						if value.Content ~= nil then self:SetValue(tostring(value.Content)) end
					elseif value ~= nil then
						self:SetValue(tostring(value))
					end
				end
			end
			return element
		end

		return tab
	end

	WindowManager:SetActiveWindow(window)
	return window
end

function RayAPI:Notify(cfg: any)
	cfg = cfg or {}
	Renderer:Notify({
		Title = cfg.Title or "Rayfield",
		Content = cfg.Content or "",
		Duration = cfg.Duration,
	})
end

function RayAPI:LoadConfiguration()
	-- Configurações persistentes são responsabilidade do desenvolvedor (via flags)
end

function RayAPI:Destroy()
	WindowManager:CloseAllWindows()
	Renderer:DestroyNotifications()
end

function Rayfield.IsCompatible(detected: any): boolean
	if type(detected) ~= "table" then return false end
	if detected._isCelestialAdapter and detected.Name == "Rayfield" then return true end
	if detected.CreateWindow and detected.Notify and detected.LoadConfiguration then return true end
	return false
end

function Rayfield.New()
	return setmetatable({ _isCelestialAdapter = true, Name = "Rayfield", Version = Rayfield.Version }, RayAPI)
end

return Rayfield
end

Modules["Adapters/WindUI"] = function(require)
--!strict
-- CelestialUI / Adapter WindUI (compatível com WindUI v1.6.65)
-- Permite usar a API do WindUI renderizando na interface do CelestialUI

local Core = require("Core")
local Renderer = require("Renderer")
local Components = require("Components")
local ThemeManager = require("ThemeManager")
local WindowManager = require("WindowManager")

local WindUI = {
	Name = "WindUI",
	Version = "1.6.65",
	SupportedElements = { "Button", "Toggle", "Slider", "Dropdown", "Input", "Keybind", "Colorpicker", "Paragraph", "Label", "Divider" },
}

local function resolveTheme(theme: any): any
	if type(theme) == "table" then
		local ok, custom = pcall(function()
			return ThemeManager:CreateCustomTheme("WindUI_Custom_" .. Core.GenerateId("Theme"), theme)
		end)
		if ok then return custom end
		return nil
	end
	if type(theme) == "string" then
		if theme == "Dark" then return ThemeManager:GetTheme("Celestial Dark") end
		if theme == "Light" then return ThemeManager:GetTheme("Celestial Light") end
		local found = ThemeManager:GetTheme(theme)
		if found then return found end
	end
	return nil
end

local function toVector2(size: any): Vector2?
	if typeof(size) == "Vector2" then
		return size
	end
	if typeof(size) == "UDim2" then
		local w = size.X.Offset
		local h = size.Y.Offset
		if size.X.Scale > 0 or size.Y.Scale > 0 then
			local vp = Core.GetViewportSize()
			w = w + vp.X * size.X.Scale
			h = h + vp.Y * size.Y.Scale
		end
		if w > 0 and h > 0 then
			return Vector2.new(w, h)
		end
	end
	return nil
end

local function normalizeButton(c: any)
	return { Title = c.Title or c.Name, Description = c.Desc or c.Description, Icon = c.Icon, Callback = c.Callback, Locked = c.Locked, Flag = c.Flag, Justify = c.Justify }
end

local function normalizeToggle(c: any)
	local default = c.Value
	if default == nil then default = c.Default end
	return { Title = c.Title or c.Name, Description = c.Desc or c.Description, Icon = c.Icon, Default = default == true, Callback = c.Callback, Locked = c.Locked, Flag = c.Flag }
end

local function normalizeSlider(c: any)
	local minV, maxV, defV = c.Min, c.Max, c.Default
	if type(c.Value) == "table" then
		minV = c.Value.Min or c.Value[1] or minV
		maxV = c.Value.Max or c.Value[2] or maxV
		defV = c.Value.Default or c.Value[3] or defV
	elseif type(c.Value) == "number" then
		defV = c.Value
	end
	return {
		Title = c.Title or c.Name,
		Description = c.Desc or c.Description,
		Icon = c.Icon,
		Min = tonumber(minV) or 0,
		Max = tonumber(maxV) or 100,
		Default = tonumber(defV) or tonumber(minV) or 0,
		Increment = tonumber(c.Step or c.Increment) or 1,
		Suffix = c.Suffix or "",
		Callback = c.Callback,
		Locked = c.Locked,
		Flag = c.Flag,
	}
end

local function normalizeDropdown(c: any)
	local default = c.Value
	if default == nil then default = c.Default end
	return {
		Title = c.Title or c.Name,
		Description = c.Desc or c.Description,
		Icon = c.Icon,
		Options = c.Values or c.Options or {},
		Default = default,
		Multi = c.Multi == true,
		AllowNone = c.AllowNone == true,
		Searchable = c.Searchable,
		Callback = c.Callback,
		Locked = c.Locked,
		Flag = c.Flag,
	}
end

local function normalizeInput(c: any)
	local default = c.Value
	if default == nil then default = c.Default end
	return {
		Title = c.Title or c.Name,
		Description = c.Desc or c.Description,
		Icon = c.Icon,
		Type = c.Type or "Input",
		Default = default,
		Placeholder = c.Placeholder or c.PlaceholderText,
		Numeric = c.Numeric,
		Callback = c.Callback,
		Locked = c.Locked,
		Flag = c.Flag,
	}
end

local function normalizeKeybind(c: any)
	local default = c.Value
	if default == nil then default = c.Default end
	return {
		Title = c.Title or c.Name,
		Description = c.Desc or c.Description,
		Icon = c.Icon,
		Default = default or "G",
		Callback = c.Callback,
		ChangedCallback = c.ChangedCallback,
		Locked = c.Locked,
		Flag = c.Flag,
	}
end

local function normalizeColorpicker(c: any)
	local default = c.Value
	if default == nil then default = c.Default end
	return {
		Title = c.Title or c.Name,
		Description = c.Desc or c.Description,
		Icon = c.Icon,
		Default = default,
		Transparency = c.Transparency,
		Callback = c.Callback,
		Locked = c.Locked,
		Flag = c.Flag,
	}
end

local function normalizeParagraph(c: any)
	return {
		Title = c.Title,
		Content = c.Content or c.Desc or c.Description or "",
		Description = c.Description,
		Image = c.Image,
		ImageSize = c.ImageSize,
		Thumbnail = c.Thumbnail,
		RichText = c.RichText,
		Color = c.Color,
		Locked = c.Locked,
		Flag = c.Flag,
	}
end

local function normalizeLabel(c: any)
	return { Title = c.Title, Content = c.Title or c.Content or "", Color = c.Color, Flag = c.Flag }
end

local Normalizers = {
	Button = normalizeButton,
	Toggle = normalizeToggle,
	Slider = normalizeSlider,
	Dropdown = normalizeDropdown,
	Input = normalizeInput,
	Keybind = normalizeKeybind,
	Colorpicker = normalizeColorpicker,
	Paragraph = normalizeParagraph,
	Label = normalizeLabel,
	Divider = function(c: any) return c or {} end,
}

local function addElementMethods(target: any, sectionResolver: () -> any)
	for elementType, normalize in Normalizers do
		target[elementType] = function(_self: any, config: any)
			local section = sectionResolver()
			if not section then
				warn("[CelestialUI/WindUI] Nenhuma seção disponível")
				return nil
			end
			local ok, element = pcall(Components.Create, elementType, section, normalize(config or {}))
			if not ok then
				warn("[CelestialUI/WindUI] Erro ao criar " .. elementType .. ": " .. tostring(element))
				return nil
			end
			return element
		end
	end
end

local WindAPI = {}
WindAPI.__index = WindAPI

function WindAPI:CreateWindow(config: any)
	config = config or {}
	local size = toVector2(config.Size)
	local windowConfig = {
		Name = config.Title or config.Name or "WindUI",
		Subtitle = config.Subtitle or (config.Author and ("por " .. tostring(config.Author)) or nil),
		Logo = config.Icon,
		Size = size or Vector2.new(720, 460),
		Keybind = config.ToggleKey or Enum.KeyCode.RightShift,
		Resizable = config.Resizable,
		FooterText = config.FooterText,
		VIP = config.VIP,
		VIPText = config.VIPText,
		Assets = config.Assets,
		Theme = resolveTheme(config.Theme),
		OnClose = config.OnClose,
		OnDestroy = config.OnDestroy,
	}
	local window: any = Renderer:CreateWindow(windowConfig)
	if not window then return nil end

	-- Métodos específicos da API WindUI
	function window:SetAuthor(author: string)
		self:SetSubtitle("por " .. tostring(author))
	end

	function window:ToggleFullscreen()
		self:ToggleMaximize()
	end

	function window:SetPanelBackground(asset: string)
		local ui = self._Ui
		if not ui then return end
		if type(self.SetBackground) == "function" then
			self:SetBackground(asset)
			return
		end
		if ui.BackgroundImage then
			if type(asset) == "string" and asset ~= "" then
				ui.BackgroundImage.Image = Core.GetAssetId(asset)
				ui.BackgroundImage.ImageTransparency = 0.08
				ui.BackgroundImage.ScaleType = if Core.IsThumbAsset(asset) then Enum.ScaleType.Stretch else Enum.ScaleType.Crop
				ui.BackgroundImage.Visible = true
			else
				ui.BackgroundImage.Image = ""
				ui.BackgroundImage.Visible = false
			end
		end
	end

	function window:Tag(text: string)
		local ui = self._Ui
		if not ui or not ui.VipBadge then return end
		local badge = ui.VipBadge
		if type(text) == "string" and text ~= "" then
			badge.Visible = true
			local label = badge:FindFirstChild("VipLabel")
			if label and label:IsA("TextLabel") then
				label.Text = "★ " .. text
			end
		else
			badge.Visible = false
		end
	end

	function window:Section(sectionConfig: any)
		local tab = self.SelectedTab
		if not tab then
			tab = self:CreateTab({ Title = "Principal" })
		end
		local section = tab:AddSection({
			Title = (sectionConfig and sectionConfig.Title) or "Seção",
			Icon = sectionConfig and sectionConfig.Icon,
			Opened = sectionConfig and sectionConfig.Opened,
		})
		section.Tab = tab
		section:Open()
		local sectionApi: any = section
		addElementMethods(sectionApi, function()
			return section
		end)
		return sectionApi
	end

	function window:Tab(tabConfig: any)
		tabConfig = tabConfig or {}
		local tab: any = self:CreateTab({
			Title = tabConfig.Title or "Aba",
			Icon = tabConfig.Icon,
			OnSelect = nil,
		})
		local defaultSection: any = nil
		local function getDefaultSection()
			if not defaultSection or not defaultSection.Frame then
				defaultSection = tab:AddSection({ Title = "Geral" })
			end
			return defaultSection
		end
		addElementMethods(tab, getDefaultSection)
		function tab:OnChange(callback: () -> ())
			self.Config.OnSelect = callback
		end
		function tab:Divider()
			local section = getDefaultSection()
			return Components.Create("Divider", section, {})
		end
		tab.CurrentSection = nil
		return tab
	end

	function window:SelectTabById(tabId: string)
		self:SelectTab(tabId)
	end

	WindowManager:SetActiveWindow(window)
	return window
end

function WindAPI:Notify(config: any)
	config = config or {}
	Renderer:Notify({
		Title = config.Title or "WindUI",
		Content = config.Content or config.Desc or "",
		Duration = config.Duration,
	})
end

function WindAPI:SetTheme(name: string)
	if name == "Dark" then name = "Celestial Dark" end
	if name == "Light" then name = "Celestial Light" end
	return ThemeManager:SetTheme(name)
end

function WindAPI:GetThemes()
	return ThemeManager:GetThemeNames()
end

function WindAPI:OnThemeChange(callback: any)
	return ThemeManager:Subscribe(callback)
end

function WindAPI:Destroy()
	WindowManager:CloseAllWindows()
end

function WindUI.IsCompatible(detected: any): boolean
	if type(detected) ~= "table" then return false end
	if detected._isCelestialAdapter and detected.Name == "WindUI" then
		return true
	end
	if detected.CreateWindow and detected.SetTheme and detected.Notify and detected.GetThemes then
		return true
	end
	return false
end

function WindUI.New()
	return setmetatable({ _isCelestialAdapter = true, Name = "WindUI", Version = WindUI.Version }, WindAPI)
end

return WindUI
end

Modules["CallbackBridge"] = function(require)
--!strict
-- CelestialUI Callback Bridge
-- Bridges callbacks between adapters and native elements

local Core = require("Core")

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

export type CallbackBridge = {
	Bridges: { [string]: CallbackBridgeEntry },
	Register: (self: CallbackBridge, elementId: string, callbacks: { [string]: (...any) -> () }) -> (),
	Unregister: (self: CallbackBridge, elementId: string) -> (),
	Get: (self: CallbackBridge, elementId: string) -> CallbackBridgeEntry?,
	Fire: (self: CallbackBridge, elementId: string, eventName: string, ...any) -> (),
	FireAll: (self: CallbackBridge, eventName: string, ...any) -> (),
	WrapCallback: (self: CallbackBridge, originalCallback: (...any) -> (), wrapper: (...any) -> (...any)?) -> (...any) -> (),
	CreateBridge: (self: CallbackBridge, sourceElement: Core.Element, targetElement: Core.Element, eventMap: { [string]: string }) -> (),
	Destroy: (self: CallbackBridge) -> (),
}

export type CallbackBridgeEntry = {
	ElementId: string,
	Callbacks: { [string]: (...any) -> () },
	Wrappers: { [string]: (...any) -> (...any)? },
	ConnectedElements: { Core.Element },
	EventMap: { [string]: string },
}

-- ============================================================================
-- CALLBACK BRIDGE IMPLEMENTATION
-- ============================================================================

local CallbackBridge: CallbackBridge = {
	Bridges = {},
}

function CallbackBridge:Register(elementId: string, callbacks: { [string]: (...any) -> () })
	if not elementId or not callbacks then return end

	self.Bridges[elementId] = {
		ElementId = elementId,
		Callbacks = callbacks,
		Wrappers = {},
		ConnectedElements = {},
		EventMap = {},
	}
end

function CallbackBridge:Unregister(elementId: string)
	self.Bridges[elementId] = nil
end

function CallbackBridge:Get(elementId: string): CallbackBridgeEntry?
	return self.Bridges[elementId]
end

function CallbackBridge:Fire(elementId: string, eventName: string, ...: any)
	local bridge = self.Bridges[elementId]
	if not bridge then return end

	local callback = bridge.Callbacks[eventName]
	if callback then
		task.spawn(callback, ...)
	end

	-- Fire wrapper if exists
	local wrapper = bridge.Wrappers[eventName]
	if wrapper then
		task.spawn(wrapper, ...)
	end
end

function CallbackBridge:FireAll(eventName: string, ...: any)
	for _, bridge in self.Bridges do
		local callback = bridge.Callbacks[eventName]
		if callback then
			task.spawn(callback, ...)
		end
	end
end

function CallbackBridge:WrapCallback(
	originalCallback: (...any) -> (),
	wrapper: (...any) -> (...any)?
): (...any) -> ()
	return function(...: any)
		local args = { ... }
		if wrapper then
			local newArgs = wrapper(...)
			if newArgs then
				args = type(newArgs) == "table" and newArgs or { newArgs }
			end
		end
		if originalCallback then
			task.spawn(originalCallback, table.unpack(args))
		end
	end
end

function CallbackBridge:CreateBridge(
	sourceElement: Core.Element,
	targetElement: Core.Element,
	eventMap: { [string]: string }
)
	if not sourceElement or not targetElement then return end

	local sourceId = sourceElement.Id
	local targetId = targetElement.Id

	-- Register source if not exists
	if not self.Bridges[sourceId] then
		self:Register(sourceId, {})
	end

	local sourceBridge = self.Bridges[sourceId]

	-- Map events
	for sourceEvent, targetEvent in eventMap do
		sourceBridge.EventMap[sourceEvent] = targetEvent

		-- Get target callback
		local targetCallback = targetElement.Callbacks and targetElement.Callbacks[targetEvent]
		if targetCallback then
			-- Wrap source callback to call target
			local originalSourceCallback = sourceElement.Callbacks and sourceElement.Callbacks[sourceEvent]
			sourceBridge.Callbacks[sourceEvent] = self:WrapCallback(originalSourceCallback, function(...)
				task.spawn(targetCallback, ...)
				return ...
			end)
		end
	end

	-- Track connection
	table.insert(sourceBridge.ConnectedElements, targetElement)
end

function CallbackBridge:Destroy()
	self.Bridges = {}
end

-- ============================================================================
-- ADAPTER CALLBACK HELPERS
-- ============================================================================

export type AdapterCallbackMap = {
	OnCreateWindow: (config: any) -> Core.Window?,
	OnCreateTab: (window: Core.Window, config: any) -> Core.Tab?,
	OnCreateSection: (tab: Core.Tab, config: any) -> Core.Section?,
	OnCreateButton: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateToggle: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateSlider: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateDropdown: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateInput: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateKeybind: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateColorpicker: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateParagraph: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateLabel: (section: Core.Section, config: any) -> Core.Element?,
	OnCreateDivider: (section: Core.Section, config: any) -> Core.Element?,
}

local AdapterCallbackHelper = {}

function AdapterCallbackHelper.CreateStandardMap(
	createElementFn: (section: Core.Section, elementType: string, config: any) -> Core.Element
): AdapterCallbackMap
	return {
		OnCreateWindow = function(config) return nil end,
		OnCreateTab = function(window, config) return nil end,
		OnCreateSection = function(tab, config) return nil end,
		OnCreateButton = function(section, config)
			return createElementFn(section, "Button", config)
		end,
		OnCreateToggle = function(section, config)
			return createElementFn(section, "Toggle", config)
		end,
		OnCreateSlider = function(section, config)
			return createElementFn(section, "Slider", config)
		end,
		OnCreateDropdown = function(section, config)
			return createElementFn(section, "Dropdown", config)
		end,
		OnCreateInput = function(section, config)
			return createElementFn(section, "Input", config)
		end,
		OnCreateKeybind = function(section, config)
			return createElementFn(section, "Keybind", config)
		end,
		OnCreateColorpicker = function(section, config)
			return createElementFn(section, "Colorpicker", config)
		end,
		OnCreateParagraph = function(section, config)
			return createElementFn(section, "Paragraph", config)
		end,
		OnCreateLabel = function(section, config)
			return createElementFn(section, "Label", config)
		end,
		OnCreateDivider = function(section, config)
			return createElementFn(section, "Divider", config)
		end,
	}
end

function AdapterCallbackHelper.PreserveState(
	originalElement: any,
	newElement: Core.Element,
	stateFields: { string }
)
	for _, field in stateFields do
		if originalElement[field] ~= nil then
			if newElement.SetValue then
				newElement:SetValue(originalElement[field])
			elseif newElement.Config then
				newElement.Config[field] = originalElement[field]
			end
		end
	end
end

function AdapterCallbackHelper.WrapOriginalCallback(
	originalCallback: (...any) -> (),
	newCallback: (...any) -> ()
): (...any) -> ()
	return function(...: any)
		if originalCallback then
			task.spawn(originalCallback, ...)
		end
		if newCallback then
			task.spawn(newCallback, ...)
		end
	end
end

CallbackBridge.AdapterHelper = AdapterCallbackHelper

return CallbackBridge
end

Modules["Components/Button"] = function(require)
--!strict
-- CelestialUI Component / Button

local Shared = require("Components/Shared")

local function createButton(section: any, config: any)
	local cfg = config or {}
	local callbacks = {
		OnClick = cfg.Callback or cfg.OnClick,
	}
	local element = Shared.New("Button", section, cfg, callbacks)
	local card = Shared.CreateCard(element, {
		Interactive = true,
		RightReserve = 0,
	})

	-- Alinhamento do texto (opcional)
	local justify = cfg.Justify
	if justify == "Center" or justify == "CenterX" then
		local title = element._Refs.Title
		if title then title.TextXAlignment = Enum.TextXAlignment.Center end
	end

	local lastClick = 0
	local originalActivated = callbacks.OnClick

	local function onClick()
		if element.Locked or element._Destroyed then
			return
		end
		local now = os.clock()
		if now - lastClick < 0.15 then
			return
		end
		lastClick = now
		element:Highlight()
		element:Fire("OnClick")
	end

	-- Callback externo é disparado pelo CallbackBridge; mantemos assinatura original
	callbacks.OnClick = originalActivated
	element.Callbacks.OnClick = originalActivated

	element.Cleaner:Add(card.Activated:Connect(onClick))

	element.Click = function(self: any)
		if self.Locked or self._Destroyed then return end
		self:Highlight()
		self:Fire("OnClick")
	end

	Shared.Finish(element)
	return element
end

return createButton
end

Modules["Components/Colorpicker"] = function(require)
--!strict
-- CelestialUI Component / Colorpicker (HSV: quadrado SV + matiz + hex + transparência)

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")
local UserInputService = game:GetService("UserInputService")

local function toColor3(value: any): Color3?
	if typeof(value) == "Color3" then
		return value
	end
	if type(value) == "table" then
		local r, g, b = tonumber(value.R or value[1]), tonumber(value.G or value[2]), tonumber(value.B or value[3])
		if r and g and b then
			return Color3.fromRGB(r, g, b)
		end
	end
	return nil
end

local function createColorpicker(section: any, config: any)
	local cfg = config or {}
	local alphaEnabled = type(cfg.Transparency) == "number"
	local transparency = if alphaEnabled then math.clamp(cfg.Transparency, 0, 1) else 0

	local initialColor = toColor3(cfg.Default) or toColor3(cfg.Value) or Color3.fromHSV(0.11, 0.8, 0.96)
	local h, s, v = initialColor:ToHSV()
	local currentColor = initialColor

	local callbacks = {
		Changed = cfg.Callback,
	}
	local element = Shared.New("Colorpicker", section, cfg, callbacks)
	local window = element.Window
	local baseHeight = 46
	local expandedHeight = if alphaEnabled then 186 else 166
	local open = false

	local card = Core.Create("Frame", {
		Name = "ColorpickerCard",
		Size = UDim2.new(1, 0, 0, baseHeight),
		BackgroundColor3 = Color3.fromRGB(34, 27, 15),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}) :: Frame
	element._Refs.Card = card
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, card, "BackgroundColor3", "Card", "BackgroundTransparency", "Card")

	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	corner.Parent = card
	local stroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.5,
	})
	stroke.Parent = card
	element._Refs.Stroke = stroke
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, stroke, "Color", "Border")

	local hit = Core.Create("TextButton", {
		Name = "HeaderHit",
		Size = UDim2.new(1, 0, 0, baseHeight),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
	}) :: TextButton
	hit.Parent = card

	local iconText = cfg.Icon
	local hasIcon = type(iconText) == "string" and iconText ~= "" and Shared.IsAssetIcon(iconText)
	local iconOffset = if hasIcon then 26 else 0
	if hasIcon then
		local icon = Core.Create("ImageLabel", {
			Name = "Icon",
			Image = Core.GetAssetId(iconText),
			Size = UDim2.new(0, 20, 0, 20),
			Position = UDim2.new(0, 12, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
		})
		icon.Parent = card
		element._Refs.Icon = icon
	end

	local title = Core.Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12 + iconOffset, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.new(0.55, -12 - iconOffset, 0, 20),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Text = cfg.Title or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	title.Parent = card
	element._Refs.Title = title
	ThemeManager:Bind(window, title, "TextColor3", "Text")

	local headerSwatch = Core.Create("Frame", {
		Name = "HeaderSwatch",
		Size = UDim2.new(0, 26, 0, 16),
		Position = UDim2.new(1, -30, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = currentColor,
		BorderSizePixel = 0,
	})
	local headerSwatchCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 4) })
	headerSwatchCorner.Parent = headerSwatch
	local headerSwatchStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 1,
		Transparency = 0.55,
	})
	headerSwatchStroke.Parent = headerSwatch
	headerSwatch.Parent = card

	local arrow = Core.Create("TextLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0, 14, 0, 18),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		Text = "▾",
		TextXAlignment = Enum.TextXAlignment.Center,
	}) :: TextLabel
	arrow.Parent = card
	ThemeManager:Bind(window, arrow, "TextColor3", "SubText")

	element.Cleaner:Add(card.MouseEnter:Connect(function()
		if card.Parent then stroke.Transparency = 0.15 end
	end))
	element.Cleaner:Add(card.MouseLeave:Connect(function()
		if card.Parent then stroke.Transparency = 0.5 end
	end))

	-- Área expandida
	local expanded = Core.Create("Frame", {
		Name = "Expanded",
		Position = UDim2.new(0, 0, 0, baseHeight),
		Size = UDim2.new(1, 0, 0, expandedHeight),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
	}) :: Frame
	expanded.Parent = card

	local sep = Core.Create("Frame", {
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundColor3 = Color3.fromRGB(60, 50, 35),
		BorderSizePixel = 0,
	})
	sep.Parent = expanded
	ThemeManager:Bind(window, sep, "BackgroundColor3", "Divider")

	-- Quadrado SV
	local svFrame = Core.Create("Frame", {
		Name = "SVSquare",
		Size = UDim2.new(0, 150, 0, 96),
		Position = UDim2.new(0, 14, 0, 10),
		BackgroundColor3 = Color3.fromHSV(h, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}) :: Frame
	local svCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	svCorner.Parent = svFrame

	local satOverlay = Core.Create("Frame", {
		Name = "Saturation",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
	}) :: Frame
	local satGradient = Core.Create("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	satGradient.Parent = satOverlay
	satOverlay.Parent = svFrame

	local valOverlay = Core.Create("Frame", {
		Name = "Value",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BorderSizePixel = 0,
	}) :: Frame
	local valGradient = Core.Create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	valGradient.Parent = valOverlay
	valOverlay.Parent = svFrame

	local svMarker = Core.Create("Frame", {
		Name = "Marker",
		Size = UDim2.new(0, 10, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(s, 0, 1 - v, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}) :: Frame
	local svMarkerStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 2,
	})
	svMarkerStroke.Parent = svMarker
	local svMarkerCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 5) })
	svMarkerCorner.Parent = svMarker
	svMarker.Parent = svFrame

	local svHit = Core.Create("TextButton", {
		Name = "SVHit",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	}) :: TextButton
	svHit.Parent = svFrame
	svFrame.Parent = expanded
	element._Refs.SVSquare = svFrame

	-- Barra de matiz
	local hueFrame = Core.Create("Frame", {
		Name = "HueBar",
		Size = UDim2.new(0, 150, 0, 12),
		Position = UDim2.new(0, 14, 0, 112),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}) :: Frame
	local hueCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	hueCorner.Parent = hueFrame
	local hueGradient = Core.Create("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
			ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
			ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
			ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
			ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
		}),
	})
	hueGradient.Parent = hueFrame

	local hueMarker = Core.Create("Frame", {
		Name = "Marker",
		Size = UDim2.new(0, 4, 1, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(h, 0, 0.5, 0),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 3,
	}) :: Frame
	hueMarker.Parent = hueFrame

	local hueHit = Core.Create("TextButton", {
		Name = "HueHit",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	}) :: TextButton
	hueHit.Parent = hueFrame
	hueFrame.Parent = expanded

	-- Linha hexadecimal
	local hexBox = Core.Create("TextBox", {
		Name = "Hex",
		Size = UDim2.new(0, 84, 0, 26),
		Position = UDim2.new(0, 14, 0, 130),
		BackgroundColor3 = Color3.fromRGB(28, 22, 14),
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		Text = "#000000",
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
	}) :: TextBox
	local hexCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	hexCorner.Parent = hexBox
	local hexStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.4,
	})
	hexStroke.Parent = hexBox
	local hexPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 7),
		PaddingRight = UDim.new(0, 7),
	})
	hexPad.Parent = hexBox
	ThemeManager:Bind(window, hexBox, "BackgroundColor3", "InputBackground")
	ThemeManager:Bind(window, hexBox, "TextColor3", "Text")
	ThemeManager:Bind(window, hexStroke, "Color", "InputBorder")
	hexBox.Parent = expanded

	local preview = Core.Create("Frame", {
		Name = "Preview",
		Size = UDim2.new(0, 30, 0, 26),
		Position = UDim2.new(0, 104, 0, 130),
		BackgroundColor3 = currentColor,
		BorderSizePixel = 0,
	}) :: Frame
	local previewCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	previewCorner.Parent = preview
	local previewStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 1,
		Transparency = 0.5,
	})
	previewStroke.Parent = preview
	preview.Parent = expanded

	-- Transparência opcional
	local alphaHit: TextButton? = nil
	local alphaFill: Frame? = nil
	local alphaKnob: Frame? = nil
	if alphaEnabled then
		local alphaTrack = Core.Create("Frame", {
			Name = "AlphaTrack",
			Size = UDim2.new(0, 150, 0, 8),
			Position = UDim2.new(0, 14, 0, 168),
			BackgroundColor3 = Color3.fromRGB(60, 50, 35),
			BorderSizePixel = 0,
		}) :: Frame
		local alphaCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 4) })
		alphaCorner.Parent = alphaTrack
		ThemeManager:Bind(window, alphaTrack, "BackgroundColor3", "ToggleOff")

		local fill = Core.Create("Frame", {
			Name = "Fill",
			Size = UDim2.new(transparency, 0, 1, 0),
			BackgroundColor3 = currentColor,
			BorderSizePixel = 0,
		}) :: Frame
		local fillCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 4) })
		fillCorner.Parent = fill
		fill.Parent = alphaTrack
		alphaFill = fill

		local knob = Core.Create("Frame", {
			Name = "Knob",
			Size = UDim2.new(0, 12, 0, 12),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(transparency, 0, 0.5, 0),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderSizePixel = 0,
			ZIndex = 3,
		}) :: Frame
		local knobCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
		knobCorner.Parent = knob
		knob.Parent = alphaTrack
		alphaKnob = knob

		local aHit = Core.Create("TextButton", {
			Name = "AlphaHit",
			Size = UDim2.new(1, 12, 0, 22),
			Position = UDim2.new(0, -6, 0.5, 0),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 5,
		}) :: TextButton
		aHit.Parent = alphaTrack
		alphaTrack.Parent = expanded
		alphaHit = aHit
	end

	-- Atualização visual
	local function refreshVisuals()
		currentColor = Color3.fromHSV(h, s, v)
		svFrame.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svMarker.Position = UDim2.new(s, 0, 1 - v, 0)
		hueMarker.Position = UDim2.new(h, 0, 0.5, 0)
		local r = math.floor(currentColor.R * 255 + 0.5)
		local g = math.floor(currentColor.G * 255 + 0.5)
		local b = math.floor(currentColor.B * 255 + 0.5)
		local hex = string.format("#%02X%02X%02X", r, g, b)
		if hexBox.Text ~= hex then
			hexBox.Text = hex
		end
		preview.BackgroundColor3 = currentColor
		headerSwatch.BackgroundColor3 = currentColor
		if alphaFill then
			alphaFill.BackgroundColor3 = currentColor
			alphaFill.Size = UDim2.new(transparency, 0, 1, 0)
		end
		if alphaKnob then
			alphaKnob.Position = UDim2.new(transparency, 0, 0.5, 0)
		end
		element.Value = currentColor
		element.Transparency = transparency
	end

	local function fireChanged()
		element:Fire("Changed", currentColor, transparency)
	end

	local function updateSV(inputPos: Vector3)
		local absPos = svFrame.AbsolutePosition
		local absSize = svFrame.AbsoluteSize
		if absSize.X <= 0 or absSize.Y <= 0 then return end
		s = math.clamp((inputPos.X - absPos.X) / absSize.X, 0, 1)
		v = 1 - math.clamp((inputPos.Y - absPos.Y) / absSize.Y, 0, 1)
		refreshVisuals()
		fireChanged()
	end

	local function updateHue(inputPos: Vector3)
		local absPos = hueFrame.AbsolutePosition
		local absSize = hueFrame.AbsoluteSize
		if absSize.X <= 0 then return end
		h = math.clamp((inputPos.X - absPos.X) / absSize.X, 0, 1)
		refreshVisuals()
		fireChanged()
	end

	local function updateAlpha(inputPos: Vector3)
		if not alphaHit or not alphaHit.Parent then return end
		local track = alphaHit.Parent
		local absPos = track.AbsolutePosition
		local absSize = track.AbsoluteSize
		if absSize.X <= 0 then return end
		transparency = math.clamp((inputPos.X - absPos.X) / absSize.X, 0, 1)
		element.Config.Transparency = transparency
		refreshVisuals()
		fireChanged()
	end

	-- Arraste no quadrado SV
	local svDragging = false
	element.Cleaner:Add(svHit.InputBegan:Connect(function(input: InputObject)
		if element.Locked or element._Destroyed then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			svDragging = true
			updateSV(input.Position)
		end
	end))

	-- Arraste na matiz
	local hueDragging = false
	element.Cleaner:Add(hueHit.InputBegan:Connect(function(input: InputObject)
		if element.Locked or element._Destroyed then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			hueDragging = true
			updateHue(input.Position)
		end
	end))

	-- Arraste na transparência
	local alphaDragging = false
	if alphaHit then
		element.Cleaner:Add(alphaHit.InputBegan:Connect(function(input: InputObject)
			if element.Locked or element._Destroyed then return end
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				alphaDragging = true
				updateAlpha(input.Position)
			end
		end))
	end

	element.Cleaner:Add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if not (svDragging or hueDragging or alphaDragging) then return end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
		if svDragging then updateSV(input.Position) end
		if hueDragging then updateHue(input.Position) end
		if alphaDragging then updateAlpha(input.Position) end
	end))

	element.Cleaner:Add(UserInputService.InputEnded:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			svDragging = false
			hueDragging = false
			alphaDragging = false
		end
	end))

	-- Hex
	element.Cleaner:Add(hexBox.FocusLost:Connect(function()
		local text = string.upper(hexBox.Text or "")
		local hex = string.match(text, "^#?(%x%x%x%x%x%x)$")
		if hex then
			local r = tonumber(string.sub(hex, 1, 2), 16) or 0
			local g = tonumber(string.sub(hex, 3, 4), 16) or 0
			local b = tonumber(string.sub(hex, 5, 6), 16) or 0
			local ch, cs, cv = Color3.fromRGB(r, g, b):ToHSV()
			h, s, v = ch, cs, cv
			refreshVisuals()
			fireChanged()
		else
			refreshVisuals()
		end
	end))

	-- Expandir/recolher
	local function setOpen(state: boolean)
		open = state
		expanded.Visible = open
		arrow.Text = if open then "▴" else "▾"
		card.Size = UDim2.new(1, 0, 0, baseHeight + (if open then expandedHeight else 0))
	end

	element.Cleaner:Add(hit.Activated:Connect(function()
		if element.Locked or element._Destroyed then return end
		setOpen(not open)
	end))

	refreshVisuals()

	element.SetValue = function(self: any, value: any)
		local color = toColor3(value)
		if not color then return end
		h, s, v = color:ToHSV()
		currentColor = color
		refreshVisuals()
		self:Fire("Changed", currentColor, transparency)
	end

	element.GetValue = function(self: any)
		return currentColor
	end

	element.SetValueRGB = element.SetValue

	element.Open = function(self: any)
		if not self.Locked then setOpen(true) end
	end

	element.Close = function(self: any)
		setOpen(false)
	end

	element._ApplyLocked = function(self: any)
		card.BackgroundTransparency = if self.Locked then 0.6 else 0.28
		if not self.Locked then
			ThemeManager:UpdateBinding(window, self._Bindings[1], "Card")
		elseif open then
			setOpen(false)
		end
		hit.Active = not self.Locked
	end

	Shared.Finish(element)
	return element
end

return createColorpicker
end

Modules["Components/Divider"] = function(require)
--!strict
-- CelestialUI Component / Divider

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")

local function createDivider(section: any, config: any)
	local cfg = config or {}
	local callbacks = {}
	local element = Shared.New("Divider", section, cfg, callbacks)
	local window = element.Window

	local root = Core.Create("Frame", {
		Name = "DividerContainer",
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
	}) :: Frame
	element._Refs.Card = root

	local line = Core.Create("Frame", {
		Name = "Line",
		Size = UDim2.new(1, -8, 0, tonumber(cfg.Thickness) or 1),
		Position = UDim2.new(0, 4, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(60, 50, 35),
		BorderSizePixel = 0,
	}) :: Frame
	line.Parent = root
	element._Refs.Line = line

	if typeof(cfg.Color) == "Color3" then
		line.BackgroundColor3 = cfg.Color
	else
		ThemeManager:Bind(window, line, "BackgroundColor3", "Divider")
	end

	Shared.Finish(element)
	return element
end

return createDivider
end

Modules["Components/Dropdown"] = function(require)
--!strict
-- CelestialUI Component / Dropdown (single e múltiplo, com busca)

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")

local function normalizeOptions(options: any): { string }
	local list: { string } = {}
	if type(options) ~= "table" then
		return list
	end
	for _, item in options do
		if type(item) == "string" then
			table.insert(list, item)
		elseif type(item) == "table" then
			if item.Type ~= "Divider" then
				local title = item.Title or item.Name or item.Text or item.Value
				if type(title) == "string" then
					table.insert(list, title)
				end
			end
		end
	end
	return list
end

local function createDropdown(section: any, config: any)
	local cfg = config or {}
	local multi = cfg.Multi == true
	local allowNone = cfg.AllowNone == true
	local options = normalizeOptions(cfg.Options or cfg.Values or {})
	local searchable = cfg.Searchable
	if searchable == nil then
		searchable = #options > 6
	end

	local selectedSingle: string? = nil
	local selectedMulti: { string } = {}

	local callbacks = {
		Changed = cfg.Callback,
	}
	local element = Shared.New("Dropdown", section, cfg, callbacks)
	local window = element.Window
	local hasDesc = cfg.Description ~= nil and cfg.Description ~= ""
	local iconText = cfg.Icon
	local hasIcon = type(iconText) == "string" and iconText ~= "" and Shared.IsAssetIcon(iconText)
	local iconOffset = if hasIcon then 26 else 0
	local baseHeight = if hasDesc then 58 else 46
	local open = false
	local rows: { any } = {}
	local rowConnections: { RBXScriptConnection } = {}

	local function disconnectRowConnections()
		for _, conn in rowConnections do
			conn:Disconnect()
		end
		table.clear(rowConnections)
	end
	local currentListHeight = 0
	local expandedHeight = 0
	local filterText = ""

	-- Card base (sem UIPadding para controlar o cabeçalho e a área expandida)
	local card = Core.Create("Frame", {
		Name = "DropdownCard",
		Size = UDim2.new(1, 0, 0, baseHeight),
		BackgroundColor3 = Color3.fromRGB(34, 27, 15),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}) :: Frame
	element._Refs.Card = card

	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	corner.Parent = card
	local stroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.5,
	})
	stroke.Parent = card
	element._Refs.Stroke = stroke
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, card, "BackgroundColor3", "Card", "BackgroundTransparency", "Card")
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, stroke, "Color", "Border")

	-- Cabeçalho clicável
	local hit = Core.Create("TextButton", {
		Name = "HeaderHit",
		Size = UDim2.new(1, 0, 0, baseHeight),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
	}) :: TextButton
	hit.Parent = card

	if hasIcon then
		local icon = Core.Create("ImageLabel", {
			Name = "Icon",
			Image = Core.GetAssetId(iconText),
			Size = UDim2.new(0, 20, 0, 20),
			Position = UDim2.new(0, 12, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
		})
		icon.Parent = card
		element._Refs.Icon = icon
	end

	local title = Core.Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12 + iconOffset, 0, if hasDesc then 6 else 13),
		Size = UDim2.new(0.52, -12 - iconOffset, 0, 18),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Text = cfg.Title or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	title.Parent = card
	element._Refs.Title = title
	ThemeManager:Bind(window, title, "TextColor3", "Text")

	if hasDesc then
		local desc = Core.Create("TextLabel", {
			Name = "Description",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 12 + iconOffset, 0, 25),
			Size = UDim2.new(0.52, -12 - iconOffset, 0, 16),
			Font = Enum.Font.Gotham,
			TextSize = 11,
			Text = cfg.Description or "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}) :: TextLabel
		desc.Parent = card
		element._Refs.Desc = desc
		ThemeManager:Bind(window, desc, "TextColor3", "SubText")
	end

	local valueLabel = Core.Create("TextLabel", {
		Name = "ValueLabel",
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -34, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0.42, 0, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	valueLabel.Parent = card
	ThemeManager:Bind(window, valueLabel, "TextColor3", "Accent")

	local arrow = Core.Create("TextLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -14, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0, 16, 0, 18),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		Text = "▾",
		TextXAlignment = Enum.TextXAlignment.Center,
	}) :: TextLabel
	arrow.Parent = card
	ThemeManager:Bind(window, arrow, "TextColor3", "SubText")

	-- Hover do card
	element.Cleaner:Add(card.MouseEnter:Connect(function()
		if card.Parent then stroke.Transparency = 0.15 end
	end))
	element.Cleaner:Add(card.MouseLeave:Connect(function()
		if card.Parent then stroke.Transparency = 0.5 end
	end))

	-- Área expandida
	local expanded = Core.Create("Frame", {
		Name = "Expanded",
		Position = UDim2.new(0, 0, 0, baseHeight),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
	}) :: Frame
	expanded.Parent = card

	local separator = Core.Create("Frame", {
		Name = "Separator",
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundColor3 = Color3.fromRGB(60, 50, 35),
		BorderSizePixel = 0,
	})
	separator.Parent = expanded
	ThemeManager:Bind(window, separator, "BackgroundColor3", "Divider")

	local searchBox: TextBox? = nil
	local listTop = 6
	if searchable then
		listTop = 40
		local box = Core.Create("TextBox", {
			Name = "Search",
			Size = UDim2.new(1, -24, 0, 26),
			Position = UDim2.new(0, 12, 0, 8),
			BackgroundColor3 = Color3.fromRGB(28, 22, 14),
			BorderSizePixel = 0,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			PlaceholderText = "Buscar...",
			PlaceholderColor3 = Color3.fromRGB(205, 195, 175),
			Text = "",
			ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClipsDescendants = true,
		}) :: TextBox
		local boxCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
		boxCorner.Parent = box
		local boxStroke = Core.Create("UIStroke", {
			Color = Color3.fromRGB(60, 50, 35),
			Thickness = 1,
			Transparency = 0.4,
		})
		boxStroke.Parent = box
		local boxPad = Core.Create("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		})
		boxPad.Parent = box
		ThemeManager:Bind(window, box, "BackgroundColor3", "InputBackground", "BackgroundTransparency", "Card")
		ThemeManager:Bind(window, box, "TextColor3", "Text")
		ThemeManager:Bind(window, box, "PlaceholderColor3", "SubText")
		ThemeManager:Bind(window, boxStroke, "Color", "InputBorder")
		box.Parent = expanded
		searchBox = box
	end

	local list = Core.Create("ScrollingFrame", {
		Name = "Options",
		Position = UDim2.new(0, 0, 0, listTop),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.35,
	}) :: ScrollingFrame
	local listLayout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	})
	listLayout.Parent = list
	local listPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 2),
	})
	listPad.Parent = list
	list.Parent = expanded
	ThemeManager:Bind(window, list, "ScrollBarImageColor3", "Scrollbar")

	local function isSelected(option: string): boolean
		if multi then
			return table.find(selectedMulti, option) ~= nil
		end
		return selectedSingle == option
	end

	local function updateHeaderText()
		if multi then
			if #selectedMulti == 0 then
				valueLabel.Text = "Nenhum"
			else
				valueLabel.Text = table.concat(selectedMulti, ", ")
			end
		else
			valueLabel.Text = selectedSingle or "Selecione..."
		end
	end

	local function updateRowStyles()
		for _, entry in rows do
			local sel = isSelected(entry.Value)
			entry.Check.Visible = sel
			entry.BackgroundTransparency = if sel then 0.82 else 1
			ThemeManager:UpdateBinding(window, entry.Binding, if sel then "Accent" else "Card")
			entry.Label.Font = if sel then Enum.Font.GothamMedium else Enum.Font.Gotham
		end
		updateHeaderText()
	end

	local function computeSizes()
		local visibleCount = 0
		for _, entry in rows do
			if entry.Row.Visible then
				visibleCount += 1
			end
		end
		local shown = math.clamp(visibleCount, 1, 6)
		local listHeight = shown * 30 + 2
		list.Size = UDim2.new(1, 0, 0, listHeight)
		expandedHeight = listTop + listHeight + 6
		expanded.Size = UDim2.new(1, 0, 0, expandedHeight)
		card.Size = UDim2.new(1, 0, 0, baseHeight + (if open then expandedHeight else 0))
	end

	local function applyFilter()
		local query = string.lower(filterText)
		if query == "" then
			for _, entry in rows do
				entry.Row.Visible = true
			end
		else
			for _, entry in rows do
				entry.Row.Visible = string.find(string.lower(entry.Value), query, 1, true) ~= nil
			end
		end
		computeSizes()
	end

	local function setOpen(state: boolean)
		open = state
		expanded.Visible = open
		arrow.Text = if open then "▴" else "▾"
		computeSizes()
	end

	local function rebuildRows()
		disconnectRowConnections()
		for _, entry in rows do
			entry.Row:Destroy()
		end
		rows = {}
		local visibleIndex = 0
		for index, option in options do
			local row = Core.Create("TextButton", {
				Name = "Option_" .. index,
				Size = UDim2.new(1, 0, 0, 28),
				LayoutOrder = index,
				BackgroundColor3 = Color3.fromRGB(34, 27, 15),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
			}) :: TextButton
			local rowCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 5) })
			rowCorner.Parent = row
			local bgBinding = ThemeManager:Bind(window, row, "BackgroundColor3", "Card")

			local label = Core.Create("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0, 0),
				Size = UDim2.new(1, -36, 1, 0),
				Font = Enum.Font.Gotham,
				TextSize = 12,
				Text = option,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}) :: TextLabel
			label.Parent = row
			ThemeManager:Bind(window, label, "TextColor3", "Text")

			local check = Core.Create("TextLabel", {
				Name = "Check",
				BackgroundTransparency = 1,
				Position = UDim2.new(1, -24, 0, 0),
				Size = UDim2.new(0, 18, 1, 0),
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				Text = "✓",
				TextXAlignment = Enum.TextXAlignment.Center,
				Visible = false,
			}) :: TextLabel
			check.Parent = row
			ThemeManager:Bind(window, check, "TextColor3", "Accent")

			local entry = {
				Value = option,
				Row = row,
				Label = label,
				Check = check,
				Binding = bgBinding,
			}
			table.insert(rows, entry)
			visibleIndex += 1

			table.insert(rowConnections, row.Activated:Connect(function()
				if element.Locked or element._Destroyed then return end
				if multi then
					local idx = table.find(selectedMulti, option)
					if idx then
						table.remove(selectedMulti, idx)
					else
						-- Mantém a ordem das opções
						table.insert(selectedMulti, option)
						table.sort(selectedMulti, function(a, b)
							local ai, bi = table.find(options, a) or 0, table.find(options, b) or 0
							return ai < bi
						end)
					end
					updateRowStyles()
					element:Fire("Changed", table.clone(selectedMulti))
				else
					if allowNone and selectedSingle == option then
						selectedSingle = nil
					else
						selectedSingle = option
					end
					updateRowStyles()
					setOpen(false)
					element:Fire("Changed", selectedSingle)
				end
			end))
			row.Parent = list
		end
		applyFilter()
		updateRowStyles()
	end

	-- Valor inicial
	local initial: any = cfg.Default
	if initial == nil then initial = cfg.Value end
	if multi then
		if type(initial) == "table" then
			for _, v in initial do
				if type(v) == "string" then
					for k, item in initial do
						if item == true and type(k) == "string" then
							table.insert(selectedMulti, k)
						end
					end
					if table.find(options, v) and not table.find(selectedMulti, v) then
						table.insert(selectedMulti, v)
					end
				elseif v == true then
					-- map { [option] = true }
				end
			end
			for k, v in initial do
				if type(k) == "string" and v == true and table.find(options, k) and not table.find(selectedMulti, k) then
					table.insert(selectedMulti, k)
				end
			end
		end
	else
		if type(initial) == "string" and table.find(options, initial) then
			selectedSingle = initial
		elseif not allowNone and options[1] then
			selectedSingle = options[1]
		end
	end

	element.Value = if multi then table.clone(selectedMulti) else selectedSingle
	element.Value = element.Value

	-- Eventos
	element.Cleaner:Add(hit.Activated:Connect(function()
		if element.Locked or element._Destroyed then return end
		setOpen(not open)
	end))

	if searchBox then
		element.Cleaner:Add(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
			filterText = searchBox.Text or ""
			applyFilter()
		end))
	end

	-- API do elemento
	element.SetValue = function(self: any, value: any)
		if multi then
			local newSelected: { string } = {}
			if type(value) == "table" then
				for k, v in value do
					if type(v) == "string" and v ~= true and v ~= false then
						if table.find(options, v) and not table.find(newSelected, v) then
							table.insert(newSelected, v)
						end
					elseif type(k) == "string" and v == true then
						if table.find(options, k) and not table.find(newSelected, k) then
							table.insert(newSelected, k)
						end
					end
				end
			elseif type(value) == "string" then
				if table.find(options, value) then table.insert(newSelected, value) end
			end
			selectedMulti = newSelected
			element.Value = table.clone(selectedMulti)
			updateRowStyles()
			self:Fire("Changed", table.clone(selectedMulti))
		else
			if type(value) == "string" and table.find(options, value) then
				selectedSingle = value
			elseif value == nil and allowNone then
				selectedSingle = nil
			end
			element.Value = selectedSingle
			updateRowStyles()
			self:Fire("Changed", selectedSingle)
		end
	end

	element.GetValue = function(self: any)
		if multi then
			return table.clone(selectedMulti)
		end
		return selectedSingle
	end

	element.Refresh = function(self: any, newOptions: any)
		options = normalizeOptions(newOptions)
		self.Config.Options = options
		if multi then
			local filtered: { string } = {}
			for _, v in selectedMulti do
				if table.find(options, v) then table.insert(filtered, v) end
			end
			selectedMulti = filtered
			self.Value = table.clone(selectedMulti)
		else
			if selectedSingle and not table.find(options, selectedSingle) then
				selectedSingle = if allowNone then nil else options[1]
			elseif not selectedSingle and not allowNone then
				selectedSingle = options[1]
			end
			self.Value = selectedSingle
		end
		rebuildRows()
	end

	element.Select = function(self: any, items: any)
		self:SetValue(items)
	end

	element.Open = function(self: any)
		if not self.Locked then setOpen(true) end
	end

	element.Close = function(self: any)
		setOpen(false)
	end

	element._ApplyLocked = function(self: any)
		card.BackgroundTransparency = if self.Locked then 0.6 else 0.28
		if not self.Locked then
			ThemeManager:UpdateBinding(window, self._Bindings[1], "Card")
		end
		hit.Active = not self.Locked
		if self.Locked and open then
			setOpen(false)
		end
	end

	element.Cleaner:Add(disconnectRowConnections)
	rebuildRows()
	card.Size = UDim2.new(1, 0, 0, baseHeight)
	Shared.Finish(element)
	return element
end

return createDropdown
end

Modules["Components"] = function(require)
--!strict
-- CelestialUI Components / Init
-- Fábrica central de elementos (Component Manager)

local Shared = require("Components/Shared")

local Components = {}

local Builders = {
	Button = require("Components/Button"),
	Toggle = require("Components/Toggle"),
	Slider = require("Components/Slider"),
	Dropdown = require("Components/Dropdown"),
	Input = require("Components/Input"),
	Keybind = require("Components/Keybind"),
	Colorpicker = require("Components/Colorpicker"),
	Paragraph = require("Components/Paragraph"),
	Label = require("Components/Label"),
	Divider = require("Components/Divider"),
}

Components.Types = {
	"Button",
	"Toggle",
	"Slider",
	"Dropdown",
	"Input",
	"Keybind",
	"Colorpicker",
	"Paragraph",
	"Label",
	"Divider",
}

Components.Shared = Shared
Components.Builders = Builders

function Components.Create(elementType: string, section: any, config: any)
	local builder = Builders[elementType]
	if not builder then
		warn("[CelestialUI] Tipo de elemento desconhecido: " .. tostring(elementType))
		return nil
	end
	if not section then
		warn("[CelestialUI] Elemento sem seção: " .. tostring(elementType))
		return nil
	end
	local ok, result = pcall(builder, section, config)
	if not ok then
		warn("[CelestialUI] Falha ao criar " .. tostring(elementType) .. ": " .. tostring(result))
		return nil
	end
	return result
end

function Components.Has(elementType: string): boolean
	return Builders[elementType] ~= nil
end

return Components
end

Modules["Components/Input"] = function(require)
--!strict
-- CelestialUI Component / Input (linha única, textarea e numérico)

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")

local function sanitizeNumeric(text: string): string
	local result = string.gsub(text, "[^%d%.%-]", "")
	-- Mantém apenas um sinal negativo no início e um ponto decimal
	result = string.gsub(result, "%-", function()
		return ""
	end)
	if string.sub(text, 1, 1) == "-" then
		result = "-" .. result
	end
	local firstDot = string.find(result, ".", 1, true)
	if firstDot then
		local before = string.sub(result, 1, firstDot)
		local after = string.sub(result, firstDot + 1)
		after = string.gsub(after, "%.", "")
		result = before .. after
	end
	return result
end

local function createInput(section: any, config: any)
	local cfg = config or {}
	local isTextarea = cfg.Type == "Textarea" or cfg.Multiline == true
	local numeric = cfg.Numeric == true

	local initial = cfg.Default
	if initial == nil then initial = cfg.Value end
	if initial == nil then initial = "" end
	initial = tostring(initial)

	local callbacks = {
		Changed = cfg.Callback,
	}
	local element = Shared.New("Input", section, cfg, callbacks)
	local window = element.Window
	local hasDesc = cfg.Description ~= nil and cfg.Description ~= ""
	local iconText = cfg.Icon
	local hasIcon = type(iconText) == "string" and iconText ~= "" and Shared.IsAssetIcon(iconText)
	local iconOffset = if hasIcon then 28 else 0

	local card = Shared.CreateCard(element, {
		Height = if isTextarea then (if hasDesc then 128 else 112) else (if hasDesc then 66 else 54),
		TopAlign = true,
		RightReserve = 0,
	})

	-- Em linha única o texto fica à esquerda e o campo à direita
	if not isTextarea then
		local title = element._Refs.Title
		if title then
			title.Size = UDim2.new(0.44, -iconOffset, 0, 18)
		end
		local desc = element._Refs.Desc
		if desc then
			desc.Size = UDim2.new(0.44, -iconOffset, 0, 16)
		end
	end

	local boxProps: { [string]: any } = {
		Name = "InputBox",
		Size = if isTextarea then UDim2.new(1, 0, 0, if hasDesc then 64 else 72) else UDim2.new(0.5, 0, 0, 30),
		Position = if isTextarea then UDim2.new(0, 0, 0, if hasDesc then 42 else 26) else UDim2.new(0.46, 0, 0.5, 0),
		AnchorPoint = if isTextarea then Vector2.new(0, 0) else Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(28, 22, 14),
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		Text = initial,
		PlaceholderText = cfg.Placeholder or cfg.PlaceholderText or "",
		PlaceholderColor3 = Color3.fromRGB(205, 195, 175),
		ClearTextOnFocus = false,
		MultiLine = isTextarea,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = if isTextarea then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
		ClipsDescendants = true,
	}
	local box = Core.Create("TextBox", boxProps) :: TextBox

	local boxCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	boxCorner.Parent = box
	local boxStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.2,
	})
	boxStroke.Parent = box
	local boxPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 9),
		PaddingRight = UDim.new(0, 9),
		PaddingTop = if isTextarea then UDim.new(0, 6) else UDim.new(0, 0),
		PaddingBottom = if isTextarea then UDim.new(0, 6) else UDim.new(0, 0),
	})
	boxPad.Parent = box

	ThemeManager:Bind(window, box, "BackgroundColor3", "InputBackground", "BackgroundTransparency", "Card")
	ThemeManager:Bind(window, box, "TextColor3", "Text")
	ThemeManager:Bind(window, box, "PlaceholderColor3", "SubText")
	local strokeBinding = ThemeManager:Bind(window, boxStroke, "Color", "InputBorder")

	box.Parent = card
	element._Refs.Input = box

	local value = initial
	local focused = false

	if numeric then
		local sanitized = sanitizeNumeric(box.Text)
		if sanitized ~= box.Text then
			box.Text = sanitized
			value = sanitized
		end
	end

	local function commit()
		local text = box.Text or ""
		if numeric then
			text = sanitizeNumeric(text)
		end
		value = text
		element.Value = text
		element:Fire("Changed", text)
	end

	element.Cleaner:Add(box.Focused:Connect(function()
		if element.Locked then
			box:ReleaseFocus()
			return
		end
		focused = true
		ThemeManager:UpdateBinding(window, strokeBinding, "InputFocusBorder")
	end))

	element.Cleaner:Add(box.FocusLost:Connect(function()
		if not focused then return end
		focused = false
		ThemeManager:UpdateBinding(window, strokeBinding, "InputBorder")
		commit()
	end))

	element.Cleaner:Add(box:GetPropertyChangedSignal("Text"):Connect(function()
		if numeric and not element.Locked then
			local sanitized = sanitizeNumeric(box.Text)
			if sanitized ~= box.Text then
				box.Text = sanitized
			end
		end
	end))

	element.Value = value

	element.SetValue = function(self: any, newValue: any)
		if newValue == nil then newValue = "" end
		local text = tostring(newValue)
		if numeric then
			text = sanitizeNumeric(text)
		end
		value = text
		self.Value = text
		if box and box.Parent then
			box.Text = text
		end
		self:Fire("Changed", text)
	end

	element.GetValue = function(self: any)
		return value
	end

	element._ApplyLocked = function(self: any, locked: boolean)
		self._Refs.Card.BackgroundTransparency = if locked then 0.6 else 0.28
		if not locked then
			ThemeManager:UpdateBinding(window, self._Bindings[1], "Card")
		end
		box.TextEditable = not locked
		box.Active = not locked
		box.TextTransparency = if locked then 0.5 else 0
	end

	Shared.Finish(element)
	return element
end

return createInput
end

Modules["Components/Keybind"] = function(require)
--!strict
-- CelestialUI Component / Keybind

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")
local UserInputService = game:GetService("UserInputService")

local function toKeyCode(value: any): Enum.KeyCode?
	if typeof(value) == "EnumItem" then
		local ok = pcall(function()
			return value.EnumType == Enum.KeyCode
		end)
		if ok and value.EnumType == Enum.KeyCode and value ~= Enum.KeyCode.Unknown then
			return value
		end
		return nil
	end
	if type(value) == "string" then
		local ok, key = pcall(function()
			return (Enum.KeyCode :: any)[value]
		end)
		if ok and typeof(key) == "EnumItem" then
			return key
		end
	end
	return nil
end

local function createKeybind(section: any, config: any)
	local cfg = config or {}
	local key = toKeyCode(cfg.Default) or toKeyCode(cfg.Value) or Enum.KeyCode.G

	local callbacks = {
		Changed = cfg.Callback,
		ChangedCallback = cfg.ChangedCallback,
	}
	local element = Shared.New("Keybind", section, cfg, callbacks)
	local window = element.Window
	local card = Shared.CreateCard(element, {
		RightReserve = 100,
	})

	local pill = Core.Create("TextButton", {
		Name = "KeyPill",
		Size = UDim2.new(0, 92, 0, 28),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(28, 22, 14),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		Text = key.Name,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
	}) :: TextButton
	local pillCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	pillCorner.Parent = pill
	local pillStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.25,
	})
	pillStroke.Parent = pill
	local pillPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
	})
	pillPad.Parent = pill
	ThemeManager:Bind(window, pill, "BackgroundColor3", "InputBackground")
	ThemeManager:Bind(window, pill, "TextColor3", "Text")
	ThemeManager:Bind(window, pillStroke, "Color", "InputBorder")
	pill.Parent = card
	element._Refs.Pill = pill

	local value = key
	local capturing = false
	local captureConnection: RBXScriptConnection? = nil
	local captureToken = 0

	local function stopCapture()
		capturing = false
		captureToken += 1
		if captureConnection then
			captureConnection:Disconnect()
			captureConnection = nil
		end
		if pill and pill.Parent then
			pill.Text = value.Name
			ThemeManager:UpdateBinding(window, element._PillStrokeBinding, "InputBorder")
		end
	end

	local function setValue(newKey: Enum.KeyCode, silent: boolean?)
		value = newKey
		element.Value = value
		element.Config.Default = value
		if pill and pill.Parent and not capturing then
			pill.Text = value.Name
		end
		if not silent then
			element:Fire("Changed", value)
			if callbacks.ChangedCallback then
				task.spawn(callbacks.ChangedCallback, value)
			end
		end
	end

	-- Guarda o binding do stroke para restaurar a cor ao sair da captura
	element._PillStrokeBinding = ThemeManager:Bind(window, pillStroke, "Color", "InputBorder")

	local function startCapture()
		if capturing or element.Locked or element._Destroyed then return end
		capturing = true
		captureToken += 1
		local token = captureToken
		pill.Text = "Pressione..."
		ThemeManager:UpdateBinding(window, element._PillStrokeBinding, "Accent")
		ThemeManager:UpdateBinding(window, element._PillStrokeBinding, "Accent")
		pillStroke.Color = ThemeManager.CurrentTheme.Colors.Accent

		if captureConnection then
			captureConnection:Disconnect()
		end
		captureConnection = UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
			if not capturing or element._Destroyed then return end
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			if input.KeyCode == Enum.KeyCode.Unknown then return end
			if input.KeyCode == Enum.KeyCode.Escape then
				stopCapture()
				return
			end
			if gameProcessed then return end
			local newKey = input.KeyCode
			stopCapture()
			if newKey ~= value then
				setValue(newKey, false)
			end
		end)

		-- Timeout de captura
		task.delay(8, function()
			if capturing and token == captureToken and not element._Destroyed then
				stopCapture()
			end
		end)
	end

	element.Cleaner:Add(pill.Activated:Connect(function()
		if element.Locked or element._Destroyed then return end
		if capturing then
			stopCapture()
		else
			startCapture()
		end
	end))

	element.Value = value

	element.SetValue = function(self: any, newValue: any)
		local newKey = toKeyCode(newValue)
		if not newKey then return end
		setValue(newKey, false)
	end

	element.GetValue = function(self: any)
		return value
	end

	element.StartCapture = startCapture
	element.StopCapture = stopCapture

	element._ApplyLocked = function(self: any, locked: boolean)
		self._Refs.Card.BackgroundTransparency = if locked then 0.6 else 0.28
		if not locked then
			ThemeManager:UpdateBinding(window, self._Bindings[1], "Card")
		else
			stopCapture()
		end
		pill.Active = not locked
		pill.TextTransparency = if locked then 0.5 else 0
	end

	Shared.Finish(element)
	return element
end

return createKeybind
end

Modules["Components/Label"] = function(require)
--!strict
-- CelestialUI Component / Label

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")

local function createLabel(section: any, config: any)
	local cfg = config or {}
	local callbacks = {}
	local element = Shared.New("Label", section, cfg, callbacks)
	local window = element.Window
	local textValue = cfg.Content or cfg.Title or ""

	local root = Core.Create("Frame", {
		Name = "LabelContainer",
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
	}) :: Frame
	element._Refs.Card = root

	local label = Core.Create("TextLabel", {
		Name = "Label",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = tonumber(cfg.TextSize) or 13,
		Text = textValue,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = if typeof(cfg.TextColor) == "Color3" then cfg.TextColor else Color3.fromRGB(255, 255, 255),
	}) :: TextLabel
	label.Parent = root
	element._Refs.Title = label
	if typeof(cfg.TextColor) ~= "Color3" then
		ThemeManager:Bind(window, label, "TextColor3", "Text")
	end

	element.Value = textValue
	element.SetValue = function(self: any, value: any)
		local text = tostring(value or "")
		self.Value = text
		self.Config.Content = text
		if label and label.Parent then
			label.Text = text
		end
	end
	element.GetValue = function(self: any)
		return label.Text
	end

	Shared.Finish(element)
	return element
end

return createLabel
end

Modules["Components/Paragraph"] = function(require)
--!strict
-- CelestialUI Component / Paragraph

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")

local function createParagraph(section: any, config: any)
	local cfg = config or {}
	local callbacks = {}
	local element = Shared.New("Paragraph", section, cfg, callbacks)
	local window = element.Window

	local card = Core.Create("Frame", {
		Name = "ParagraphCard",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(34, 27, 15),
		BorderSizePixel = 0,
	}) :: Frame
	element._Refs.Card = card
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, card, "BackgroundColor3", "Card", "BackgroundTransparency", "Card")

	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	corner.Parent = card
	local stroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.5,
	})
	stroke.Parent = card
	element._Refs.Stroke = stroke
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, stroke, "Color", "Border")

	local pad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	})
	pad.Parent = card

	local layout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	})
	layout.Parent = card

	local titleText = cfg.Title or ""
	if titleText ~= "" then
		local title = Core.Create("TextLabel", {
			Name = "Title",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			Text = titleText,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		}) :: TextLabel
		title.Parent = card
		element._Refs.Title = title
		ThemeManager:Bind(window, title, "TextColor3", "Text")
	end

	local contentText = cfg.Content or cfg.Description or ""
	local contentColor = cfg.Color
	local content = Core.Create("TextLabel", {
		Name = "Content",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		Text = contentText,
		TextWrapped = true,
		RichText = cfg.RichText == true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if typeof(contentColor) == "Color3" then contentColor else Color3.fromRGB(205, 195, 175),
	}) :: TextLabel
	content.Parent = card
	element._Refs.Desc = content
	if typeof(contentColor) ~= "Color3" then
		ThemeManager:Bind(window, content, "TextColor3", "SubText")
	end

	local imageAsset = cfg.Image or cfg.Thumbnail
	if type(imageAsset) == "string" and imageAsset ~= "" then
		local imageHeight = tonumber(cfg.ImageSize) or 140
		local image = Core.Create("ImageLabel", {
			Name = "Image",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, imageHeight),
			BackgroundTransparency = 1,
			Image = Core.GetAssetId(imageAsset),
			ScaleType = Enum.ScaleType.Fit,
		}) :: ImageLabel
		image.Parent = card
		element._Refs.Image = image
	end

	element.Value = contentText
	element.SetValue = function(self: any, value: any)
		local text = tostring(value or "")
		self.Value = text
		self.Config.Content = text
		if content and content.Parent then
			content.Text = text
		end
	end
	element.GetValue = function(self: any)
		return content.Text
	end

	Shared.Finish(element)
	return element
end

return createParagraph
end

Modules["Components/Shared"] = function(require)
--!strict
-- CelestialUI Components / Shared
-- Helpers compartilhados para criação de cards, registro e métodos comuns

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local ElementRegistry = require("ElementRegistry")
local CallbackBridge = require("CallbackBridge")
local TweenService = game:GetService("TweenService")

local Shared = {}

-- ============================================================================
-- CRIAÇÃO BASE
-- ============================================================================

function Shared.New(elementType: string, section: any, config: any, callbacks: any)
	local window = nil
	if section and section.Tab then
		window = section.Tab.Window
	end
	local element: any = {
		Id = Core.GenerateId(elementType),
		Type = elementType,
		Config = config or {},
		Value = nil,
		Callbacks = callbacks or {},
		Cleaner = Core.Cleaner.new(),
		Tab = section and section.Tab or nil,
		Section = section,
		Window = window,
		Locked = (config and config.Locked) == true,
		Instance = nil,
		_Refs = {},
		_Bindings = {},
		_Destroyed = false,
	}
	return element
end

-- ============================================================================
-- CARD PADRÃO (título + descrição + ícone + espaço para controle à direita)
-- ============================================================================

export type CardOptions = {
	Height: number?,
	Interactive: boolean?,
	RightReserve: number?,
	Padding: boolean?,
	ShowTitle: boolean?,
	ShowDesc: boolean?,
	BorderTransparency: number?,
	TopAlign: boolean?,
}

function Shared.CreateCard(element: any, opts: CardOptions?)
	opts = opts or {}
	local cfg = element.Config or {}
	local window = element.Window
	local titleText = cfg.Title or ""
	local descText = cfg.Description or cfg.Desc or ""
	local hasDesc = descText ~= ""
	local hasTitle = titleText ~= "" and opts.ShowTitle ~= false
	local iconText = cfg.Icon
	local hasIcon = type(iconText) == "string" and iconText ~= "" and Shared.IsAssetIcon(iconText)
	local height = opts.Height or ((hasDesc and 60) or 46)

	local class = if opts.Interactive then "TextButton" else "Frame"
	local props: { [string]: any } = {
		Name = element.Type .. "Card",
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Color3.fromRGB(34, 27, 15),
		BorderSizePixel = 0,
		ClipsDescendants = false,
	}
	if opts.Interactive then
		props.Text = ""
		props.AutoButtonColor = false
	end
	local card = Core.Create(class, props) :: any

	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	corner.Parent = card

	local stroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = opts.BorderTransparency or 0.5,
	})
	stroke.Parent = card

	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, card, "BackgroundColor3", "Card", "BackgroundTransparency", "Card")
	element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, stroke, "Color", "Border")

	if opts.Padding ~= false then
		local pad = Core.Create("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
		})
		pad.Parent = card
	end

	local iconOffset = 0
	if hasIcon then
		iconOffset = 28
		local icon = Core.Create("ImageLabel", {
			Name = "Icon",
			Image = Core.GetAssetId(iconText),
			Size = UDim2.new(0, 20, 0, 20),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ImageColor3 = Color3.fromRGB(255, 255, 255),
		})
		icon.Parent = card
		element._Refs.Icon = icon
	end

	local rightReserve = opts.RightReserve or 0
	if hasTitle then
		local title = Core.Create("TextLabel", {
			Name = "Title",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -iconOffset - rightReserve, 0, 20),
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			Text = titleText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if hasDesc or opts.TopAlign then
			title.Position = UDim2.new(0, iconOffset, 0, 2)
			title.AnchorPoint = Vector2.new(0, 0)
		else
			title.Position = UDim2.new(0, iconOffset, 0.5, 0)
			title.AnchorPoint = Vector2.new(0, 0.5)
		end
		title.Parent = card
		element._Refs.Title = title
		element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, title, "TextColor3", "Text")
	end

	if hasDesc then
		local desc = Core.Create("TextLabel", {
			Name = "Description",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -iconOffset - rightReserve, 0, 16),
			Position = UDim2.new(0, iconOffset, 0, 22),
			Font = Enum.Font.Gotham,
			TextSize = 11,
			Text = descText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		desc.Parent = card
		element._Refs.Desc = desc
		element._Bindings[#element._Bindings + 1] = ThemeManager:Bind(window, desc, "TextColor3", "SubText")
	end

	-- Hover suave na borda (apenas ponteiro; toque não depende de hover)
	local function onEnter()
		if card.Parent then
			TweenService:Create(stroke, TweenInfo.new(0.12), { Transparency = 0.12 }):Play()
		end
	end
	local function onLeave()
		if card.Parent then
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = opts.BorderTransparency or 0.5 }):Play()
		end
	end
	element.Cleaner:Add(card.MouseEnter:Connect(onEnter))
	element.Cleaner:Add(card.MouseLeave:Connect(onLeave))

	element._Refs.Stroke = stroke
	element._Refs.Card = card
	return card, element._Refs, height
end

function Shared.IsAssetIcon(icon: string): boolean
	if type(icon) ~= "string" then return false end
	if string.match(icon, "^rbxassetid://") then return true end
	if string.match(icon, "^https?://") then return true end
	if string.match(icon, "^%d+$") then return true end
	return false
end

-- ============================================================================
-- BOTÃO DE CABEÇALHO / MENU REUTILIZÁVEL
-- ============================================================================

function Shared.CreateSmallButton(parent: Instance, text: string, window: any, opts: any?)
	opts = opts or {}
	local button = Core.Create("TextButton", {
		Name = opts.Name or "SmallButton",
		Size = opts.Size or UDim2.new(0, 28, 0, 28),
		Position = opts.Position,
		AnchorPoint = opts.AnchorPoint,
		BackgroundColor3 = Color3.fromRGB(34, 27, 15),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = opts.TextSize or 12,
		TextColor3 = Color3.fromRGB(205, 195, 175),
		ZIndex = opts.ZIndex or 1,
	}) :: TextButton

	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, opts.Radius or 7) })
	corner.Parent = button
	local stroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.4,
	})
	stroke.Parent = button

	ThemeManager:Bind(window, button, "BackgroundColor3", "Card", "BackgroundTransparency", "Card", 0.25)
	ThemeManager:Bind(window, button, "TextColor3", opts.ColorKey or "Text")
	ThemeManager:Bind(window, stroke, "Color", opts.StrokeKey or "Border")

	button.MouseEnter:Connect(function()
		if button.Parent then
			TweenService:Create(button, TweenInfo.new(0.12), { BackgroundTransparency = 0.25 }):Play()
		end
	end)
	button.MouseLeave:Connect(function()
		if button.Parent then
			TweenService:Create(button, TweenInfo.new(0.15), { BackgroundTransparency = 0.55 }):Play()
		end
	end)

	button.Parent = parent
	return button, stroke
end

-- ============================================================================
-- FINALIZAÇÃO: MÉTODOS PADRÃO + REGISTRO
-- ============================================================================

local function defaultGet(self: any)
	return self.Value
end

local function defaultSet(self: any, value: any)
	self.Value = value
end

function Shared.Finish(element: any)
	-- Instância raiz do elemento (card/container) usada por layout, filtro, highlight e destroy
	if not element.Instance then
		element.Instance = element._Refs and element._Refs.Card or nil
	end

	element.GetValue = element.GetValue or defaultGet
	element.SetValue = element.SetValue or defaultSet

	element.Fire = function(self: any, eventName: string, ...: any)
		CallbackBridge:Fire(self.Id, eventName, ...)
	end

	element.Set = function(self: any, value: any)
		if self.SetValue then
			self:SetValue(value)
		end
	end

	element.Get = function(self: any)
		if self.GetValue then
			return self:GetValue()
		end
		return self.Value
	end

	element.Highlight = function(self: any)
		local card = self.Instance
		if not card or not card.Parent then return end
		local stroke = self._Refs and self._Refs.Stroke
		if not stroke then return end
		local window = self.Window
		local theme = (window and window.CurrentTheme) or ThemeManager.CurrentTheme
		stroke.Color = theme.Colors.Accent
		stroke.Transparency = 0
		task.delay(0.35, function()
			if stroke and stroke.Parent and not self._Destroyed then
				local current = (window and window.CurrentTheme) or ThemeManager.CurrentTheme
				stroke.Color = current.Colors.Border
				stroke.Transparency = 0.5
			end
		end)
	end

	element.SetTitle = function(self: any, text: string)
		self.Config.Title = text
		local label = self._Refs and self._Refs.Title
		if label and label.Parent then
			label.Text = text or ""
		end
	end

	element.SetDesc = function(self: any, text: string)
		self.Config.Description = text
		local label = self._Refs and self._Refs.Desc
		if label and label.Parent then
			label.Text = text or ""
			label.Visible = text ~= nil and text ~= ""
		end
	end

	element.SetImage = function(self: any, asset: string)
		local icon = self._Refs and self._Refs.Icon
		if icon and icon.Parent and type(asset) == "string" and asset ~= "" then
			icon.Image = Core.GetAssetId(asset)
			icon.Visible = true
		end
	end

	element.SetThumbnail = element.SetImage

	element.Lock = function(self: any)
		self.Locked = true
		self.Config.Locked = true
		if self._ApplyLocked then
			self:_ApplyLocked(true)
		end
	end

	element.Unlock = function(self: any)
		self.Locked = false
		self.Config.Locked = false
		if self._ApplyLocked then
			self:_ApplyLocked(false)
		end
	end

	element.Destroy = function(self: any)
		if self._Destroyed then return end
		self._Destroyed = true
		CallbackBridge:Unregister(self.Id)
		ElementRegistry:Unregister(self.Id)
		if self.Window and self.Instance then
			ThemeManager:UnbindTree(self.Window, self.Instance)
		end
		if self.Cleaner then
			self.Cleaner:Destroy()
		end
		if self.Section and self.Section.RemoveElement then
			self.Section:RemoveElement(self)
		end
		if self.Instance then
			self.Instance:Destroy()
			self.Instance = nil
		end
		self.Tab = nil
		self.Section = nil
		self.Window = nil
	end

	CallbackBridge:Register(element.Id, element.Callbacks)
	ElementRegistry:Register(element)

	if element.Section and element.Section.AddElement then
		element.Section:AddElement(element)
	end

	if element._ApplyLocked then
		element:_ApplyLocked(element.Locked)
	end

	return element
end

return Shared
end

Modules["Components/Slider"] = function(require)
--!strict
-- CelestialUI Component / Slider

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")
local UserInputService = game:GetService("UserInputService")

local function formatNumber(value: number, step: number): string
	if step >= 1 and math.abs(value - math.floor(value + 0.5)) < 1e-6 then
		return tostring(math.floor(value + 0.5))
	end
	local text = string.format("%.2f", value)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return text
end

local function createSlider(section: any, config: any)
	local cfg = config or {}

	-- Aceita tanto {Min,Max,Default} quanto config.Value = {Min=...,Max=...,Default=...}
	local valueTable = type(cfg.Value) == "table" and cfg.Value or nil
	local minValue = tonumber(cfg.Min or (valueTable and valueTable.Min) or (valueTable and valueTable[1])) or 0
	local maxValue = tonumber(cfg.Max or (valueTable and valueTable.Max) or (valueTable and valueTable[2])) or 100
	if maxValue == minValue then
		maxValue = minValue + 1
	end
	if maxValue < minValue then
		minValue, maxValue = maxValue, minValue
	end
	local step = tonumber(cfg.Increment or cfg.Step or (valueTable and valueTable.Step)) or 1
	if step <= 0 then step = 1 end
	local suffix = cfg.Suffix or ""

	local rawDefault = cfg.Default or (valueTable and valueTable.Default) or (valueTable and valueTable[3]) or cfg.Value
	if type(rawDefault) ~= "number" then
		rawDefault = minValue
	end

	local function snap(v: number): number
		v = math.clamp(v, minValue, maxValue)
		local snapped = minValue + math.floor((v - minValue) / step + 0.5) * step
		snapped = math.clamp(snapped, minValue, maxValue)
		return snapped
	end

	local current = snap(rawDefault)

	local callbacks = {
		Changed = cfg.Callback,
	}
	local element = Shared.New("Slider", section, cfg, callbacks)
	local hasDesc = cfg.Description ~= nil and cfg.Description ~= ""
	local card = Shared.CreateCard(element, {
		Height = if hasDesc then 74 else 62,
		RightReserve = 70,
		TopAlign = true,
	})

	-- Label do valor atual
	local valueLabel = Core.Create("TextLabel", {
		Name = "ValueLabel",
		BackgroundTransparency = 1,
		Position = UDim2.new(1, 0, 0, 2),
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.new(0, 64, 0, 20),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	valueLabel.Parent = card
	element._Refs.ValueLabel = valueLabel
	ThemeManager:Bind(element.Window, valueLabel, "TextColor3", "Accent")

	-- Trilho
	local track = Core.Create("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, 6),
		Position = UDim2.new(0, 0, 1, -6),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Color3.fromRGB(60, 50, 35),
		BorderSizePixel = 0,
	}) :: Frame
	local trackCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 3) })
	trackCorner.Parent = track
	ThemeManager:Bind(element.Window, track, "BackgroundColor3", "ToggleOff")

	local fill = Core.Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(245, 184, 50),
		BorderSizePixel = 0,
	}) :: Frame
	local fillCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 3) })
	fillCorner.Parent = fill
	ThemeManager:Bind(element.Window, fill, "BackgroundColor3", "Accent")
	fill.Parent = track

	local knob = Core.Create("Frame", {
		Name = "Knob",
		Size = UDim2.new(0, 14, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 3,
	}) :: Frame
	local knobCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 7) })
	knobCorner.Parent = knob
	ThemeManager:Bind(element.Window, knob, "BackgroundColor3", "Accent")
	local knobStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 2,
		Transparency = 0.25,
	})
	knobStroke.Parent = knob
	knob.Parent = track

	local hit = Core.Create("TextButton", {
		Name = "Hit",
		Size = UDim2.new(1, 12, 0, 24),
		Position = UDim2.new(0, -6, 0.5, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
	}) :: TextButton
	hit.Parent = track

	element._Refs.Track = track
	element._Refs.Fill = fill
	element._Refs.Knob = knob

	local function applyVisual()
		local pct = (current - minValue) / (maxValue - minValue)
		pct = math.clamp(pct, 0, 1)
		fill.Size = UDim2.new(pct, 0, 1, 0)
		knob.Position = UDim2.new(pct, 0, 0.5, 0)
		valueLabel.Text = formatNumber(current, step) .. suffix
	end

	local function setValue(value: any, silent: boolean?)
		if type(value) ~= "number" then return end
		local newValue = snap(value)
		if newValue == current then
			applyVisual()
			return
		end
		current = newValue
		element.Value = current
		applyVisual()
		if not silent then
			element:Fire("Changed", current)
		end
	end

	element.Value = current
	element.SetValue = function(self: any, value: any)
		setValue(value, false)
	end
	element.GetValue = function(self: any)
		return current
	end

	element._ApplyLocked = function(self: any)
		self._Refs.Card.BackgroundTransparency = if self.Locked then 0.6 else 0.28
		if not self.Locked then
			ThemeManager:UpdateBinding(self.Window, self._Bindings[1], "Card")
		end
		hit.Active = not self.Locked
		knob.BackgroundTransparency = if self.Locked then 0.5 else 0
	end

	-- Arraste (mouse + toque)
	local dragging = false
	local function updateFromPosition(pos: Vector3)
		local absPos = track.AbsolutePosition
		local absSize = track.AbsoluteSize
		if absSize.X <= 0 then return end
		local pct = math.clamp((pos.X - absPos.X) / absSize.X, 0, 1)
		local raw = minValue + pct * (maxValue - minValue)
		setValue(raw, false)
	end

	element.Cleaner:Add(hit.InputBegan:Connect(function(input: InputObject)
		if element.Locked or element._Destroyed then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = true
			updateFromPosition(input.Position)
		end
	end))
	element.Cleaner:Add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			updateFromPosition(input.Position)
		end
	end))
	element.Cleaner:Add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if not dragging then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	applyVisual()
	Shared.Finish(element)
	return element
end

return createSlider
end

Modules["Components/Toggle"] = function(require)
--!strict
-- CelestialUI Component / Toggle

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local Shared = require("Components/Shared")
local TweenService = game:GetService("TweenService")

local function createToggle(section: any, config: any)
	local cfg = config or {}
	local defaultValue = cfg.Default
	if defaultValue == nil then
		defaultValue = cfg.Value
	end
	local enabled = defaultValue == true

	local callbacks = {
		Changed = cfg.Callback,
	}
	local element = Shared.New("Toggle", section, cfg, callbacks)
	local card = Shared.CreateCard(element, {
		Interactive = true,
		RightReserve = 64,
	})

	-- Trilho do switch
	local track = Core.Create("Frame", {
		Name = "Track",
		Size = UDim2.new(0, 42, 0, 22),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(60, 50, 35),
		BorderSizePixel = 0,
	}) :: Frame
	local trackCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 11) })
	trackCorner.Parent = track
	local trackStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.4,
	})
	trackStroke.Parent = track
	local trackBinding = ThemeManager:Bind(element.Window, track, "BackgroundColor3", enabled and "ToggleOn" or "ToggleOff")
	ThemeManager:Bind(element.Window, trackStroke, "Color", "Border")

	-- Knob
	local knob = Core.Create("Frame", {
		Name = "Knob",
		Size = UDim2.new(0, 16, 0, 16),
		Position = UDim2.new(0, if enabled then 23 else 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 2,
	}) :: Frame
	local knobCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	knobCorner.Parent = knob
	ThemeManager:Bind(element.Window, knob, "BackgroundColor3", "ToggleThumb")

	knob.Parent = track
	track.Parent = card
	element._Refs.Track = track
	element._Refs.Knob = knob

	element.Value = enabled

	local activeTween: Tween? = nil

	local function applyVisual(instant: boolean?)
		trackBinding.ColorKey = if enabled then "ToggleOn" else "ToggleOff"
		ThemeManager:UpdateBinding(element.Window, trackBinding, if enabled then "ToggleOn" else "ToggleOff")
		local targetPosition = UDim2.new(0, if enabled then 23 else 3, 0.5, 0)
		if activeTween then
			activeTween:Cancel()
			activeTween = nil
		end
		if instant then
			knob.Position = targetPosition
		else
			local theme = (element.Window and element.Window.CurrentTheme) or ThemeManager.CurrentTheme
			local speed = theme.AnimationSpeed or 0.15
			activeTween = TweenService:Create(knob, TweenInfo.new(speed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = targetPosition,
			})
			activeTween:Play()
		end
	end

	local function setValue(value: any, silent: boolean?)
		local newValue = value == true
		if newValue == enabled then
			if not silent then
				applyVisual(false)
			end
			return
		end
		enabled = newValue
		element.Value = enabled
		element.Config.Value = enabled
		applyVisual(silent)
		if not silent then
			element:Fire("Changed", enabled)
		end
	end

	element.SetValue = function(self: any, value: any)
		setValue(value, false)
	end

	element.GetValue = function(self: any)
		return enabled
	end

	element._ApplyLocked = function(self: any, locked: boolean)
		if self._Refs and self._Refs.Card then
			self._Refs.Card.BackgroundTransparency = locked and 0.6 or 0.28
			if not locked then
				ThemeManager:UpdateBinding(self.Window, self._Bindings[1], "Card")
			end
		end
		if track then
			track.BackgroundTransparency = locked and 0.55 or 0
		end
		if self:GetValue() ~= nil then
			applyVisual(true)
		end
	end

	element.Cleaner:Add(card.Activated:Connect(function()
		if element.Locked or element._Destroyed then return end
		setValue(not enabled, false)
	end))

	applyVisual(true)
	Shared.Finish(element)
	return element
end

return createToggle
end

Modules["Core"] = function(require)
--!strict
-- CelestialUI Core Module
-- Core types, interfaces, and base functionality

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

export type ThemeMode = "Dark" | "Light" | "Custom"

export type ThemeConfig = {
	Name: string,
	Mode: ThemeMode,
	Colors: {
		Background: Color3,
		Panel: Color3,
		Card: Color3,
		Accent: Color3,
		AccentHover: Color3,
		AccentPress: Color3,
		Text: Color3,
		SubText: Color3,
		DisabledText: Color3,
		Border: Color3,
		BorderGlow: Color3,
		Scrollbar: Color3,
		ScrollbarHover: Color3,
		InputBackground: Color3,
		InputBorder: Color3,
		InputFocusBorder: Color3,
		ToggleOn: Color3,
		ToggleOff: Color3,
		ToggleThumb: Color3,
		Divider: Color3,
		Shadow: Color3,
		NotificationBg: Color3,
		NotificationText: Color3,
		TooltipBg: Color3,
		TooltipText: Color3,
	},
	Transparency: {
		Background: number,
		Panel: number,
		Card: number,
		Accent: number,
		Border: number,
		Shadow: number,
	},
	CornerRadius: number,
	StrokeThickness: number,
	AnimationSpeed: number,
	Font: Enum.Font,
	FontSize: number,
}

export type AssetConfig = {
	Background: string,
	Character: string,
	Logo: string,
}

export type WindowConfig = {
	Name: string,
	Subtitle: string?,
	Logo: string?,
	Size: Vector2?,
	Position: UDim2?,
	Theme: ThemeConfig?,
	Assets: AssetConfig?,
	Keybind: Enum.KeyCode?,
	Resizable: boolean?,
	MinSize: Vector2?,
	MaxSize: Vector2?,
	VIP: boolean?,
	VIPText: string?,
	FooterText: string?,
	FooterIcon: string?,
	OnClose: (() -> ())?,
	OnMinimize: (() -> ())?,
	OnMaximize: (() -> ())?,
}

export type TabConfig = {
	Title: string,
	Icon: string?,
	Order: number?,
	Visible: boolean?,
	OnSelect: (() -> ())?,
}

export type SectionConfig = {
	Title: string,
	Icon: string?,
	Order: number?,
	Side: "Left" | "Right" | "Center"?,
	Visible: boolean?,
}

export type ElementConfig = {
	Title: string,
	Description: string?,
	Icon: string?,
	Order: number?,
	Visible: boolean?,
}

export type ButtonConfig = ElementConfig & {
	Callback: (() -> ())?,
}

export type ToggleConfig = ElementConfig & {
	Default: boolean?,
	Callback: ((boolean) -> ())?,
	Flag: string?,
}

export type SliderConfig = ElementConfig & {
	Min: number,
	Max: number,
	Default: number?,
	Increment: number?,
	Suffix: string?,
	Callback: ((number) -> ())?,
	Flag: string?,
}

export type DropdownConfig = ElementConfig & {
	Options: { string },
	Default: string | { string }?,
	Multi: boolean?,
	Searchable: boolean?,
	Callback: ((string | { string }) -> ())?,
	Flag: string?,
}

export type InputConfig = ElementConfig & {
	Placeholder: string?,
	Default: string?,
	Numeric: boolean?,
	Finished: boolean?,
	Callback: ((string) -> ())?,
	Flag: string?,
}

export type KeybindConfig = ElementConfig & {
	Default: Enum.KeyCode?,
	Callback: ((Enum.KeyCode) -> ())?,
	ChangedCallback: ((Enum.KeyCode) -> ())?,
	Flag: string?,
}

export type ColorpickerConfig = ElementConfig & {
	Default: Color3?,
	Callback: ((Color3) -> ())?,
	Flag: string?,
}

export type ParagraphConfig = ElementConfig & {
	Content: string,
	RichText: boolean?,
}

export type LabelConfig = ElementConfig & {
	Content: string,
	RichText: boolean?,
	TextColor: Color3?,
	TextSize: number?,
}

export type DividerConfig = ElementConfig & {
	Thickness: number?,
	Color: Color3?,
}

-- ============================================================================
-- INTERNAL TYPES
-- ============================================================================

export type Element = {
	Id: string,
	Type: string,
	Config: any,
	Instance: GuiObject?,
	Value: any,
	Callbacks: { [string]: (...any) -> () },
	Destroy: (self: Element) -> (),
	SetValue: (self: Element, value: any) -> (),
	GetValue: (self: Element) -> any,
	Update: (self: Element) -> (),
}

export type Tab = {
	Id: string,
	Config: TabConfig,
	Window: Window,
	Sections: { Section },
	Elements: { Element },
	Container: ScrollingFrame?,
	Button: TextButton?,
	Selected: boolean,
	Destroy: (self: Tab) -> (),
	AddSection: (self: Tab, config: SectionConfig) -> Section,
	AddElement: (self: Tab, element: Element) -> Element,
	Select: (self: Tab) -> (),
	Deselect: (self: Tab) -> (),
}

export type Section = {
	Id: string,
	Config: SectionConfig,
	Tab: Tab,
	Elements: { Element },
	Container: Frame?,
	Header: Frame?,
	Destroy: (self: Section) -> (),
	AddElement: (self: Section, element: Element) -> Element,
	RemoveElement: (self: Section, element: Element) -> (),
}

export type Window = {
	Id: string,
	Config: WindowConfig,
	Tabs: { Tab },
	Elements: { Element },
	ScreenGui: ScreenGui?,
	MainFrame: Frame?,
	Sidebar: Frame?,
	Header: Frame?,
	ContentArea: Frame?,
	Footer: Frame?,
	SelectedTab: Tab?,
	Minimized: boolean,
	Maximized: boolean,
	Destroy: (self: Window) -> (),
	CreateTab: (self: Window, config: TabConfig) -> Tab,
	SelectTab: (self: Window, tab: any) -> (),
	Minimize: (self: Window) -> (),
	Maximize: (self: Window) -> (),
	Restore: (self: Window) -> (),
	Close: (self: Window) -> (),
	SetTheme: (self: Window, theme: ThemeConfig) -> (),
	SetSize: (self: Window, size: Vector2) -> (),
	SetPosition: (self: Window, position: UDim2) -> (),
	TabsById: { [string]: Tab }?,
	ThemeBindings: { any }?,
	Cleaner: any?,
	CurrentTheme: ThemeConfig?,
	SetTitle: ((self: Window, text: string) -> ())?,
	SetSubtitle: ((self: Window, text: string) -> ())?,
	SetLogo: ((self: Window, asset: string) -> ())?,
	SetBackground: ((self: Window, asset: string) -> ())?,
	SetCharacter: ((self: Window, asset: string) -> ())?,
	SetToggleKey: ((self: Window, key: Enum.KeyCode) -> ())?,
	Toggle: ((self: Window) -> ())?,
	Open: ((self: Window) -> ())?,
	SetUIScale: ((self: Window, scale: number) -> ())?,
}

export type Adapter = {
	Name: string,
	Version: string,
	SupportedElements: { string },
	Detect: (gui: Instance) -> boolean,
	Intercept: (api: any) -> any,
	RegisterElements: (elements: { Element }) -> (),
	Render: (window: Window) -> (),
	Destroy: () -> (),
}

export type CleanerItem = RBXScriptConnection | Instance | thread | () -> ()

export type Cleaner = {
	_items: { CleanerItem },
	Add: (self: Cleaner, item: CleanerItem) -> CleanerItem,
	Remove: (self: Cleaner, item: CleanerItem) -> (),
	Destroy: (self: Cleaner) -> (),
}

-- ============================================================================
-- CLEANER IMPLEMENTATION
-- ============================================================================

local Cleaner = {}
Cleaner.__index = Cleaner

function Cleaner.new(): Cleaner
	return setmetatable({ _items = {} }, Cleaner)
end

function Cleaner:Add(item: CleanerItem): CleanerItem
	table.insert(self._items, item)
	return item
end

function Cleaner:Remove(item: CleanerItem)
	local idx = table.find(self._items, item)
	if idx then
		table.remove(self._items, idx)
	end
end

function Cleaner:Destroy()
	for _, item in self._items do
		local t = typeof(item)
		if t == "RBXScriptConnection" then
			item:Disconnect()
		elseif t == "Instance" then
			item:Destroy()
		elseif t == "thread" then
			pcall(task.cancel, item)
		elseif t == "function" then
			pcall(item)
		end
	end
	table.clear(self._items)
end

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

local function create(className: string, properties: { [string]: any }?, children: { Instance }?): Instance
	local instance = Instance.new(className)
	if properties then
		for prop, value in properties do
			if value ~= nil then
				instance[prop] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	return instance
end

local function tween(instance: Instance, tweenInfo: TweenInfo, properties: { [string]: any }): Tween
	local tween = TweenService:Create(instance, tweenInfo, properties)
	tween:Play()
	return tween
end

local function getAssetId(asset: string): string
	if type(asset) ~= "string" then
		return ""
	end
	if asset:match("^[%a][%w+.-]*://") then
		return asset
	end
	return "rbxassetid://" .. asset
end

local function isThumbAsset(asset: any): boolean
	return type(asset) == "string" and string.find(asset, "rbxthumb://", 1, true) ~= nil
end

local function isMobile(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function getViewportSize(): Vector2
	local camera = workspace.CurrentCamera
	if camera then
		return camera.ViewportSize
	end
	return Vector2.new(1024, 768)
end

-- ============================================================================
-- DEFAULT THEME
-- ============================================================================

local DefaultTheme: ThemeConfig = {
	Name = "Celestial Dark",
	Mode = "Dark",
	Colors = {
		Background = Color3.fromRGB(12, 10, 8),
		Panel = Color3.fromRGB(22, 18, 12),
		Card = Color3.fromRGB(34, 27, 15),
		Accent = Color3.fromRGB(245, 184, 50),
		AccentHover = Color3.fromRGB(255, 200, 70),
		AccentPress = Color3.fromRGB(220, 160, 40),
		Text = Color3.fromRGB(255, 255, 255),
		SubText = Color3.fromRGB(205, 195, 175),
		DisabledText = Color3.fromRGB(120, 110, 95),
		Border = Color3.fromRGB(60, 50, 35),
		BorderGlow = Color3.fromRGB(245, 184, 50),
		Scrollbar = Color3.fromRGB(60, 50, 35),
		ScrollbarHover = Color3.fromRGB(90, 75, 50),
		InputBackground = Color3.fromRGB(28, 22, 14),
		InputBorder = Color3.fromRGB(60, 50, 35),
		InputFocusBorder = Color3.fromRGB(245, 184, 50),
		ToggleOn = Color3.fromRGB(245, 184, 50),
		ToggleOff = Color3.fromRGB(60, 50, 35),
		ToggleThumb = Color3.fromRGB(255, 255, 255),
		Divider = Color3.fromRGB(60, 50, 35),
		Shadow = Color3.fromRGB(0, 0, 0),
		NotificationBg = Color3.fromRGB(28, 22, 14),
		NotificationText = Color3.fromRGB(255, 255, 255),
		TooltipBg = Color3.fromRGB(22, 18, 12),
		TooltipText = Color3.fromRGB(255, 255, 255),
	},
	Transparency = {
		Background = 0.04,
		Panel = 0.12,
		Card = 0.28,
		Accent = 0,
		Border = 0,
		Shadow = 0.3,
	},
	CornerRadius = 10,
	StrokeThickness = 1.5,
	AnimationSpeed = 0.15,
	Font = Enum.Font.Gotham,
	FontSize = 13,
}

local LightTheme: ThemeConfig = {
	Name = "Celestial Light",
	Mode = "Light",
	Colors = {
		Background = Color3.fromRGB(248, 245, 240),
		Panel = Color3.fromRGB(255, 253, 250),
		Card = Color3.fromRGB(245, 242, 238),
		Accent = Color3.fromRGB(200, 150, 30),
		AccentHover = Color3.fromRGB(180, 135, 25),
		AccentPress = Color3.fromRGB(160, 120, 20),
		Text = Color3.fromRGB(25, 22, 18),
		SubText = Color3.fromRGB(80, 75, 68),
		DisabledText = Color3.fromRGB(150, 145, 138),
		Border = Color3.fromRGB(220, 215, 205),
		BorderGlow = Color3.fromRGB(200, 150, 30),
		Scrollbar = Color3.fromRGB(220, 215, 205),
		ScrollbarHover = Color3.fromRGB(200, 195, 185),
		InputBackground = Color3.fromRGB(255, 253, 250),
		InputBorder = Color3.fromRGB(220, 215, 205),
		InputFocusBorder = Color3.fromRGB(200, 150, 30),
		ToggleOn = Color3.fromRGB(200, 150, 30),
		ToggleOff = Color3.fromRGB(220, 215, 205),
		ToggleThumb = Color3.fromRGB(255, 255, 255),
		Divider = Color3.fromRGB(220, 215, 205),
		Shadow = Color3.fromRGB(0, 0, 0),
		NotificationBg = Color3.fromRGB(245, 242, 238),
		NotificationText = Color3.fromRGB(25, 22, 18),
		TooltipBg = Color3.fromRGB(255, 253, 250),
		TooltipText = Color3.fromRGB(25, 22, 18),
	},
	Transparency = {
		Background = 0.04,
		Panel = 0.1,
		Card = 0.2,
		Accent = 0,
		Border = 0,
		Shadow = 0.15,
	},
	CornerRadius = 10,
	StrokeThickness = 1.5,
	AnimationSpeed = 0.15,
	Font = Enum.Font.Gotham,
	FontSize = 13,
}

-- ============================================================================
-- DEFAULT ASSETS
-- ============================================================================

local DefaultAssets: AssetConfig = {
	-- Os IDs enviados pelo usuário são Decals (AssetTypeId 13); ImageLabel não aceita Decal
	-- direto em rbxassetid://, então usamos o thumbnail do asset (rbxthumb://) como fonte.
	Background = "rbxthumb://type=Asset&id=79156396455728&w=420&h=420",
	Character = "rbxthumb://type=Asset&id=112071272848599&w=420&h=420",
	Logo = "rbxthumb://type=Asset&id=131456565365590&w=420&h=420",
}

-- ============================================================================
-- ID GENERATOR
-- ============================================================================

local IdCounter = 0
local function generateId(prefix: string): string
	IdCounter += 1
	return prefix .. "_" .. IdCounter .. "_" .. HttpService:GenerateGUID(false):sub(1, 8)
end

local function deepCopy(orig: any): any
	if type(orig) ~= "table" then
		return orig
	end
	local copy = {}
	for k, v in orig do
		copy[deepCopy(k)] = deepCopy(v)
	end
	return setmetatable(copy, getmetatable(orig))
end

-- ============================================================================
-- MODULE EXPORTS
-- ============================================================================

local Core = {
	Version = "1.0.0",
	Cleaner = Cleaner,
	Create = create,
	Tween = tween,
	GetAssetId = getAssetId,
	IsThumbAsset = isThumbAsset,
	IsMobile = isMobile,
	GetViewportSize = getViewportSize,
	GenerateId = generateId,
	DeepCopy = deepCopy,
	DefaultTheme = DefaultTheme,
	LightTheme = LightTheme,
	DefaultAssets = DefaultAssets,
}

return Core
end

Modules["ElementRegistry"] = function(require)
--!strict
-- CelestialUI Element Registry
-- Central registry for all UI elements with search and filtering

local Core = require("Core")

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

export type ElementRegistry = {
	Elements: { [string]: Core.Element },
	ByType: { [string]: { Core.Element } },
	ByTab: { [string]: { Core.Element } },
	ByFlag: { [string]: Core.Element },
	SearchIndex: { [string]: { string } },
	Register: (self: ElementRegistry, element: Core.Element) -> (),
	Unregister: (self: ElementRegistry, elementId: string) -> boolean,
	Get: (self: ElementRegistry, elementId: string) -> Core.Element?,
	GetByType: (self: ElementRegistry, elementType: string) -> { Core.Element },
	GetByTab: (self: ElementRegistry, tabId: string) -> { Core.Element },
	GetByFlag: (self: ElementRegistry, flag: string) -> Core.Element?,
	Search: (self: ElementRegistry, query: string, options: SearchOptions?) -> { Core.Element },
	Clear: (self: ElementRegistry) -> (),
	Destroy: (self: ElementRegistry) -> (),
	GetAll: (self: ElementRegistry) -> { Core.Element },
	GetCount: (self: ElementRegistry) -> number,
}

export type SearchOptions = {
	Types: { string }?,
	Tabs: { string }?,
	Flags: boolean?,
	CaseSensitive: boolean?,
	ExactMatch: boolean?,
	Limit: number?,
}

-- ============================================================================
-- ELEMENT REGISTRY IMPLEMENTATION
-- ============================================================================

local ElementRegistry: ElementRegistry = {
	Elements = {},
	ByType = {},
	ByTab = {},
	ByFlag = {},
	SearchIndex = {},
}

function ElementRegistry:Register(element: Core.Element)
	if not element or not element.Id then
		warn("[ElementRegistry] Invalid element: missing Id")
		return
	end

	if self.Elements[element.Id] then
		warn("[ElementRegistry] Element already registered: " .. element.Id)
		return
	end

	self.Elements[element.Id] = element

	-- Index by type
	local elemType = element.Type or "Unknown"
	if not self.ByType[elemType] then
		self.ByType[elemType] = {}
	end
	table.insert(self.ByType[elemType], element)

	-- Index by tab (if element has tab reference)
	if element.Tab and element.Tab.Id then
		local tabId = element.Tab.Id
		if not self.ByTab[tabId] then
			self.ByTab[tabId] = {}
		end
		table.insert(self.ByTab[tabId], element)
	end

	-- Index by flag
	if element.Config and element.Config.Flag then
		self.ByFlag[element.Config.Flag] = element
	end

	-- Update search index
	self:UpdateSearchIndex(element)
end

function ElementRegistry:Unregister(elementId: string): boolean
	local element = self.Elements[elementId]
	if not element then
		return false
	end

	-- Remove from type index
	local elemType = element.Type or "Unknown"
	if self.ByType[elemType] then
		local idx = table.find(self.ByType[elemType], element)
		if idx then
			table.remove(self.ByType[elemType], idx)
		end
		if #self.ByType[elemType] == 0 then
			self.ByType[elemType] = nil
		end
	end

	-- Remove from tab index
	if element.Tab and element.Tab.Id and self.ByTab[element.Tab.Id] then
		local idx = table.find(self.ByTab[element.Tab.Id], element)
		if idx then
			table.remove(self.ByTab[element.Tab.Id], idx)
		end
		if #self.ByTab[element.Tab.Id] == 0 then
			self.ByTab[element.Tab.Id] = nil
		end
	end

	-- Remove from flag index
	if element.Config and element.Config.Flag then
		self.ByFlag[element.Config.Flag] = nil
	end

	-- Remove from search index
	self:RemoveFromSearchIndex(element)

	-- Remove from main registry
	self.Elements[elementId] = nil

	return true
end

function ElementRegistry:Get(elementId: string): Core.Element?
	return self.Elements[elementId]
end

function ElementRegistry:GetByType(elementType: string): { Core.Element }
	return self.ByType[elementType] or {}
end

function ElementRegistry:GetByTab(tabId: string): { Core.Element }
	return self.ByTab[tabId] or {}
end

function ElementRegistry:GetByFlag(flag: string): Core.Element?
	return self.ByFlag[flag]
end

function ElementRegistry:Search(query: string, options: SearchOptions?): { Core.Element }
	options = options or {}
	local results: { Core.Element } = {}
	local seen: { [string]: boolean } = {}
	local lowerQuery = options.CaseSensitive and query or string.lower(query)
	local limit = options.Limit or 100

	if query == "" then
		-- Return all elements (with filters)
		for _, element in self.Elements do
			if self:MatchesFilters(element, options) then
				table.insert(results, element)
				if #results >= limit then break end
			end
		end
		return results
	end

	-- Search in index
	local searchTerms = string.split(lowerQuery, " ")
	local candidateIds: { [string]: number } = {}

	for _, term in searchTerms do
		if term ~= "" then
			-- Direct match in index
			local ids = self.SearchIndex[term] or {}
			for _, id in ids do
				candidateIds[id] = (candidateIds[id] or 0) + 1
			end

			-- Partial match
			for indexTerm, ids in self.SearchIndex do
				if string.find(indexTerm, term, 1, true) then
					for _, id in ids do
						candidateIds[id] = (candidateIds[id] or 0) + 0.5
					end
				end
			end
		end
	end

	-- Sort by relevance
	local sortedCandidates: { string } = {}
	for id, score in candidateIds do
		table.insert(sortedCandidates, id)
	end
	table.sort(sortedCandidates, function(a, b)
		return (candidateIds[a] or 0) > (candidateIds[b] or 0)
	end)

	-- Build results
	for _, id in sortedCandidates do
		if #results >= limit then break end
		local element = self.Elements[id]
		if element and not seen[id] and self:MatchesFilters(element, options) then
			seen[id] = true
			table.insert(results, element)
		end
	end

	return results
end

function ElementRegistry:MatchesFilters(element: Core.Element, options: SearchOptions): boolean
	if options.Types and #options.Types > 0 then
		local match = false
		for _, t in options.Types do
			if element.Type == t then
				match = true
				break
			end
		end
		if not match then return false end
	end

	if options.Tabs and #options.Tabs > 0 then
		local match = false
		if element.Tab and element.Tab.Id then
			for _, t in options.Tabs do
				if element.Tab.Id == t then
					match = true
					break
				end
			end
		end
		if not match then return false end
	end

	return true
end

function ElementRegistry:UpdateSearchIndex(element: Core.Element)
	local terms: { string } = {}

	-- Add title
	if element.Config and element.Config.Title then
		local titleWords = string.split(string.lower(element.Config.Title), " ")
		for _, word in titleWords do
			if word ~= "" then table.insert(terms, word) end
		end
	end

	-- Add description
	if element.Config and element.Config.Description then
		local descWords = string.split(string.lower(element.Config.Description), " ")
		for _, word in descWords do
			if word ~= "" then table.insert(terms, word) end
		end
	end

	-- Add type
	table.insert(terms, string.lower(element.Type or ""))

	-- Add tab title
	if element.Tab and element.Tab.Config and element.Tab.Config.Title then
		local tabWords = string.split(string.lower(element.Tab.Config.Title), " ")
		for _, word in tabWords do
			if word ~= "" then table.insert(terms, word) end
		end
	end

	-- Add flag
	if element.Config and element.Config.Flag then
		table.insert(terms, string.lower(element.Config.Flag))
	end

	-- Index each term
	for _, term in terms do
		if not self.SearchIndex[term] then
			self.SearchIndex[term] = {}
		end
		if not table.find(self.SearchIndex[term], element.Id) then
			table.insert(self.SearchIndex[term], element.Id)
		end
	end
end

function ElementRegistry:RemoveFromSearchIndex(element: Core.Element)
	-- Rebuild search index (simpler than incremental removal)
	self.SearchIndex = {}
	for _, elem in self.Elements do
		if elem ~= element then
			self:UpdateSearchIndex(elem)
		end
	end
end

function ElementRegistry:Clear()
	self.Elements = {}
	self.ByType = {}
	self.ByTab = {}
	self.ByFlag = {}
	self.SearchIndex = {}
end

function ElementRegistry:Destroy()
	self:Clear()
end

function ElementRegistry:GetAll(): { Core.Element }
	local all: { Core.Element } = {}
	for _, element in self.Elements do
		table.insert(all, element)
	end
	return all
end

function ElementRegistry:GetCount(): number
	local count = 0
	for _ in self.Elements do
		count += 1
	end
	return count
end

return ElementRegistry
end

Modules["LayoutManager"] = function(require)
--!strict
-- CelestialUI Layout Manager
-- Automatic layout system for responsive UI

local Core = require("Core")

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

export type LayoutConfig = {
	Direction: "Vertical" | "Horizontal" | "Grid",
	Padding: UDim,
	CellPadding: UDim2?,
	CellSize: UDim2?,
	FillDirection: Enum.FillDirection?,
	HorizontalAlignment: Enum.HorizontalAlignment?,
	VerticalAlignment: Enum.VerticalAlignment?,
	SortOrder: Enum.SortOrder?,
	AutoSize: Enum.AutomaticSize?,
	MaxColumns: number?,
	MinColumnWidth: number?,
	MaxColumnWidth: number?,
}

export type LayoutManager = {
	Layouts: { [string]: LayoutConfig },
	CreateLayout: (self: LayoutManager, name: string, config: LayoutConfig) -> LayoutConfig,
	GetLayout: (self: LayoutManager, name: string) -> LayoutConfig?,
	ApplyLayout: (self: LayoutManager, container: GuiObject, layoutName: string, children: { GuiObject }?) -> (),
	CalculateGridLayout: (container: GuiObject, children: { GuiObject }, config: LayoutConfig) -> { [GuiObject]: UDim2 },
	CalculateFlexLayout: (container: GuiObject, children: { GuiObject }, direction: "Horizontal" | "Vertical", padding: UDim, alignment: Enum.HorizontalAlignment | Enum.VerticalAlignment) -> { [GuiObject]: UDim2 },
	UpdateCanvasSize: (scrollFrame: ScrollingFrame, layout: UIListLayout | UIGridLayout) -> (),
	SetupAutoScroll: (scrollFrame: ScrollingFrame, layout: UIListLayout | UIGridLayout) -> RBXScriptConnection,
}

-- ============================================================================
-- PREDEFINED LAYOUTS
-- ============================================================================

local PredefinedLayouts: { [string]: LayoutConfig } = {
	["VerticalList"] = {
		Direction = "Vertical",
		Padding = UDim.new(0, 8),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		AutoSize = Enum.AutomaticSize.Y,
	},
	["HorizontalList"] = {
		Direction = "Horizontal",
		Padding = UDim.new(0, 8),
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		AutoSize = Enum.AutomaticSize.X,
	},
	["Grid2Col"] = {
		Direction = "Grid",
		Padding = UDim.new(0, 8),
		CellPadding = UDim2.new(0, 8, 0, 8),
		CellSize = UDim2.new(0.5, -4, 0, 100),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		MaxColumns = 2,
		MinColumnWidth = 150,
	},
	["Grid3Col"] = {
		Direction = "Grid",
		Padding = UDim.new(0, 8),
		CellPadding = UDim2.new(0, 8, 0, 8),
		CellSize = UDim2.new(0.333, -6, 0, 100),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		MaxColumns = 3,
		MinColumnWidth = 120,
	},
	["GridAuto"] = {
		Direction = "Grid",
		Padding = UDim.new(0, 8),
		CellPadding = UDim2.new(0, 8, 0, 8),
		CellSize = UDim2.new(0, 200, 0, 100),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		MaxColumns = 4,
		MinColumnWidth = 150,
		MaxColumnWidth = 300,
	},
	["SidebarTabs"] = {
		Direction = "Vertical",
		Padding = UDim.new(0, 4),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Stretch,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		AutoSize = Enum.AutomaticSize.Y,
	},
	["SectionElements"] = {
		Direction = "Vertical",
		Padding = UDim.new(0, 6),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Stretch,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		AutoSize = Enum.AutomaticSize.Y,
	},
	["CardGrid"] = {
		Direction = "Grid",
		Padding = UDim.new(0, 12),
		CellPadding = UDim2.new(0, 12, 0, 12),
		CellSize = UDim2.new(0.5, -6, 0, 140),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		MaxColumns = 2,
		MinColumnWidth = 200,
	},
}

-- ============================================================================
-- LAYOUT MANAGER IMPLEMENTATION
-- ============================================================================

local LayoutManager: LayoutManager = {
	Layouts = {},
}

-- Initialize with predefined layouts
for name, config in PredefinedLayouts do
	LayoutManager.Layouts[name] = config
end

function LayoutManager:CreateLayout(name: string, config: LayoutConfig): LayoutConfig
	if not name or name == "" then
		warn("[LayoutManager] Invalid layout name")
		return config
	end
	self.Layouts[name] = config
	return config
end

function LayoutManager:GetLayout(name: string): LayoutConfig?
	return self.Layouts[name]
end

function LayoutManager:ApplyLayout(container: GuiObject, layoutName: string, children: { GuiObject }?): ()
	local layout = self.Layouts[layoutName]
	if not layout then
		warn("[LayoutManager] Layout not found: " .. layoutName)
		return
	end

	-- Clear existing layout objects
	for _, child in container:GetChildren() do
		if child:IsA("UIListLayout") or child:IsA("UIGridLayout") or child:IsA("UIPadding") then
			child:Destroy()
		end
	end

	local layoutInstance: UIListLayout | UIGridLayout
	local paddingInstance: UIPadding

	if layout.Direction == "Grid" then
		layoutInstance = Instance.new("UIGridLayout")
		layoutInstance.CellPadding = layout.CellPadding or UDim2.new(0, 8, 0, 8)
		layoutInstance.CellSize = layout.CellSize or UDim2.new(0, 200, 0, 100)
		layoutInstance.FillDirection = layout.FillDirection or Enum.FillDirection.Vertical
		layoutInstance.HorizontalAlignment = layout.HorizontalAlignment or Enum.HorizontalAlignment.Center
		layoutInstance.VerticalAlignment = layout.VerticalAlignment or Enum.VerticalAlignment.Top
		layoutInstance.SortOrder = layout.SortOrder or Enum.SortOrder.LayoutOrder
		layoutInstance.StartCorner = Enum.StartCorner.TopLeft
	else
		layoutInstance = Instance.new("UIListLayout")
		layoutInstance.Padding = layout.Padding or UDim.new(0, 8)
		layoutInstance.FillDirection = layout.FillDirection or Enum.FillDirection.Vertical
		layoutInstance.HorizontalAlignment = layout.HorizontalAlignment or Enum.HorizontalAlignment.Center
		layoutInstance.VerticalAlignment = layout.VerticalAlignment or Enum.VerticalAlignment.Top
		layoutInstance.SortOrder = layout.SortOrder or Enum.SortOrder.LayoutOrder
	end

	layoutInstance.Parent = container

	paddingInstance = Instance.new("UIPadding")
	paddingInstance.PaddingTop = layout.Padding or UDim.new(0, 8)
	paddingInstance.PaddingBottom = layout.Padding or UDim.new(0, 8)
	paddingInstance.PaddingLeft = layout.Padding or UDim.new(0, 8)
	paddingInstance.PaddingRight = layout.Padding or UDim.new(0, 8)
	paddingInstance.Parent = container

	-- Setup auto canvas size for scrolling frames
	if container:IsA("ScrollingFrame") then
		if layout.AutoSize then
			container.AutomaticCanvasSize = layout.AutoSize
		else
			container.AutomaticCanvasSize = Enum.AutomaticSize.Y
		end
		container.ScrollBarThickness = 6
		container.ScrollBarImageTransparency = 0.3
	end

	-- Apply layout order to children if provided
	if children then
		for i, child in children do
			if child:IsA("GuiObject") then
				child.LayoutOrder = i
			end
		end
	end
end

function LayoutManager:CalculateGridLayout(
	container: GuiObject,
	children: { GuiObject },
	config: LayoutConfig
): { [GuiObject]: UDim2 }
	local results: { [GuiObject]: UDim2 } = {}
	if #children == 0 then return results end

	local containerSize = container.AbsoluteSize
	local cellSize = config.CellSize or UDim2.new(0, 200, 0, 100)
	local cellPadding = config.CellPadding or UDim2.new(0, 8, 0, 8)
	local maxColumns = config.MaxColumns or 4
	local minColumnWidth = config.MinColumnWidth or 150

	-- Calculate actual column count based on container width
	local cellWidth = cellSize.X.Offset > 0 and cellSize.X.Offset or (containerSize.X * cellSize.X.Scale)
	local availableWidth = containerSize.X - (cellPadding.X.Offset * 2)
	local cols = math.floor((availableWidth + cellPadding.X.Offset) / (cellWidth + cellPadding.X.Offset))
	cols = math.clamp(cols, 1, maxColumns)
	cols = math.max(cols, 1)

	-- Recalculate cell width to fit exactly
	local totalPadding = cellPadding.X.Offset * (cols + 1)
	cellWidth = (availableWidth - cellPadding.X.Offset * (cols - 1)) / cols
	cellWidth = math.max(cellWidth, minColumnWidth)
	if config.MaxColumnWidth then
		cellWidth = math.min(cellWidth, config.MaxColumnWidth)
	end

	local cellHeight = cellSize.Y.Offset > 0 and cellSize.Y.Offset or (containerSize.Y * cellSize.Y.Scale)

	local row = 0
	local col = 0

	for _, child in children do
		if child:IsA("GuiObject") then
			local x = cellPadding.X.Offset + col * (cellWidth + cellPadding.X.Offset)
			local y = cellPadding.Y.Offset + row * (cellHeight + cellPadding.Y.Offset)

			results[child] = UDim2.new(0, x, 0, y)

			col += 1
			if col >= cols then
				col = 0
				row += 1
			end
		end
	end

	return results
end

function LayoutManager:CalculateFlexLayout(
	container: GuiObject,
	children: { GuiObject },
	direction: "Horizontal" | "Vertical",
	padding: UDim,
	alignment: Enum.HorizontalAlignment | Enum.VerticalAlignment
): { [GuiObject]: UDim2 }
	local results: { [GuiObject]: UDim2 } = {}
	if #children == 0 then return results end

	local containerSize = container.AbsoluteSize
	local totalSize = 0
	local flexibleCount = 0

	-- First pass: calculate fixed sizes
	for _, child in children do
		if child:IsA("GuiObject") then
			local size = direction == "Horizontal" and child.AbsoluteSize.X or child.AbsoluteSize.Y
			if child.Size[direction == "Horizontal" and "X" or "Y"].Scale > 0 then
				flexibleCount += 1
			else
				totalSize += size
			end
		end
	end

	-- Calculate flexible size
	local paddingTotal = padding.Offset * (#children - 1)
	local availableSize = (direction == "Horizontal" and containerSize.X or containerSize.Y) - paddingTotal - totalSize
	local flexibleSize = flexibleCount > 0 and availableSize / flexibleCount or 0

	-- Second pass: assign positions
	local currentPos = padding.Offset
	for _, child in children do
		if child:IsA("GuiObject") then
			local size = direction == "Horizontal" and child.AbsoluteSize.X or child.AbsoluteSize.Y
			local isFlexible = child.Size[direction == "Horizontal" and "X" or "Y"].Scale > 0
			local finalSize = isFlexible and flexibleSize or size

			if direction == "Horizontal" then
				results[child] = UDim2.new(0, currentPos, 0, 0)
				child.Size = UDim2.new(0, finalSize, 1, 0)
			else
				results[child] = UDim2.new(0, 0, 0, currentPos)
				child.Size = UDim2.new(1, 0, 0, finalSize)
			end

			currentPos += finalSize + padding.Offset
		end
	end

	return results
end

function LayoutManager:UpdateCanvasSize(scrollFrame: ScrollingFrame, layout: UIListLayout | UIGridLayout)
	if not scrollFrame or not layout then return end

	-- Force layout update
	task.defer(function()
		if scrollFrame:IsA("ScrollingFrame") then
			local contentSize = layout.AbsoluteContentSize
			scrollFrame.CanvasSize = UDim2.new(0, contentSize.X, 0, contentSize.Y)
		end
	end)
end

function LayoutManager:SetupAutoScroll(scrollFrame: ScrollingFrame, layout: UIListLayout | UIGridLayout): RBXScriptConnection
	local connection = layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if scrollFrame and scrollFrame.Parent then
			local contentSize = layout.AbsoluteContentSize
			scrollFrame.CanvasSize = UDim2.new(0, contentSize.X, 0, contentSize.Y)
		end
	end)

	return connection
end

-- ============================================================================
-- RESPONSIVE HELPERS
-- ============================================================================

function LayoutManager.GetResponsiveColumns(viewportWidth: number, minColumnWidth: number, maxColumns: number): number
	local cols = math.floor(viewportWidth / minColumnWidth)
	return math.clamp(cols, 1, maxColumns)
end

function LayoutManager.CalculateOptimalCellSize(
	containerWidth: number,
	columns: number,
	padding: number,
	aspectRatio: number?
): Vector2
	local totalPadding = padding * (columns + 1)
	local availableWidth = containerWidth - totalPadding - padding * (columns - 1)
	local cellWidth = availableWidth / columns
	local cellHeight = aspectRatio and (cellWidth / aspectRatio) or cellWidth
	return Vector2.new(cellWidth, cellHeight)
end

return LayoutManager
end

Modules["Renderer"] = function(require)
--!strict
-- CelestialUI Renderer
-- Constrói a interface (janela, sidebar, topbar, conteúdo, footer) e gerencia abas/seções

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local LayoutManager = require("LayoutManager")
local WindowManager = require("WindowManager")
local Components = require("Components")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Renderer = {}

-- ============================================================================
-- HELPERS
-- ============================================================================

local function bind(window: any, instance: Instance, property: string, colorKey: string, transpProperty: string?, transpKey: string?, transpOffset: number?)
	return ThemeManager:Bind(window, instance, property, colorKey, transpProperty, transpKey, transpOffset)
end

local function currentTheme(window: any): any
	return (window and window.CurrentTheme) or ThemeManager.CurrentTheme
end

local function attachScreenGui(gui: ScreenGui): boolean
	local candidates: { Instance } = {}
	if typeof(gethui) == "function" then
		local ok, hidden = pcall(gethui)
		if ok and hidden then
			table.insert(candidates, hidden)
		end
	end
	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and core then
		table.insert(candidates, core)
	end
	local player = Players.LocalPlayer
	if player then
		local playerGui = player:FindFirstChild("PlayerGui")
		if playerGui then
			table.insert(candidates, playerGui)
		end
	end
	for _, parent in candidates do
		local ok = pcall(function()
			gui.Parent = parent
		end)
		if ok then
			return true
		end
	end
	return false
end

local function matchesFilter(element: any, query: string): boolean
	if query == nil or query == "" then
		return true
	end
	local cfg = element.Config or {}
	local haystack = string.lower(tostring(cfg.Title or "") .. " " .. tostring(cfg.Description or cfg.Desc or "") .. " " .. tostring(element.Type or ""))
	return string.find(haystack, query, 1, true) ~= nil
end

local function createTabButton(window: any, tab: any)
	local clean = tab.Cleaner
	local cfg = tab.Config or {}
	local button = Core.Create("TextButton", {
		Name = "TabButton",
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Color3.fromRGB(245, 184, 50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ClipsDescendants = true,
		LayoutOrder = #window.Tabs + 1,
	}) :: TextButton
	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 10) })
	corner.Parent = button
	local gradient = Core.Create("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 236, 186)),
		Rotation = 90,
	})
	gradient.Parent = button
	bind(window, button, "BackgroundColor3", "Accent")

	local iconOffset = 0
	local icon = nil
	local iconBinding = nil
	local glyph = nil
	local glyphBinding = nil
	local iconText = cfg.Icon
	local glyphText = cfg.Glyph
	if type(iconText) == "string" and iconText ~= "" and Components.Shared.IsAssetIcon(iconText) then
		iconOffset = 26
		icon = Core.Create("ImageLabel", {
			Name = "Icon",
			Image = Core.GetAssetId(iconText),
			Size = UDim2.new(0, 18, 0, 18),
			Position = UDim2.new(0, 14, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ImageColor3 = Color3.fromRGB(205, 195, 175),
		}) :: ImageLabel
		icon.Parent = button
		iconBinding = bind(window, icon, "ImageColor3", "SubText")
	elseif type(glyphText) == "string" and glyphText ~= "" then
		iconOffset = 26
		glyph = Core.Create("TextLabel", {
			Name = "Glyph",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 24, 0, 24),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			Text = glyphText,
			TextColor3 = Color3.fromRGB(205, 195, 175),
			TextXAlignment = Enum.TextXAlignment.Center,
		}) :: TextLabel
		glyph.Parent = button
		glyphBinding = bind(window, glyph, "TextColor3", "SubText")
	end

	local title = Core.Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14 + iconOffset, 0, 0),
		Size = UDim2.new(1, -22 - iconOffset, 1, 0),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		Text = cfg.Title or "Aba",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	title.Parent = button
	local titleBinding = bind(window, title, "TextColor3", "SubText")

	tab.UIButton = button
	tab._Ui = {
		Button = button,
		Title = title,
		TitleBinding = titleBinding,
		Icon = icon,
		IconBinding = iconBinding,
		Glyph = glyph,
		GlyphBinding = glyphBinding,
		Gradient = gradient,
	}

	clean:Add(button.Activated:Connect(function()
		Renderer:SelectTab(window, tab)
	end))
	clean:Add(button.MouseEnter:Connect(function()
		if not tab.Selected and button.Parent then
			TweenService:Create(button, TweenInfo.new(0.12), { BackgroundTransparency = 0.82 }):Play()
		end
	end))
	clean:Add(button.MouseLeave:Connect(function()
		if not tab.Selected and button.Parent then
			TweenService:Create(button, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
		end
	end))

	button.Parent = window._Ui.TabList
	return button
end

local function updateTabVisual(tab: any)
	local ui = tab._Ui
	if not ui then return end
	local window = tab.Window
	local selected = tab.Selected == true
	local darkText = Color3.fromRGB(26, 20, 10)
	ui.Button.BackgroundTransparency = if selected then 0.04 else 1
	if ui.Title and ui.Title.Parent then
		if selected then
			ui.Title.TextColor3 = darkText
		else
			ThemeManager:UpdateBinding(window, ui.TitleBinding, "SubText")
		end
	end
	if ui.Icon and ui.Icon.Parent then
		if selected then
			ui.Icon.ImageColor3 = darkText
		else
			ThemeManager:UpdateBinding(window, ui.IconBinding, "SubText")
		end
	end
	if ui.Glyph and ui.Glyph.Parent then
		if selected then
			ui.Glyph.TextColor3 = darkText
		else
			ThemeManager:UpdateBinding(window, ui.GlyphBinding, "SubText")
		end
	end
end

local createSection: any
local createTab: any

createSection = function(tab: any, config: any)
	local cfg = config or {}
	local window = tab.Window
	local section: any = {
		Id = Core.GenerateId("Section"),
		Config = cfg,
		Tab = tab,
		Window = window,
		Elements = {},
		Opened = true,
	}

	local frame = Core.Create("Frame", {
		Name = "Section_" .. section.Id,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = #tab.Sections + 1,
	}) :: Frame
	local frameLayout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	})
	frameLayout.Parent = frame

	local header = Core.Create("TextButton", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 32),
		LayoutOrder = 1,
		BackgroundColor3 = Color3.fromRGB(34, 27, 15),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}) :: TextButton
	local headerCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	headerCorner.Parent = header
	local headerStroke = Core.Create("UIStroke", {
		Color = Color3.fromRGB(60, 50, 35),
		Thickness = 1,
		Transparency = 0.5,
	})
	headerStroke.Parent = header
	bind(window, header, "BackgroundColor3", "Card", "BackgroundTransparency", "Card", 0.35)
	bind(window, headerStroke, "Color", "Border")

	local arrowLabel = Core.Create("TextLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.new(0, 16, 0, 18),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		Text = "▾",
		TextXAlignment = Enum.TextXAlignment.Center,
	}) :: TextLabel
	arrowLabel.Parent = header
	bind(window, arrowLabel, "TextColor3", "Accent")

	local iconOffset = 0
	local iconText = cfg.Icon
	if type(iconText) == "string" and iconText ~= "" and Components.Shared.IsAssetIcon(iconText) then
		iconOffset = 24
		local icon = Core.Create("ImageLabel", {
			Name = "Icon",
			Image = Core.GetAssetId(iconText),
			Size = UDim2.new(0, 16, 0, 16),
			Position = UDim2.new(0, 30, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			ImageColor3 = Color3.fromRGB(245, 184, 50),
		}) :: ImageLabel
		icon.Parent = header
		bind(window, icon, "ImageColor3", "Accent")
	end

	local headerTitle = Core.Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 32 + iconOffset, 0, 0),
		Size = UDim2.new(1, -44 - iconOffset, 1, 0),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		Text = cfg.Title or "Seção",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	headerTitle.Parent = header
	bind(window, headerTitle, "TextColor3", "Accent")

	local body = Core.Create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
	}) :: Frame
	local bodyLayout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	})
	bodyLayout.Parent = body

	header.Parent = frame
	body.Parent = frame
	frame.Parent = tab.Container

	section.Frame = frame
	section.Header = header
	section.Container = body

	function section.Open(self: any)
		self.Opened = true
		body.Visible = true
		arrowLabel.Text = "▾"
	end

	function section.Close(self: any)
		self.Opened = false
		body.Visible = false
		arrowLabel.Text = "▸"
	end

	function section.Toggle(self: any)
		if self.Opened then
			self:Close()
		else
			self:Open()
		end
	end

	function section.AddElement(self: any, element: any)
		if not element or not element.Instance then return element end
		if table.find(self.Elements, element) then return element end
		element.Section = self
		element.Tab = self.Tab
		table.insert(self.Elements, element)
		if not table.find(self.Tab.Elements, element) then
			table.insert(self.Tab.Elements, element)
		end
		if not table.find(self.Window.Elements, element) then
			table.insert(self.Window.Elements, element)
		end
		element.Instance.LayoutOrder = #self.Elements
		local query = self.Window._FilterQuery or ""
		if query ~= "" then
			element.Instance.Visible = matchesFilter(element, query)
		end
		element.Instance.Parent = self.Container
		return element
	end

	function section.RemoveElement(self: any, element: any)
		local idx = table.find(self.Elements, element)
		if idx then table.remove(self.Elements, idx) end
		local tabIdx = table.find(self.Tab.Elements, element)
		if tabIdx then table.remove(self.Tab.Elements, tabIdx) end
		local winIdx = table.find(self.Window.Elements, element)
		if winIdx then table.remove(self.Window.Elements, winIdx) end
	end

	function section.Destroy(self: any)
		local elementsCopy = table.clone(self.Elements)
		for _, element in elementsCopy do
			if element and element.Destroy then
				element:Destroy()
			end
		end
		if self.Frame then
			self.Frame:Destroy()
			self.Frame = nil
		end
		local idx = table.find(tab.Sections, self)
		if idx then
			table.remove(tab.Sections, idx)
		end
		if tab.CurrentSection == self then
			tab.CurrentSection = nil
		end
	end

	-- API nativa: Section:CreateButton/Toggle/... (mesma nomenclatura dos adaptadores)
	for _, elementType in Components.Types do
		local kind = elementType
		local methodName = "Create" .. kind
		section[methodName] = function(self: any, elementConfig: any)
			return Components.Create(kind, self, elementConfig or {})
		end
	end

	section.Cleaner = tab.Cleaner
	section.Cleaner:Add(header.Activated:Connect(function()
		section:Toggle()
	end))
	section.Cleaner:Add(header.MouseEnter:Connect(function()
		if header.Parent then
			TweenService:Create(header, TweenInfo.new(0.12), { BackgroundTransparency = 0.15 }):Play()
		end
	end))
	section.Cleaner:Add(header.MouseLeave:Connect(function()
		if header.Parent then
			local theme = currentTheme(window)
			local base = theme.Transparency.Card or 0
			TweenService:Create(header, TweenInfo.new(0.15), { BackgroundTransparency = math.clamp(base + 0.35, 0, 1) }):Play()
		end
	end))

	table.insert(tab.Sections, section)
	tab.CurrentSection = section
	if cfg.Opened == false then
		section:Close()
	end
	if tab.Selected then
		Renderer:RefreshTopBar(window)
	end
	return section
end

createTab = function(window: any, config: any)
	local cfg = config or {}
	local tab: any = {
		Id = Core.GenerateId("Tab"),
		Config = cfg,
		Window = window,
		Sections = {},
		Elements = {},
		Selected = false,
		Cleaner = Core.Cleaner.new(),
		_Chips = {},
	}
	local contentArea = window._Ui and window._Ui.ContentArea
	if not contentArea then
		warn("[CelestialUI] Janela não inicializada ao criar aba")
		return tab
	end

	local container = Core.Create("ScrollingFrame", {
		Name = "TabContainer_" .. tab.Id,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5,
		ScrollBarImageTransparency = 0.3,
		ClipsDescendants = true,
		Visible = false,
	}) :: ScrollingFrame
	bind(window, container, "ScrollBarImageColor3", "Scrollbar")
	LayoutManager:ApplyLayout(container, "VerticalList")
	container.Parent = contentArea
	tab.Container = container

	table.insert(window.Tabs, tab)
	window.TabsById[tab.Id] = tab

	function tab:AddSection(sectionConfig: any)
		return createSection(self, sectionConfig)
	end

	function tab:CreateSection(sectionConfig: any)
		return createSection(self, sectionConfig)
	end

	-- API nativa: Tab:CreateButton/Toggle/Slider/... (vão para a seção atual ou "Geral")
	for _, elementType in Components.Types do
		local kind = elementType
		local methodName = "Create" .. kind
		tab[methodName] = function(self: any, elementConfig: any)
			if not self.CurrentSection or not self.CurrentSection.Frame then
				self.CurrentSection = createSection(self, { Title = "Geral" })
			end
			return Components.Create(kind, self.CurrentSection, elementConfig or {})
		end
	end

	function tab:AddElement(element: any)
		if not element then return nil end
		if not self.CurrentSection then
			self.CurrentSection = createSection(self, { Title = "Geral" })
		end
		return self.CurrentSection:AddElement(element)
	end

	function tab:Select()
		Renderer:SelectTab(self.Window, self)
	end

	function tab:Deselect()
		self.Selected = false
		if self.Container then self.Container.Visible = false end
		updateTabVisual(self)
	end

	function tab:Destroy()
		local sectionsCopy = table.clone(self.Sections)
		for _, section in sectionsCopy do
			if section and section.Destroy then
				section:Destroy()
			end
		end
		if self.Cleaner then
			self.Cleaner:Destroy()
		end
		if self.Container then
			self.Container:Destroy()
			self.Container = nil
		end
		if self.UIButton then
			self.UIButton:Destroy()
			self.UIButton = nil
		end
		local idx = table.find(self.Window.Tabs, self)
		if idx then table.remove(self.Window.Tabs, idx) end
		self.Window.TabsById[self.Id] = nil
		if self.Window.SelectedTab == self then
			self.Window.SelectedTab = nil
			if not self.Window._Destroyed and self.Window.Tabs[1] then
				Renderer:SelectTab(self.Window, self.Window.Tabs[1])
			elseif not self.Window._Destroyed then
				Renderer:RefreshTopBar(self.Window)
			end
		end
	end

	createTabButton(window, tab)
	if not window.SelectedTab then
		Renderer:SelectTab(window, tab)
	end
	return tab
end

function Renderer:SelectTab(window: any, target: any)
	if not window or not target or window._Destroyed then return end
	if type(target) == "string" then
		target = window.TabsById and window.TabsById[target]
	elseif type(target) == "number" then
		target = window.Tabs[target]
	end
	if not target or target.Window ~= window then return end

	for _, tab in window.Tabs do
		tab.Selected = (tab == target)
		if tab.Container then
			tab.Container.Visible = tab.Selected
		end
		updateTabVisual(tab)
	end
	window.SelectedTab = target

	if window._Ui and window._Ui.SectionSearch then
		window._Ui.SectionSearch.Text = ""
	end
	window._FilterQuery = ""
	if target.Container then
		target.Container.CanvasPosition = Vector2.new(0, 0)
	end
	Renderer:RefreshTopBar(window)

	if type(target.Config.OnSelect) == "function" then
		task.spawn(function()
			local ok, err = pcall(target.Config.OnSelect)
			if not ok then
				warn("[CelestialUI] OnSelect falhou: " .. tostring(err))
			end
		end)
	end
end

function Renderer:SetActiveChip(tab: any, sectionId: string?)
	if not tab or not tab._Chips then return end
	tab._ActiveChipId = sectionId
	for id, chip in tab._Chips do
		local active = id == sectionId
		ThemeManager:UpdateBinding(tab.Window, chip.BackgroundBinding, if active then "Accent" else "Card")
		chip.Button.BackgroundTransparency = if active then 0.04 else 0.38
		ThemeManager:UpdateBinding(tab.Window, chip.StrokeBinding, if active then "Accent" else "Border")
		chip.Stroke.Thickness = if active then 1.5 else 1
		chip.Stroke.Transparency = if active then 0.05 else 0.45
		if active then
			chip.Button.TextColor3 = Color3.fromRGB(26, 20, 10)
		else
			ThemeManager:UpdateBinding(tab.Window, chip.TextBinding, "SubText")
		end
	end
end

function Renderer:RefreshTopBar(window: any)
	local ui = window._Ui
	if not ui or not ui.ChipsFrame then return end
	local chipsFrame = ui.ChipsFrame
	for _, child in chipsFrame:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
	local tab = window.SelectedTab
	if not tab then return end
	tab._Chips = {}
	tab._ActiveChipId = nil

	local useTabsFallback = #tab.Sections == 0
	if ui.SectionSearch then
		ui.SectionSearch.Visible = not useTabsFallback
	end
	chipsFrame.Size = if useTabsFallback then UDim2.new(1, -16, 0, 30) else UDim2.new(1, -190, 0, 30)

	local function createChip(key: string, labelText: string, layoutOrder: number, onClick: any)
		local chipButton = Core.Create("TextButton", {
			Name = "Chip_" .. key,
			Size = UDim2.new(0, 0, 0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.fromRGB(34, 27, 15),
			BackgroundTransparency = 0.38,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			Text = labelText,
			LayoutOrder = layoutOrder,
			ClipsDescendants = true,
		}) :: TextButton
		local chipCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 14) })
		chipCorner.Parent = chipButton
		local chipGradient = Core.Create("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 236, 186)),
			Rotation = 90,
		})
		chipGradient.Parent = chipButton
		local chipStroke = Core.Create("UIStroke", {
			Color = Color3.fromRGB(60, 50, 35),
			Thickness = 1,
			Transparency = 0.45,
		})
		chipStroke.Parent = chipButton
		local chipPad = Core.Create("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
		})
		chipPad.Parent = chipButton
		local backgroundBinding = bind(window, chipButton, "BackgroundColor3", "Card")
		local textBinding = bind(window, chipButton, "TextColor3", "SubText")
		local strokeBinding = bind(window, chipStroke, "Color", "Border")
		chipButton.Parent = chipsFrame
		tab._Chips[key] = {
			Button = chipButton,
			BackgroundBinding = backgroundBinding,
			TextBinding = textBinding,
			StrokeBinding = strokeBinding,
			Stroke = chipStroke,
		}
		tab.Cleaner:Add(chipButton.Activated:Connect(function()
			if type(onClick) == "function" then
				onClick()
			end
		end))
	end

	if useTabsFallback then
		local order = 0
		for _, targetTab in window.Tabs do
			order += 1
			local target = targetTab
			local key = "tab:" .. target.Id
			createChip(key, target.Config.Title or "Aba", order, function()
				Renderer:SelectTab(window, target)
			end)
		end
		Renderer:SetActiveChip(tab, "tab:" .. tab.Id)
	else
		local order = 0
		for _, section in tab.Sections do
			order += 1
			local sectionRef = section
			createChip(section.Id, section.Config.Title or "Seção", order, function()
				Renderer:ScrollToSection(tab, sectionRef)
			end)
		end
		Renderer:SetActiveChip(tab, nil)
	end
end

function Renderer:ScrollToSection(tab: any, section: any)
	if not tab or not tab.Container or not section or not section.Frame then return end
	if section.Opened == false and section.Open then
		section:Open()
	end
	local container = tab.Container
	if not container.Parent then return end
	local targetY = section.Frame.AbsolutePosition.Y - container.AbsolutePosition.Y + container.CanvasPosition.Y
	local maxY = math.max(0, container.AbsoluteCanvasSize.Y - container.AbsoluteSize.Y)
	targetY = math.clamp(targetY - 6, 0, maxY)
	local tween = TweenService:Create(container, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CanvasPosition = Vector2.new(container.CanvasPosition.X, targetY),
	})
	tween:Play()
	Renderer:SetActiveChip(tab, section.Id)
end

function Renderer:FilterTab(window: any, query: string)
	local tab = window and window.SelectedTab
	if not tab then return end
	local q = string.lower(query or "")
	if q ~= "" then
		q = string.gsub(q, "^%s+", "")
		q = string.gsub(q, "%s+$", "")
	end
	window._FilterQuery = q
	for _, section in tab.Sections do
		local anyVisible = false
		for _, element in section.Elements do
			local visible = matchesFilter(element, q)
			if element.Instance and element.Instance.Parent then
				element.Instance.Visible = visible
			end
			if visible then
				anyVisible = true
			end
		end
		if section.Frame then
			section.Frame.Visible = (q == "") or anyVisible
		end
	end
end

-- ============================================================================
-- CONSTRUÇÃO DO CHROME (header, sidebar, topbar, footer, configurações)
-- ============================================================================

local function makeHeaderButton(window: any, parent: Instance, glyph: string, rightOffset: number, zIndex: number?)
	local theme = currentTheme(window)
	local button = Core.Create("TextButton", {
		Name = "HeaderButton",
		Size = UDim2.new(0, 30, 0, 30),
		Position = UDim2.new(1, rightOffset, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = theme.Colors.Card,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = glyph,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = theme.Colors.SubText,
		ZIndex = zIndex or 3,
	}) :: TextButton
	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 6) })
	corner.Parent = button
	bind(window, button, "BackgroundColor3", "Card")
	bind(window, button, "TextColor3", "SubText")
	button.MouseEnter:Connect(function()
		if button.Parent then
			TweenService:Create(button, TweenInfo.new(0.12), { BackgroundTransparency = 0.25 }):Play()
		end
	end)
	button.MouseLeave:Connect(function()
		if button.Parent then
			TweenService:Create(button, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
		end
	end)
	button.Parent = parent
	return button
end

local function buildHeader(window: any, cfg: any)
	local ui = window._Ui
	local theme = currentTheme(window)
	local header = Core.Create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 74),
		BackgroundColor3 = theme.Colors.Panel,
		BorderSizePixel = 0,
		ZIndex = 10,
		Active = true,
	}) :: Frame
	bind(window, header, "BackgroundColor3", "Panel", "BackgroundTransparency", "Panel", 0.4)

	local divider = Core.Create("Frame", {
		Name = "HeaderDivider",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = theme.Colors.Divider,
		BorderSizePixel = 0,
	})
	divider.Parent = header
	bind(window, divider, "BackgroundColor3", "Divider")

	local logoAsset = cfg.Logo
	if logoAsset == nil then
		logoAsset = ui.Assets.Logo
	end
	local hasLogo = type(logoAsset) == "string" and logoAsset ~= ""
	local logo = Core.Create("ImageLabel", {
		Name = "Logo",
		Size = UDim2.new(0, 228, 0, 76),
		Position = UDim2.new(0, 8, 0, -6),
		BackgroundTransparency = 1,
		Image = if hasLogo then Core.GetAssetId(logoAsset) else "",
		ScaleType = if hasLogo and Core.IsThumbAsset(logoAsset) then Enum.ScaleType.Stretch else Enum.ScaleType.Fit,
		Visible = hasLogo,
		Active = false,
		ZIndex = 2,
	}) :: ImageLabel
	logo.Parent = header

	local title = Core.Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14, 0, 22),
		Size = UDim2.new(0.5, -20, 0, 26),
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		Text = cfg.Name or "Janela",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = not hasLogo,
		ZIndex = 2,
	}) :: TextLabel
	title.Parent = header
	bind(window, title, "TextColor3", "Text")

	local subtitle = Core.Create("TextLabel", {
		Name = "Subtitle",
		BackgroundTransparency = 1,
		Position = if hasLogo then UDim2.new(0, 128, 0, 55) else UDim2.new(0, 14, 0, 44),
		Size = if hasLogo then UDim2.new(0.5, -140, 0, 14) else UDim2.new(0.5, -20, 0, 16),
		Font = Enum.Font.Gotham,
		TextSize = if hasLogo then 10 else 11,
		Text = cfg.Subtitle or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = cfg.Subtitle ~= nil and cfg.Subtitle ~= "",
		ZIndex = 2,
	}) :: TextLabel
	subtitle.Parent = header
	bind(window, subtitle, "TextColor3", "Accent")

	local vipText = cfg.VIPText
	local showVip = cfg.VIP == true or (type(vipText) == "string" and vipText ~= "")
	local vip = Core.Create("Frame", {
		Name = "VipBadge",
		Size = UDim2.new(0, 118, 0, 28),
		Position = UDim2.new(1, -162, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = theme.Colors.Background,
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		Visible = showVip,
		ZIndex = 2,
	}) :: Frame
	local vipCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 14) })
	vipCorner.Parent = vip
	local vipStroke = Core.Create("UIStroke", {
		Color = theme.Colors.Accent,
		Thickness = 1.5,
		Transparency = 0.15,
	})
	vipStroke.Parent = vip
	bind(window, vip, "BackgroundColor3", "Background", "BackgroundTransparency", "Background", 0.18)
	bind(window, vipStroke, "Color", "Accent")
	local vipLabel = Core.Create("TextLabel", {
		Name = "VipLabel",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		Text = "♛ " .. (if type(vipText) == "string" and vipText ~= "" then vipText else "VIP"),
		TextXAlignment = Enum.TextXAlignment.Center,
	}) :: TextLabel
	vipLabel.Parent = vip
	bind(window, vipLabel, "TextColor3", "Accent")
	vip.Parent = header

	local settingsButton = makeHeaderButton(window, header, "⚙", -120)
	local minimizeButton = makeHeaderButton(window, header, "−", -84)
	local maximizeButton = makeHeaderButton(window, header, "□", -48)
	local closeButton = makeHeaderButton(window, header, "×", -12)

	header.Parent = ui.MainFrame

	ui.Header = header
	ui.Logo = logo
	ui.Title = title
	ui.Subtitle = subtitle
	ui.VipBadge = vip
	ui.SettingsButton = settingsButton
	ui.MinimizeButton = minimizeButton
	ui.MaximizeButton = maximizeButton
	ui.CloseButton = closeButton

	-- Arraste da janela pelo header (mouse + toque)
	local dragging = false
	local dragStart = Vector3.new()
	local startPos = UDim2.new()
	window.Cleaner:Add(header.InputBegan:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			local pos = ui.MainFrame.Position
			startPos = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset)
			WindowManager:SetActiveWindow(window)
		end
	end))
	window.Cleaner:Add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging or not ui.MainFrame then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			ui.MainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))
	window.Cleaner:Add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if not dragging then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

local function buildSidebar(window: any)
	local ui = window._Ui
	local theme = currentTheme(window)
	local sidebar = Core.Create("Frame", {
		Name = "Sidebar",
		Position = UDim2.new(0, 8, 0, 82),
		Size = UDim2.new(0, 180, 1, -90),
		BackgroundColor3 = theme.Colors.Panel,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 9,
	}) :: Frame
	local sidebarCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 12) })
	sidebarCorner.Parent = sidebar
	local sidebarStroke = Core.Create("UIStroke", {
		Color = theme.Colors.BorderGlow,
		Thickness = 1.2,
		Transparency = 0.45,
	})
	sidebarStroke.Parent = sidebar
	bind(window, sidebar, "BackgroundColor3", "Panel", "BackgroundTransparency", "Panel", 0.32)
	bind(window, sidebarStroke, "Color", "BorderGlow")

	local search = Core.Create("TextBox", {
		Name = "TabSearch",
		Size = UDim2.new(1, -20, 0, 32),
		Position = UDim2.new(0, 10, 0, 10),
		BackgroundColor3 = theme.Colors.InputBackground,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		PlaceholderText = "Pesquisar seção...",
		PlaceholderColor3 = theme.Colors.SubText,
		Text = "",
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClipsDescendants = true,
		ZIndex = 10,
	}) :: TextBox
	local searchCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	searchCorner.Parent = search
	local searchStroke = Core.Create("UIStroke", {
		Color = theme.Colors.InputBorder,
		Thickness = 1,
		Transparency = 0.4,
	})
	searchStroke.Parent = search
	local searchPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	})
	searchPad.Parent = search
	bind(window, search, "BackgroundColor3", "InputBackground", "BackgroundTransparency", "Card")
	bind(window, search, "TextColor3", "Text")
	bind(window, search, "PlaceholderColor3", "SubText")
	bind(window, searchStroke, "Color", "InputBorder")
	search.Parent = sidebar

	local tabList = Core.Create("ScrollingFrame", {
		Name = "TabList",
		Position = UDim2.new(0, 0, 0, 52),
		Size = UDim2.new(1, 0, 1, -52),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageTransparency = 0.45,
		ZIndex = 2,
	}) :: ScrollingFrame
	local listLayout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	})
	listLayout.Parent = tabList
	local listPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 8),
	})
	listPad.Parent = tabList
	bind(window, tabList, "ScrollBarImageColor3", "Scrollbar")
	tabList.Parent = sidebar

	window.Cleaner:Add(search:GetPropertyChangedSignal("Text"):Connect(function()
		local query = string.lower(search.Text or "")
		for _, tab in window.Tabs do
			if tab.UIButton then
				if query == "" then
					tab.UIButton.Visible = true
				else
					local title = string.lower(tostring(tab.Config.Title or ""))
					tab.UIButton.Visible = string.find(title, query, 1, true) ~= nil
				end
			end
		end
	end))

	sidebar.Parent = ui.MainFrame
	ui.Sidebar = sidebar
	ui.TabSearch = search
	ui.TabList = tabList
end

local function buildContentChrome(window: any)
	local ui = window._Ui
	local theme = currentTheme(window)
	local body = Core.Create("Frame", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 74),
		Size = UDim2.new(1, 0, 1, -74),
		BackgroundTransparency = 1,
		ZIndex = 8,
	}) :: Frame
	body.Parent = ui.MainFrame
	ui.Body = body

	local topBar = Core.Create("Frame", {
		Name = "TopBar",
		Position = UDim2.new(0, 196, 0, 0),
		Size = UDim2.new(1, -204, 0, 46),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}) :: Frame

	local chipsFrame = Core.Create("ScrollingFrame", {
		Name = "SectionChips",
		Position = UDim2.new(0, 8, 0, 8),
		Size = UDim2.new(1, -16, 0, 30),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ClipsDescendants = true,
	}) :: ScrollingFrame
	local chipsLayout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
	chipsLayout.Parent = chipsFrame
	chipsFrame.Parent = topBar

	local sectionSearch = Core.Create("TextBox", {
		Name = "SectionSearch",
		Size = UDim2.new(0, 166, 0, 26),
		Position = UDim2.new(1, -182, 0, 10),
		BackgroundColor3 = theme.Colors.InputBackground,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		PlaceholderText = "Buscar seção...",
		PlaceholderColor3 = theme.Colors.SubText,
		Text = "",
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClipsDescendants = true,
		ZIndex = 10,
	}) :: TextBox
	local ssCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	ssCorner.Parent = sectionSearch
	local ssStroke = Core.Create("UIStroke", {
		Color = theme.Colors.InputBorder,
		Thickness = 1,
		Transparency = 0.4,
	})
	ssStroke.Parent = sectionSearch
	local ssPad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	})
	ssPad.Parent = sectionSearch
	bind(window, sectionSearch, "BackgroundColor3", "InputBackground", "BackgroundTransparency", "Card")
	bind(window, sectionSearch, "TextColor3", "Text")
	bind(window, sectionSearch, "PlaceholderColor3", "SubText")
	bind(window, ssStroke, "Color", "InputBorder")
	sectionSearch.Parent = topBar

	local contentArea = Core.Create("Frame", {
		Name = "ContentArea",
		Position = UDim2.new(0, 196, 0, 46),
		Size = UDim2.new(1, -204, 1, -96),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}) :: Frame
	contentArea.Parent = body

	topBar.Parent = body

	window.Cleaner:Add(sectionSearch:GetPropertyChangedSignal("Text"):Connect(function()
		Renderer:FilterTab(window, sectionSearch.Text or "")
	end))
	window.Cleaner:Add(sectionSearch.FocusLost:Connect(function()
		Renderer:FilterTab(window, sectionSearch.Text or "")
	end))

	ui.TopBar = topBar
	ui.ChipsFrame = chipsFrame
	ui.SectionSearch = sectionSearch
	ui.ContentArea = contentArea
end

local function buildFooter(window: any, cfg: any)
	local ui = window._Ui
	local theme = currentTheme(window)
	local footer = Core.Create("Frame", {
		Name = "Footer",
		Size = UDim2.new(1, -204, 0, 34),
		Position = UDim2.new(0, 196, 1, -8),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = theme.Colors.Panel,
		BorderSizePixel = 0,
		ZIndex = 10,
	}) :: Frame
	local footerCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 10) })
	footerCorner.Parent = footer
	local footerStroke = Core.Create("UIStroke", {
		Color = theme.Colors.BorderGlow,
		Thickness = 1,
		Transparency = 0.45,
	})
	footerStroke.Parent = footer
	bind(window, footer, "BackgroundColor3", "Panel", "BackgroundTransparency", "Panel", 0.28)
	bind(window, footerStroke, "Color", "BorderGlow")

	local footerText = Core.Create("TextLabel", {
		Name = "FooterText",
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 220, 1, 0),
		Font = Enum.Font.Gotham,
		TextSize = 10,
		Text = cfg.FooterText or ("CelestialUI v" .. Core.Version),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	footerText.Parent = footer
	bind(window, footerText, "TextColor3", "SubText")

	local keybindLabel = Core.Create("TextLabel", {
		Name = "KeybindLabel",
		BackgroundColor3 = theme.Colors.Card,
		BackgroundTransparency = 0.35,
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0, 132, 0, 22),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		Text = "✓ " .. window._ToggleKey.Name,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	local kbCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 11) })
	kbCorner.Parent = keybindLabel
	local kbStroke = Core.Create("UIStroke", {
		Color = theme.Colors.BorderGlow,
		Thickness = 1,
		Transparency = 0.35,
	})
	kbStroke.Parent = keybindLabel
	keybindLabel.Parent = footer
	bind(window, keybindLabel, "BackgroundColor3", "Card", "BackgroundTransparency", "Card", 0.15)
	bind(window, keybindLabel, "TextColor3", "Accent")
	bind(window, kbStroke, "Color", "BorderGlow")

	local profileName = "Jogador"
	local okName, displayName = pcall(function()
		return Players.LocalPlayer.DisplayName
	end)
	if okName and type(displayName) == "string" then
		profileName = displayName
	end
	local profile = Core.Create("TextLabel", {
		Name = "Profile",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.new(0, 220, 1, 0),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		Text = "◉ " .. profileName,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	profile.Parent = footer
	bind(window, profile, "TextColor3", "SubText")

	footer.Parent = ui.MainFrame
	ui.Footer = footer
	ui.FooterText = footerText
	ui.KeybindLabel = keybindLabel
	ui.ProfileLabel = profile
end

local function buildSettings(window: any)
	local ui = window._Ui
	local theme = currentTheme(window)
	local popup = Core.Create("Frame", {
		Name = "SettingsPopup",
		Size = UDim2.new(0, 206, 0, 170),
		Position = UDim2.new(1, -12, 0, 80),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = theme.Colors.Panel,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 60,
	}) :: Frame
	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 10) })
	corner.Parent = popup
	local stroke = Core.Create("UIStroke", {
		Color = theme.Colors.Border,
		Thickness = 1,
		Transparency = 0.25,
	})
	stroke.Parent = popup
	local pad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	})
	pad.Parent = popup
	bind(window, popup, "BackgroundColor3", "Panel", "BackgroundTransparency", "Panel")
	bind(window, stroke, "Color", "Border")

	local title = Core.Create("TextLabel", {
		Name = "SettingsTitle",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 0, 0),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = "Configurações",
		TextXAlignment = Enum.TextXAlignment.Left,
	}) :: TextLabel
	title.Parent = popup
	bind(window, title, "TextColor3", "Text")

	local darkButton = Components.Shared.CreateSmallButton(popup, "Escuro", window, {
		Name = "ThemeDark",
		Size = UDim2.new(0.48, 0, 0, 28),
		Position = UDim2.new(0, 0, 0, 28),
		TextSize = 11,
	})
	local lightButton = Components.Shared.CreateSmallButton(popup, "Claro", window, {
		Name = "ThemeLight",
		Size = UDim2.new(0.48, 0, 0, 28),
		Position = UDim2.new(0.52, 0, 0, 28),
		TextSize = 11,
	})
	window.Cleaner:Add(darkButton.Activated:Connect(function()
		ThemeManager:SetTheme("Celestial Dark")
	end))
	window.Cleaner:Add(lightButton.Activated:Connect(function()
		ThemeManager:SetTheme("Celestial Light")
	end))

	local backgroundButton = Components.Shared.CreateSmallButton(popup, if type(ui.Assets and ui.Assets.Background) == "string" and ui.Assets.Background ~= "" then "Fundo: Ativo" else "Fundo: Oculto", window, {
		Name = "ToggleBackground",
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.new(0, 0, 0, 64),
		TextSize = 11,
	})
	window.Cleaner:Add(backgroundButton.Activated:Connect(function()
		local img = ui.BackgroundImage
		if not img then return end
		img.Visible = not img.Visible
		backgroundButton.Text = if img.Visible then "Fundo: Ativo" else "Fundo: Oculto"
	end))

	local characterButton = Components.Shared.CreateSmallButton(popup, if type(ui.Assets and ui.Assets.Character) == "string" and ui.Assets.Character ~= "" then "Personagem: Ativo" else "Personagem: Oculto", window, {
		Name = "ToggleCharacter",
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.new(0, 0, 0, 96),
		TextSize = 11,
	})
	window.Cleaner:Add(characterButton.Activated:Connect(function()
		local img = ui.CharacterImage
		if not img then return end
		img.Visible = not img.Visible
		characterButton.Text = if img.Visible then "Personagem: Ativo" else "Personagem: Oculto"
	end))

	local info = Core.Create("TextLabel", {
		Name = "Version",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.new(0, 0, 0, 132),
		Font = Enum.Font.Gotham,
		TextSize = 10,
		Text = "CelestialUI v" .. Core.Version,
		TextXAlignment = Enum.TextXAlignment.Left,
	}) :: TextLabel
	info.Parent = popup
	bind(window, info, "TextColor3", "SubText")

	window.Cleaner:Add(ui.SettingsButton.Activated:Connect(function()
		popup.Visible = not popup.Visible
		popup.Parent = ui.MainFrame
		if popup.Visible then
			popup.ZIndex = 60
		end
	end))

	popup.Parent = ui.MainFrame
	ui.SettingsPopup = popup
	ui.ThemeDarkButton = darkButton
	ui.ThemeLightButton = lightButton
	ui.BackgroundButton = backgroundButton
	ui.CharacterButton = characterButton
end

-- ============================================================================
-- MÉTODOS DA JANELA
-- ============================================================================

local function setupWindowMethods(window: any)
	local ui = window._Ui

	function window:CreateTab(cfg: any)
		return createTab(self, cfg)
	end

	function window:CreateSection(cfg: any)
		local tab = self.SelectedTab
		if not tab then
			tab = createTab(self, { Title = "Principal" })
		end
		if not tab then return nil end
		return tab:AddSection(cfg or {})
	end

	function window:GetTab(target: any)
		if type(target) == "string" then
			return self.TabsById and self.TabsById[target]
		end
		return nil
	end

	function window:SelectTab(target: any)
		Renderer:SelectTab(self, target)
	end

	function window:SetTheme(theme: any)
		if not theme then return end
		self.CurrentTheme = theme
		local main = self.MainFrame
		if main then
			local corner = main:FindFirstChildOfClass("UICorner")
			if corner then
				corner.CornerRadius = UDim.new(0, theme.CornerRadius or 10)
			end
			local stroke = main:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = math.max(theme.StrokeThickness or 1.5, 2)
				stroke.Transparency = if theme.Mode == "Light" then 0.25 else 0.08
			end
		end
		ThemeManager:ApplyWindowTheme(self, theme)
		local bgImage = ui.BackgroundImage
		if bgImage and bgImage.Parent then
			bgImage.ImageTransparency = if theme.Mode == "Light" then 0.72 else 0.08
		end
		for _, tab in self.Tabs do
			updateTabVisual(tab)
		end
		local selected = self.SelectedTab
		if selected and selected._ActiveChipId then
			Renderer:SetActiveChip(selected, selected._ActiveChipId)
		end
	end

	function window:SetSize(size: Vector2)
		local main = self.MainFrame
		if not main then return end
		local vp = Core.GetViewportSize()
		local maxW = math.max(360, vp.X * 0.96)
		local maxH = math.max(280, vp.Y * 0.94)
		local w = math.clamp(size.X, math.min(380, maxW), maxW)
		local h = math.clamp(size.Y, math.min(300, maxH), maxH)
		main.Size = UDim2.fromOffset(w, h)
		self.Config.Size = Vector2.new(w, h)
	end

	function window:SetPosition(position: UDim2)
		if self.MainFrame then
			self.MainFrame.Position = position
		end
		self.Config.Position = position
	end

	function window:SetToTheCenter()
		if self.MainFrame then
			self.MainFrame.Position = UDim2.fromScale(0.5, 0.5)
		end
	end

	function window:SetTitle(text: string)
		self.Config.Name = text
		if ui.Title and ui.Title.Parent then
			ui.Title.Text = text or ""
		end
	end

	function window:SetSubtitle(text: string)
		self.Config.Subtitle = text
		if ui.Subtitle and ui.Subtitle.Parent then
			ui.Subtitle.Text = text or ""
			ui.Subtitle.Visible = text ~= nil and text ~= ""
		end
	end

	function window:SetLogo(asset: string)
		self.Config.Logo = asset
		self.Assets = self.Assets or {}
		self.Assets.Logo = asset
		if ui.Assets then
			ui.Assets.Logo = asset
		end
		local hasLogo = type(asset) == "string" and asset ~= ""
		if ui.Logo and ui.Logo.Parent then
			if hasLogo then
				ui.Logo.Image = Core.GetAssetId(asset)
				ui.Logo.ScaleType = if Core.IsThumbAsset(asset) then Enum.ScaleType.Stretch else Enum.ScaleType.Fit
				ui.Logo.Visible = true
			else
				ui.Logo.Image = ""
				ui.Logo.Visible = false
			end
		end
		if ui.Title and ui.Title.Parent then
			ui.Title.Visible = not hasLogo
		end
		if ui.Subtitle and ui.Subtitle.Parent then
			ui.Subtitle.Position = if hasLogo then UDim2.new(0, 128, 0, 55) else UDim2.new(0, 14, 0, 44)
			ui.Subtitle.Size = if hasLogo then UDim2.new(0.5, -140, 0, 14) else UDim2.new(0.5, -20, 0, 16)
			ui.Subtitle.TextSize = if hasLogo then 10 else 11
		end
	end

	function window:SetBackground(asset: string)
		local hasAsset = type(asset) == "string" and asset ~= ""
		self.Config.Background = asset
		self.Assets = self.Assets or {}
		self.Assets.Background = asset
		if ui.Assets then
			ui.Assets.Background = asset
		end
		local bg = ui.BackgroundImage
		if bg and not bg.Parent then
			bg = nil
			ui.BackgroundImage = nil
		end
		if not bg and hasAsset and self.MainFrame then
			local theme = currentTheme(self)
			bg = Core.Create("ImageLabel", {
				Name = "BackgroundImage",
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Image = Core.GetAssetId(asset),
				ImageTransparency = if theme.Mode == "Light" then 0.72 else 0.08,
				ScaleType = if Core.IsThumbAsset(asset) then Enum.ScaleType.Stretch else Enum.ScaleType.Crop,
				ZIndex = 1,
				Active = false,
			}) :: ImageLabel
			local bgCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, theme.CornerRadius or 10) })
			bgCorner.Parent = bg
			bg.Parent = self.MainFrame
			ui.BackgroundImage = bg
		elseif bg then
			if hasAsset then
				bg.Image = Core.GetAssetId(asset)
				bg.ScaleType = if Core.IsThumbAsset(asset) then Enum.ScaleType.Stretch else Enum.ScaleType.Crop
				bg.Visible = true
			else
				bg.Image = ""
				bg.Visible = false
			end
		end
		if ui.BackgroundButton then
			ui.BackgroundButton.Text = if bg and bg.Visible then "Fundo: Ativo" else "Fundo: Oculto"
		end
	end

	function window:SetCharacter(asset: string)
		local hasAsset = type(asset) == "string" and asset ~= ""
		self.Config.Character = asset
		self.Assets = self.Assets or {}
		self.Assets.Character = asset
		if ui.Assets then
			ui.Assets.Character = asset
		end
		local parent = ui.Sidebar or self.MainFrame
		if not parent then return end
		local character = ui.CharacterImage
		if character and not character.Parent then
			character = nil
			ui.CharacterImage = nil
		end
		if not character and hasAsset then
			character = Core.Create("ImageLabel", {
				Name = "CharacterImage",
				Size = UDim2.new(1, 0, 0, 0.46),
				Position = UDim2.new(0.5, 0, 1, 2),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundTransparency = 1,
				Image = Core.GetAssetId(asset),
				ImageTransparency = 0.05,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 1,
				Active = false,
			}) :: ImageLabel
			character.Parent = parent
			ui.CharacterImage = character
		elseif character then
			if character.Parent ~= parent then
				character.Parent = parent
			end
			if hasAsset then
				character.Image = Core.GetAssetId(asset)
				character.Visible = true
			else
				character.Image = ""
				character.Visible = false
			end
		end
		if ui.TabList then
			ui.TabList.ZIndex = math.max(ui.TabList.ZIndex, 2)
		end
		if ui.CharacterButton then
			ui.CharacterButton.Text = if character and character.Visible then "Personagem: Ativo" else "Personagem: Oculto"
		end
	end

	function window:SetToggleKey(key: Enum.KeyCode)
		if typeof(key) ~= "EnumItem" then return end
		local ok, isKeyCode = pcall(function()
			return key.EnumType == Enum.KeyCode
		end)
		if not ok or not isKeyCode then return end
		self._ToggleKey = key
		self.Config.Keybind = key
		if ui.KeybindLabel and ui.KeybindLabel.Parent then
			ui.KeybindLabel.Text = "✓ " .. key.Name
		end
	end

	function window:SetUIScale(scale: number)
		if not ui.UiScale then return end
		scale = math.clamp(scale, 0.5, 1.5)
		ui.UiScale.Scale = scale
		self._UIScale = scale
	end

	function window:Minimize()
		if self.Minimized or self._Destroyed then return end
		self.Minimized = true
		if self.MainFrame then self.MainFrame.Visible = false end
		if ui.RestorePill then ui.RestorePill.Visible = true end
		if type(self.Config.OnMinimize) == "function" then
			task.spawn(self.Config.OnMinimize)
		end
		if type(self._OnClose) == "function" then
			task.spawn(self._OnClose)
		end
	end

	function window:Maximize()
		if self._Destroyed then return end
		if self.Minimized then
			self.Minimized = false
			if self.MainFrame then self.MainFrame.Visible = true end
			if ui.RestorePill then ui.RestorePill.Visible = false end
		end
		if self.Maximized or not self.MainFrame then return end
		local main = self.MainFrame
		self._PrevSize = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
		self._PrevPosition = main.Position
		self.Maximized = true
		local vp = Core.GetViewportSize()
		main.Position = UDim2.fromScale(0.5, 0.5)
		main.Size = UDim2.fromOffset(vp.X * 0.94, vp.Y * 0.9)
		if ui.MaximizeButton then ui.MaximizeButton.Text = "❐" end
		if type(self.Config.OnMaximize) == "function" then
			task.spawn(self.Config.OnMaximize)
		end
	end

	function window:Restore()
		local changed = false
		if self.Minimized then
			self.Minimized = false
			if self.MainFrame then self.MainFrame.Visible = true end
			if ui.RestorePill then ui.RestorePill.Visible = false end
			changed = true
		end
		if self.Maximized then
			self.Maximized = false
			if self._PrevSize then
				self:SetSize(self._PrevSize)
			end
			if self._PrevPosition and self.MainFrame then
				self.MainFrame.Position = self._PrevPosition
			end
			if ui.MaximizeButton then ui.MaximizeButton.Text = "□" end
			changed = true
		end
		if changed and type(self._OnOpen) == "function" then
			task.spawn(self._OnOpen)
		end
		return changed
	end

	function window:ToggleMaximize()
		if self.Maximized then
			self:Restore()
		else
			self:Maximize()
		end
	end

	function window:Open()
		local changed = self:Restore()
		if not changed and type(self._OnOpen) == "function" then
			task.spawn(self._OnOpen)
		end
	end

	function window:Close()
		self:Minimize()
	end

	function window:Toggle()
		if self.Minimized then
			self:Restore()
		else
			self:Minimize()
		end
	end

	function window:OnOpen(callback: () -> ())
		self._OnOpen = callback
	end

	function window:OnClose(callback: () -> ())
		self._OnClose = callback
	end

	function window:OnDestroy(callback: () -> ())
		self._OnDestroy = callback
	end

	function window:Destroy()
		if self._Destroyed then return end
		self._Destroyed = true
		if type(self.Config.OnDestroy) == "function" then
			pcall(self.Config.OnDestroy)
		end
		if type(self._OnDestroy) == "function" then
			pcall(self._OnDestroy)
		end
		local tabsCopy = table.clone(self.Tabs)
		for _, tab in tabsCopy do
			if tab and tab.Destroy then
				pcall(function()
					tab:Destroy()
				end)
			end
		end
		local elementsCopy = table.clone(self.Elements)
		for _, element in elementsCopy do
			if element and element.Destroy then
				pcall(function()
					element:Destroy()
				end)
			end
		end
		if self.Cleaner then
			self.Cleaner:Destroy()
		end
		ThemeManager:UnregisterWindow(self)
		WindowManager:UnregisterWindow(self)
		if ui.RestorePill then
			ui.RestorePill:Destroy()
			ui.RestorePill = nil
		end
		if self.ScreenGui then
			self.ScreenGui:Destroy()
			self.ScreenGui = nil
		end
		self.MainFrame = nil
		self._Ui = nil
	end

	function window:IsResizable()
		return self.Config.Resizable ~= false
	end
end

-- ============================================================================
-- CRIAÇÃO DE JANELA
-- ============================================================================

function Renderer:CreateWindow(config: any)
	local cfg = config or {}
	if type(cfg.Name) ~= "string" or cfg.Name == "" then
		cfg.Name = "Janela"
	end
	local window: any = WindowManager:CreateWindow(cfg)
	if not window then
		return window
	end
	window._Destroyed = false

	local src = cfg.Assets or {}
	local function pick(value: any, default: any)
		if value == nil then
			return default
		end
		return value
	end
	local assets = {
		Background = pick(src.Background, pick(cfg.Background, Core.DefaultAssets.Background)),
		Character = pick(src.Character, pick(cfg.Character, Core.DefaultAssets.Character)),
		Logo = pick(src.Logo, pick(cfg.Logo, Core.DefaultAssets.Logo)),
	}
	window.Assets = assets
	window.CurrentTheme = cfg.Theme or ThemeManager.CurrentTheme
	window._ToggleKey = cfg.Keybind or Enum.KeyCode.RightShift
	local theme = window.CurrentTheme

	local gui = Core.Create("ScreenGui", {
		Name = "CelestialUI_" .. window.Id,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
	}) :: ScreenGui
	if not attachScreenGui(gui) then
		warn("[CelestialUI] Não foi possível anexar a ScreenGui (CoreGui/PlayerGui indisponíveis)")
		gui:Destroy()
		WindowManager:UnregisterWindow(window)
		return window
	end
	window.ScreenGui = gui

	local viewport = Core.GetViewportSize()
	local desired = cfg.Size or Vector2.new(760, 480)
	local maxW = math.max(360, viewport.X * 0.95)
	local maxH = math.max(280, viewport.Y * 0.92)
	local width = math.clamp(desired.X, math.min(380, maxW), maxW)
	local height = math.clamp(desired.Y, math.min(300, maxH), maxH)

	local main = Core.Create("Frame", {
		Name = "MainFrame",
		Size = UDim2.fromOffset(width, height),
		Position = cfg.Position or UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = theme.Colors.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
		ZIndex = 5,
	}) :: Frame
	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, theme.CornerRadius or 10) })
	corner.Parent = main
	local stroke = Core.Create("UIStroke", {
		Color = theme.Colors.BorderGlow,
		Thickness = 2,
		Transparency = 0.08,
	})
	stroke.Parent = main
	local uiScale = Core.Create("UIScale", { Scale = 1 })
	uiScale.Parent = main
	bind(window, main, "BackgroundColor3", "Background", "BackgroundTransparency", "Background")
	bind(window, stroke, "Color", "BorderGlow")
	main.Parent = gui
	window.MainFrame = main
	window._Ui = {
		MainFrame = main,
		ScreenGui = gui,
		Assets = assets,
		Stroke = stroke,
		Corner = corner,
		UiScale = uiScale,
	}

	local ui = window._Ui

	buildHeader(window, cfg)
	buildSidebar(window)
	buildContentChrome(window)
	buildFooter(window, cfg)
	buildSettings(window)
	setupWindowMethods(window)
	window:SetBackground(assets.Background)
	window:SetCharacter(assets.Character)

	-- Pill de restauração (quando minimizado)
	local pill = Core.Create("TextButton", {
		Name = "RestorePill",
		Size = UDim2.new(0, 160, 0, 40),
		Position = UDim2.new(0, 24, 0, 24),
		BackgroundColor3 = theme.Colors.Panel,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
	}) :: TextButton
	local pillCorner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 20) })
	pillCorner.Parent = pill
	local pillStroke = Core.Create("UIStroke", {
		Color = theme.Colors.BorderGlow,
		Thickness = 1.5,
		Transparency = 0.25,
	})
	pillStroke.Parent = pill
	local pillLabel = Core.Create("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		Text = "☰ " .. (cfg.Name or "Janela"),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}) :: TextLabel
	pillLabel.Parent = pill
	bind(window, pill, "BackgroundColor3", "Panel", "BackgroundTransparency", "Panel")
	bind(window, pillStroke, "Color", "BorderGlow")
	bind(window, pillLabel, "TextColor3", "Text")
	pill.Parent = gui
	ui.RestorePill = pill
	window._RestorePill = pill

	window.Cleaner:Add(pill.Activated:Connect(function()
		window:Restore()
	end))

	-- Botões do header
	window.Cleaner:Add(ui.CloseButton.Activated:Connect(function()
		window:Destroy()
	end))
	window.Cleaner:Add(ui.MinimizeButton.Activated:Connect(function()
		window:Minimize()
	end))
	window.Cleaner:Add(ui.MaximizeButton.Activated:Connect(function()
		window:ToggleMaximize()
	end))

	-- Atalho global para minimizar/restaurar
	window.Cleaner:Add(UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or window._Destroyed then return end
		if input.KeyCode == window._ToggleKey then
			window:Toggle()
		end
	end))

	-- Redimensionamento pelo canto (mouse + toque)
	if cfg.Resizable ~= false then
		local resizeHandle = Core.Create("TextButton", {
			Name = "ResizeHandle",
			Size = UDim2.new(0, 18, 0, 18),
			Position = UDim2.new(1, -2, 1, -2),
			AnchorPoint = Vector2.new(1, 1),
			BackgroundTransparency = 1,
			Text = "◢",
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = theme.Colors.SubText,
			AutoButtonColor = false,
			ZIndex = 40,
		}) :: TextButton
		resizeHandle.Parent = main
		bind(window, resizeHandle, "TextColor3", "SubText")
		ui.ResizeHandle = resizeHandle

		local resizing = false
		local startSize = Vector2.new()
		local startInput = Vector3.new()
		window.Cleaner:Add(resizeHandle.InputBegan:Connect(function(input: InputObject)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				resizing = true
				startInput = input.Position
				startSize = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
			end
		end))
		window.Cleaner:Add(UserInputService.InputChanged:Connect(function(input: InputObject)
			if not resizing or not window.MainFrame then return end
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
				local delta = input.Position - startInput
				local vp = Core.GetViewportSize()
				local maxW2 = math.max(360, vp.X * 0.96)
				local maxH2 = math.max(280, vp.Y * 0.94)
				local newW = math.clamp(startSize.X + delta.X, math.min(380, maxW2), maxW2)
				local newH = math.clamp(startSize.Y + delta.Y, math.min(300, maxH2), maxH2)
				main.Size = UDim2.fromOffset(newW, newH)
			end
		end))
		window.Cleaner:Add(UserInputService.InputEnded:Connect(function(input: InputObject)
			if not resizing then return end
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				resizing = false
				window.Config.Size = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
			end
		end))
	end

	window:SetTheme(theme)
	return window
end

-- ============================================================================
-- NOTIFICAÇÕES (toasts)
-- ============================================================================

function Renderer:Notify(options: any)
	options = options or {}
	local title = tostring(options.Title or options.Name or "Aviso")
	local content = tostring(options.Content or options.Desc or options.Description or "")
	local duration = tonumber(options.Duration) or 4
	if duration <= 0 then duration = 4 end

	local gui = Renderer._NotificationGui
	if not gui or not gui.Parent then
		gui = Core.Create("ScreenGui", {
			Name = "CelestialUI_Notifications",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			DisplayOrder = 200,
		}) :: ScreenGui
		local okAttach = attachScreenGui(gui)
		if not okAttach then
			gui:Destroy()
			return
		end
		local list = Core.Create("Frame", {
			Name = "List",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 16),
			Size = UDim2.new(0, 300, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
		}) :: Frame
		local listLayout = Core.Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		})
		listLayout.Parent = list
		list.Parent = gui
		Renderer._NotificationGui = gui
		Renderer._NotificationList = list
	end

	local theme = ThemeManager.CurrentTheme
	local list = Renderer._NotificationList
	if not list or not list.Parent then return end

	local frame = Core.Create("Frame", {
		Name = "Notification",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.Colors.NotificationBg,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = #list:GetChildren(),
	}) :: Frame
	local corner = Core.Create("UICorner", { CornerRadius = UDim.new(0, 8) })
	corner.Parent = frame
	local stroke = Core.Create("UIStroke", {
		Color = theme.Colors.Accent,
		Thickness = 1,
		Transparency = 0.35,
	})
	stroke.Parent = frame
	local pad = Core.Create("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	})
	pad.Parent = frame
	local layout = Core.Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	})
	layout.Parent = frame

	local titleLabel = Core.Create("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = title,
		TextColor3 = theme.Colors.NotificationText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}) :: TextLabel
	titleLabel.Parent = frame

	if content ~= "" then
		local contentLabel = Core.Create("TextLabel", {
			Name = "Content",
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			Text = content,
			TextColor3 = theme.Colors.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
		}) :: TextLabel
		contentLabel.Parent = frame
	end
	frame.Parent = list

	-- Limita a quantidade de notificações visíveis
	local notifications = {}
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			table.insert(notifications, child)
		end
	end
	while #notifications > 6 do
		local oldest = table.remove(notifications, 1)
		if oldest then oldest:Destroy() end
	end

	task.delay(duration, function()
		if not frame.Parent then return end
		local fade = TweenService:Create(frame, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
		fade:Play()
		for _, child in frame:GetDescendants() do
			if child:IsA("TextLabel") then
				TweenService:Create(child, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
			end
		end
		task.delay(0.22, function()
			if frame then frame:Destroy() end
		end)
	end)
end

function Renderer:DestroyNotifications()
	if Renderer._NotificationGui then
		Renderer._NotificationGui:Destroy()
		Renderer._NotificationGui = nil
	end
	Renderer._NotificationList = nil
end

return Renderer
end

Modules["ThemeManager"] = function(require)
--!strict
-- CelestialUI Theme Manager
-- Gerenciamento global de temas (Dark, Light, Custom) com bindings reativos

local Core = require("Core")
local HttpService = game:GetService("HttpService")

-- ============================================================================
-- TIPOS
-- ============================================================================

export type ThemeBinding = {
	Instance: Instance,
	Property: string,
	ColorKey: string,
	TranspProperty: string?,
	TranspKey: string?,
	TranspOffset: number?,
}

export type ThemeManager = {
	CurrentTheme: Core.ThemeConfig,
	Themes: { [string]: Core.ThemeConfig },
	RegisteredWindows: { Core.Window },
	Listeners: { (Core.ThemeConfig) -> () },
	RegisterTheme: (self: ThemeManager, name: string, theme: Core.ThemeConfig) -> (),
	CreateCustomTheme: (self: ThemeManager, name: string, config: { [string]: any }?) -> Core.ThemeConfig,
	SetTheme: (self: ThemeManager, themeName: string) -> boolean,
	GetTheme: (self: ThemeManager, themeName: string?) -> Core.ThemeConfig,
	GetThemeNames: (self: ThemeManager) -> { string },
	RegisterWindow: (self: ThemeManager, window: Core.Window) -> (),
	UnregisterWindow: (self: ThemeManager, window: Core.Window) -> (),
	Bind: (
		self: ThemeManager,
		window: Core.Window,
		instance: Instance,
		property: string,
		colorKey: string,
		transpProperty: string?,
		transpKey: string?,
		transpOffset: number?
	) -> ThemeBinding,
	UpdateBinding: (self: ThemeManager, window: Core.Window, binding: ThemeBinding, colorKey: string?, transpKey: string?) -> (),
	ApplyWindowTheme: (self: ThemeManager, window: Core.Window, theme: Core.ThemeConfig?) -> (),
	UnbindTree: (self: ThemeManager, window: Core.Window, root: Instance) -> (),
	UpdateTheme: (self: ThemeManager, updates: { [string]: any }) -> (),
	ResetToDefault: (self: ThemeManager) -> (),
	Subscribe: (self: ThemeManager, callback: (Core.ThemeConfig) -> ()) -> () -> (),
	SaveTheme: (self: ThemeManager, name: string) -> boolean,
	LoadTheme: (self: ThemeManager, name: string) -> boolean,
	ExportTheme: (self: ThemeManager) -> string,
	ImportTheme: (self: ThemeManager, json: string) -> boolean,
}

-- ============================================================================
-- HELPERS (executor-safe, declarados antes do uso)
-- ============================================================================

local function hasExecutorFunction(name: string): boolean
	local ok, fn = pcall(function()
		return (getfenv() :: any)[name]
	end)
	return ok and typeof(fn) == "function"
end

local function callExecutor(name: string, ...: any): (boolean, any)
	if not hasExecutorFunction(name) then
		return false, nil
	end
	local fn = (getfenv() :: any)[name]
	return pcall(fn, ...)
end

local function validateTheme(theme: any): boolean
	if type(theme) ~= "table" then return false end
	if type(theme.Name) ~= "string" then return false end
	if type(theme.Mode) ~= "string" then return false end
	if type(theme.Colors) ~= "table" then return false end
	if type(theme.Transparency) ~= "table" then return false end
	if type(theme.CornerRadius) ~= "number" then return false end
	if type(theme.StrokeThickness) ~= "number" then return false end
	if type(theme.AnimationSpeed) ~= "number" then return false end
	return true
end

local function deepMerge(target: any, source: any)
	for k, v in source do
		if type(v) == "table" and type(target[k]) == "table" then
			deepMerge(target[k], v)
		else
			target[k] = Core.DeepCopy(v)
		end
	end
	return target
end

local function applyBinding(binding: ThemeBinding, theme: Core.ThemeConfig)
	local instance = binding.Instance
	if not instance or not instance.Parent then return end
	local color = theme.Colors[binding.ColorKey]
	if color then
		instance[binding.Property] = color
	end
	if binding.TranspProperty and binding.TranspKey then
		local base = theme.Transparency[binding.TranspKey] or 0
		local offset = binding.TranspOffset or 0
		instance[binding.TranspProperty] = math.clamp(base + offset, 0, 1)
	end
end

-- ============================================================================
-- IMPLEMENTAÇÃO
-- ============================================================================

local ThemeManager: ThemeManager = {
	CurrentTheme = Core.DefaultTheme,
	Themes = {
		["Dark"] = Core.DefaultTheme,
		["Light"] = Core.LightTheme,
		["Celestial Dark"] = Core.DefaultTheme,
		["Celestial Light"] = Core.LightTheme,
	},
	RegisteredWindows = {},
	Listeners = {},
}

function ThemeManager:RegisterTheme(name: string, theme: Core.ThemeConfig)
	if not name or not theme then
		warn("[ThemeManager] Nome ou tema inválido")
		return
	end
	self.Themes[name] = theme
end

function ThemeManager:CreateCustomTheme(name: string, config: { [string]: any }?): Core.ThemeConfig
	local baseName = if config and config.Mode == "Light" then "Celestial Light" else "Celestial Dark"
	local theme = Core.DeepCopy(self.Themes[baseName])
	theme.Name = name or ("Custom_" .. HttpService:GenerateGUID(false):sub(1, 8))
	theme.Mode = "Custom"
	if config then
		deepMerge(theme, config)
		theme.Name = name or theme.Name
		theme.Mode = "Custom"
	end
	self.Themes[theme.Name] = theme
	return theme
end

function ThemeManager:GetThemeNames(): { string }
	local names: { string } = {}
	local seen: { [string]: boolean } = {}
	for name in self.Themes do
		local theme = self.Themes[name]
		if not seen[theme.Name] then
			seen[theme.Name] = true
			table.insert(names, theme.Name)
		end
	end
	table.sort(names)
	return names
end

local function notifyWindows(theme: Core.ThemeConfig)
	local windows = ThemeManager.RegisteredWindows
	for i = #windows, 1, -1 do
		local window = windows[i]
		if window and window.SetTheme then
			local ok, err = pcall(function()
				window:SetTheme(theme)
			end)
			if not ok then
				warn("[ThemeManager] Falha ao aplicar tema: " .. tostring(err))
			end
		end
	end
	for _, listener in ThemeManager.Listeners do
		task.spawn(function()
			local ok, err = pcall(listener, theme)
			if not ok then
				warn("[ThemeManager] Listener de tema falhou: " .. tostring(err))
			end
		end)
	end
end

function ThemeManager:SetTheme(themeName: string): boolean
	local theme = self.Themes[themeName]
	if not theme then
		warn("[ThemeManager] Tema não encontrado: " .. tostring(themeName))
		return false
	end
	self.CurrentTheme = theme
	notifyWindows(theme)
	return true
end

function ThemeManager:GetTheme(themeName: string?): Core.ThemeConfig
	if themeName then
		return self.Themes[themeName] or self.CurrentTheme
	end
	return self.CurrentTheme
end

function ThemeManager:RegisterWindow(window: Core.Window)
	if not window then return end
	if table.find(self.RegisteredWindows, window) then return end
	table.insert(self.RegisteredWindows, window)
end

function ThemeManager:UnregisterWindow(window: Core.Window)
	if not window then return end
	local idx = table.find(self.RegisteredWindows, window)
	if idx then
		table.remove(self.RegisteredWindows, idx)
	end
end

function ThemeManager:Bind(
	window: Core.Window,
	instance: Instance,
	property: string,
	colorKey: string,
	transpProperty: string?,
	transpKey: string?,
	transpOffset: number?
): ThemeBinding
	local binding: ThemeBinding = {
		Instance = instance,
		Property = property,
		ColorKey = colorKey,
		TranspProperty = transpProperty,
		TranspKey = transpKey,
		TranspOffset = transpOffset,
	}
	if window then
		window.ThemeBindings = window.ThemeBindings or {}
		table.insert(window.ThemeBindings, binding)
	end
	local theme = (window and window.CurrentTheme) or self.CurrentTheme
	applyBinding(binding, theme)
	return binding
end

function ThemeManager:UpdateBinding(window: Core.Window, binding: ThemeBinding, colorKey: string?, transpKey: string?)
	if colorKey then
		binding.ColorKey = colorKey
	end
	if transpKey then
		binding.TranspKey = transpKey
	end
	local theme = (window and window.CurrentTheme) or self.CurrentTheme
	applyBinding(binding, theme)
end

function ThemeManager:ApplyWindowTheme(window: Core.Window, theme: Core.ThemeConfig?)
	if not window then return end
	local active = theme or window.CurrentTheme or self.CurrentTheme
	if window.ThemeBindings then
		for i = #window.ThemeBindings, 1, -1 do
			local binding = window.ThemeBindings[i]
			if binding.Instance and binding.Instance.Parent then
				applyBinding(binding, active)
			else
				table.remove(window.ThemeBindings, i)
			end
		end
	end
end

function ThemeManager:UnbindTree(window: Core.Window, root: Instance)
	if not window or not window.ThemeBindings or not root then return end
	for i = #window.ThemeBindings, 1, -1 do
		local binding = window.ThemeBindings[i]
		local inst = binding.Instance
		if inst == root or (inst and inst.Parent ~= nil and inst:IsDescendantOf(root)) then
			table.remove(window.ThemeBindings, i)
		end
	end
end

function ThemeManager:UpdateTheme(updates: { [string]: any })
	local updated = Core.DeepCopy(self.CurrentTheme)
	deepMerge(updated, updates)
	self.CurrentTheme = updated
	notifyWindows(updated)
end

function ThemeManager:ResetToDefault()
	self.CurrentTheme = Core.DefaultTheme
	notifyWindows(Core.DefaultTheme)
end

function ThemeManager:Subscribe(callback: (Core.ThemeConfig) -> ()): () -> ()
	if type(callback) ~= "function" then
		warn("[ThemeManager] Subscribe requer uma função")
		return function() end
	end
	table.insert(self.Listeners, callback)
	return function()
		local idx = table.find(self.Listeners, callback)
		if idx then
			table.remove(self.Listeners, idx)
		end
	end
end

function ThemeManager:SaveTheme(name: string): boolean
	if not name or name == "" then
		warn("[ThemeManager] Nome de tema inválido")
		return false
	end
	if not (hasExecutorFunction("writefile") and hasExecutorFunction("isfolder")) then
		if not hasExecutorFunction("writefile") then
			warn("[ThemeManager] writefile não disponível neste executor")
			return false
		end
	end
	local okEncode, json = pcall(function()
		return HttpService:JSONEncode(self.CurrentTheme)
	end)
	if not okEncode then
		warn("[ThemeManager] Falha ao codificar tema: " .. tostring(json))
		return false
	end
	local okFolder = callExecutor("makefolder", "CelestialUI_Themes")
	if not okFolder then
		-- pasta pode já existir; segue para escrita
	end
	local path = "CelestialUI_Themes/" .. name .. ".json"
	local okWrite = callExecutor("writefile", path, json)
	if not okWrite then
		warn("[ThemeManager] Falha ao gravar tema")
		return false
	end
	self.Themes[name] = Core.DeepCopy(self.CurrentTheme)
	return true
end

function ThemeManager:LoadTheme(name: string): boolean
	if not name or name == "" then
		warn("[ThemeManager] Nome de tema inválido")
		return false
	end
	local path = "CelestialUI_Themes/" .. name .. ".json"
	if not (hasExecutorFunction("isfile") and hasExecutorFunction("readfile")) then
		warn("[ThemeManager] readfile/isfile não disponível neste executor")
		return false
	end
	local okFile, exists = callExecutor("isfile", path)
	if not okFile or not exists then
		warn("[ThemeManager] Arquivo de tema não encontrado: " .. name)
		return false
	end
	local okRead, content = callExecutor("readfile", path)
	if not okRead or type(content) ~= "string" then
		warn("[ThemeManager] Falha ao ler tema")
		return false
	end
	local okDecode, theme = pcall(function()
		return HttpService:JSONDecode(content)
	end)
	if not okDecode or not validateTheme(theme) then
		warn("[ThemeManager] JSON de tema inválido")
		return false
	end
	self.Themes[name] = theme
	return self:SetTheme(name)
end

function ThemeManager:ExportTheme(): string
	local ok, json = pcall(function()
		return HttpService:JSONEncode(self.CurrentTheme)
	end)
	if not ok then
		warn("[ThemeManager] Falha ao exportar tema")
		return "{}"
	end
	return json
end

function ThemeManager:ImportTheme(json: string): boolean
	local ok, theme = pcall(function()
		return HttpService:JSONDecode(json)
	end)
	if not ok or not validateTheme(theme) then
		warn("[ThemeManager] Tema importado inválido")
		return false
	end
	local name = theme.Name or ("Imported_" .. HttpService:GenerateGUID(false):sub(1, 8))
	self.Themes[name] = theme
	return self:SetTheme(name)
end

return ThemeManager
end

Modules["WindowManager"] = function(require)
--!strict
-- CelestialUI Window Manager
-- Manages window lifecycle, state, and multi-window support

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local LayoutManager = require("LayoutManager")
local CallbackBridge = require("CallbackBridge")
local UserInputService = game:GetService("UserInputService")

-- ============================================================================
-- TYPE DEFINITIONS
-- ============================================================================

export type WindowManager = {
	Windows: { [string]: Core.Window },
	ActiveWindow: Core.Window?,
	FocusedWindow: Core.Window?,
	ZIndexCounter: number,
	Cleaner: Core.Cleaner,
	KeyboardNavigationInstalled: boolean,
	CreateWindow: (self: WindowManager, config: Core.WindowConfig) -> Core.Window,
	GetWindow: (self: WindowManager, windowId: string) -> Core.Window?,
	GetActiveWindow: (self: WindowManager) -> Core.Window?,
	SetActiveWindow: (self: WindowManager, window: Core.Window?) -> (),
	CloseWindow: (self: WindowManager, windowId: string) -> boolean,
	CloseAllWindows: (self: WindowManager) -> (),
	MinimizeAll: (self: WindowManager) -> (),
	RestoreAll: (self: WindowManager) -> (),
	BringToFront: (self: WindowManager, window: Core.Window) -> (),
	SendToBack: (self: WindowManager, window: Core.Window) -> (),
	RegisterWindow: (self: WindowManager, window: Core.Window) -> (),
	UnregisterWindow: (self: WindowManager, window: Core.Window) -> (),
	Destroy: (self: WindowManager) -> (),
}

-- ============================================================================
-- WINDOW MANAGER IMPLEMENTATION
-- ============================================================================

local WindowManager: WindowManager = {
	Windows = {},
	ActiveWindow = nil,
	FocusedWindow = nil,
	ZIndexCounter = 100,
	Cleaner = Core.Cleaner.new(),
	KeyboardNavigationInstalled = false,
}

function WindowManager:CreateWindow(config: Core.WindowConfig): Core.Window
	-- Objeto base; o Renderer preenche a interface e os métodos visuais
	local window: any = {
		Id = Core.GenerateId("Window"),
		Type = "Window",
		Config = config,
		Tabs = {},
		TabsById = {},
		Elements = {},
		ScreenGui = nil,
		MainFrame = nil,
		Sidebar = nil,
		Header = nil,
		ContentArea = nil,
		Footer = nil,
		SelectedTab = nil,
		Minimized = false,
		Maximized = false,
		ThemeBindings = {},
		Cleaner = Core.Cleaner.new(),
		CurrentTheme = ThemeManager.CurrentTheme,
	}

	self:RegisterWindow(window)
	return window
end

function WindowManager:GetWindow(windowId: string): Core.Window?
	return self.Windows[windowId]
end

function WindowManager:GetActiveWindow(): Core.Window?
	return self.ActiveWindow
end

function WindowManager:SetActiveWindow(window: Core.Window?)
	self.ActiveWindow = window
	if window then
		self:BringToFront(window)
	end
end

function WindowManager:CloseWindow(windowId: string): boolean
	local window = self.Windows[windowId]
	if not window then return false end

	if window.Destroy then
		window:Destroy()
	end

	self:UnregisterWindow(window)
	return true
end

function WindowManager:CloseAllWindows()
	local list: { Core.Window } = {}
	for _, window in self.Windows do
		table.insert(list, window)
	end
	for _, window in list do
		if window.Destroy then
			pcall(function()
				window:Destroy()
			end)
		end
	end
	self.Windows = {}
	self.ActiveWindow = nil
	self.FocusedWindow = nil
end

function WindowManager:MinimizeAll()
	for _, window in self.Windows do
		if window.Minimize and not window.Minimized then
			window:Minimize()
		end
	end
end

function WindowManager:RestoreAll()
	for _, window in self.Windows do
		if window.Restore and (window.Minimized or window.Maximized) then
			window:Restore()
		end
	end
end

function WindowManager:BringToFront(window: Core.Window)
	if not window or not window.ScreenGui then return end

	self.ZIndexCounter += 1
	window.ScreenGui.DisplayOrder = self.ZIndexCounter
	self.FocusedWindow = window
end

function WindowManager:SendToBack(window: Core.Window)
	if not window or not window.ScreenGui then return end

	self.ZIndexCounter = math.max(100, self.ZIndexCounter - 1)
	window.ScreenGui.DisplayOrder = self.ZIndexCounter
end

function WindowManager:RegisterWindow(window: Core.Window)
	if not window or not window.Id then return end

	self.Windows[window.Id] = window
	ThemeManager:RegisterWindow(window)

	-- Define como ativa se for a primeira janela
	if not self.ActiveWindow then
		self.ActiveWindow = window
	end
end

function WindowManager:UnregisterWindow(window: Core.Window)
	if not window or not window.Id then return end

	self.Windows[window.Id] = nil
	ThemeManager:UnregisterWindow(window)

	if self.ActiveWindow == window then
		self.ActiveWindow = next(self.Windows) or nil
	end
	if self.FocusedWindow == window then
		self.FocusedWindow = nil
	end
end

function WindowManager:Destroy()
	self:CloseAllWindows()
end

-- ============================================================================
-- WINDOW STATE MANAGEMENT
-- ============================================================================

export type WindowState = {
	Position: UDim2,
	Size: Vector2,
	Minimized: boolean,
	Maximized: boolean,
	SelectedTab: string?,
	TabStates: { [string]: { ScrollPosition: number, ExpandedSections: { string } } },
}

function WindowManager.SaveWindowState(window: Core.Window): WindowState
	local state: WindowState = {
		Position = window.MainFrame and window.MainFrame.Position or UDim2.new(0.5, -300, 0.5, -200),
		Size = window.Config.Size or Vector2.new(600, 400),
		Minimized = window.Minimized,
		Maximized = window.Maximized,
		SelectedTab = window.SelectedTab and window.SelectedTab.Id or nil,
		TabStates = {},
	}

	if window.Tabs then
		for _, tab in window.Tabs do
			state.TabStates[tab.Id] = {
				ScrollPosition = 0,
				ExpandedSections = {},
			}
			if tab.Container then
				state.TabStates[tab.Id].ScrollPosition = tab.Container.CanvasPosition.Y
			end
		end
	end

	return state
end

function WindowManager.LoadWindowState(window: Core.Window, state: WindowState)
	if not window or not window.MainFrame then return end

	window.MainFrame.Position = state.Position
	if window.SetSize then
		window:SetSize(state.Size)
	end

	if state.Minimized and window.Minimize then
		window:Minimize()
	elseif state.Maximized and window.Maximize then
		window:Maximize()
	else
		window.Minimized = false
		window.Maximized = false
	end

	if state.SelectedTab then
		window:SelectTab(state.SelectedTab)
	end

	if state.TabStates then
		for tabId, tabState in state.TabStates do
			local tab = window.TabsById and window.TabsById[tabId] or nil
			if not tab and window.Tabs then
				for _, candidate in window.Tabs do
					if candidate.Id == tabId then
						tab = candidate
						break
					end
				end
			end
			if tab and tab.Container then
				tab.Container.CanvasPosition = Vector2.new(0, tabState.ScrollPosition)
			end
		end
	end
end

-- ============================================================================
-- NAVEGAÇÃO POR TECLADO ENTRE MÚLTIPLAS JANELAS
-- ============================================================================

function WindowManager.SetupKeyboardNavigation(manager: WindowManager)
	if manager.KeyboardNavigationInstalled then
		return
	end
	manager.KeyboardNavigationInstalled = true

	local connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		-- Ctrl+Tab: alterna entre janelas
		if input.KeyCode == Enum.KeyCode.Tab and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			local windows: { Core.Window } = {}
			for _, w in manager.Windows do
				table.insert(windows, w)
			end
			if #windows > 1 then
				local currentIndex = 1
				for i, w in windows do
					if w == manager.ActiveWindow then
						currentIndex = i
						break
					end
				end
				local nextIndex = (currentIndex % #windows) + 1
				manager:SetActiveWindow(windows[nextIndex])
			end
		end

		-- Escape: minimiza a janela ativa
		if input.KeyCode == Enum.KeyCode.Escape and manager.ActiveWindow then
			if manager.ActiveWindow.Minimize and not manager.ActiveWindow.Minimized then
				manager.ActiveWindow:Minimize()
			end
		end
	end)
	manager.Cleaner:Add(connection)
end

return WindowManager
end

Modules["init"] = function(require)
--!strict
-- CELESTIALUI
-- Biblioteca de interface client-side standalone (Roblox / executores)
-- Carregamento único: loadstring(game:HttpGet(url))()

local Core = require("Core")
local ThemeManager = require("ThemeManager")
local WindowManager = require("WindowManager")
local ElementRegistry = require("ElementRegistry")
local CallbackBridge = require("CallbackBridge")
local LayoutManager = require("LayoutManager")
local Renderer = require("Renderer")
local Components = require("Components")
local Adapters = require("Adapters")

local CelestialUI = {}

CelestialUI.Version = Core.Version
CelestialUI.Name = "CelestialUI"

-- Módulos expostos (para uso avançado / adaptadores)
CelestialUI.Core = Core
CelestialUI.ThemeManager = ThemeManager
CelestialUI.WindowManager = WindowManager
CelestialUI.ElementRegistry = ElementRegistry
CelestialUI.CallbackBridge = CallbackBridge
CelestialUI.LayoutManager = LayoutManager
CelestialUI.Renderer = Renderer
CelestialUI.Components = Components
CelestialUI.Adapters = Adapters.Modules
CelestialUI.AdapterManager = Adapters

-- ============================================================================
-- API PRINCIPAL
-- ============================================================================

function CelestialUI:CreateWindow(config: any)
	return Renderer:CreateWindow(config or {})
end

function CelestialUI:Notify(options: any)
	Renderer:Notify(options or {})
end

function CelestialUI:InstallAdapter(name: string)
	return Adapters.Install(name)
end

function CelestialUI:GetAdapter(name: string)
	return Adapters.Get(name)
end

function CelestialUI:InstallAllAdapters()
	return Adapters.InstallAll()
end

function CelestialUI:IsAdapterInstalled(name: string): boolean
	return Adapters.IsInstalled(name)
end

function CelestialUI:SetTheme(theme: any)
	return ThemeManager:SetTheme(theme)
end

function CelestialUI:GetThemes(): { string }
	return ThemeManager:GetThemeNames()
end

function CelestialUI:DestroyAll()
	WindowManager:CloseAllWindows()
	Renderer:DestroyNotifications()
end

function CelestialUI:Destroy()
	CelestialUI:DestroyAll()
end

return CelestialUI
end

local __cache = {}
local __loading = {}

local function __require(name)
	if __cache[name] ~= nil then
		return __cache[name]
	end
	if __loading[name] then
		error("[CelestialUI] Dependencia circular detectada: " .. tostring(name), 0)
	end
	local factory = Modules[name]
	if not factory then
		error("[CelestialUI] Modulo nao encontrado: " .. tostring(name), 0)
	end
	__loading[name] = true
	local ok, result = pcall(factory, __require)
	__loading[name] = nil
	if not ok then
		error("[CelestialUI] Falha ao carregar modulo '" .. tostring(name) .. "': " .. tostring(result), 0)
	end
	__cache[name] = result
	return result
end

return __require("init")
