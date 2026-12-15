-- Script Lua simples: Olá Mundo com nome personalizado
-- Autor: gerado por IA
-- Descrição: Sauda o usuário com uma mensagem personalizada

-- Função para saudar o usuário
function saudar(nome)
    print("=== Olá, " .. nome .. "! ===")
    print("Bem-vindo ao mundo do Lua!")
    print("=== Fim da saudação ===")
end

-- Verifica se foi passado um argumento
if #arg > 0 then
    saudar(arg[1])
else
    saudar("Visitante")
end

-- Exemplo de uso de tabelas e loops
local numeros = {10, 20, 30, 40, 50}
print("\nNúmeros da tabela:")
for _, num in ipairs(numeros) do
    print(" - " .. num)
end

-- Calcula a soma
local soma = 0
for _, num in ipairs(numeros) do
    soma = soma + num
end
print("Soma dos números: " .. soma)

-- Exemplo de operação matemática
local resultado = 7 * 8
print("7 × 8 = " .. resultado)