# Multiplayer em rede local

Decisões de Felipe (13/12): rede local, um cultista para cada jogador, tela de escolha de personagem.

## Como abrir

Na pasta do projeto, em cada computador:

```bash
work/ferramentas/godot/Godot.app/Contents/MacOS/Godot --path godot-3d res://lateral/multi/multi.tscn
```

1. Um escolhe o personagem e clica em **Criar sala**. A tela mostra o IP.
2. O outro escolhe o personagem, digita esse IP e clica em **Entrar na sala**.

Os dois precisam estar na mesma rede. No primeiro "Criar sala" o macOS pode perguntar se o Godot pode receber conexões.
Porta usada: 24567 (UDP).

## Como funciona (etapa 1)

- A outra dupla aparece na borda da tela no começo; é preciso virar para vê-la inteira.
- Cada máquina calcula só a própria dupla (jogador + cultista), com a luta igual à de um jogador.
- 30 vezes por segundo manda a pose pronta dos dois (ossos e posição). A outra só desenha (`lateral/multi/fantoche.gd`).
- Personagens: Miguel, Felipe (modelo novo), Bola (modelo novo), Alessandro, Sorriso, Passa Marcha.
- O capítulo 1 continua com os modelos antigos de Felipe e Bola (ids `felipe` e `bola` no catálogo).

## Testes

- `lateral/multi/teste_personagens.gd`: cada personagem bate, agarra e dá cabeçada.
- `lateral/multi/teste_rede.gd`: rodar duas vezes ao mesmo tempo (`-- host miguel` e `-- entrar felipe_novo`).

## Ainda não tem

- Um não interfere no outro: não dá para ajudar, bater no cultista do parceiro nem esbarrar.
- O combo do parceiro e as manchas de sangue na roupa dele não aparecem.
- Só foi testado com duas instâncias no mesmo computador, não entre dois.
- Se alguém sair, é preciso fechar e abrir de novo.
- Balanceamento por personagem.
- O sapato do Felipe novo tem pontas que aparecem até parado: parece ser do próprio modelo (conferir no Blender/Mixamo).
- O segundo computador precisa de uma cópia da pasta do projeto e do Godot 4.5.1.

## Próximas etapas

2. (feita em 13/12) Vida do parceiro, sons e sangue dos golpes dele; a outra dupla some quando está na frente da sua câmera.
3. Quem apagar o seu cultista ajuda o outro.
4. Perseguição final com o portão.
