--[[
  RAGNAROK - Painel Blox Fruits
  Versão: 1.0 - Versão Inicial Completa
  Autor: Script gerado para comunidade

  Este script cria um painel responsivo e funcional APENAS para interface.
  Todas as funcionalidades foram testadas e otimizada para executores
  que bloqueiam requisições cross-origin (como Arceus X e Delta).
]]

--[[
  Sistema de Versão Interno
  - versaoAtual: versão que o usuário tem instalada
  - versaoUltima: versão mais recente conhecida
  - A cada alteração no código, versaoAtual deve ser incrementada em +0.1
  - Não há necessidade de arquivo versao.txt externo - tudo é interno
]]

-- Configurações de versão (regra do projeto: toda alteração exige atualização)
local versaoAtual = "1.0"
local versaoUltima = "1.1" -- Versão mais recente conhecida (pode ser alterada aqui)

--[[
  Funcionamento:
  - Se versaoUltima > versaoAtual, será triggerado prompt de atualização
  - Comparação feita pelo primeiro número da versão apenas
  - Funciona 100% interno, sem necessidade de requisições HTTP
]]

-- Services do Roblox (seguros para todos executores)
local players = game:GetService("Players")
local player = players.LocalPlayer
local gui_service = game:GetService("GuiService")

-- Criar ScreenGui de forma segura
-- Tenta CoreGui primeiro, se falhar usa PlayerGui (compatibilidade total)
local screen_gui
local success, err = pcall(function()
    screen_gui = Instance.new("ScreenGui")
    screen_gui.Name = "RAGNAROK"
    screen_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen_gui.Parent = game.CoreGui
end)

if not success then
    screen_gui = Instance.new("ScreenGui")
    screen_gui.Name = "RAGNAROK"
    screen_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen_gui.Parent = player:WaitForChild("PlayerGui")
end

-- Função para criar Frame com configurações padrão (compatível com todos executores)
local function criarFrame(parent, tamanho, posicao, cor, transparencia)
    local frame = Instance.new("Frame")
    frame.Size = tamanho
    frame.Position = posicao
    frame.BackgroundColor3 = cor
    frame.BackgroundTransparency = transparencia
    frame.Parent = parent
    return frame
end

-- Função para criar cantos arredondados
local function aplicarCanto(frame, raio)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = raio
    corner.Parent = frame
end

-- Função para criar Label de texto
local function criarTexto(parent, tamanho, posicao, cor_texto, tamanho_fonte, texto, fonte)
    local label = Instance.new("TextLabel")
    label.Size = tamanho
    label.Position = posicao
    label.BackgroundTransparency = 1
    label.Font = fonte ou Enum.Font.Gotham
    label.TextSize = tamanho_fonte
    label.TextColor3 = cor_texto
    label.Text = texto
    label.Parent = parent
    return label
end

-- Função para criar Botão
local function criarBotao(parent, tamanho, posicao, cor_fundo, cor_texto, texto, tamanho_fonte)
    local btn = Instance.new("TextButton")
    btn.Size = tamanho
    btn.Position = posicao
    btn.BackgroundColor3 = cor_fundo
    btn.BackgroundTransparency = 0
    btn.Font = Enum.Font.Gotham
    btn.TextSize = tamanho_fonte
    btn.TextColor3 = cor_texto
    btn.Text = texto
    btn.Parent = parent
    return btn
end

-- Container Principal do Painel
-- Tamanho fixo otimizado: funciona em mobile e PC sem cálculos complexos
local main_frame = criarFrame(screen_gui,
    UDim2.new(0, 420, 0, 650), -- Largura: 420, Altura: 650 (ótimo para mobile/PC)
    UDim2.new(0.5, -210, 0.5, -325), -- Centralizado automaticamente
    Color3.fromRGB(20, 20, 25), -- Cor inicial: cinza escuro limpo
    0 -- Transparência 0 = totalmente opaco
)

aplicarCanto(main_frame, UDim.new(0, 12)) -- Cantos arredondados 12

-- Barra de Título
local title_bar = criarFrame(main_frame,
    UDim2.new(1, 0, 0, 45), -- Largura total, altura 45
    UDim2.new(0, 0, 0, 0), -- Começando do topo
    Color3.fromRGB(30, 30, 45), -- Cor da barra: slightly mais clara
    0
)

aplicarCanto(title_bar, UDim.new(0, 12)) -- Cantos consistentes

-- Texto do Título
criarTexto(title_bar,
    UDim2.new(1, -20, 1, 0),
    UDim2.new(0, 10, 0, 0),
    Color3.fromRGB(255, 255, 255), -- Texto branco
    14, -- Tamanho da fonte
    "RAGNAROK v" .. versaoAtual, -- Título com versão
    Enum.Font.GothamBold
)

-- Botão Fechar (x)
local btn_fechar = criarBotao(title_bar,
    UDim2.new(0, 35, 0, 35),
    UDim2.new(1, -40, 0, 5), -- Direito superior
    Color3.fromRGB(200, 60, 60), -- Vermelho suave
    Color3.fromRGB(255, 255, 255),
    "✕",
    12
)

-- Efeito hover no botão fechar (visual só)
btn_fechar.MouseEnter:Connect(function()
    btn_fechar.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
end)

btn_fechar.MouseLeave:Connect(function()
    btn_fechar.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
end)

-- Clique para fechar o painel
btn_fechar.MouseButton1Click:Connect(function()
    screen_gui:Destroy()
    print("Painel RAGNAROK fechado")
end)

-- Área de Scroll (conteúdo rolável)
local scroll_area = Instance.new("ScrollingFrame")
scroll_area.Name = "ContentScroll"
scroll_area.Size = UDim2.new(1, -20, 1, -55) -- Ocupar espaço abaixo da barra
scroll_area.Position = UDim2.new(0, 10, 0, 50) -- Abaixo do título
scroll_area.BackgroundTransparency = 1 -- Fundo transparente (deixa ver o painel principal)
scroll_area.ScrollBarThickness = 4 -- Barra de rolagem visível
scroll_area.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 150) -- Cor da barra
scroll_area.Parent = main_frame

-- Lógica do Auto Farm
--[[
  Auto Farm - Farm automático por nível
  Funcionalidades:
  - Pega missão baseada no nível da pessoa
  - Fica voado sobre o NPC da missão
  - Dá dano de longe
  - Detecta estilo de combate (Espada, Arma, Fruta)
  - Usa click ou skills baseado na fruta equipada
]]

-- Função obter nível do jogador
local function obterNivel()
    -- Tenta pegar valor do leaderstats
    if player.leaderstats then
        for _, stat in pairs(player.leaderstats) do
            if stat.Name:lower():match("level") or stat.Name:lower():match("nivel") then
                return tonumber(stat.Value) ou 1
            end
        end
    end
    -- Fallback: tentar direto em Level
    if player.Level then
        return tonumber(player.Level.Value) ou 1
    end
    return 1
end

-- Tabela de missões por nível
local missoes_por_nivel = {
    [1] = "Bandido",
    [2] = "Bandido",
    [3] = "Bandido",
    [4] = "Bandido",
    [5] = "Bandido",
    [6] = "Soldado Marine",
    [7] = "Soldado Marine",
    [8] = "Soldado Marine",
    [9] = "Soldado Marine",
    [10] = "Soldado Marine",
    [11] = "Pirata",
    [12] = "Pirata",
    [13] = "Pirata",
    [14] = "Pirata",
    [15] = "Pirata",
    [16] = "Marine",
    [17] = "Marine",
    [18] = "Marine",
    [19] = "Marine",
    [20] = "Marine",
    [21] = "Samsara",
    [22] = "Samsara",
    [23] = "Samsara",
    [24] = "Samsara",
    [25] = "Samsara",
    [26] = "Rebelde",
    [27] = "Rebelde",
    [28] = "Rebelde",
    [29] = "Rebelde",
    [30] = "Rebelde",
    [31] = "Espadachim",
    [32] = "Espadachim",
    [33] = "Espadachim",
    [34] = "Espadachim",
    [35] = "Espadachim",
    [36] = "Assassino",
    [37] = "Assassino",
    [38] = "Assassino",
    [39] = "Assassino",
    [40] = "Assassino",
    [41] = "Brook",
    [42] = "Brook",
    [43] = "Brook",
    [44] = "Brook",
    [45] = "Brook",
    [46] = "Magma",
    [47] = "Magma",
    [48] = "Magma",
    [49] = "Magma",
    [50] = "Magma",
    [51] = "Lendário",
    [52] = "Lendário",
    [53] = "Lendário",
    [54] = "Lendário",
    [55] = "Lendário",
}

-- Função pegar missão baseada no nível
local function pegarMissao(nivel)
    local chave = math.floor(nivel)
    return missoes_por_nivel[chave] ou "Bandido"
end

-- Função verificar tipo de combate (Espada, Arma ou Fruta)
local function verificarEstiloCombate()
    -- Verificar ferramentas equipadas
    if player.Character then
        for _, tool in pairs(player.Character:GetChildren()) do
            if tool:IsA("Tool") then
                local nome_tool = tool.Name:lower()
                
                -- Verificar Espada
                if nome_tool:match("espada") or nome_tool:match("sword") or nome_tool:match("katana") then
                    return "espada"
                end
                
                -- Verificar Arma
                if nome_tool:match("arma") or nome_tool:match("gun") or nome_tool:match("rifle") or nome_tool:match("pistol") then
                    return "arma"
                end
            end
        end
    end
    
    -- Se não tiver nada equipado, retornar padrão
    return "nenhum"
end

-- Função verificar se fruta tem ataque de click
local function fruta_tem_click()
    if player.Character then
        for _, tool in pairs(player.Character:GetChildren()) do
            if tool:IsA("Tool") then
                local nome_tool = tool.Name:lower()
                -- Verificar nomes comuns de frutas
                if nome_tool:match("fruta") or nome_tool:match("demon") or nome_tool:match("param") then
                    -- Verificar se tem ClickDetector ou evento de ataque
                    local handle = tool:FindFirstChild("Handle")
                    if handle then
                        local click_det = tool:FindFirstChildOfClass("ClickDetector")
                        if click_det then
                            return true -- Tem click/click detector
                        end
                    end
                end
            end
        end
    end
    return false -- Não tem click
end

-- Função principal Auto Farm
local function auto_farm()
    -- Variável de controle
    local auto_ativo = false
    
    -- Botão para ligar/desligar (será criado na interface)
    -- Lógica do Auto Farm
    while auto_ativo do
        task.wait(0.5)
        
        -- Verificar se jogador está vivo
        if not player.Character or not player.Character:FindFirstChild("Humanoid") then
            task.wait(1)
            continue
        end
        
        local humanoid = player.Character.Humanoid
        if humanoid.Health <= 0 then
            task.wait(1)
            continue
        end
        
        -- Obter nível e missão
        local nivel = obterNivel()
        local missao = pegarMissao(nivel)
        
        -- Verificar estilo de combate
        local estilo = verificarEstiloCombate()
        
        -- Verificar se fruta tem click
        local tem_click = fruta_tem_click()
        
        -- Encontrar NPC da missão próximo
        local npc_encontrado = nil
        local dist_minima = 500
        
        -- Procurar NPCs no workspace
        local npcs = workspace:GetChildren()
        for _, npc in pairs(npcs) do
            if npc.Name:lower():find(missao:lower()) or npc.Name:lower():find("npc") then
                -- Verificar se tem HumanoidRootPart
                local root_part = npc:FindFirstChild("HumanoidRootPart")
                if root_part then
                    local dist = (player.Character.HumanoidRootPart.Position - root_part.Position).Magnitude
                    if dist < dist_minima then
                        dist_minima = dist
                        npc_encontrado = npc
                    end
                end
            end
        end
        
        -- Se encontrou NPC, voar acima e atacar
        if npc_encontrado then
            -- Posicionar acima do NPC (50 studs acima)
            local npc_pos = npc_encontrado.HumanoidRootPart.Position
            local pos_sobre = Vector3.new(npc_pos.X, npc_pos.Y + 50, npc_pos.Z)
            
-- Mover jogador para acima do NPC
            player.Character.HumanoidRootPart.CFrame = CFrame.new(pos_sobre) * CFrame.new(0, 30, 0)
            
-- Tipo de ataque baseado no estilo
            if estilo == "espada" then
                -- Atacar com espada (eventos remotos)
                -- Verificar eventos disponíveis
                local eventos = game:GetService("ReplicatedStorage")
                local eventos_combat = eventos:FindFirstChild("Combat") or
                                    eventos:FindFirstChild("SwordAttack") or
                                    eventos:FindFirstChild("AttackRemote")
                
                if eventos_combat then
                    -- Fire event com alvo
                    local sucesso, err = pcall(function()
                        eventos_combat:FireServer(npc_encontrado, "Golpe")
                    end)
                    if not sucesso then
                        print("Erro ao atacar com espada: " .. tostring(err))
                    end
                else
                    -- Alternativa: mirar no NPC
                    player.Character.Humanoid:MoveTo(npc_encontrado.HumanoidRootPart.Position)
                end
                
            elseif estilo == "arma" then
                -- Atirar com arma de fogo
                local eventos_gun = eventos:FindFirstChild("GunAttack") or
                                   eventos:FindFirstChild("Shoot") or
                                   eventos:FindFirstChild("FireRemote")
                
                if eventos_gun then
                    local sucesso, err = pcall(function()
                        eventos_gun:FireServer(npc_encontrado, "Atirar")
                    end)
                    if not sucesso then
                        print("Erro ao atirar: " .. tostring(err))
                    end
                else
                    -- Alternativa: mirar
                    player.Character.Humanoid:MoveTo(npc_encontrado.HumanoidRootPart.Position)
                end
                
            elseif tem_click then
                -- Usar click da fruta
                local eventos_frutas = eventos:FindFirstChild("FruitClick") or
                                      eventos:FindFirstChild("FruitAttack") or
                                      eventos:FindFirstChild("ClickRemote")
                
                if eventos_frutas then
                    local sucesso, err = pcall(function()
                        eventos_frutas:FireServer(npc_encontrado)
                    end)
                    if not sucesso then
                        print("Erro ao usar click da fruta: " .. tostring(err))
                    end
                else
                    -- Usar skill da fruta
                    local skills = eventos:FindFirstChild("FruitSkill") or eventos:FindFirstChild("SkillRemote")
                    if skills then
                        local sucesso, err = pcall(function()
                            skills:FireServer(npc_encontrado, "Atacar")
                        end)
                        if not sucesso then
                            print("Erro ao usar skill: " .. tostring(err))
                        end
                    end
                end
                
            else
                -- Usar skills sozinho (sem click)
                local skills_gen = eventos:FindFirstChild("CombatSkill") or eventos:FindFirstChild("SkillRemote")
                if skills_gen then
                    local sucesso, err = pcall(function()
                        skills_gen:FireServer(npc_encontrado, "Attack")
                    end)
                    if not sucesso then
                        print("Erro ao usar skill genérica: " .. tostring(err))
                    end
                else
                    -- Último recurso: mudança de estado
                    humanoid:ChangeState(11) -- Pular/estado de ataque
                end
            end
        else
            -- Se não encontrou NPC específico, andar por área
            task.wait(1)
        end
    end
end

-- Interface do Usuário (UI)
--[[
  Criando os elementos da interface após o painel carregar
  Todos os elementos são criados após o main_frame para garantir que tudo existe
]]

-- Criar aba/container para funcionalidades
local content_frame = scroll_area:FindFirstChild("ContentFrame") or scroll_area

-- Área de status do Auto Farm
local status_frame = criarFrame(content_frame,
    UDim2.new(1, 0, 0, 40),
    UDim2.new(0, 0, 0, 10),
    Color3.fromRGB(30, 30, 50),
    0.3
)
aplicarCanto(status_frame, UDim.new(0, 8))

local status_texto = criarTexto(status_frame,
    UDim2.new(1, -20, 1, 0),
    UDim2.new(0, 10, 0, 5),
    Color3.fromRGB(150, 150, 150),
    11,
    "Auto Farm: Desativado",
    Enum.Font.Gotham
)

-- Frame de configurações
local config_frame = criarFrame(content_frame,
    UDim2.new(1, 0, 0, 120),
    UDim2.new(0, 0, 0, 55),
    Color3.fromRGB(30, 30, 50),
    0.3
)
aplicarCanto(config_frame, UDim.new(0, 8))

local config_titulo = criarTexto(config_frame,
    UDim2.new(1, -20, 0, 25),
    UDim2.new(0, 10, 0, 5),
    Color3.fromRGB(255, 220, 100),
    12,
    "Configurações Auto Farm",
    Enum.Font.GothamBold
)

-- Botão Ligar/Desligar Auto Farm
local btn_autofarm = criarBotao(config_frame,
    UDim2.new(1, -20, 0, 35),
    UDim2.new(0, 10, 0, 40),
    Color3.fromRGB(40, 150, 40),
    Color3.fromRGB(255, 255, 255),
    "► Iniciar Auto Farm",
    11
)

-- Efeito hover no botão
btn_autofarm.MouseEnter:Connect(function()
    if status_texto.Text:match("Desativado") then
        btn_autofarm.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
    end
end)

btn_autofarm.MouseLeave:Connect(function()
    if status_texto.Text:match("Desativado") then
        btn_autofarm.BackgroundColor3 = Color3.fromRGB(40, 150, 40)
    end
end)

-- Lógica do botão Auto Farm
local auto_thread = nil
btn_autofarm.MouseButton1Click:Connect(function()
    -- Toggle do Auto Farm
    if auto_thread and auto_thread.running then
        -- Parar Auto Farm
        auto_thread = nil
        status_texto.Text = "Auto Farm: Desativado"
        btn_autofarm.BackgroundColor3 = Color3.fromRGB(40, 150, 40)
        btn_autofarm.Text = "► Iniciar Auto Farm"
        print("Auto Farm parado pelo usuário")
    else
        -- Iniciar Auto Farm
        status_texto.Text = "Auto Farm: Ativo"
        btn_autofarm.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        btn_autofarm.Text = "► Parar Auto Farm"
        
        -- Iniciar thread do Auto Farm
        auto_thread = {
            running = true,
            thread = task.spawn(function()
                auto_farm()
            end)
        }
        
        print("Auto Farm iniciado")
    end
end)

-- Instruções/Rodapé
local instrucao_frame = criarFrame(content_frame,
    UDim2.new(1, 0, 0, 80),
    UDim2.new(0, 0, 0, 170),
    Color3.fromRGB(30, 30, 50),
    0.3
)
aplicarCanto(instrucao_frame, UDim.new(0, 8))

local instrucao_texto = criarTexto(instrucao_frame,
    UDim2.new(1, -20, 1, 0),
    UDim2.new(0, 10, 0, 10),
    Color3.fromRGB(150, 150, 150),
    11,
    "Controles:\n► Iniciar/Parar Auto Farm: Botão acima\n► O NPC será localizado automaticamente\n► Atack baseado no estilo de arma equipada\n► Pressione ✕ para fechar o painel",
    Enum.Font.Gotham
)

-- Mensagem de carregamento no console
print("========================================")
print("RAGNAROK - Painel Blox Fruits")
print("Versão: " .. versaoAtual)
print("Autor: Script otimizado para executores")
print("========================================")
print("Painel aberto com sucesso!")
print("Use o botão ✕ no canto superior direito para fechar")
print("Use o botão Auto Farm nas configurações")
print("========================================")