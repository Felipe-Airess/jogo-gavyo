# Contexto: combate lateral do Gavião (06/12/2026)

Projeto: `~/Projetos/jogo-gavyo`, jogo de terror do Felipe em Godot 4.5.1 (Compatibility), branch `feat/cultistas-17-11`.
Mac Intel de 2014 com macOS 14.8.9 via OpenCore; Chrome/Electron não têm WebGL (só Safari e Firefox têm).
Falar em português, com acentuação correta, resposta curta. Nada commitado desde `6fd4074`; não commitar sem pedido.

## Regras do Felipe (valem sempre)
- Não pedir nem aceitar senha no chat. Não mexer nas permissões dele.
- Falas e textos do jogo são dele. Nada visual é "pronto" sem captura real do jogo. Nunca inventar resultado de teste.
- Mudança pequena e verificável; testar só o que mudou (`CENAS=6,19 bash cap.sh`), nunca a suíte toda a cada passo.
- Não deixar processos em segundo plano (laços de captura travaram o Mac antes).
- Não rodar script de terceiros em conta logada; revisar e deixar o Felipe rodar.

## O combate (pasta `godot-3d/lateral/`)
Cena `patio.tscn` (script `patio.gd`), câmera de lado, 1 inimigo (cultista, mais alto que o Miguel: cabeça 1,82 m contra 1,45 m).
Teclas: `J` soco (combo), `I` chute (giratório, alto, corpo), `L` derrubada, `K` defesa/esquiva, A/D andar, Shift corre.
Contexto: correndo, `J` vira soco saltando e `I` voadora; cultista no chão, `J`/`I` batem nele.
Animações: biblioteca `luta.res` gerada por `importar_luta.gd` a partir de `lateral/anim/` (FBX Mixamo, capoeira excluída).
Regras de animação: clipe inteiro na velocidade original, sem empurrar o corpo no contato, passagem de 0,16 s, próximo golpe 0,2 s após o contato.
Acerto: janela de ±0,07 s, vale a 5 cm da pele (ou até 15 cm no ponto mais perto); alvo = parte do corpo mais perto da mão.
Derrubada `L`: par "Double Leg Takedown" longo; para montado no primeiro ponto de pausa; cada `J` = um soco; `L` de novo levanta.
Ferramentas: `filmar.tscn` (folhas de quadros), `galeria_viva.tscn` (ver todas as animações), `analisar.gd`, `ciclos.gd`, `pares.gd`, `engasgo.tscn` (tempo de quadro).
Teste: `bash /private/tmp/claude-504/cap.sh` (se sumiu, ver `docs/gaviao-lateral-decisoes-20261205.md`); aceita `CENAS=6,19`.
Decisões e histórico completos: `docs/gaviao-lateral-decisoes-20261205.md`. Lista do que baixar: `docs/mixamo-lista-combate-20261206.md`.

## Pendências
1. Baixar o lote do Mixamo (ver abaixo), importar só as de combate e rotular pela descrição (lado e força).
2. Andar em guarda com o pacote Boxing (passos para frente/trás/lados, giros, esquivas).
3. Combo dinâmico: próximo golpe conforme a reação do cultista (dobrou, virou, cambaleou).
4. Reações por parte do corpo (cabeça, fígado, corpo) com as novas.
5. Derrubada ainda "paia": Miguel ajoelha dentro do manto (corpos não colidem).
6. Decidir a câmera: ficar de lado ou ir para 3D (Arkham/GTA). Sugeri refatorar para "direção até o alvo" depois de aprovar o combate.

## Download do Mixamo (em andamento)
Software do Felipe: `~/mixamo-downloader` (Electron, UnderFusion). Abrir: `cd ~/mixamo-downloader && npx electron .`
No app: logar no painel, escolher rig **Standard 65-bone**, pasta de saída `~/Downloads/mixamo-lote` (NÃO a pasta do projeto), clicar Download.
Baixa tudo (uns 2.500 FBX). Gera `animation-library-65.json` com a descrição de cada animação.
Depois: ler o JSON, filtrar pela lista em `docs/mixamo-lista-combate-20261206.md`, copiar só o necessário para `godot-3d/lateral/anim/`,
rodar `godot --headless --path godot-3d --import` e `--script res://lateral/importar_luta.gd`.
Godot: `work/ferramentas/godot/Godot.app/Contents/MacOS/Godot`.
