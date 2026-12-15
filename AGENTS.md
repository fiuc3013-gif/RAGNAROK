# Regras Obrigatórias do Projeto

## 1. Controle de Versão (Regra Crítica)
- **TODA e qualquer alteração** feita nos arquivos do projeto exige obrigatoriamente a atualização da variável `local versaoAtual`.
- Nunca finalize uma resposta sem incrementar o número da versão.
- **Formato:** Mantenha o padrão de dois números decimais entre aspas (ex: `"3.0"`, `"3.1"`, `"3.2"`, ..., `"3.10"`, `"4.0"`).
  - **Atualização padrão:** Some `+0.1` na casa decimal para qualquer ajuste, correção de bug ou melhoria (ex: de `"3.0"` para `"3.1"`).
  - **Atualização grande:** Aumente o número principal apenas quando houver uma grande mudança estrutural ou se for solicitado explicitamente (ex: de `"3.9"` para `"4.0"`).
- **Onde alterar:** Procure pela linha `local versaoAtual = "..."` no código e atualize o valor diretamente nela.

## 2. Sistema de Atualização Interno (Sem Arquivos Externos)
- A partir desta versão, o sistema de verificação de atualizações passou a ser **100% interno** ao script.
- **Antigamente:** era necessário manter um arquivo `versao.txt` no repositório GitHub e o script fazia requisição HTTP para comparar versões.
- **Agora:** As versões `versaoAtual` (local) e `versaoUltima` (mais recente conhecida) são definidas diretamente no topo do `blox_fruits_panel.lua`.
- Para trigger o prompt de atualização, basta alterar `versaoUltima` para um valor maior que `versaoAtual` no próprio script — **não é necessário fazer commit em arquivo algum externo**.
- Isso elimina a dependência de arquivos externos e funciona mesmo em executores que bloqueiam requisições cross-origin.

## 3. Preservação e Segurança do Código
- **Nunca omita código:** Jamais use comentários como `-- resto do código aqui` ou `-- código existente` ao editar arquivos. Mantenha o arquivo completo e funcional.
- **Alterações cirúrgicas:** Modifique apenas as funções ou linhas necessárias para cumprir o pedido. Não reescreva partes que já estão funcionando sem motivo.
- **Sem dependências inventadas:** Não importe bibliotecas externas que já não estejam no projeto sem pedir permissão antes.

## 4. Padrões de Escrita em Lua
- **Escopo local:** Sempre declare variáveis e funções auxiliares como `local` para evitar vazar variáveis para o escopo global e causar conflitos.
- **Nomes claros:** Use nomes descritivos em português (seguindo o padrão de `versaoAtual`) para novas variáveis e funções.
- **Tratamento de erros:** Proteja operações críticas (como leitura de arquivos, requisições ou dados nulos) com verificações (`if variavel then`) ou `pcall` para evitar que o script feche sozinho (crash).
- **Código limpo:** Evite funções gigantes; divida lógicas complexas em funções menores e bem organizadas.

## 5. Fluxo de Trabalho e Entrega
- **Leia antes de editar:** Sempre leia o trecho completo do arquivo antes de aplicar qualquer mudança para entender o contexto.
- **Revisão final:** Antes de encerrar, confira se todos os blocos (`if`, `for`, `while`, `function`) têm seu respectivo `end` e se não há erros de sintaxe.
- **Resumo objetivo:** Ao finalizar, informe em poucas linhas o que foi alterado e qual é o novo número da `versaoAtual`.

## 6. RAGNAROK - GitHub Auto Sync
- **Sempre que concluir uma tarefa de desenvolvimento:**
  1. Verifique as alterações feitas no projeto.
  2. Execute os testes disponíveis.
  3. Não envie arquivos com senhas, tokens ou credenciais.
  4. Execute git add nos arquivos apropriados.
  5. Crie um commit com uma mensagem descritiva.
  6. Execute git push origin main.
  7. Confirme que o envio foi concluído.
- **Regras importantes:**
  - Nunca faça commit de arquivos .env ou credenciais.
  - Não envie alterações incompletas.
  - Não faça commits vazios.
  - Se houver erro no Git, informe o motivo.
  - Não considere a sincronização concluída sem confirmar o push.