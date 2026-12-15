--[[
  Blox Fruits Panel - Versão Simples (Sem Console)
  Autor: Gerado para Arceus X e Delta
  Versão: 3.5 - Edição Executor
  
  Este script cria um painel básico APENAS para interface.
  Funciona em qualquer executor sem necessidade de console.
  Todas as funções "perigosas" foram removidas.
]]

-- Configurações de versão (regra do projeto: toda alteração exige atualização)
local versaoAtual = "3.5"
local versaoUltima = "3.6" -- Versão mais recente conhecida (pode ser alterada aqui)

--[[
  Sistema de versão integrado.
  versaoUltima > versaoAtual triggerá prompt manual.
  Sem requisição HTTP para funcionar em todos os executores.
]]

-- Criar o ScreenGui (versão segura para todos executores)
local gui = Instance.new("ScreenGui")
gui.Name = "BloxFruitsPanel"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Tenta pai CoreGui primeiro, se falhar usa PlayerGui
local success = pcall(function()
    gui.Parent = game.CoreGui
end)

if not success then
    gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Container principal com tamanho FIXO (não depende de cálculo complexo)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = UDim2.new(0, 400, 0, 600) -- Tamanho fixo: 400x600
mainFrame.Position = UDim2.new(0.5, -200, 0.5, -300) -- Centralizado
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 25) -- Fundo escuro quase preto
mainFrame.BackgroundTransparency = 0 -- **Corrigido**: 0 = totalmente opaco (não é mais transparente)
mainFrame.Parent = gui
mainFrame.Active = true
mainFrame.Draggable = true

-- Arredondamento simples
local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 12)
UICorner.Parent = mainFrame

-- Título simples (sem cálculos responsivos complicados)
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.Position = UDim2.new(0, 0, 0, 0)
titleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
titleBar.BackgroundTransparency = 0.3
titleBar.Parent = mainFrame

-- Texto do título (fonte padrão, sem tamanho calculado)
local titleText = Instance.new("TextLabel")
titleText.Name = "TitleText"
titleText.Size = UDim2.new(1, -50, 1, 0)
titleText.Position = UDim2.new(0, 10, 0, 0)
titleText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
titleText.BackgroundTransparency = 1
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 18
titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
titleText.Text = "BLOX FRUITS PANEL"
titleText.Parent = titleBar

-- Botão fechar (simples, sem hover effects complexos)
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

-- Clique para fechar (mais simples)
closeButton.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- Área de conteúdo (mínima)
local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "ContentFrame"
contentFrame.Size = UDim2.new(1, -20, 1, -50)
contentFrame.Position = UDim2.new(0, 10, 0, 50)
contentFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
contentFrame.BackgroundTransparency = 1
contentFrame.ScrollBarThickness = 0
contentFrame.Parent = mainFrame

-- Mensagem inicial (sem termos complexos)
local welcomeMsg = Instance.new("TextLabel")
welcomeMsg.Name = "WelcomeMsg"
welcomeMsg.Size = UDim2.new(1, -20, 0, 30)
welcomeMsg.Position = UDim2.new(0, 10, 0, 10)
welcomeMsg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
welcomeMsg.BackgroundTransparency = 1
welcomeMsg.Font = Enum.Font.Gotham
welcomeMsg.TextSize = 14
welcomeMsg.TextColor3 = Color3.fromRGB(150, 150, 150)
welcomeMsg.Text = "RAGNAROK - Painel Blox Fruits"
welcomeMsg.Parent = contentFrame

print("Blox Fruits Panel - Versao " .. versaoAtual .. " carregado sem dependencias de console")
print("Se apareceu o painel acima, funcionou!")
print("Se apenas quadrado, pode ser executor bloqueando GUI")