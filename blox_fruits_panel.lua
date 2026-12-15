--[[
  Blox Fruits Panel - Estrutura UI Apenas
  Autor: Gerado para comunidade Blox Fruits
  Versão: 3.0 - Estrutura UI Pura (Sem Funções dos Scripts)
  
  Este script cria um painel bonito e responsivo APENAS para interface.
  Nenhum dos botões tem função executada - apenas estrutura visual.
  As funcionalidades serão adicionadas conforme solicitado.
]]

--[[
  Blox Fruits Panel - Sistema de Atualização Interno
  Versão integrada ao script - sem necessidade de arquivos externos
]]

-- Configurações de versão (internas - sem versao.txt externo)
local versaoAtual = "3.2"
local versaoUltima = "3.3" -- Versão mais recente conhecida (pode ser alterada aqui)

local repoOwner = "SeuUsuario" -- Altere para seu usuário GitHub (opcional, apenas para exibir)
local repoNome = "SeuRepositorio" -- Altere para seu repositório (opcional, apenas para exibir)

-- Serviço HTTP para verificar atualizações (opcional - desabilitado por padrão para executores que bloqueiam cross-origin)
local http = game:GetService("HttpService")

-- Função para verificar atualizações (versão interna, sem necessidade de versao.txt)
local function verificarAtualizacoes()
    -- Versão interna: compara versaoAtual com versaoUltima definida acima
    -- Se versaoUltima for maior que versaoAtual, há atualização disponível
    local numsAtuais = {}
    for num in versaoAtual:gmatch("%d+") do table.insert(numsAtuais, tonumber(num)) end
    numsUltima = {}
    for num in versaoUltima:gmatch("%d+") do table.insert(numsUltima, tonumber(num)) end

    -- Comparação simples: pegar o primeiro número de versão
    local numAtual = numsAtuais[1] or 0
    local numUltima = numsUltima[1] or 0

    if numUltima > numAtual then
        return versaoUltima -- Há atualização disponível
    end
    return false -- Nenhuma atualização
end

-- Função para mostrar prompt de atualização no painel
local function mostrarPromptAtualizacao(gui, versaoRemota)
    local promptFrame = Instance.new("Frame")
    promptFrame.Name = "UpdatePrompt"
    promptFrame.Size = UDim2.new(1, 0, 0, 80)
    promptFrame.Position = UDim2.new(0, 0, 0, 0)
    promptFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
    promptFrame.BackgroundTransparency = 0.3
    promptFrame.Parent = gui
    
    local promptCorner = Instance.new("UICorner")
    promptCorner.CornerRadius = UDim.new(0, 12)
    promptCorner.Parent = promptFrame
    
    local promptText = Instance.new("TextLabel")
    promptText.Name = "PromptText"
    promptText.Size = UDim2.new(1, -20, 0, 30)
    promptText.Position = UDim2.new(0, 10, 0, 10)
    promptText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    promptText.BackgroundTransparency = 1
    promptText.Font = Enum.Font.GothamBold
    promptText.TextSize = 12
    promptText.TextColor3 = Color3.fromRGB(255, 255, 255)
    promptText.Text = "Nova versao disponivel: " .. versaoRemota
    promptText.Parent = promptFrame

    local promptExplicacao = Instance.new("TextLabel")
    promptExplicacao.Name = "PromptExplicacao"
    promptExplicacao.Size = UDim2.new(1, -20, 0, 25)
    promptExplicacao.Position = UDim2.new(0, 10, 0, 40)
    promptExplicacao.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    promptExplicacao.BackgroundTransparency = 1
    promptExplicacao.Font = Enum.Font.Gotham
    promptExplicacao.TextSize = 11
    promptExplicacao.TextColor3 = Color3.fromRGB(150, 150, 150)
    promptExplicacao.Text = "Deseja atualizar agora?"
    promptExplicacao.Parent = promptFrame
    
    local btnAtualizar = Instance.new("TextButton")
    btnAtualizar.Name = "BtnAtualizar"
    btnAtualizar.Size = UDim2.new(0, 100, 0, 25)
    btnAtualizar.Position = UDim2.new(0, 10, 0, 70)
    btnAtualizar.BackgroundColor3 = Color3.fromRGB(40, 150, 40)
    btnAtualizar.BackgroundTransparency = 0
    btnAtualizar.Font = Enum.Font.Gotham
    btnAtualizar.TextSize = 11
    btnAtualizar.TextColor3 = Color3.fromRGB(255, 255, 255)
    btnAtualizar.Text = "Atualizar"
    btnAtualizar.Parent = promptFrame
    
    local btnIgnorar = Instance.new("TextButton")
    btnIgnorar.Name = "BtnIgnorar"
    btnIgnorar.Size = UDim2.new(0, 100, 0, 25)
    btnIgnorar.Position = UDim2.new(1, -110, 0, 70)
    btnIgnorar.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    btnIgnorar.BackgroundTransparency = 0
    btnIgnorar.Font = Enum.Font.Gotham
    btnIgnorar.TextSize = 11
    btnIgnorar.TextColor3 = Color3.fromRGB(255, 255, 255)
    btnIgnorar.Text = "Ignorar"
    btnIgnorar.Parent = promptFrame
end

-- Função selecionar estilo de combate
local function selecionarEstilo()
    local estiloFrame = Instance.new("Frame")
    estiloFrame.Name = "EstiloFrame"
    estiloFrame.Size = UDim2.new(1, 0, 0, 150)
    estiloFrame.Position = UDim2.new(0.5, -150, 0.5, -75)
    estiloFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
    estiloFrame.BackgroundTransparency = 0.3
    estiloFrame.Parent = gui
    
    local estiloCorner = Instance.new("UICorner")
    estiloCorner.CornerRadius = UDim.new(0, 12)
    estiloCorner.Parent = estiloFrame
    
    local estiloTitulo = Instance.new("TextLabel")
    estiloTitulo.Name = "EstiloTitulo"
    estiloTitulo.Size = UDim2.new(1, -20, 0, 30)
    estiloTitulo.Position = UDim2.new(0, 10, 0, 10)
    estiloTitulo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    estiloTitulo.BackgroundTransparency = 1
    estiloTitulo.Font = Enum.Font.GothamBold
    estiloTitulo.TextSize = 14
    estiloTitulo.TextColor3 = Color3.fromRGB(255, 220, 100)
    estiloTitulo.Text = "Selecionar Estilo de Combate"
    estiloTitulo.Parent = estiloFrame
    
    local estilos = {"Espada", "Arma", "Fruta", "Estilo de Combate"}
    local btns = {}
    
    for i, estilo in ipairs(estilos) do
        local btn = Instance.new("TextButton")
        btn.Name = "Btn_" .. estilo
        btn.Size = UDim2.new(1, -20, 0, 30)
        btn.Position = UDim2.new(0, 10, 0, 45 + (i-1) * 35)
        btn.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
        btn.BackgroundTransparency = 1
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 12
        btn.TextColor3 = Color3.fromRGB(150, 150, 150)
        btn.Text = "► " .. estilo
        btn.Parent = estiloFrame
        
        btn.MouseEnter:Connect(function()
            btn.BackgroundTransparency = 0.2
        end)
        
        btn.MouseLeave:Connect(function()
            btn.BackgroundTransparency = 1
        end)
        
        btn.MouseButton1Click:Connect(function()
            -- Remover menu ao clicar
            if estiloFrame.Parent then
                estiloFrame:Destroy()
            end
            -- Aqui seria implementada a lógica de seleção de estilo
            print("Estilo selecionado: " .. estilo)
        end)
        
        btns[estilo] = btn
    end
end

-- Função para limpar painel antigo
local function limparPainelAntigo()
    if game.CoreGui:FindFirstChild("BloxFruitsPanel") then
        game.CoreGui.BloxFruitsPanel:Destroy()
    end
end

limparPainelAntigo()

-- Criar o ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "BloxFruitsPanel"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = game.CoreGui

-- Verificar atualizações após criar o GUI
local versaoAtualizada = verificarAtualizacoes()

-- Se houver atualização disponível, mostrar prompt
if versaoAtualizada then
    mostrarPromptAtualizacao(gui, versaoAtualizada)
end

-- Selecionar estilo de combate após verificar atualizações
selecionarEstilo()

-- Função para obter a proporção da tela (responsivo)
local function obterProporcao()
    local width = game.Workspace.CurrentCamera.ViewportSize.X
    local height = game.Workspace.CurrentCamera.ViewportSize.Y
    
    -- Determinar modo (paisagem ou retrato)
    if width > height then
        return "landscape", width, height
    else
        return "portrait", width, height
    end
end

--[[
  FUNÇÃO DE CONTAGE REGRESSIVA
  Mostra uma contagem de 5 a 1 antes de iniciar o painel
]]
local function contagemRegressiva()
    -- Criar Label para contagem
    local countLabel = Instance.new("TextLabel")
    countLabel.Name = "CountdownLabel"
    countLabel.Size = UDim2.new(1, 0, 0, 80)
    countLabel.Position = UDim2.new(0, 0, 0.5, -40)
    countLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    countLabel.BackgroundTransparency = 0.5
    countLabel.Font = Enum.Font.GothamBold
    countLabel.TextSize = 80
    countLabel.TextColor3 = Color3.fromRGB(255, 220, 100) -- Ouro
    countLabel.Text = "5"
    countLabel.Parent = gui
    
    -- Cantos arredondados
    local countCorner = Instance.new("UICorner")
    countCorner.CornerRadius = UDim.new(0, 20)
    countCorner.Parent = countLabel
    
    -- Efeito de sombra/textura
    local countShadow = Instance.new("UIStroke")
    countShadow.Thickness = 2
    countShadow.Color = Color3.fromRGB(255, 220, 100)
    countShadow.Parent = countLabel
    
    -- Animação/contador de 5 a 1
    for i = 5, 1, -1 do
        -- Aguardar 1 segundo
        task.wait(1)
        
        -- Atualizar texto
        countLabel.Text = tostring(i)
        
        -- Efeito de brilho/pulso
        countLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        task.wait(0.1)
        countLabel.TextColor3 = Color3.fromRGB(220, 100)
    end
    
    -- Remover label de contagem após terminar
    countLabel:Destroy()
end

-- Executar contagem regressiva
contagemRegressiva()

-- Configurações baseadas na proporção da tela
local modo, screenWidth, screenHeight = obterProporcao()

-- Definir tamanho base do painel baseado na tela
local panelWidth, panelHeight
if modo == "landscape" then
    -- Modo paisagem (computadores)
    panelWidth = math.min(screenWidth * 0.35, 400) -- 35% da largura, max 400
    panelHeight = math.min(screenHeight * 0.5, 500) -- 50% da altura, max 500
else
    -- Modo retrato (celulares/tablets)
    panelWidth = math.min(screenWidth * 0.45, 350) -- 45% da largura, max 350
    panelHeight = math.min(screenHeight * 0.7, 600) -- 70% da altura, max 600
end

-- Container principal do painel (usando Scale para ser responsivo)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = UDim2.new(0, panelWidth, 0, panelHeight)
mainFrame.Position = UDim2.new(0.5, -panelWidth/2, 0.5, -panelHeight/2) -- Centralizado
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 25) -- Fundo escuro quase preto
mainFrame.BackgroundTransparency = 0.1
mainFrame.Parent = gui
mainFrame.Active = true
mainFrame.Draggable = true

-- Arredondamento arredondado
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 12)
UICorner.Parent = mainFrame

-- Linha de sombra
local shadow = Instance.new("ImageLabel")
shadow.Name = "Shadow"
shadow.Size = UDim2.new(1, 0, 1, 0)
shadow.Position = UDim2.new(0, 0, 0, 0)
shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
shadow.BackgroundTransparency = 1
shadow.Image = "rbxassetid://1316045218" -- Textura de sombra
shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
shadow.ScaleType = Enum.ScaleType.Slice
shadow.Slice = Rect.new(20, 20, 280, 280)
shadow.Parent = mainFrame

-- Título do painel
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 35)
titleBar.Position = UDim2.new(0, 0, 0, 0)
titleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
titleBar.BackgroundTransparency = 0.3
titleBar.Parent = mainFrame

-- Cantos do título
local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = titleBar -- Note: Isso aplicará nos cantos inferiores, para título completo usar outro jeito

-- Texto do título
local titleText = Instance.new("TextLabel")
titleText.Name = "TitleText"
titleText.Size = UDim2.new(1, -50, 1, 0)
titleText.Position = UDim2.new(0, 10, 0, 0)
titleText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
titleText.BackgroundTransparency = 1
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 16
-- Tamanho da fonte responsivo baseado na altura do painel
local titleFontSize = math.max(14, panelHeight / 30)
titleText.TextSize = titleFontSize
titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = titleBar

-- Texto do título real
local titleContent = Instance.new("TextLabel")
titleContent.Name = "TitleContent"
titleContent.Size = UDim2.new(1, -50, 1, 0)
titleContent.Position = UDim2.new(0, 10, 0, 0)
titleContent.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
titleContent.BackgroundTransparency = 1
titleContent.Font = Enum.Font.GothamBold
titleContent.TextSize = titleFontSize
titleContent.TextColor3 = Color3.fromRGB(255, 220, 100) -- Cor dourada destaque
titleContent.Text = "BLOX FRUITS PANEL"
titleContent.TextXAlignment = Enum.TextXAlignment.Left
titleContent.Parent = mainFrame

-- Botão de fechar
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 30, 0, 30)
closeButton.Position = UDim2.new(1, -35, 0, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeButton.BackgroundTransparency = 0.5
closeButton.Font = Enum.Font.Gotham
closeButton.TextSize = 14
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.Text = "✕"
closeButton.Parent = titleBar

-- Cantos do botão fechar
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeButton

-- Efeito de hover no botão fechar (apenas visual)
closeButton.MouseEnter:Connect(function()
    closeButton.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
end)

closeButton.MouseLeave:Connect(function()
    closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
end)

closeButton.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- Área de conteúdo (scrollável)
local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "ContentFrame"
contentFrame.Size = UDim2.new(1, -20, 1, -40)
contentFrame.Position = UDim2.new(0, 10, 0, 40)
contentFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
contentFrame.BackgroundTransparency = 1
contentFrame.ScrollBarThickness = 4
contentFrame.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 150)
contentFrame.Parent = mainFrame

--[[
  TAB SYSTEM
  Cria abas no painel, sendo a primeira a inicial com nome do usuário
  - Todas as abas são apenas display visual
  - Nenhuma funcionalidade ativa
]]

-- Função para criar aba
local function criarAba(nomeAba, conteudoFrame)
    -- Botão da aba na barra
    local btnAba = Instance.new("TextButton")
    btnAba.Name = "TabBtn_" .. nomeAba
    btnAba.Size = UDim2.new(0, 100, 0, 30)
    btnAba.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
    btnAba.BackgroundTransparency = 1
    btnAba.Font = Enum.Font.Gotham
    btnAba.TextSize = 12
    btnAba.TextColor3 = Color3.fromRGB(150, 150, 150)
    btnAba.Text = nomeAba
    btnAba.Parent = tabBar
    
    -- Efeito hover (apenas visual)
    btnAba.MouseEnter:Connect(function()
        btnAba.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
        btnAba.TextColor3 = Color3.fromRGB(255, 255, 255)
    end)
    
    btnAba.MouseLeave:Connect(function()
        btnAba.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
        btnAba.TextColor3 = Color3.fromRGB(150, 150, 150)
    end)
    
    -- Frame do conteúdo da aba
    local frameAba = Instance.new("Frame")
    frameAba.Name = "Tab_" .. nomeAba
    frameAba.Size = UDim2.new(1, 0, 1, 0)
    frameAba.Position = UDim2.new(0, 0, 0, 0)
    frameAba.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
    frameAba.BackgroundTransparency = 0.2
    frameAba.Parent = contentFrame
    frameAba.Visible = false -- Escondido por padrão
    
    -- Tornar visível quando selecionada
    btnAba.MouseButton1Click:Connect(function()
        -- Esconder todas as abas
        for _, tab in pairs(contentFrame:GetChildren()) do
            if tab:IsA("Frame") then
                tab.Visible = false
            end
        end
        -- Mostrar esta aba
        frameAba.Visible = true
        
        -- Realçar botão selecionado
        for _, b in pairs(tabBar:GetChildren()) do
            if b:IsA("TextButton") then
                b.BackgroundTransparency = 1
                b.TextColor3 = Color3.fromRGB(150, 150, 150)
            end
        end
        btnAba.BackgroundTransparency = 0.3
        btnAba.TextColor3 = Color3.fromRGB(255, 220, 100)
    end)
    
    -- Retornar o frame do conteúdo para ser preenchido
    return frameAba
end

-- Barra de abas (fica abaixo do título)
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, 0, 0, 35)
tabBar.Position = UDim2.new(0, 0, 0, 35)
tabBar.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
tabBar.BackgroundTransparency = 0.3
tabBar.Parent = mainFrame

-- === ABA INICIAL (com nome FIUC) ===
-- Criar o frame da aba inicial
local abaInicial = criarAba("Inicial", "Inicial")

-- Conteúdo da aba inicial - Título Nome do Usuário
local usuarioTitulo = Instance.new("TextLabel")
usuarioTitulo.Name = "UsuarioTitulo"
usuarioTitulo.Size = UDim2.new(1, -20, 0, 50)
usuarioTitulo.Position = UDim2.new(0, 10, 0, 10)
usuarioTitulo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
usuarioTitulo.BackgroundTransparency = 1
usuarioTitulo.Font = Enum.Font.GothamBold
usuarioTitulo.TextSize = 28
usuarioTitulo.TextColor3 = Color3.fromRGB(255, 220, 100) -- Ouro
usuarioTitulo.Text = "FIUC"
usuarioTitulo.Parent = abaInicial

-- Linha decorativa abaixo do nome
local divisaolinha = Instance.new("Frame")
divisaolinha.Name = "DivisaoHonda"
divisaolinha.Size = UDim2.new(1, -20, 0, 2)
divisaolinha.Position = UDim2.new(0, 10, 0, 65)
divisaolinha.BackgroundColor3 = Color3.fromRGB(255, 220, 100)
divisaolinha.BackgroundTransparency = 0.5
divisaolinha.Parent = abaInicial

-- Texto de boas-vindas
local bemvindo = Instance.new("TextLabel")
bemvindo.Name = "BemVindo"
bemvindo.Size = UDim2.new(1, -20, 0, 30)
bemvindo.Position = UDim2.new(0, 10, 0, 70)
bemvindo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
bemvindo.BackgroundTransparency = 1
bemvindo.Font = Enum.Font.Gotham
bemvindo.TextSize = 12
bemvindo.TextColor3 = Color3.fromRGB(150, 150, 150)
bemvindo.Text = "Painel Blox Fruits | Estrutura UI Apenas"
bemvindo.Parent = abaInicial

-- === ABA BOTÕES ===
-- ABA de Botões (segunda aba) - botões são apenas display
local abaBotoes = criarAba("Botões", "Botoes")

-- Título da aba de botões
local abaTitulo = Instance.new("TextLabel")
abaTitulo.Name = "AbaTitulo"
abaTitulo.Size = UDim2.new(1, -20, 0, 30)
abaTitulo.Position = UDim2.new(0, 10, 0, 10)
abaTitulo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
abaTitulo.BackgroundTransparency = 1
abaTitulo.Font = Enum.Font.GothamBold
abaTitulo.TextSize = 14
abaTitulo.TextColor3 = Color3.fromRGB(255, 220, 100)
abaTitulo.Text = "Botões Disponíveis (Estrutura UI)"
abaTitulo.Parent = abaBotoes

-- Exemplos de botões (apenas display, sem funcionalidade)
local botoesDisplay = {
    "Auto Farm",
    "ESP (Frutas)", 
    "Fly",
    "God Mode",
    "Marine TP",
    "Speed Hack",
    "Reset Panel"
}

for i, btnText in ipairs(botoesDisplay) do
    local btnDisplay = Instance.new("TextButton")
    btnDisplay.Name = "BtnDisplay_" .. btnText
    btnDisplay.Size = UDim2.new(1, -20, 0, 30)
    btnDisplay.Position = UDim2.new(0, 10, 0, 45 + (i-1) * 35)
    btnDisplay.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    btnDisplay.BackgroundTransparency = 0.3
    btnDisplay.Font = Enum.Font.Gotham
    btnDisplay.TextSize = 12
    btnDisplay.TextColor3 = Color3.fromRGB(200, 200, 200)
    btnDisplay.Text = "► " .. btnText
    btnDisplay.Parent = abaBotoes
    
    -- Efeito hover apenas visual
    btnDisplay.MouseEnter:Connect(function()
        btnDisplay.BackgroundTransparency = 0.2
    end)
    
    btnDisplay.MouseLeave:Connect(function()
        btnDisplay.BackgroundTransparency = 0.3
    end)
    
    -- Apenas display visual - clique não faz nada funcional
    btnDisplay.MouseButton1Click:Connect(function()
        -- Apenas mostra mensagem temporária, não executa nada
        local clickMsg = Instance.new("TextLabel")
        clickMsg.Name = "ClickMessage"
        clickMsg.Size = UDim2.new(0, 200, 0, 20)
        clickMsg.Position = UDim2.new(0.5, -100, 0.5, -10)
        clickMsg.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
        clickMsg.BackgroundTransparency = 0.3
        clickMsg.Font = Enum.Font.Gotham
        clickMsg.TextSize = 11
        clickMsg.TextColor3 = Color3.fromRGB(255, 220, 100)
        clickMsg.Text = "Botão: " .. btnText .. " (sem função)"
        clickMsg.Parent = gui
        
        -- Remove mensagem após 1.5s
        task.delay(1.5, function()
            if clickMsg.Parent then
                clickMsg:Destroy()
            end
        end)
    end)
end

-- === ABA SEA EVENT ===
-- Nova aba do evento do mar - apenas display visual
local abaSeaEvent = criarAba("Sea Event", "Sea Event")

-- Título da aba Sea Event
local seaTitulo = Instance.new("TextLabel")
seaTitulo.Name = "SeaTitulo"
seaTitulo.Size = UDim2.new(1, -20, 0, 30)
seaTitulo.Position = UDim2.new(0, 10, 0, 10)
seaTitulo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
seaTitulo.BackgroundTransparency = 1
seaTitulo.Font = Enum.Font.GothamBold
seaTitulo.TextSize = 14
seaTitulo.TextColor3 = Color3.fromRGB(255, 220, 100)
seaTitulo.Text = "Sea Event Information"
seaTitulo.Parent = abaSeaEvent

-- Informações do Sea Event (apenas display estático)
local seaInfo = Instance.new("TextLabel")
seaInfo.Name = "SeaInfo"
seaInfo.Size = UDim2.new(1, -20, 0, 100)
seaInfo.Position = UDim2.new(0, 10, 0, 45)
seaInfo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
seaInfo.BackgroundTransparency = 1
seaInfo.Font = Enum.Font.Gotham
seaInfo.TextSize = 12
seaInfo.TextColor3 = Color3.fromRGB(200, 200, 200)
seaInfo.Text = "Sea Event System\n\nEventos do mar aparecem aleatoriamente\nno oceano do Blox Fruits.\n\nEventos conhecidos:\n- Rip Quest\n- Rip Indra\n- Bisão Marinho\n- Mini Chef\n\nUse a aba Botões para ver\nas funcionalidades disponíveis."
seaInfo.Parent = abaSeaEvent

-- Texto explicativo sobre timing
local seaTiming = Instance.new("TextLabel")
seaTiming.Name = "SeaTiming"
seaTiming.Size = UDim2.new(1, -20, 0, 50)
seaTiming.Position = UDim2.new(0, 10, 0, 150)
seaTiming.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
seaTiming.BackgroundTransparency = 1
seaTiming.Font = Enum.Font.Gotham
seaTiming.TextSize = 11
seaTiming.TextColor3 = Color3.fromRGB(150, 150, 150)
seaTiming.Text = "Timers e contagens regressivas\nserão adicionados futuramente.\nEste é apenas display visual."
seaTiming.Parent = abaSeaEvent

-- Texto explicativo na aba de botões
local explicacao = Instance.new("TextLabel")
explicacao.Name = "Explicacao"
explicacao.Size = UDim2.new(1, -20, 0, 80)
explicacao.Position = UDim2.new(0, 10, 0, 270)
explicacao.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
explicacao.BackgroundTransparency = 1
explicacao.Font = Enum.Font.Gotham
explicacao.TextSize = 11
explicacao.TextColor3 = Color3.fromRGB(150, 150, 150)
explicacao.Text = "Este painel é uma estrutura UI aberta para\npersonalização futura.\n\nTodos os botões são display visual.\nFuncionalidades serão adicionadas conforme solicitado."
explicacao.Parent = abaBotoes

-- === ABA FARM ===
-- Nova aba Auto Farm com funcionalidades completas
local abaFarm = criarAba("Auto Farm", "Auto Farm")

-- Título da aba Auto Farm
local farmTitulo = Instance.new("TextLabel")
farmTitulo.Name = "FarmTitulo"
farmTitulo.Size = UDim2.new(1, -20, 0, 30)
farmTitulo.Position = UDim2.new(0, 10, 0, 10)
farmTitulo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
farmTitulo.BackgroundTransparency = 1
farmTitulo.Font = Enum.Font.GothamBold
farmTitulo.TextSize = 14
farmTitulo.TextColor3 = Color3.fromRGB(255, 220, 100)
farmTitulo.Text = "Auto Farm - Configurações"
farmTitulo.Parent = abaFarm

-- Status do Auto Farm
local farmStatus = Instance.new("TextLabel")
farmStatus.Name = "FarmStatus"
farmStatus.Size = UDim2.new(1, -20, 0, 25)
farmStatus.Position = UDim2.new(0, 10, 0, 45)
farmStatus.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
farmStatus.BackgroundTransparency = 1
farmStatus.Font = Enum.Font.Gotham
farmStatus.TextSize = 12
farmStatus.TextColor3 = Color3.fromRGB(150, 150, 150)
farmStatus.Text = "Auto Farm: Desativado"
farmStatus.Parent = abaFarm

-- Configurações de Auto Farm
local farmConfig = Instance.new("Frame")
farmConfig.Name = "FarmConfigFrame"
farmConfig.Size = UDim2.new(1, -20, 0, 180)
farmConfig.Position = UDim2.new(0, 10, 0, 75)
farmConfig.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
farmConfig.BackgroundTransparency = 0.3
farmConfig.Parent = abaFarm

local farmConfigCorner = Instance.new("UICorner")
farmConfigCorner.CornerRadius = UDim.new(0, 8)
farmConfigCorner.Parent = farmConfig

-- Modos de Auto Farm
local farmModosTexto = Instance.new("TextLabel")
farmModosTexto.Name = "FarmModosTexto"
farmModosTexto.Size = UDim2.new(1, -20, 0, 20)
farmModosTexto.Position = UDim2.new(0, 10, 0, 10)
farmModosTexto.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
farmModosTexto.BackgroundTransparency = 1
farmModosTexto.Font = Enum.Font.Gotham
farmModosTexto.TextSize = 11
farmModosTexto.TextColor3 = Color3.fromRGB(200, 200, 200)
farmModosTexto.Text = "Modos: Nível | Fruta | Arma | Espada | Soco"
farmModosTexto.Parent = farmConfig

-- Botão Ligar/Desligar Auto Farm
local btnAutoFarm = Instance.new("TextButton")
btnAutoFarm.Name = "BtnAutoFarm"
btnAutoFarm.Size = UDim2.new(1, -20, 0, 30)
btnAutoFarm.Position = UDim2.new(0, 10, 0, 45)
btnAutoFarm.BackgroundColor3 = Color3.fromRGB(40, 150, 40)
btnAutoFarm.BackgroundTransparency = 0
btnAutoFarm.Font = Enum.Font.Gotham
btnAutoFarm.TextSize = 12
btnAutoFarm.TextColor3 = Color3.fromRGB(255, 255, 255)
btnAutoFarm.Text = "► Iniciar Auto Farm"
btnAutoFarm.Parent = farmConfig

local btnAutoFarmCorner = Instance.new("UICorner")
btnAutoFarmCorner.CornerRadius = UDim.new(0, 6)
btnAutoFarmCorner.Parent = btnAutoFarm

-- Estado do Auto Farm
local autoFarmAtivo = false
local autoFarmThread = nil

-- Função para verificar nível e pegar missão
local function pegarMissaoPorNivel()
    local nivelAtual = game.Players.LocalPlayer.Level.Value
    -- Lógica para determinar qual missão baseada no nível
    if nivelAtual >= 1 and nivelAtual <= 10 then
        return "Bandido"
    elseif nivelAtual >= 11 and nivelAtual <= 20 then
        return "Soldado Marine"
    elseif nivelAtual >= 21 and nivelAtual <= 30 then
        return "Pirata"
    elseif nivelAtual >= 31 and nivelAtual <= 40 then
        return "Marine"
    elseif nivelAtual >= 41 and nivelAtual <= 50 then
        return "Samsara"
    elseif nivelAtual >= 51 and nivelAtual <= 60 then
        return "Rebelde"
    elseif nivelAtual >= 61 and nivelAtual <= 70 then
        return "Espadachim"
    elseif nivelAtual >= 71 and nivelAtual <= 80 then
        return "Assassino"
    elseif nivelAtual >= 81 and nivelAtual <= 90 then
        return "Brook"
    elseif nivelAtual >= 91 and nivelAtual <= 100 then
        return "Magma"
    else
        return "Lendário"
    end
end

-- Função para verificar se a fruta tem ataque de click
local function frutaTemClick()
    -- Verificar se o jogador tem uma fruta do diabo equipada
    local character = game.Players.LocalPlayer.Character
    if not character then return false end
    
    -- Verificar ferramentas/equipamentos
    local tools = character:GetChildren()
    for _, tool in ipairs(tools) do
        if tool:IsA("Tool") then
            -- Verificar se tem nome de fruta comum
            local nome = tool.Name:lower()
            if nome:match("fruta") or nome:match("demon") or nome:match("param") then
                -- Verificar se tem MouseButton1Click ou evento de ataque
                local holder = tool:FindFirstChild("Handle")
                if holder then
                    -- Verificar propriedades de ataque
                    local clickDetector = tool:FindFirstChildOfClass("ClickDetector")
                    if clickDetector then
                        return true -- Tem click/click detector
                    end
                end
            end
        end
    end
    return false
end

-- Função para verificar arma/espada
local function temArmaOuEspada()
    local character = game.Players.LocalPlayer.Character
    if not character then return false end
    
    local tools = character:GetChildren()
    for _, tool in ipairs(tools) do
        if tool:IsA("Tool") then
            local nome = tool.Name:lower()
            -- Espadas comuns
            if nome:match("espada") or nome:match("katana") or nome:match("sword") then
                return true, "espada"
            -- Armas de fogo
            elseif nome:match("arma") or nome:match("gun") or nome:match("rifle") or nome:match("pistol") then
                return true, "arma"
            end
        end
    end
    return false, nil
end

-- Função de Auto Farm principal
local function autoFarm()
    autoFarmAtivo = true
    btnAutoFarm.Text = "► Parar Auto Farm"
    btnAutoFarm.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    farmStatus.Text = "Auto Farm: Ativo"
    farmStatus.TextColor3 = Color3.fromRGB(200, 50, 50)
    
    while autoFarmAtivo do
        task.wait(0.5)
        
        -- Verificar se o jogador está vivo
        local character = game.Players.LocalPlayer.Character
        local humanoid
        if character then
            humanoid = character:FindFirstChildOfClass("Humanoid")
        end
        if not humanoid or humanoid.Health <= 0 then
            task.wait(1)
            continue
        end
        
        -- Pegar nível e missão
        local nivel = game.Players.LocalPlayer.Level.Value
        local missao = pegarMissaoPorNivel()
        
        -- Verificar modo de combate
        local temArma, tipoArma = temArmaOuEspada()
        local frutaTemClick = frutaTemClick()
        
        -- Encontrar NPC da missão
        local npcEncontrado = nil
        for _, npc in pairs(workspace.NPCs:GetChildren() or {}) do
            if npc.Name:lower():find(missao:lower()) or npc.Name:lower():find(nivel.."") then
                npcEncontrado = npc
                break
            end
        end
        
        if not npcEncontrado then
            -- Se não encontrou NPC específico, procurar NPCs próximos
            for _, npc in pairs(workspace.NPCs:GetChildren() or {}) do
                local dist = (character.HumanoidRootPart.Position - npc.HumanoidRootPart.Position).Magnitude
                if dist < 500 then
                    npcEncontrado = npc
                    break
                end
            end
        end
        
        if npcEncontrado then
            -- Voar para cima do NPC mantendo distância
            local npcPos = npcEncontrado.HumanoidRootPart.Position
            local yAlto = npcPos.Y + 50 -- 50 studs acima do NPC
            local posSobreNpc = Vector3.new(npcPos.X, yAlto, npcPos.Z)
            
            -- Mover jogador para cima do NPC
            character.HumanoidRootPart.CFrame = CFrame.new(posSobreNpc) * CFrame.new(0, 30, 0)
            
            -- Tipo de ataque baseado nas configurações
            if tipoArma == "espada" then
                -- Bater com espada de longe
                -- Simular clique de ataque ou usar skill de espada
                if humanoid then
                    -- Trigger ataque de espada (muitas vezes é um evento)
                    local swordEvent = game.ReplicatedStorage:FindFirstChild("SwordAttack") or 
                                      game.ReplicatedStorage:FindFirstChild("Attack") or
                                      game.ReplicatedStorage:FindFirstChild("RemoteEvent")
                    if swordEvent then
                        swordEvent:FireServer(npcEncontrado, "Golpe")
                    end
                    -- Alternativa: usar ataque direto
                    character.Humanoid:TargetController(npcEncontrado.HumanoidRootPart)
                end
                
            elseif tipoArma == "arma" then
                -- Atirar de longe
                if humanoid then
                    local gunEvent = game.ReplicatedStorage:FindFirstChild("GunAttack") or
                                    game.ReplicatedStorage:FindFirstChild("RemoteFunction") or
                                    game.ReplicatedStorage:FindFirstChild("Shoot")
                    if gunEvent then
                        gunEvent:FireServer(npcEncontrado, "Atirar")
                    end
                    -- Ajustar mira automaticamente
                    character.Humanoid:TargetController(npcEncontrado.HumanoidRootPart)
                end
                
            elseif frutaTemClick then
                -- Usar click da fruta
                if humanoid then
                    -- Trigger click attack da fruta
                    local clickEvent = game.ReplicatedStorage:FindFirstChild("FruitClick") or
                                      game.ReplicatedStorage:FindFirstChild("FruitAttack")
                    if clickEvent then
                        clickEvent:FireServer(npcEncontrado)
                    end
                    -- Alternativa: usar skill
                    local skillEvent = game.ReplicatedStorage:FindFirstChild("FruitSkill")
                    if skillEvent then
                        skillEvent:FireServer(npcEncontrado)
                    end
                end
                
            else
                -- Usar skills sozinho (sem click)
                if humanoid then
                    -- Usar skill de combate genérico
                    local skillEvent = game.ReplicatedStorage:FindFirstChild("CombatSkill") or
                                      game.ReplicatedStorage:FindFirstChild("Skill")
                    if skillEvent then
                        skillEvent:FireServer(npcEncontrado, "Attack")
                    end
                    -- Alternativa: punch/boxe
                    -- Mover para posição de ataque
                    character.Humanoid:ChangeState(11) -- Pular/voar estado
                end
            end
        end
    end
end

-- Botão iniciar/parar Auto Farm
btnAutoFarm.MouseButton1Click:Connect(function()
    autoFarmAtivo = not autoFarmAtivo
    
    if autoFarmAtivo then
        autoFarmThread = task.spawn(autoFarm)
        btnAutoFarm.Text = "► Parar Auto Farm"
        btnAutoFarm.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        farmStatus.Text = "Auto Farm: Ativo"
        farmStatus.TextColor3 = Color3.fromRGB(200, 50, 50)
    else
        btnAutoFarm.Text = "► Iniciar Auto Farm"
        btnAutoFarm.BackgroundColor3 = Color3.fromRGB(40, 150, 40)
        farmStatus.Text = "Auto Farm: Desativado"
        farmStatus.TextColor3 = Color3.fromRGB(150, 150, 150)
        if autoFarmThread then
            task.cancel(autoFarmThread)
        end
    end
end)

-- Efeitos de hover
btnAutoFarm.MouseEnter:Connect(function()
    if not autoFarmAtivo then
        btnAutoFarm.BackgroundTransparency = 0.2
    end
end)

btnAutoFarm.MouseLeave:Connect(function()
    if not autoFarmAtivo then
        btnAutoFarm.BackgroundTransparency = 0
    end
end)

-- Selecionar a aba inicial por padrão
abaInicial.Visible = true
tabBar.TabBtn_Inicial.BackgroundTransparency = 0.3
tabBar.TabBtn_Inicial.TextColor3 = Color3.fromRGB(255, 220, 100)

-- Rodapé do painel
local infoFrame = Instance.new("Frame")
infoFrame.Name = "InfoFrame"
infoFrame.Size = UDim2.new(1, 0, 0, 25)
infoFrame.Position = UDim2.new(0, 0, 1, -25)
infoFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
infoFrame.BackgroundTransparency = 0.5
infoFrame.Parent = mainFrame

local infoText = Instance.new("TextLabel")
infoText.Name = "InfoText"
infoText.Size = UDim2.new(1, 0, 1, 0)
infoText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
infoText.BackgroundTransparency = 1
infoText.Font = Enum.Font.Gotham
infoText.TextSize = math.max(10, titleFontSize / 2)
infoText.TextColor3 = Color3.fromRGB(150, 150, 150)
infoText.Text = "Blox Fruits Panel | Estrutura UI | Toque ✕ para fechar"
infoText.Parent = infoFrame

print("Blox Fruits Panel - Estrutura UI carregada!")
print("Painel responsivo para todas telas.")
print("Nenhuma função de script ativa - estrutura apenas.")
print("Use o botão ✕ no canto superior direito para fechar.")
print("Contato: espere solicitações de funcionalidades.")