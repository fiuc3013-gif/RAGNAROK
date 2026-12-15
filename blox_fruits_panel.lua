--[[
  TESTE MÍNIMO - Verificar se script carrega
  Se aparecer esta mensagem, o script roda!
]]

-- Versão
local versaoAtual = "1.0"
local versaoUltima = "1.1"

-- Criar ScreenGui (versão mais segura)
local gui = Instance.new("ScreenGui")
gui.Name = "TestScript"
gui.Parent = game.CoreGui

-- Label de teste
local label = Instance.new("TextLabel")
label.Size = UDim2.new(0, 200, 0, 50)
label.Position = UDim2.new(0.5, -100, 0.5, -25)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.TextSize = 18
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.Text = "TESTE: Script carregou!"
label.Parent = gui

print("=== SCRIPT EXECUTADO COM SUCESSO ===")
print("Versao: " .. versaoAtual)
print("Se voce viu 'TESTE: Script carregou!' acima, o script funciona!")
print("Se nao apareceu nada, o executor bloqueou a GUI.")