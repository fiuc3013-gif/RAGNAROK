#!/data/data/com.termux/files/usr/bin/bash
# ajustar-luau-client.sh  —  v2 (11 skills + AGENTS.md + luau-lint)
# Skills para opencode (DeepSeek, Kimi, Qwen, etc.) escreverem Luau client-side/standalone
# com o mínimo de erros. Idempotente: pode rodar de novo para atualizar.

set -e

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/opencode}"
SKILLS_DIR="$CONFIG_DIR/skills"
BIN_DIR="${PREFIX:-$HOME/.local}/bin"

mkdir -p "$SKILLS_DIR" "$BIN_DIR"

echo "Removendo skills de servidor/obsoletas..."
rm -rf "$SKILLS_DIR/luau-data-persistence"

for s in luau-research-first luau-strict-architecture luau-ui-reactive \
         luau-performance-memory luau-math-physics luau-debugging-profiling \
         luau-plan-executor luau-safe-edit luau-executor-compat \
         luau-async-state luau-review-checklist; do
  mkdir -p "$SKILLS_DIR/$s"
done

# =====================================================================
# 1. PESQUISA + VERDADE DE API
# =====================================================================
cat << 'EOF_SK1' > "$SKILLS_DIR/luau-research-first/SKILL.md"
---
name: luau-research-first
description: Use ANTES de escrever ou alterar qualquer código Luau. Verifica se as APIs do Roblox existem e são acessíveis no cliente, evita APIs inventadas ou depreciadas, e pesquisa bibliotecas single-file confiáveis. Use sempre que for chamar um serviço, classe, propriedade ou método que você não tem 100% de certeza.
---

# /luau-research-first — Pesquisa e Verdade de API

Objetivo: **zero API inventada**. O erro nº 1 de IA em Luau é chamar método/propriedade que não existe.

## 1. Ordem de confiança (maior → menor)
1. O código que JÁ existe no arquivo/projeto (estilo, nomes, padrões, `shared.*`/`_G.*` em uso).
2. Documentação oficial: `https://create.roblox.com/docs/reference/engine` (classes/enums) e `https://luau.org` (linguagem).
3. Fonte pública com histórico (repositório conhecido). Nunca "lembrança" vaga.

## 2. Protocolo antes de usar uma API
Para cada classe/método/propriedade/enum que você NÃO usou com certeza neste projeto:
- [ ] Existe com esse nome exato (maiúsculas/minúsculas)? (`Humanoid.WalkSpeed`, não `walkspeed`)
- [ ] Está acessível no **cliente** (LocalScript)? `DataStoreService`, `ServerScriptService`, `ServerStorage`, `MarketplaceService:PerformPurchase` de servidor → NÃO existem/NÃO funcionam no cliente.
- [ ] Não está depreciada? (tabela abaixo)
- [ ] O tipo de retorno pode ser `nil`? (`FindFirstChild`, `Raycast`, `Character`)
Se não conseguir confirmar (sem internet): diga "**não verificado**" no resumo final, use `pcall` + fallback, e NÃO afirme que funciona.

## 3. Depreciado → moderno
| Evite | Use |
|---|---|
| `wait()`, `spawn()`, `delay()` | `task.wait()`, `task.spawn()`, `task.delay()` |
| `tick()` | `os.clock()` (intervalos) / `os.time()` (relógio) |
| `:connect()` `:destroy()` (minúsculo) | `:Connect()` `:Destroy()` |
| `game.Players` / `game.Workspace` | `game:GetService("Players")` / `workspace` |
| `Instance.new("X", parent)` | `local x = Instance.new("X")` → propriedades → `x.Parent = parent` por último |
| `workspace:FindPartOnRay*` | `workspace:Raycast(origin, direction, params)` |
| `BodyVelocity/BodyGyro/BodyPosition` | `LinearVelocity/AlignOrientation/AlignPosition` (legado ainda roda; só mantenha se o código existente já usa) |
| `Humanoid.Torso`, `:LoadAnimation` no Humanoid | `HumanoidRootPart`; `Animator:LoadAnimation` |
| `pairs()/ipairs()` | `for k, v in tabela do` (iteração generalizada) |

## 4. Bibliotecas single-file
Critérios para aceitar: arquivo único, sem dependências, licença permissiva, versão fixada (commit/tag — nunca "main" sem avisar), sem ofuscação.
- Carregue com `pcall` + validação: `local ok, src = pcall(game.HttpGet, game, url)`; confirme `ok and type(src)=="string" and #src>0`; `loadstring` pode retornar `nil, erro`.
- **Mostre ao usuário a URL de qualquer código remoto** que você adicionar. Nunca carregue código remoto escondido.
- Se uma função de 20 linhas resolve, escreva você mesmo em vez de importar biblioteca.

## 5. Saída
Registre (em 3–6 linhas) o que foi verificado e o que ficou "não verificado".
EOF_SK1

# =====================================================================
# 2. ARQUITETURA + TIPAGEM
# =====================================================================
cat << 'EOF_SK2' > "$SKILLS_DIR/luau-strict-architecture/SKILL.md"
---
name: luau-strict-architecture
description: Regras para estruturar e escrever Luau client-side limpo - tipagem, sintaxe moderna, organização em seções, limites do compilador (200 locals, registradores), guard clauses e módulos em arquivo único. Use ao criar código novo ou refatorar.
---

# /luau-strict-architecture — Estrutura e Tipagem

## 1. Cabeçalho e modo de tipagem
- Módulos/utilitários puros: `--!strict`.
- Script de executor que usa globals do executor (`getgenv`, `gethui`, `writefile`…): use `--!nonstrict` OU acesse esses globals por helper (ver `luau-executor-compat`). `--!strict` com global desconhecido gera "Unknown global" no analisador.
- Importante: no executor o modo é só um comentário (nada é checado em runtime). A tipagem serve para `luau-analyze` e para te forçar a ser preciso.

## 2. Esqueleto padrão (nesta ordem)
```lua
--!nonstrict
-- 1. SERVIÇOS
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- 2. CONFIG (imutável) e STATE (mutável) — nada de números mágicos soltos
local Config = { TickRate = 0.1, WindowSize = Vector2.new(580, 330) }
local State = { running = false, target = nil :: Model? }

-- 3. LIMPEZA (Cleaner) — ver luau-performance-memory
-- 4. UTILITÁRIOS (getCharacter, waitChild, log…)
-- 5. LÓGICA (funções por recurso)
-- 6. INTERFACE
-- 7. CONEXÕES + INICIALIZAÇÃO (por último) + Shutdown
```

## 3. Tipos úteis
```lua
export type Feature = { name: string, enabled: boolean, start: () -> (), stop: () -> () }
local function find(list: { Feature }, name: string): Feature?
	for _, f in list do
		if f.name == name then return f end
	end
	return nil
end
```
- Opcional: `T?`. Cast: `x :: Frame`. Verificação de tipo Roblox: `typeof(x) == "Instance"` / `x:IsA("Frame")`. `type()` só para tipos Lua básicos.
- Não use `any` para fugir de erro; use só em fronteiras (globals de executor, JSON).

## 4. Sintaxe Luau CORRETA (não confunda com outras linguagens)
- Diferente: `~=` (nunca `!=`), `not`, `and`/`or`. Sem `++`/`--`; use `x += 1`.
- `continue` EXISTE em Luau. `goto` NÃO existe.
- Índices começam em **1**. `#t` só é confiável em arrays sem buracos.
- `if` como expressão: `local v = if cond then a else b`.
- Interpolação: `` `Olá {name}` `` (crase) — ou `string.format`.
- Comentário de bloco `--[[ ... ]]`; strings longas `[==[ ... ]==]`.

## 5. Limites do compilador (scripts grandes)
- **Máx. 200 variáveis `local` por função/escopo** (o arquivo inteiro é uma função). Passou disso → erro "too many local variables".
  Soluções: agrupar em tabelas (`local UI = {}`; `UI.window = ...`), usar `do ... end` para escopo de cada recurso, `local function` só quando necessário.
- Funções/tabelas gigantes podem estourar registradores ("out of registers"): quebre em funções menores; não declare tabelas literais com centenas de entradas aninhadas num único construtor.
- Funções mutuamente recursivas: declare antes `local a, b` e atribua depois (`a = function…`).

## 6. Estilo
- Guard clauses (retorne cedo) em vez de `if` aninhado em 5 níveis.
- Nomes: `camelCase` funções/variáveis, `PascalCase` tipos/serviços, `UPPER_SNAKE` constantes.
- Uma função = uma responsabilidade; ≤ 60 linhas quando possível.
- Evite globais: nada de variável sem `local` (o lint acusa). Para estado compartilhado entre módulos use UMA tabela (`shared.Hub`/`getgenv().Hub`).
- Mantenha o idioma dos comentários/textos do arquivo existente (se o projeto é em português, escreva em português).
EOF_SK2

# =====================================================================
# 3. UI
# =====================================================================
cat << 'EOF_SK3' > "$SKILLS_DIR/luau-ui-reactive/SKILL.md"
---
name: luau-ui-reactive
description: Constrói interfaces (ScreenGui) 100% por código em Luau para Mobile e PC - parenting seguro, janela arrastável com toque, paleta centralizada/temas, toggles animados, listas com rolagem, busca, estado reativo e limpeza. Use ao criar ou alterar qualquer menu/UI.
---

# /luau-ui-reactive — UI por código (Mobile + PC)

## 1. Parenting seguro (com fallback)
```lua
local function createGui(name: string): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 100
	local parent: Instance? = nil
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok then parent = h end
	end
	if not parent then
		local ok, core = pcall(function() return game:GetService("CoreGui") end)
		if ok then parent = core end
	end
	gui.Parent = parent or Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	return gui
end
```
(Escrever em `gui.Parent` DENTRO de `pcall` se o ambiente puder negar acesso ao CoreGui.)

## 2. Paleta única (nada de `Color3` solto espalhado)
```lua
local Theme = {
	bg = Color3.fromRGB(12, 10, 8), panel = Color3.fromRGB(22, 18, 12),
	card = Color3.fromRGB(34, 27, 15), accent = Color3.fromRGB(245, 184, 50),
	text = Color3.fromRGB(255, 255, 255), sub = Color3.fromRGB(205, 195, 175),
}
```
Se o projeto já tem sistema de temas, **reutilize as constantes dele** (ver `luau-safe-edit`: alguns sistemas recoloram por igualdade de cor — não crie cores "quase iguais" à paleta).

## 3. Componentes — crie funções reutilizáveis
Função `create(class, props, children)` evita 6 linhas por elemento e garante "Parent por último":
```lua
local function create(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do inst[k] = v end
	if parent then inst.Parent = parent end
	return inst
end
```
Padrões obrigatórios: `UICorner`, `UIStroke`, `UIPadding`; listas com `UIListLayout` + `ScrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y` (não calcule CanvasSize na mão); `TextTruncate = AtEnd` para nomes longos; `ClipsDescendants = true` em rolagens.

## 4. Mobile primeiro
- Alvo de toque ≥ 36–44 px de altura. Fontes ≥ 11–12.
- Janela maior que a tela? Use `UIScale` e ofereça "Zoom"; limite a janela com `workspace.CurrentCamera.ViewportSize`.
- Nunca dependa de hover. Nunca use `alert/prompt/confirm`; faça diálogo próprio.
- Debounce em botões que disparam ações caras (0.2–0.5 s).

## 5. Arrastar janela (mouse + toque) — versão correta
```lua
local function makeDraggable(handle: GuiObject, target: GuiObject, cleaner)
	local dragging, dragStart, startPos = false, Vector3.zero, target.Position
	cleaner:add(handle.InputBegan:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, target.Position
		end
	end))
	cleaner:add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			local d = input.Position - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	cleaner:add(UserInputService.InputEnded:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then dragging = false end
	end))
end
```
Se houver rolagem horizontal/vertical dentro da janela, arraste só pelo "handle" (cabeçalho), nunca pela janela toda.

## 6. Estado reativo (UI reflete estado, não o contrário)
```lua
local function createState<T>(initial: T)
	local value = initial
	local listeners: { (T) -> () } = {}
	return {
		get = function(): T return value end,
		set = function(v: T)
			if v == value then return end
			value = v
			for _, fn in listeners do task.spawn(fn, v) end
		end,
		subscribe = function(fn: (T) -> ()) table.insert(listeners, fn); fn(value) end,
	}
end
```
Toggle: o clique só chama `state.set(not state.get())`; a aparência (Tween do botão) e a lógica (iniciar/parar loop) se inscrevem em `subscribe`. Isso evita UI dessincronizada.

## 7. Toggle animado
`TweenService:Create(box, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { BackgroundColor3 = on and Theme.accent or Theme.card }):Play()` — guarde o Tween se precisar cancelar para evitar brigas entre tweens.

## 8. Busca/filtro
Use `string.find(string.lower(nome), string.lower(q), 1, true)` (4º argumento `true` = busca literal; sem isso, `(`, `%` e `.` quebram o padrão).

## 9. Fechar/Destruir
Botão de fechar chama `Hub.Shutdown()` (ver `luau-performance-memory`): desconecta tudo, cancela threads, destrói a ScreenGui. Minimizar ≠ destruir.
EOF_SK3

# =====================================================================
# 4. PERFORMANCE / MEMÓRIA
# =====================================================================
cat << 'EOF_SK4' > "$SKILLS_DIR/luau-performance-memory/SKILL.md"
---
name: luau-performance-memory
description: Evita vazamento de memória e lag em scripts Luau de longa duração - Cleaner/Maid para conexões, threads e instâncias, instância única com reexecução segura, loops por evento em vez de polling, cache de buscas e throttling. Use ao criar loops, conexões, RenderStepped/Heartbeat ou qualquer script que fique rodando.
---

# /luau-performance-memory — Performance e Limpeza

## 1. Cleaner (obrigatório em scripts longos)
```lua
local Cleaner = {}
Cleaner.__index = Cleaner
function Cleaner.new() return setmetatable({ _items = {} }, Cleaner) end
function Cleaner:add(item)
	table.insert(self._items, item)
	return item
end
function Cleaner:destroy()
	for _, item in self._items do
		local t = typeof(item)
		if t == "RBXScriptConnection" then item:Disconnect()
		elseif t == "Instance" then item:Destroy()
		elseif t == "thread" then pcall(task.cancel, item)
		elseif t == "function" then pcall(item) end
	end
	table.clear(self._items)
end
```
**Regra:** toda `:Connect(...)`, `task.spawn/delay` de longa vida e `Instance` criada pelo script entra no Cleaner: `cleaner:add(signal:Connect(fn))`.

## 2. Instância única (reexecutar o script não duplica nada)
```lua
local env = (typeof(getgenv) == "function" and getgenv()) or _G
if env.__MyHub and env.__MyHub.Shutdown then pcall(env.__MyHub.Shutdown) end
local Hub = { cleaner = Cleaner.new() }
function Hub.Shutdown() Hub.cleaner:destroy(); env.__MyHub = nil end
env.__MyHub = Hub
```

## 3. Evento > polling
- Em vez de checar a cada frame se algo apareceu: `container.ChildAdded:Connect`, `Humanoid.Died`, `Player.CharacterAdded`, `GetPropertyChangedSignal("X")`.
- Se precisar de polling: `task.wait(0.1–0.5)`, não por frame. `Heartbeat` só para o que realmente é por frame (movimento suave). Use o `dt` recebido.
- Não use `RenderStepped` fora de câmera/visual; ele bloqueia o frame.

## 4. Dentro de loops quentes — NÃO faça
- `workspace:GetDescendants()` / `GetChildren()` por frame → cacheie a lista e atualize por `ChildAdded/Removed`, ou a cada N segundos.
- `Instance.new`, criação de tabelas/closures por frame.
- Concatenação de string em laço → `table.insert` + `table.concat`.
- `FindFirstChild` repetido na mesma coisa → guarde em variável e revalide com `.Parent ~= nil`.

## 5. Cache com validade
```lua
local cache, cacheAt = nil, 0
local function getEnemies()
	if cache and os.clock() - cacheAt < 0.25 then return cache end
	cache, cacheAt = computeEnemies(), os.clock()
	return cache
end
```

## 6. Memória
- Tabelas que guardam instâncias: use chave fraca `setmetatable({}, { __mode = "k" })` ou limpe em `.Destroying`/`AncestryChanged`.
- Zere referências a objetos destruídos (`State.target = nil`).
- Limite listas de log (ex.: máx. 200 linhas; remova as antigas).
- `table.clear(t)` reaproveita; `table.create(n)` pré-aloca arrays.

## 7. Instâncias visuais
Crie → configure propriedades → defina `.Parent` por último (1 replicação/relayout em vez de N). Para muitos elementos iguais, crie um molde e use `:Clone()`.

## 8. Medição (sempre que otimizar, meça)
`local t = os.clock(); ...; print(("%.2f ms"):format((os.clock()-t)*1000))`
`debug.profilebegin("nome") ... debug.profileend()` e `game:GetService("Stats"):GetTotalMemoryUsageMb()`.
EOF_SK4

# =====================================================================
# 5. MATEMÁTICA / FÍSICA
# =====================================================================
cat << 'EOF_SK5' > "$SKILLS_DIR/luau-math-physics/SKILL.md"
---
name: luau-math-physics
description: Matemática 3D em Luau no cliente - CFrame, Vector3, interpolação independente de frame, Raycast e OverlapParams modernos, constraints (LinearVelocity/Align*), validação de NaN e movimentação suave sem jitter. Use ao mover personagem/partes, calcular distâncias, mirar ou detectar colisões.
---

# /luau-math-physics — Matemática 3D e Física

## 1. Vetores e CFrame
- Distância: `(a - b).Magnitude`. Comparação barata: `(a - b):Dot(a - b) < r*r` (sem raiz).
- **`.Unit` de vetor zero = NaN.** Sempre: `if v.Magnitude > 1e-4 then dir = v.Unit end`.
- Olhar para alvo: `CFrame.lookAt(origem, alvo)` (se origem == alvo → CFrame inválido; cheque antes).
- Mover modelos: `model:PivotTo(cf)` / `model:GetPivot()`; peças: `part.CFrame`.
- Direção horizontal: `Vector3.new(d.X, 0, d.Z)`.
- Detecte NaN: `x ~= x`. Se alguma coordenada for NaN/inf, **não** aplique no CFrame (corrompe a peça).

## 2. Interpolação independente de FPS
```lua
-- suavização exponencial: mesma sensação em 30 ou 144 FPS
local alpha = 1 - math.exp(-speed * dt)         -- speed ~ 8..20
current = current:Lerp(target, alpha)
```
Não use `Lerp(target, 0.1)` fixo por frame. Para aproximação com velocidade máxima: `math.min(dist, maxSpeed * dt)`.

## 3. Raycast (sempre com params e checagem de nil)
```lua
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { character }
local result = workspace:Raycast(origin, direction, params)  -- direction = vetor COM comprimento
if result then local hit, pos, normal = result.Instance, result.Position, result.Normal end
```
- `direction` é deslocamento (não unitário): `dir.Unit * alcance`.
- Reaproveite o `RaycastParams` (crie uma vez, atualize o filtro quando mudar).
- Áreas: `workspace:GetPartBoundsInRadius(pos, r, overlapParams)` / `GetPartBoundsInBox`.

## 4. Movimento
| Necessidade | Use |
|---|---|
| Andar como jogador | `Humanoid:Move(dir)` / `MoveTo` (com timeout de ~8 s) |
| Velocidade contínua | `LinearVelocity` (`Attachment0`, `MaxForce`, `VectorVelocity`, `RelativeTo`) |
| Chegar numa posição suave | `AlignPosition` + `Attachment`, ou `TweenService` em `CFrame` |
| Girar | `AlignOrientation` |
| Parar inércia | `part.AssemblyLinearVelocity = Vector3.zero` |
- Teletransporte repetido todo frame causa jitter/rubber-band; prefira velocidade ou Tween.
- Constraints precisam de `Attachment` no mesmo assembly; sempre defina `Parent` por último e destrua ao terminar (Cleaner).
- Se o projeto já usa `BodyVelocity`/`BodyGyro` e funciona, **não troque sem pedido** (ver `luau-safe-edit`).
- No cliente você só controla de forma confiável partes de que tem *network ownership* (o seu personagem); alterar partes de terceiros pode não replicar.

## 5. Tween de movimento
```lua
local tween = TweenService:Create(root, TweenInfo.new(dist / speed, Enum.EasingStyle.Linear), { CFrame = target })
tween:Play()
-- cancele em shutdown/troca de alvo: tween:Cancel()
```
Calcule a duração por distância/velocidade (nunca tempo fixo para distâncias variáveis).

## 6. Números
`math.clamp`, `math.floor(x + 0.5)` para arredondar, `%` para ciclos, `math.rad/deg` para ângulos, `Vector3.zero/one` (constantes, sem alocar).
EOF_SK5

# =====================================================================
# 6. DEBUG
# =====================================================================
cat << 'EOF_SK6' > "$SKILLS_DIR/luau-debugging-profiling/SKILL.md"
---
name: luau-debugging-profiling
description: Previne e diagnostica erros em Luau - nil, WaitForChild infinito, personagem inexistente, pcall silencioso, erros de compilação (too many locals, out of registers, sintaxe de outras linguagens) e erros de função de executor ausente. Use ao depurar uma mensagem de erro ou ao escrever código que lida com personagem/instâncias.
---

# /luau-debugging-profiling — Depuração

## 1. Helpers obrigatórios
```lua
local function waitChild(parent: Instance, name: string, timeout: number?): Instance?
	return parent:WaitForChild(name, timeout or 5)   -- SEMPRE com timeout; retorna nil se não vier
end

local function getCharacter(): (Model, Humanoid, BasePart)?
	local char = Players.LocalPlayer.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum and hum.Health > 0 and root and root:IsA("BasePart") then
		return char, hum, root
	end
	return nil
end
-- uso:
local char, hum, root = getCharacter()
if not char then return end
```
Em respawn: reconecte em `Player.CharacterAdded` e revalide referências antigas (`.Parent ~= nil`).

## 2. pcall sem engolir erro
```lua
local function safe(label: string, fn: (...any) -> ...any, ...: any)
	local ok, err = xpcall(fn, function(e) return debug.traceback(tostring(e), 2) end, ...)
	if not ok then warn(("[Hub] %s falhou:\n%s"):format(label, tostring(err))) end
	return ok, err
end
```
Erros dentro de `task.spawn` NÃO propagam para quem chamou — envolva o corpo em `safe`/`pcall` com log. `pcall` vazio (`pcall(function() ... end)` sem tratar) só é aceitável para operações opcionais e conhecidas (ex.: tentar `sethiddenproperty`).

## 3. Mensagens de erro → causa → correção
| Mensagem | Causa provável | Correção |
|---|---|---|
| `attempt to index nil with 'X'` | objeto não existe/ainda não carregou/foi destruído | guard clause + `FindFirstChild`/`WaitForChild(…, t)` |
| `attempt to call a nil value` | função de executor ausente, método com nome errado, `.` vs `:` | `typeof(fn)=="function"`; confira nome e `:` |
| `attempt to perform arithmetic on nil` | variável/propriedade nil | validar antes; valores padrão `x or 0` |
| `attempt to compare number with nil` | idem | idem |
| `Infinite yield possible on ...` | `WaitForChild` sem timeout | passar timeout |
| `Expected 'end' (to close 'function' ...)` | `end` faltando/sobrando | contar blocos; rodar `luau-lint` |
| `Expected identifier / Unexpected '!='` | sintaxe de outra linguagem | `~=`, `x += 1`, sem `++` |
| `too many local variables (limit is 200)` | >200 `local` num escopo | agrupar em tabelas / `do…end` |
| `out of registers` / `function or expression needs too many registers` | função/tabela literal enorme | dividir |
| `Script timeout: exhausted allowed execution time` | loop sem yield | `task.wait()` no laço |
| `Argument N missing or nil` | parâmetro faltando em API | consultar assinatura oficial |
| `X is not a valid member of Y` | nome errado/instância inexistente | `FindFirstChild` + conferir hierarquia |

## 4. Depuração sistemática (siga a ordem)
1. Reproduza e copie a mensagem + linha exata.
2. Leia a linha e as 10 acima/abaixo. Qual valor pode ser nil?
3. Imprima valores com `typeof` e `tostring` antes do ponto de falha (um `print` por hipótese).
4. Corrija a **causa** (não só silencie com pcall).
5. Rode `luau-lint`, reexecute o caminho que falhou e outro caminho vizinho.

## 5. Log com nível
```lua
local DEBUG = false
local function log(level: string, ...: any) if level ~= "DEBUG" or DEBUG then print("[Hub]["..level.."]", ...) end end
```
Nunca deixe `print` em loop quente (lag): limite por tempo (`if os.clock() - last > 1 then`).

## 6. Profiling rápido
`os.clock()` antes/depois; `debug.profilebegin/profileend`; `Stats:GetTotalMemoryUsageMb()` antes e depois de 60 s de uso (deve estabilizar; se cresce sempre há vazamento — ver `luau-performance-memory`).
EOF_SK6

# =====================================================================
# 7. PLANEJAMENTO
# =====================================================================
cat << 'EOF_SK7' > "$SKILLS_DIR/luau-plan-executor/SKILL.md"
---
name: luau-plan-executor
description: Divide tarefas Luau grandes ou ambíguas em etapas pequenas e verificáveis (mapear arquivo, planejar, implementar por camadas, validar a cada etapa). Use quando a tarefa envolver mais de uma função, vários arquivos, ou um script com centenas/milhares de linhas.
---

# /luau-plan-executor — Planejar e Executar por Etapas

## 1. Antes de qualquer código
1. **Reafirme o pedido** em 1–2 linhas (o que muda / o que NÃO muda).
2. **Mapeie o arquivo**: `wc -l`, `grep -n "^-- ====" arquivo` (seções), `grep -n "^local function"`, `grep -n "shared\.\|_G\."` (contratos globais).
3. **Localize o ponto exato** de mudança (linhas) e liste dependências: quem chama? quem lê esse estado?
4. Se faltar informação que muda o resultado (ex.: qual jogo/aba/nome), faça **uma** pergunta objetiva; senão assuma o mais provável e declare a suposição.

## 2. Plano (numerado, cada passo testável)
Exemplo:
1. Criar `Config` + `State` da nova função.
2. Helpers de validação (`getCharacter`, etc.).
3. Lógica (`start()`/`stop()` cancelável — ver `luau-async-state`).
4. Ligar ao toggle da UI (UI chama `State.set`).
5. Registrar conexões no Cleaner e testar `Shutdown`.
6. `luau-lint` + checklist final (`luau-review-checklist`).

## 3. Ordem de construção
Config/Estado → utilitários → lógica pura → efeitos (conexões/loops) → UI → inicialização → limpeza. UI por último porque só "pluga" na lógica pronta.

## 4. Execução
- Um passo por vez; depois de cada passo: `luau-lint arquivo` (e releia o trecho alterado).
- Mudanças em arquivo grande: use `luau-safe-edit` (patch mínimo, nunca regenerar o arquivo todo).
- Se um passo falhar, volte e conserte antes de seguir — não empilhe código sobre erro.

## 5. Entrega
Resumo curto: o que mudou (arquivo:linhas), como testar manualmente (passo a passo), o que ficou **não testado**, riscos conhecidos.
EOF_SK7

# =====================================================================
# 8. EDIÇÃO SEGURA (NOVA)
# =====================================================================
cat << 'EOF_SK8' > "$SKILLS_DIR/luau-safe-edit/SKILL.md"
---
name: luau-safe-edit
description: Regras para alterar scripts Luau existentes (especialmente grandes, com milhares de linhas) sem quebrar nada - patch mínimo, backup, grep de dependências, preservar globais e estilo, detectar acoplamentos escondidos. Use SEMPRE que o usuário pedir para modificar, corrigir ou adicionar algo a um arquivo que já existe.
---

# /luau-safe-edit — Editar sem Quebrar

## Regras de ouro
1. **Nunca regenere o arquivo inteiro.** Edite só o trecho necessário (str_replace/patch com contexto único). Reescrever 30 mil linhas = perder código e introduzir erro.
2. **Backup antes:** `cp arquivo.lua arquivo.lua.bak` (uma vez por sessão).
3. **Leia antes de editar:** veja o trecho com número de linha (`sed -n 'A,Bp' arquivo`) e entenda quem o usa.
4. **Não faça "limpeza" não pedida.** Não renomeie, não reformate, não "modernize" código que funciona. Diff pequeno = risco pequeno.
5. **Preserve estilo:** indentação, idioma dos comentários/textos, nomes, padrões já usados (ex.: `Cx()`, `Hub.conexao()`).

## Antes de mudar um nome, assinatura ou valor
- `grep -n "nomeAntigo" arquivo` — liste TODOS os usos.
- **Contratos globais** (`shared.X`, `_G.X`, `getgenv().X`, atributos `SetAttribute`): outros blocos dependem deles. Não renomeie/remova; se for preciso, mantenha o nome antigo como alias.
- Mudar parâmetros? Atualize todos os chamadores no mesmo patch.

## Acoplamentos escondidos (procure ativamente)
- Sistemas que **recoloram/identificam por igualdade de valor** (ex.: tema que troca `Color3` igual à cor padrão). Mudar a paleta/valor-base exige mudar TODAS as ocorrências literais e a tabela do sistema.
- Código que acha objetos por **nome** (`FindFirstChild("ContainerAba_x")`, `Name:match(...)`): renomear quebra silenciosamente.
- Código que posiciona por **offset fixo** (UI) — ao mudar tamanho de janela, confira posições/tamanhos dependentes.
- Loops que iteram `GetChildren()` esperando só certo tipo de filho.
- Ordem de execução: bloco que depende de variável definida antes (ou `local` declarado depois).

## Limite de 200 locals
Em arquivo grande, **não adicione `local` no escopo de topo**. Use `do ... end` próprio para a nova funcionalidade ou guarde dentro de uma tabela existente.

## Depois de editar
1. `luau-lint arquivo` — compare com a contagem anterior (não pode piorar: novos ERRO/AVISO são seus).
2. `diff arquivo.lua.bak arquivo.lua | head -100` — releia o diff inteiro como revisor.
3. Confirme que nada fora do escopo mudou.
4. Informe o usuário: trecho alterado (linhas), o que testar, o que não foi possível testar.

## Quando o pedido é "melhorar"/"refatorar"
Proponha o plano e faça em passos pequenos, cada um funcional por si só. Nunca troque várias coisas independentes num único patch.
EOF_SK8

# =====================================================================
# 9. COMPATIBILIDADE DE EXECUTOR (NOVA)
# =====================================================================
cat << 'EOF_SK9' > "$SKILLS_DIR/luau-executor-compat/SKILL.md"
---
name: luau-executor-compat
description: Escreve Luau que funciona em vários executores e no mobile - detecção de funções (getgenv, gethui, writefile, request, loadstring, queue_on_teleport), acesso seguro a arquivos e HTTP, polyfills e mensagens claras quando faltar um recurso. Use sempre que o script depender de funções que não são do Roblox padrão.
---

# /luau-executor-compat — Ambiente Standalone

## 1. Nunca assuma que a função existe
```lua
local function has(name: string): boolean
	local ok, v = pcall(function() return (getfenv() :: any)[name] end)
	return ok and typeof(v) == "function"
end
local function ex(name: string): any   -- pega a função do ambiente (útil em --!strict)
	return (getfenv() :: any)[name]
end

local env = (has("getgenv") and ex("getgenv")()) or _G
```
Se a função faltar: use fallback ou **desative só aquele recurso** e avise uma vez (`warn`), sem derrubar o script.

## 2. Tabela de fallbacks comuns
| Recurso | Fallback |
|---|---|
| `getgenv` | `_G` / `shared` |
| `gethui` | `CoreGui` → `PlayerGui` (ver `luau-ui-reactive`) |
| `writefile/readfile/isfile` | memória (`env.Saved`) — sempre dentro de `pcall` |
| `request`/`http_request`/`syn.request` | `game:HttpGet` em `pcall` |
| `queue_on_teleport` | avisar que não persiste entre servidores |
| `setclipboard` | mostrar o texto numa caixa para copiar |

HTTP: `local req = ex("request") or ex("http_request")`; trate `nil`, status ≠ 200, corpo vazio e erro de rede (`pcall`). Defina timeout/repetição limitada (3 tentativas com `task.wait(1.5 * tentativa)`).

## 3. Arquivos (configurações do usuário)
```lua
local function saveJson(path: string, data: any)
	if not (has("writefile")) then return false end
	local ok, json = pcall(function() return game:GetService("HttpService"):JSONEncode(data) end)
	if not ok then return false end
	return pcall(ex("writefile"), path, json)
end
local function loadJson(path: string): any?
	if not (has("isfile") and has("readfile")) then return nil end
	local okF, exists = pcall(ex("isfile"), path)
	if not (okF and exists) then return nil end
	local ok, raw = pcall(ex("readfile"), path)
	if not ok then return nil end
	local ok2, data = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
	return ok2 and data or nil
end
```
Sempre valide o conteúdo lido (tipos, chaves) antes de usar; arquivo pode estar corrompido/vazio. Prefira JSON a strings soltas.

## 4. Mobile
- Sem teclado: todo atalho precisa de equivalente por botão (ex.: botão flutuante para abrir/fechar o menu).
- Toque: ver `luau-ui-reactive`. Telas pequenas: janela com `UIScale`/zoom.
- Evite `UserInputService.MouseIconEnabled` e coisas só de mouse.

## 5. Boas práticas de ambiente
- Detecte o jogo certo (`game.PlaceId`) antes de ativar recursos específicos; avise se for outro jogo.
- Reexecução segura: ver "instância única" em `luau-performance-memory`.
- Não dependa de um executor específico (`syn.*`, etc.) sem fallback.
- **Transparência:** não adicione envio de dados do usuário para servidores/webhooks, coleta de credenciais, nem carregamento remoto oculto. Código remoto só com URL visível ao usuário e versão fixada.
- Não ofusque o código do usuário a menos que ele peça.
EOF_SK9

# =====================================================================
# 10. ASSÍNCRONO / ESTADO (NOVA)
# =====================================================================
cat << 'EOF_SK10' > "$SKILLS_DIR/luau-async-state/SKILL.md"
---
name: luau-async-state
description: Padrões seguros para loops, tarefas assíncronas e automações em Luau - loops cancelável por toggle, token anti-corrida, debounce, timeout, retry, máquina de estados e tratamento de respawn. Use ao criar qualquer recurso que liga/desliga (auto farm, auto-ações, rotinas) ou espera por eventos.
---

# /luau-async-state — Tarefas, Loops e Estado

## 1. Loop cancelável (padrão para todo toggle)
```lua
local function startLoop(interval: number, step: () -> ()): () -> ()
	local alive = true
	local thread: thread
	thread = task.spawn(function()
		while alive do
			local ok, err = pcall(step)
			if not ok then warn("[loop] " .. tostring(err)) end
			task.wait(interval)
		end
	end)
	return function()           -- stop()
		alive = false
		if thread and coroutine.running() ~= thread then pcall(task.cancel, thread) end
	end
end

-- uso com toggle
local stopFarm: (() -> ())? = nil
local function setFarm(on: boolean)
	if on and not stopFarm then
		stopFarm = startLoop(0.2, farmStep)
	elseif not on and stopFarm then
		stopFarm(); stopFarm = nil
	end
end
```
Regras: o laço **sempre** tem `task.wait` e condição de parada; `stop()` é idempotente; ao desligar, **restaure o que o recurso alterou** (velocidade, colisão, câmera, Instances criadas).

## 2. Token anti-corrida (operação longa que pode ser cancelada/reiniciada)
```lua
local token = 0
local function goTo(target: Vector3)
	token += 1
	local my = token
	while token == my and not arrived(target) do
		stepTowards(target)
		task.wait()
	end
	if token ~= my then return end  -- outra ordem assumiu; não termine por ela
	onArrived()
end
```

## 3. Timeout
```lua
local function waitUntil(cond: () -> boolean, timeout: number): boolean
	local t0 = os.clock()
	while not cond() do
		if os.clock() - t0 > timeout then return false end
		task.wait(0.1)
	end
	return true
end
```
Todo "esperar até" tem tempo limite e caminho de falha tratado (`if not ok then ... end`).

## 4. Debounce / cooldown
`local last = 0; local function can(cd) if os.clock() - last < cd then return false end; last = os.clock(); return true end`

## 5. Retry com backoff
`for i = 1, 3 do local ok, r = pcall(fn); if ok then return r end; task.wait(1.5 * i) end` — limite sempre finito; registre a última falha.

## 6. Máquina de estados (automações com várias fases)
```lua
local S = { IDLE = "idle", TRAVEL = "travel", FIGHT = "fight", LOOT = "loot" }
local state = S.IDLE
local handlers = {
	[S.IDLE] = function() return S.TRAVEL end,
	[S.TRAVEL] = function() ... return arrived and S.FIGHT or S.TRAVEL end,
}
-- no loop: state = handlers[state]() or S.IDLE
```
Um estado por vez, transições explícitas, `IDLE` como fallback seguro em erro.

## 7. Respawn / personagem
- Recursos que dependem do personagem: reconecte em `CharacterAdded` e pare/reinicie o loop; revalide com `getCharacter()` a cada passo.
- `Humanoid.Died` → parar ações e liberar objetos presos.

## 8. Armadilhas
- Nunca `while true do` sem yield. Nunca `repeat until` sem yield e sem timeout.
- Handler de evento que faz `task.wait` bloqueia só aquela thread — mas handlers longos empilham; use debounce.
- `task.spawn(fn, ...)` executa imediatamente até o 1º yield; `task.defer` espera o fim do frame atual.
- Não use `coroutine.wrap` para trabalho cancelável (use `task.spawn` e guarde a `thread`).
EOF_SK10

# =====================================================================
# 11. CHECKLIST FINAL (NOVA)
# =====================================================================
cat << 'EOF_SK11' > "$SKILLS_DIR/luau-review-checklist/SKILL.md"
---
name: luau-review-checklist
description: Checklist obrigatório de autorrevisão antes de entregar qualquer código Luau - sintaxe, nil-safety, yields, limpeza, limite de locals, uso do luau-lint e relatório honesto do que foi e não foi testado. Use SEMPRE como última etapa, antes de dizer que terminou.
---

# /luau-review-checklist — Autorrevisão Final

Você NÃO pode executar Roblox aqui. Então a qualidade vem de **revisão disciplinada**. Percorra tudo, item por item.

## A. Ferramenta
- [ ] Rodei `luau-lint arquivo.lua` e corrigi todo `ERRO`; avaliei cada `AVISO`.
- [ ] Se existir `luau-analyze`, rodei e zerei erros.
- [ ] Comparei com o lint do arquivo ANTES da minha mudança (não introduzi problemas novos).

## B. Sintaxe (leia o código como compilador)
- [ ] Todo `function/if/for/while/do` tem seu `end`; `repeat` tem `until`.
- [ ] `then` após `if/elseif`; `do` após `for/while`.
- [ ] `~=` (não `!=`); sem `++`; `+=` ok; strings fechadas; `..` para concatenar.
- [ ] Vírgulas em tabelas; sem vírgula sobrando antes de `)`.
- [ ] `:` para método (`part:Destroy()`), `.` para propriedade/função.
- [ ] Nenhuma variável global acidental (tudo `local`).
- [ ] Escopo de topo com < 150 `local` (limite duro: 200).

## C. Robustez
- [ ] Cada `FindFirstChild/WaitForChild/Character/Raycast` tem tratamento de `nil`.
- [ ] Todo `WaitForChild` tem timeout.
- [ ] Personagem/Humanoid/Root validados antes de uso e após respawn.
- [ ] Divisões e `.Unit` protegidos contra zero/NaN.
- [ ] Entradas externas (arquivo, HTTP, JSON) validadas dentro de `pcall`.
- [ ] Funções de executor checadas com `typeof(fn) == "function"`.

## D. Concorrência e recursos
- [ ] Todo loop tem `task.wait` e condição de parada.
- [ ] Toda conexão/thread/Instance criada está no Cleaner (ou é desconectada).
- [ ] Desligar o recurso restaura o estado alterado.
- [ ] Reexecutar o script não duplica UI/conexões (instância única).
- [ ] Nenhuma criação de objetos/tabelas por frame em Heartbeat/RenderStepped.

## E. UI
- [ ] `Parent` definido por último; ScreenGui com fallback de parent.
- [ ] Funciona com toque (≥ 36 px) e não depende de teclado/hover.
- [ ] Estado e aparência dos toggles sincronizados.

## F. Escopo
- [ ] Mudei somente o que foi pedido; nomes/globais existentes preservados.
- [ ] Idioma e estilo do arquivo mantidos.

## G. Relatório final (formato)
1. **O que mudou** (arquivo, linhas/funções).
2. **Como testar** (3–6 passos concretos).
3. **Não testado / suposições** (seja explícito: "não executei no Roblox").
4. **Riscos** conhecidos (se houver).
Nunca escreva "testado e funcionando" sem ter executado. Se o lint passou, diga apenas "passou no luau-lint".
EOF_SK11

# =====================================================================
# LINTER (sem dependências: bash + grep + awk)
# =====================================================================
cat << 'EOF_LINT' > "$BIN_DIR/luau-lint"
#!/usr/bin/env bash
# luau-lint — verificação estática leve para Luau (heurística; luau-analyze é a fonte final)
# uso: luau-lint arquivo.lua
f="$1"
if [ -z "$f" ] || [ ! -f "$f" ]; then echo "uso: luau-lint arquivo.lua"; exit 2; fi

erros=0; avisos=0
echo "== luau-lint: $f ($(wc -l < "$f") linhas) =="

if command -v luau-analyze >/dev/null 2>&1; then
  echo "-- luau-analyze --"
  luau-analyze "$f" || erros=$((erros+1))
fi

chk() { # nivel regex mensagem
  local out
  out=$(grep -nE "$2" "$f" | grep -vE '^[0-9]+:[[:space:]]*--' | head -n 12)
  if [ -n "$out" ]; then
    echo "[$1] $3"
    echo "$out" | cut -c1-150 | sed 's/^/    /'
    if [ "$1" = "ERRO" ]; then erros=$((erros+1)); else avisos=$((avisos+1)); fi
  fi
}

chk ERRO  '(^|[^[:alnum:]_.:])(wait|spawn|delay)\(' 'API legada: use task.wait / task.spawn / task.delay'
chk ERRO  'FindPartOnRay' 'FindPartOnRay depreciado: use workspace:Raycast'
chk ERRO  '[]A-Za-z0-9_)][[:space:]]*\+\+([[:space:]]|$)' 'Luau não tem ++ (use x += 1)'
chk AVISO '[^"'\''=~<>]!=[^"'\'']' 'Possível "!=": em Luau é "~=" (ignore se estiver dentro de string)'
chk AVISO '(^|[^[:alnum:]_.])tick\(\)' 'tick() depreciado: use os.clock() ou os.time()'
chk AVISO ':(connect|disconnect|destroy|clone)\(' 'Método em minúsculo depreciado (use :Connect/:Disconnect/:Destroy/:Clone)'
chk AVISO 'WaitForChild\(("[^"]*"|'\''[^'\'']*'\'')\)' 'WaitForChild sem timeout (pode travar para sempre)'
chk AVISO 'Instance\.new\([^)]*,[^)]*\)' 'Instance.new com parent no 2º argumento (defina .Parent por último)'
chk AVISO 'game\.(Players|Workspace|ReplicatedStorage|RunService|Lighting|TweenService|UserInputService)([^[:alnum:]_]|$)' 'Prefira game:GetService("...")'
chk INFO  'while[[:space:]]+true[[:space:]]+do' 'while true: confirme que há task.wait e condição de parada no corpo'
chk INFO  'Body(Velocity|Gyro|Position|Force)' 'BodyMovers legados (ok se já usados; novo código: LinearVelocity/Align*)'
chk INFO  '(getfenv|setfenv)\(' 'getfenv/setfenv: ok em executor; evite em código novo'

# --- locais no escopo de topo (limite do compilador: 200) ---
topo=$(awk '
  BEGIN { inlong=0 }
  inlong { if ($0 ~ /\]=*\]/) inlong=0; next }
  /\[=*\[/ && !/\[=*\[.*\]=*\]/ { inlong=1 }
  /^local[ \t]+function[ \t]/ { n++; next }
  /^local[ \t]+/ {
    l=$0; sub(/^local[ \t]+/,"",l); sub(/--.*/,"",l); sub(/[ \t]*=.*/,"",l)
    gsub(/:[^,]*/,"",l)             # remove anotações de tipo
    n += gsub(/,/,",",l) + 1
  }
  END { print n+0 }' "$f")
# Heurística: conta "local" na coluna 0 (pode incluir locais de blocos do...end mal indentados).
# O que importa: o número NÃO pode subir depois da sua edição. Limite real do compilador: 200 por escopo.
if [ "$topo" -ge 150 ]; then echo "[AVISO] ~$topo locals na coluna 0 (limite 200/escopo). Compare antes/depois: não adicione 'local' no topo; use do...end ou tabelas"; avisos=$((avisos+1))
else echo "[ok] locals na coluna 0: ~$topo (limite 200/escopo)"; fi

# --- balanço de blocos (heurística; ignora comentários, strings e strings longas) ---
read -r abre fecha <<< "$(awk '
  BEGIN { inlong=0; a=0; c=0 }
  {
    l=$0
    if (inlong) { if (l ~ /\]=*\]/) { inlong=0; sub(/^.*\]=*\]/,"",l) } else next }
    if (l ~ /\[=*\[/) {
      pre=l; sub(/\[=*\[.*/,"",pre)
      rest=l; sub(/^.*\[=*\[/,"",rest)
      if (rest ~ /\]=*\]/) { sub(/\]=*\].*$/,"",rest); l=pre " " } else { inlong=1; l=pre }
    }
    sub(/--.*/,"",l)
    gsub(/"([^"\\]|\\.)*"/,"\"\"",l); gsub(/\047([^\047\\]|\\.)*\047/,"\"\"",l)
    gsub(/[^A-Za-z0-9_]/," ",l)
    n=split(l,w," ")
    for (i=1;i<=n;i++) {
      if (w[i]=="function"||w[i]=="do"||w[i]=="if"||w[i]=="repeat") a++
      else if (w[i]=="end"||w[i]=="until") c++
    }
  }
  END { print a, c }' "$f")"
if [ "$abre" -ne "$fecha" ]; then
  echo "[AVISO] blocos abertos=$abre fechados=$fecha (diferença $((abre-fecha))). Pode ser if-expressão (local x = if a then b else c) ou 'end' faltando/sobrando — revise o trecho alterado."
  avisos=$((avisos+1))
else echo "[ok] blocos function/do/if/repeat balanceados ($abre)"; fi

echo "== resultado: $erros erro(s), $avisos aviso(s) (INFO não conta) =="
[ "$erros" -eq 0 ]
EOF_LINT
chmod +x "$BIN_DIR/luau-lint"

# =====================================================================
# AGENTS.md GLOBAL (sempre carregado -> mantém modelos fracos no trilho)
# =====================================================================
[ -f "$CONFIG_DIR/AGENTS.md" ] && cp "$CONFIG_DIR/AGENTS.md" "$CONFIG_DIR/AGENTS.md.bak"
cat << 'EOF_AGENTS' > "$CONFIG_DIR/AGENTS.md"
# Regras Globais — Luau client-side / standalone (executor, Termux)

Ambiente: scripts **client-side e standalone** (arquivo único). Sem Studio, sem Rojo/Wally, sem
DataStoreService/ServerScriptService. Você NÃO consegue executar Roblox: qualidade = leitura cuidadosa
+ `luau-lint` + revisão. Nunca diga "testado" sem ter executado.

## Fluxo obrigatório (todas as tarefas Luau)
1. **ENTENDER** — leia o arquivo/trecho relevante e os padrões existentes. (`luau-research-first`)
2. **PLANEJAR** — passos curtos e verificáveis; assuma o mais provável e declare suposições. (`luau-plan-executor`)
3. **ESCREVER** — patch mínimo, estilo do arquivo, sem reescrever tudo. (`luau-safe-edit`, `luau-strict-architecture`)
4. **VERIFICAR** — `luau-lint arquivo.lua`, releia o diff, percorra `luau-review-checklist`.
5. **REPORTAR** — o que mudou, como testar, o que NÃO foi testado.

## Regras inegociáveis
- Nunca invente API. Em dúvida: marque "não verificado", use `pcall` + fallback.
- `task.wait/spawn/delay`; nunca `wait/spawn/delay`. Sem `!=`, sem `++`.
- `WaitForChild` sempre com timeout. Sempre trate `nil` (personagem, FindFirstChild, Raycast).
- Todo loop tem yield e condição de parada. Toda conexão/thread/Instance entra no Cleaner.
- `Parent` por último. Máx. 200 `local` por escopo → use tabelas e `do ... end`.
- Funções de executor (`getgenv`, `gethui`, `writefile`, `request`…) só com detecção (`luau-executor-compat`).
- Em arquivos existentes: não renomeie `shared.*`/`_G.*`, não faça limpeza não pedida, preserve idioma e estilo.
- Sem coleta/envio de dados do usuário, sem código remoto oculto, sem ofuscação não pedida.

## Skills (carregue as relevantes)
- `luau-research-first` — verdade de API, depreciados, bibliotecas single-file.
- `luau-strict-architecture` — estrutura, tipos, sintaxe Luau, limites do compilador.
- `luau-ui-reactive` — UI por código (mobile/PC), arrastar, tema, estado reativo.
- `luau-performance-memory` — Cleaner, instância única, evento vs polling, cache.
- `luau-math-physics` — CFrame/Vector3, Raycast, constraints, interpolação por dt.
- `luau-debugging-profiling` — nil, timeouts, tabela de erros, logging, profiling.
- `luau-plan-executor` — dividir tarefas grandes em etapas.
- `luau-safe-edit` — editar arquivos grandes sem quebrar contratos escondidos.
- `luau-executor-compat` — detecção de funções, arquivos, HTTP, mobile.
- `luau-async-state` — loops canceláveis, tokens, timeout, retry, máquina de estados.
- `luau-review-checklist` — autorrevisão final obrigatória.

Combinações típicas: **editar script existente** = research + safe-edit + review. **Nova feature com toggle** =
plan + async-state + performance + ui + review. **Bug** = debugging + safe-edit + review.
EOF_AGENTS

echo ""
echo "✅ 11 skills + AGENTS.md instalados em $CONFIG_DIR"
echo "✅ luau-lint instalado em $BIN_DIR/luau-lint"
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) echo "⚠️  Adicione ao PATH:  export PATH=\"$BIN_DIR:\$PATH\"";; esac
echo "Teste:  luau-lint seu_script.lua"
