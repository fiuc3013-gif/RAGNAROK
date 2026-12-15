--[[
	RAGNAROK - Blox Fruits Auto Farm Panel
	Versão: 1.0
	Arquitetura: Luau moderno com tipos, módulos e error handling
	Compatibilidade: Arceus X, Delta, Fluxus, Hydrogen, etc.
]]

--!strict
--!native
--!optimize 2

-- ============================================
-- TIPOS E INTERFACES (Luau Type System)
-- ============================================

export type VersaoInfo = {
	atual: string,
	ultima: string,
}

export type EstiloCombate = "espada" | "arma" | "fruta" | "nenhum"

export type NPCData = {
	model: Model,
	rootPart: BasePart,
	humanoid: Humanoid,
	distancia: number,
}

export type AutoFarmState = {
	ativo: boolean,
	thread: thread?,
	ultimoNivel: number,
	ultimaMissao: string,
}

export type Configuracoes = {
	tamanhoPainel: Vector2,
	corFundo: Color3,
	corTitulo: Color3,
	corBotao: Color3,
	corBotaoHover: Color3,
	corTexto: Color3,
	corTextoSecundario: Color3,
}

-- ============================================
-- CONSTANTES E CONFIGURAÇÕES
-- ============================================

local VERSAO: VersaoInfo = {
	atual = "1.0",
	ultima = "1.1",
}

local CONFIG: Configuracoes = {
	tamanhoPainel = Vector2.new(420, 650),
	corFundo = Color3.fromRGB(18, 18, 24),
	corTitulo = Color3.fromRGB(28, 28, 42),
	corBotao = Color3.fromRGB(45, 140, 45),
	corBotaoHover = Color3.fromRGB(60, 180, 60),
	corBotaoPerigo = Color3.fromRGB(200, 55, 55),
	corBotaoPerigoHover = Color3.fromRGB(255, 80, 80),
	corTexto = Color3.fromRGB(255, 255, 255),
	corTextoSecundario = Color3.fromRGB(160, 160, 170),
	corDestaque = Color3.fromRGB(255, 215, 80),
}

local MISSOES_POR_NIVEL: {[number]: string} = {
	[1] = "Bandido", [2] = "Bandido", [3] = "Bandido", [4] = "Bandido", [5] = "Bandido",
	[6] = "Soldado Marine", [7] = "Soldado Marine", [8] = "Soldado Marine", [9] = "Soldado Marine", [10] = "Soldado Marine",
	[11] = "Pirata", [12] = "Pirata", [13] = "Pirata", [14] = "Pirata", [15] = "Pirata",
	[16] = "Marine", [17] = "Marine", [18] = "Marine", [19] = "Marine", [20] = "Marine",
	[21] = "Samsara", [22] = "Samsara", [23] = "Samsara", [24] = "Samsara", [25] = "Samsara",
	[26] = "Rebelde", [27] = "Rebelde", [28] = "Rebelde", [29] = "Rebelde", [30] = "Rebelde",
	[31] = "Espadachim", [32] = "Espadachim", [33] = "Espadachim", [34] = "Espadachim", [35] = "Espadachim",
	[36] = "Assassino", [37] = "Assassino", [38] = "Assassino", [39] = "Assassino", [40] = "Assassino",
	[41] = "Brook", [42] = "Brook", [43] = "Brook", [44] = "Brook", [45] = "Brook",
	[46] = "Magma", [47] = "Magma", [48] = "Magma", [49] = "Magma", [50] = "Magma",
	[51] = "Lendário", [52] = "Lendário", [53] = "Lendário", [54] = "Lendário", [55] = "Lendário",
}

local REMOTE_EVENTS = {
	espada = {"SwordAttack", "Combat", "AttackRemote", "MeleeRemote"},
	arma = {"GunAttack", "Shoot", "FireRemote", "RangedRemote"},
	fruta = {"FruitClick", "FruitAttack", "FruitSkill", "ClickRemote", "SkillRemote"},
	generico = {"CombatSkill", "SkillRemote", "AttackRemote"},
}

-- ============================================
-- SERVIÇOS (Lazy Loading)
-- ============================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- ============================================
-- UTILITÁRIOS MODERNOS
-- ============================================

-- Safe pcall wrapper com tipagem
local function safeCall<T...>(callback: (...T...) -> ..., ...: T...): (boolean, ...unknown)
	local success, result = pcall(callback, ...)
	return success, result
end

-- Cria instância com propriedades em tabela (padrão moderno)
local function create<T: Instance>(className: string, properties: {[string]: any}, children: {Instance}?): T
	local instance = Instance.new(className) :: T
	for prop, value in pairs(properties) do
		(instance :: any)[prop] = value
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end
	return instance
end

-- Aplica cantos arredondados
local function applyCorner(instance: GuiObject, radius: number): UICorner
	return create("UICorner", {
		CornerRadius = UDim.new(0, radius),
		Parent = instance,
	})
end

-- Aplica stroke/borda
local function applyStroke(instance: GuiObject, color: Color3, thickness: number): UIStroke
	return create("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = 0.5,
		Parent = instance,
	})
end

-- Tween moderno
local function tween(instance: Instance, properties: {[string]: any}, duration: number?, easingStyle: Enum.EasingStyle?, easingDirection: Enum.EasingDirection?): Tween
	local tweenInfo = TweenInfo.new(
		duration or 0.2,
		easingStyle or Enum.EasingStyle.Quad,
		easingDirection or Enum.EasingDirection.Out
	)
	local tween = TweenService:Create(instance, tweenInfo, properties)
	tween:Play()
	return tween
end

-- ============================================
-- MÓDULO DE NÍVEL E MISSÕES
-- ============================================

local NivelModule = {}

function NivelModule.obter(): number
	-- Tenta leaderstats primeiro
	if LocalPlayer:FindFirstChild("leaderstats") then
		for _, stat in pairs(LocalPlayer.leaderstats:GetChildren()) do
			local nome = stat.Name:lower()
			if nome:find("level") or nome:find("nivel") or nome:find("lvl") then
				return tonumber(stat.Value) or 1
			end
		end
	end
	
	-- Fallback: pasta Level direta
	if LocalPlayer:FindFirstChild("Level") then
		return tonumber(LocalPlayer.Level.Value) or 1
	end
	
	-- Fallback: Data/Stats
	local data = LocalPlayer:FindFirstChild("Data") or LocalPlayer:FindFirstChild("Stats")
	if data then
		for _, v in pairs(data:GetChildren()) do
			if v.Name:lower():find("level") then
				return tonumber(v.Value) or 1
			end
		end
	end
	
	return 1
end

function NivelModule.obterMissao(nivel: number): string
	local chave = math.clamp(math.floor(nivel), 1, 55)
	return MISSOES_POR_NIVEL[chave] or "Bandido"
end

-- ============================================
-- MÓDULO DE COMBATE/ESTILO
-- ============================================

local CombateModule = {}

function CombateModule.detectarEstilo(): EstiloCombate
	local character = LocalPlayer.Character
	if not character then return "nenhum" end
	
	for _, tool in pairs(character:GetChildren()) do
		if not tool:IsA("Tool") then continue end
		local nome = tool.Name:lower()
		
		-- Espadas
		if nome:find("espada") or nome:find("sword") or nome:find("katana") 
			or nome:find("blade") or nome:find("cutter") then
			return "espada"
		end
		
		-- Armas de fogo
		if nome:find("arma") or nome:find("gun") or nome:find("rifle") 
			or nome:find("pistol") or nome:find("blunder") or nome:find("flintlock") then
			return "arma"
		end
		
		-- Frutas
		if nome:find("fruta") or nome:find("fruit") or nome:find("demon") 
			or nome:find("bloom") or nome:find("param") then
			return "fruta"
		end
	end
	
	return "nenhum"
end

function CombateModule.frutaTemClick(): boolean
	local character = LocalPlayer.Character
	if not character then return false end
	
	for _, tool in pairs(character:GetChildren()) do
		if not tool:IsA("Tool") then continue end
		local nome = tool.Name:lower()
		
		if nome:find("fruta") or nome:find("fruit") or nome:find("demon") then
			-- Verifica ClickDetector ou RemoteEvent de click
			local handle = tool:FindFirstChild("Handle")
			if handle and tool:FindFirstChildOfClass("ClickDetector") then
				return true
			end
			
			-- Verifica se tem RemoteEvent específico de click
			for _, child in pairs(tool:GetChildren()) do
				if child:IsA("RemoteEvent") and child.Name:lower():find("click") then
					return true
				end
			end
		end
	end
	
	return false
end

-- ============================================
-- MÓDULO DE NPCs
-- ============================================

local NPCModule = {}

function NPCModule.buscar(missao: string, raioMaximo: number?): NPCData?
	raioMaximo = raioMaximo or 500
	local character = LocalPlayer.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return nil end
	
	local meuRoot = character.HumanoidRootPart
	local melhorNPC: NPCData? = nil
	local menorDist = raioMaximo
	
	-- Busca em pastas comuns de NPCs
	local pastasNPC = {
		Workspace:FindFirstChild("NPCs"),
		Workspace:FindFirstChild("Enemies"),
		Workspace:FindFirstChild("Mobs"),
		Workspace:FindFirstChild("Monsters"),
		Workspace,
	}
	
	for _, pasta in ipairs(pastasNPC) do
		if not pasta then continue end
		
		for _, obj in pairs(pasta:GetDescendants()) do
			if not obj:IsA("Model") then continue end
			if not obj.Name:lower():find(missao:lower()) and not obj.Name:lower():find("npc") then continue end
			
			local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Torso")
			local hum = obj:FindFirstChildOfClass("Humanoid")
			
			if root and hum and hum.Health > 0 then
				local dist = (meuRoot.Position - root.Position).Magnitude
				if dist < menorDist then
					menorDist = dist
					melhorNPC = {
						model = obj,
						rootPart = root,
						humanoid = hum,
						distancia = dist,
					}
				end
			end
		end
	end
	
	return melhorNPC
end

-- ============================================
-- MÓDULO DE REMOTE EVENTS
-- ============================================

local RemoteModule = {}

function RemoteModule.obterEventos(categoria: string): {RemoteEvent}
	local eventosEncontrados: {RemoteEvent} = {}
	local nomes = REMOTE_EVENTS[categoria] or {}
	
	for _, nome in ipairs(nomes) do
		local evento = ReplicatedStorage:FindFirstChild(nome, true)
		if evento and evento:IsA("RemoteEvent") then
			table.insert(eventosEncontrados, evento)
		end
	end
	
	return eventosEncontrados
end

function RemoteModule.disparar(eventos: {RemoteEvent}, ...: any): boolean
	for _, evento in ipairs(eventos) do
		local success = safeCall(function()
			evento:FireServer(...)
		end)
		if success then return true end
	end
	return false
end

-- ============================================
-- MÓDULO AUTO FARM (Lógica Principal)
-- ============================================

local AutoFarmModule = {}

local state: AutoFarmState = {
	ativo = false,
	thread = nil,
	ultimoNivel = 0,
	ultimaMissao = "",
}

function AutoFarmModule.iniciar(callbackAtualizarUI: (string) -> ()): boolean
	if state.ativo then return false end
	
	state.ativo = true
	callbackAtualizarUI("Auto Farm: Ativo")
	
	state.thread = task.spawn(function()
		while state.ativo do
			task.wait(0.4) -- Loop otimizado
			
			-- Verificações de segurança
			local character = LocalPlayer.Character
			if not character then task.wait(1) continue end
			
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then task.wait(1) continue end
			
			local rootPart = character:FindFirstChild("HumanoidRootPart")
			if not rootPart then task.wait(1) continue end
			
			-- Obter nível e missão
			local nivel = NivelModule.obter()
			local missao = NivelModule.obterMissao(nivel)
			
			-- Atualiza UI se nível mudou
			if nivel ~= state.ultimoNivel or missao ~= state.ultimaMissao then
				state.ultimoNivel = nivel
				state.ultimaMissao = missao
				callbackAtualizarUI(string.format("Nível %d | Missão: %s", nivel, missao))
			end
			
			-- Detectar estilo de combate
			local estilo = CombateModule.detectarEstilo()
			local temClick = CombateModule.frutaTemClick()
			
			-- Buscar NPC
			local npc = NPCModule.buscar(missao)
			if not npc then
				task.wait(0.5)
				continue
			end
			
			-- Posicionar acima do NPC (voar)
			local targetPos = npc.rootPart.Position + Vector3.new(0, 55, 0)
			local offset = Vector3.new(math.random(-8, 8), 30, math.random(-8, 8))
			
			-- Move suavemente
			rootPart.CFrame = CFrame.new(targetPos + offset, npc.rootPart.Position)
			
			-- Executar ataque baseado no estilo
			AutoFarmModule.executarAtaque(estilo, temClick, npc)
		end
	end)
	
	return true
end

function AutoFarmModule.parar(callbackAtualizarUI: (string) -> ()): boolean
	if not state.ativo then return false end
	
	state.ativo = false
	if state.thread then
		task.cancel(state.thread)
		state.thread = nil
	end
	
	callbackAtualizarUI("Auto Farm: Desativado")
	return true
end

function AutoFarmModule.executarAtaque(estilo: EstiloCombate, temClick: boolean, npc: NPCData)
	local eventos: {RemoteEvent}
	local args: {any}
	
	if estilo == "espada" then
		eventos = RemoteModule.obterEventos("espada")
		args = {npc.model, "Golpe"}
	elseif estilo == "arma" then
		eventos = RemoteModule.obterEventos("arma")
		args = {npc.model, "Atirar"}
	elseif estilo == "fruta" then
		if temClick then
			eventos = RemoteModule.obterEventos("fruta")
			args = {npc.model}
		else
			eventos = RemoteModule.obterEventos("fruta")
			args = {npc.model, "Skill"}
		end
	else
		eventos = RemoteModule.obterEventos("generico")
		args = {npc.model, "Attack"}
	end
	
	if #eventos > 0 then
		RemoteModule.disparar(eventos, table.unpack(args))
	end
end

function AutoFarmModule.obterStatus(): AutoFarmState
	return table.clone(state)
end

-- ============================================
-- MÓDULO UI (Interface Moderna)
-- ============================================

local UIModule = {}

local gui: ScreenGui?
local mainFrame: Frame?
local statusLabel: TextLabel?
local btnToggle: TextButton?
local infoLabel: TextLabel?

function UIModule.criar(): ScreenGui
	-- Remove painel antigo se existir
	local existing = game.CoreGui:FindFirstChild("RAGNAROK")
	if existing then existing:Destroy() end
	
	-- Cria ScreenGui
	gui = create("ScreenGui", {
		Name = "RAGNAROK",
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
	})
	
	-- Tenta CoreGui, fallback PlayerGui
	local success = safeCall(function()
		gui!.Parent = game.CoreGui
	end)
	if not success then
		gui!.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
	
	-- Frame Principal
	mainFrame = create("Frame", {
		Name = "MainFrame",
		Size = UDim2.fromOffset(CONFIG.tamanhoPainel.X, CONFIG.tamanhoPainel.Y),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = CONFIG.corFundo,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Active = true,
		Draggable = true,
		Parent = gui,
	})
	
	applyCorner(mainFrame, 14)
	applyStroke(mainFrame, CONFIG.corDestaque, 1.5)
	
	-- Barra de Título
	local titleBar = create("Frame", {
		Name = "TitleBar",
		Size = UDim2.new(1, 0, 0, 50),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = CONFIG.corTitulo,
		BorderSizePixel = 0,
		Parent = mainFrame,
	})
	
	applyCorner(titleBar, 14)
	-- Fix: corner only on top
	local titleCorner = titleBar:FindFirstChild("UICorner")
	if titleCorner then
		-- We'll handle this with a mask or just accept it
	end
	
	-- Título
	create("TextLabel", {
		Name = "TitleText",
		Size = UDim2.new(1, -80, 1, 0),
		Position = UDim2.fromOffset(16, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = CONFIG.corDestaque,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "RAGNAROK v" .. VERSAO.atual,
		Parent = titleBar,
	})
	
	-- Botão Fechar
	local btnClose = create("TextButton", {
		Name = "BtnClose",
		Size = UDim2.fromOffset(36, 36),
		Position = UDim2.new(1, -44, 0.5, -18),
		BackgroundColor3 = CONFIG.corBotaoPerigo,
		BackgroundTransparency = 0.1,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = CONFIG.corTexto,
		Text = "✕",
		AutoButtonColor = false,
		Parent = titleBar,
	})
	
	applyCorner(btnClose, 8)
	
	btnClose.MouseEnter:Connect(function()
		tween(btnClose, {BackgroundColor3 = CONFIG.corBotaoPerigoHover, BackgroundTransparency = 0}, 0.15)
	end)
	btnClose.MouseLeave:Connect(function()
		tween(btnClose, {BackgroundColor3 = CONFIG.corBotaoPerigo, BackgroundTransparency = 0.1}, 0.15)
	end)
	btnClose.MouseButton1Click:Connect(function()
		AutoFarmModule.parar(function(txt) 
			if statusLabel then statusLabel.Text = txt end
		end)
		gui:Destroy()
	end)
	
	-- Área de Conteúdo (ScrollingFrame)
	local scrollFrame = create("ScrollingFrame", {
		Name = "ContentScroll",
		Size = UDim2.new(1, -24, 1, -64),
		Position = UDim2.fromOffset(12, 56),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = CONFIG.corDestaque,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = mainFrame,
	})
	
	-- Layout automático
	create("UIListLayout", {
		Padding = UDim.new(0, 10),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = scrollFrame,
	})
	
	-- Card: Status do Auto Farm
	local statusCard = create("Frame", {
		Name = "StatusCard",
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = CONFIG.corTitulo,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		Parent = scrollFrame,
	})
	applyCorner(statusCard, 10)
	applyStroke(statusCard, CONFIG.corDestaque, 1)
	
	statusLabel = create("TextLabel", {
		Name = "StatusText",
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = CONFIG.corTextoSecundario,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Auto Farm: Desativado",
		Parent = statusCard,
	})
	
	-- Card: Configurações
	local configCard = create("Frame", {
		Name = "ConfigCard",
		Size = UDim2.new(1, 0, 0, 100),
		BackgroundColor3 = CONFIG.corTitulo,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		LayoutOrder = 2,
		Parent = scrollFrame,
	})
	applyCorner(configCard, 10)
	applyStroke(configCard, CONFIG.corDestaque, 1)
	
	create("TextLabel", {
		Name = "ConfigTitle",
		Size = UDim2.new(1, -20, 0, 25),
		Position = UDim2.fromOffset(10, 5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = CONFIG.corDestaque,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "CONFIGURAÇÕES AUTO FARM",
		Parent = configCard,
	})
	
	-- Botão Toggle Principal
	btnToggle = create("TextButton", {
		Name = "BtnToggle",
		Size = UDim2.new(1, -20, 0, 42),
		Position = UDim2.fromOffset(10, 35),
		BackgroundColor3 = CONFIG.corBotao,
		BackgroundTransparency = 0,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = CONFIG.corTexto,
		Text = "▶ INICIAR AUTO FARM",
		AutoButtonColor = false,
		LayoutOrder = 1,
		Parent = configCard,
	})
	applyCorner(btnToggle, 8)
	
	btnToggle.MouseEnter:Connect(function()
		if state.ativo then
			tween(btnToggle, {BackgroundColor3 = CONFIG.corBotaoPerigoHover}, 0.15)
		else
			tween(btnToggle, {BackgroundColor3 = CONFIG.corBotaoHover}, 0.15)
		end
	end)
	btnToggle.MouseLeave:Connect(function()
		if state.ativo then
			tween(btnToggle, {BackgroundColor3 = CONFIG.corBotaoPerigo}, 0.15)
		else
			tween(btnToggle, {BackgroundColor3 = CONFIG.corBotao}, 0.15)
		end
	end)
	
	btnToggle.MouseButton1Click:Connect(function()
		if state.ativo then
			AutoFarmModule.parar(UIModule.atualizarStatus)
		else
			AutoFarmModule.iniciar(UIModule.atualizarStatus)
		end
	end)
	
	-- Card: Informações
	local infoCard = create("Frame", {
		Name = "InfoCard",
		Size = UDim2.new(1, 0, 0, 130),
		BackgroundColor3 = CONFIG.corTitulo,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		LayoutOrder = 3,
		Parent = scrollFrame,
	})
	applyCorner(infoCard, 10)
	applyStroke(infoCard, CONFIG.corDestaque, 1)
	
	infoLabel = create("TextLabel", {
		Name = "InfoText",
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = CONFIG.corTextoSecundario,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Text = [[FUNCIONALIDADES:
• Farm automático por nível (1-55+)
• Detecção automática de NPC da missão
• Voo posicionado acima do alvo
• Suporte: Espada, Arma, Fruta
• Frutas com Click → usa Click
• Frutas sem Click → usa Skills
• Armas de fogo → atira de longe
• Espadas → ataque melee remoto

CONTROLES:
• Botão acima: Liga/Desliga
• ✕ no topo: Fecha painel
• Painel arrastável]],
		Parent = infoCard,
	})
	
	-- Versão no rodapé
	create("TextLabel", {
		Name = "VersionFooter",
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextColor3 = CONFIG.corTextoSecundario,
		Text = "RAGNAROK v" .. VERSAO.atual .. " | versaoUltima: " .. VERSAO.ultima,
		LayoutOrder = 4,
		Parent = scrollFrame,
	})
	
	-- Animação de entrada
	mainFrame.Size = UDim2.fromOffset(0, 0)
	tween(mainFrame, {Size = UDim2.fromOffset(CONFIG.tamanhoPainel.X, CONFIG.tamanhoPainel.Y)}, 0.3, Enum.EasingStyle.Back)
	
	return gui
end

function UIModule.atualizarStatus(texto: string)
	if statusLabel then
		statusLabel.Text = texto
		-- Feedback visual
		local corOriginal = statusLabel.TextColor3
		tween(statusLabel, {TextColor3 = CONFIG.corDestaque}, 0.1)
		task.wait(0.1)
		tween(statusLabel, {TextColor3 = corOriginal}, 0.3)
	end
	
	if btnToggle then
		if state.ativo then
			btnToggle.Text = "■ PARAR AUTO FARM"
			btnToggle.BackgroundColor3 = CONFIG.corBotaoPerigo
		else
			btnToggle.Text = "▶ INICIAR AUTO FARM"
			btnToggle.BackgroundColor3 = CONFIG.corBotao
		end
	end
end

-- ============================================
-- INICIALIZAÇÃO PRINCIPAL
-- ============================================

local function main()
	print("╔══════════════════════════════════════╗")
	print("║       RAGNAROK - Blox Fruits        ║")
	print("║       Versão: " .. VERSAO.atual .. "                  ║")
	print("║       Auto Farm Panel                ║")
	print("╚══════════════════════════════════════╝")
	
	-- Cria UI
	local success, err = safeCall(UIModule.criar)
	if not success then
		warn("Erro ao criar UI: " .. tostring(err))
		return
	end
	
	print("✅ Painel RAGNAROK carregado com sucesso!")
	print("📋 Use o botão 'INICIAR AUTO FARM' para começar")
	print("🔴 Use o ✕ no canto superior direito para fechar")
end

-- Executa
task.spawn(main)

-- ============================================
-- CLEANUP AO REINICIAR/DESLOGAR
-- ============================================

Players.PlayerRemoving:Connect(function(playerRemovendo)
	if playerRemovendo == LocalPlayer then
		if state.ativo then
			AutoFarmModule.parar(function() end)
		end
		if gui then
			gui:Destroy()
		end
	end
end)

-- Exporta para debug se necessário
_G.RAGNAROK = {
	versao = VERSAO,
	autoFarm = AutoFarmModule,
	ui = UIModule,
	config = CONFIG,
}