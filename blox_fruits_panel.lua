--[[
  Blox Fruits Panel - Versão de Debug
  Para testar no Arceus X e descobrir erros
]]

-- Proteção principal
local success, err = pcall(function()
--[[
  Blox Fruits Panel - Estrutura UI Apenas
  Autor: Gerado para comunidade Blox Fruits
  Versão: 3.3 - Debug Edition
  
  Este script cria um painel bonito e responsivo APENAS para interface.
  Nenhum dos botões tem função executada - apenas estrutura visual.
  As funcionalidades serão adicionadas conforme solicitado.
]]

--[[
  Blox Fruits Panel - Sistema de Atualização Interno
  Versão integrada ao script - sem necessidade de arquivos externos
]]

-- Configurações de versão (internas - sem versao.txt externo)
local versaoAtual = "3.3"
local versaoUltima = "3.4" -- Versão mais recente conhecida (pode ser alterada aqui)

local repoOwner = "SeuUsuario" -- Altere para seu usuário GitHub (opcional, apenas para exibir)
local repoNome = "SeuRepositorio" -- Altere para seu repositório (opcional, apenas para exibir)

--[[
  Sistema de versão integrado.
  versaoUltima > versaoAtual triggerá prompt manual.
  Sem requisição HTTP para funcionar em todos os executores.
]]

-- Proteção: garantir que estamos no jogo
if not game then
    error("Não estamos no ambiente Roblox")
end

-- Criar o ScreenGui com proteção
local gui
success, err = pcall(function()
    gui = Instance.new("ScreenGui")
    gui.Name = "BloxFruitsPanel"
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = game.CoreGui
end)

if not success then
    warn("Falha ao criar ScreenGui: " .. tostring(err))
    -- Tentar criar ScreenGui pai de game.Players.LocalPlayer.PlayerGui em vez disso
    success, err = pcall(function()
        gui = Instance.new("ScreenGui")
        gui.Name = "BloxFruitsPanel"
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
    end)
    if not success then
        error("Não foi possível criar GUI: " .. tostring(err))
    end
end

-- Container principal do painel
local mainFrame
success, err = pcall(function()
    mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainPanel"
    mainFrame.Size = UDim2.new(0, 350, 0, 500) -- Tamanho fixo para teste
    mainFrame.Position = UDim2.new(0.5, -175, 0.5, -250)
    mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.Parent = gui
    mainFrame.Active = true
    mainFrame.Draggable = true
end)

if not success then
    error("Falha ao criar mainFrame: " .. tostring(err))
end

-- Arredondamento
local UICorner
success, err = pcall(function()
    UICorner = Instance.new("UICorner")
    UICorner.CornerRadius = UDim.new(0, 12)
    UICorner.Parent = mainFrame
end)

if not success then
    warn("Falha ao criar UICorner: " .. tostring(err))
end

-- Título do painel
local titleBar
success, err = pcall(function()
    titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 35)
    titleBar.Position = UDim2.new(0, 0, 0, 0)
    titleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
    titleBar.BackgroundTransparency = 0.3
    titleBar.Parent = mainFrame
end)

if not success then
    error("Falha ao criar titleBar: " .. tostring(err))
end

-- Botão fechar
local closeButton
success, err = pcall(function()
    closeButton = Instance.new("TextButton")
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
end)

if not success then
    error("Falha ao criar closeButton: " .. tostring(err))
end

-- Efeito hover no botão fechar
success, err = pcall(function()
    closeButton.MouseEnter:Connect(function()
        closeButton.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
    end)
end)

if not success then
    warn("Falha ao conectar MouseEnter: " .. tostring(err))
end

success, err = pcall(function()
    closeButton.MouseLeave:Connect(function()
        closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    end)
end)

if not success then
    warn("Falha ao conectar MouseLeave: " .. tostring(err))
end

closeButton.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- Área de conteúdo (scrollável)
local contentFrame
success, err = pcall(function()
    contentFrame = Instance.new("ScrollingFrame")
    contentFrame.Name = "ContentFrame"
    contentFrame.Size = UDim2.new(1, -20, 1, -40)
    contentFrame.Position = UDim2.new(0, 10, 0, 40)
    contentFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    contentFrame.BackgroundTransparency = 1
    contentFrame.ScrollBarThickness = 4
    contentFrame.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 150)
    contentFrame.Parent = mainFrame
end)

if not success then
    error("Falha ao criar contentFrame: " .. tostring(err))
end

print("Blox Fruits Panel - Debug Version Carregado!")
print("Se você está vendo este texto no console, o script está funcionando.")
print("Se apenas um quadrado aparece, há um erro após esta linha.")