# Migração do capítulo Edson: Unity 2022.3 → Unity 6.0 LTS

Preparada na nuvem (sem Unity) em 24/11/2026. **Nada foi alterado em cena, asset,
pacote ou versão do projeto**: o próprio Unity atualiza isso ao abrir. O que
existe de novo é só este guia e o menu **Gavião → Verificar projeto (relatório)**.

## Por que migrar

O caminho oficial da Unity para controlar o Editor pelo Claude (Unity CLI + plugin
do Claude Code) pede **Unity 6.0 LTS ou mais novo**. O 2022.3 continua funcionando
com o MCP da comunidade (CoplayDev/unity-mcp), então migrar é uma escolha, não uma
obrigação. Se algo der errado, volte ao 2022.3.62f3 (seção 6).

## O que eu conferi no projeto (por leitura dos arquivos)

| Item | Resultado | Risco no Unity 6 |
|---|---|---|
| Efeitos de renderização customizados (Renderer Features) | **Nenhum** (`m_RendererFeatures: []`) | Baixo: o URP 17 só pede reescrita de passes customizados |
| Iluminador das 3 cenas | **Progressive** (`m_BakeBackend: 1`), modo sob demanda (`m_GIWorkflowMode: 1`) | Baixo: o Enlighten e a geração automática de luz foram removidos, e as cenas não usam nenhum dos dois |
| Entrada | Input Manager antigo (`activeInputHandler: 0`) | Baixo: continua funcionando em projeto atualizado |
| Física do jogador | `CharacterController.velocity` | Nenhum: não mudou (a mudança para `linearVelocity` é do `Rigidbody`) |
| `FindObjectOfType` e similares | **Nenhum uso** | Nenhum |
| `Shader.Find("Universal Render Pipeline/Lit")` (scripts de editor) | Existe | Baixo: o nome do shader continua o mesmo |
| Luz assada (lightmaps) | Ainda não assada | Nenhum |

Dois comportamentos do Unity 6 a esperar: o URP em projeto antigo abre em **modo de
compatibilidade** ("Compatibility Mode (Render Graph Disabled)"), é automático e
serve; e as **light probes ficam ~6% mais claras**, o que só importa se houver probes.

**Não confirmei** a versão exata do URP que acompanha o Unity 6.0 (17.0.x): por isso
**não mexi no `Packages/manifest.json`**. Deixe o Unity atualizar (passo 4).

## Passo a passo (no Mac)

1. **Backup:** o projeto já está no Git. Antes de começar:
   `git status` limpo e `git log -1` anotado. Não precisa copiar a pasta.
2. **Instalar o Unity 6.0 LTS** pelo Unity Hub, ao lado do 2022.3 (um não apaga o
   outro). Em *Installs → Install Editor → Archive*, escolha a série **6000.0** (o
   último 6000.0.x). Marque o módulo **Mac Build Support (Mono)**.
3. **Abrir o projeto com o Unity 6:** no Hub, aba *Projects*, na linha de
   `unity-edson`, mude o *Editor Version* para o 6000.0.x → **Open with… → Change
   version → Continue**. A primeira abertura reimporta tudo e demora (10 a 30
   minutos nesse Mac é normal).
4. **Pacotes:** se o Unity perguntar sobre atualizar pacotes, aceite. Se o Console
   reclamar do URP, abra *Window → Package Manager → Unity Registry → Universal
   RP* e atualize para a versão que o Unity marca como compatível.
5. **Se aparecer erro de compilação**, o Unity oferece *Enter Safe Mode*: aceite,
   leia o Console e me mande o texto (ou cole para o Claude local).
6. **Rodar o relatório:** menu **Gavião → Verificar projeto (relatório)**. Ele abre
   as 3 cenas e grava `work/unity-edson/verificacao-projeto.txt` com: versão do
   Unity, placa, URP ativo e versão do pacote, e por cena: quantos scripts
   faltando, materiais nulos e **materiais com shader rosa**. Mande esse arquivo.
7. **Jogar:** **Gavião → Abrir capítulo na escola** e Play. Conferir: andar, luz
   da sala, chave, porta, escola, banheiro, bolsa, fuga e fim.

## Se algo ficar rosa ou escuro

- **Tudo rosa:** *Edit → Rendering → Materials → Convert Selected Built-in Materials to URP*
  (só se for Built-in) ou conferir *Project Settings → Graphics* com o `URP Edson`
  atribuído e *Quality* apontando para o mesmo asset.
- **Cena escura demais:** é a mudança de iluminação ambiente do Unity 6. Ajuste
  *Window → Rendering → Lighting → Environment* (Intensity Multiplier).
- **Lentidão:** o Unity 6 é mais pesado que o 2022.3 nesse Mac. Em *Quality*, desligue
  sombras suaves e reduza a resolução das sombras antes de qualquer outra coisa.

## Controlar o Unity pelo Claude (depois de abrir no Unity 6)

Caminho oficial (precisa do Unity 6.0 LTS ou mais novo):

```bash
brew install --cask unity-cli
```

```bash
unity pipeline install
```

```bash
unity mcp configure claude
```

(o segundo comando adiciona o pacote Unity Pipeline ao projeto: rode dentro da pasta
`unity-edson`). Plugin oficial do Claude Code, dentro de uma sessão `claude`:

```text
/plugin marketplace add Unity-Technologies/unity-agent-plugin
```

```text
/plugin install unity@unity-agent-plugin
```

Alternativa da comunidade, que serve também no 2022.3: em *Window → Package Manager
→ + → Add package from git URL*:

```text
https://github.com/CoplayDev/unity-mcp.git?path=/MCPForUnity#main
```

(exige Python 3.10 ou mais novo.) Escolha **um** dos caminhos, não os dois.
Não dá para confirmar daqui se a licença Personal basta para o CLI oficial.

## 6. Como voltar ao 2022.3

O Unity 6 reescreve vários arquivos do projeto (`ProjectSettings`, assets do URP,
`Packages/packages-lock.json`). Para desfazer:

```bash
git restore --staged --worktree unity-edson
```

```bash
git clean -fd unity-edson
```

e abra de novo com o 2022.3.62f3. Se já tiver feito `commit`, use `git revert` do
commit da migração.

## O que isto NÃO garante

- Não foi aberto no Unity 6 por ninguém: tudo acima é leitura de arquivos e da
  documentação oficial.
- Não sei se o Unity 6.0 abre e roda no seu Mac com OpenCore Legacy Patcher e a
  Iris 5100. O 2022.3 foi validado ali; o 6 não. Se não abrir ou ficar injogável,
  fique no 2022.3: o projeto continua o mesmo.
