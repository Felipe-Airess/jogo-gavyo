# Arte da cozinha — etapa 2, parte 2 (13/11/2026)

**Aguardando avaliação do Felipe.** Nada daqui está aprovado.

**Não há foto da cozinha real.** Tudo o que foi modelado é **SUPOSIÇÃO** de
cozinha de escola pública (inox, fogão industrial, panelas de alumínio), como
o `ESPACO.md` de 12/11 já avisava. Se aparecer foto, substitui.

## Capturas

`pares/` tem 58 imagens **antes | depois** do Godot, `clara-*` e `noite-*`. O
"antes" é o fim da entrega do refeitório. As da cozinha são as que não têm
"refeitorio" nem "sala" no nome: `00a/00b-aerea-cozinha`, `01` a `08`
(`passa-prato-para-mesa`, `porta-para-dentro`, `faixa-da-frente-leste`,
`bloco-entrada-para-ilha`, `fundo-para-entrada`, `gancho-chave-fogao`,
`camara-fria-por-dentro`, `jogo-ilha`) e `12`, `13`, `14`, `16`.

## O que mudou

Segui a planta cinza do `ESPACO.md` sem mover nada. Os blocos `%` da cozinha
deixaram de ser desenhados em cinza e ganharam móveis modelados no mesmo lugar:

| Células | Antes | Agora |
|---|---|---|
| 82–85 × 39 e 90–93 × 39 | 2 blocos | Bancadas de inox da linha de distribuição (bandejas, cubas de servir) |
| 96–99 × 39 | bloco | Ilha: mesa de preparo com o tampo livre (a tábua, a carne e o cutelo do jogo continuam lá) |
| 101–104 × 36 | bloco | Dois fogões industriais de 6 bocas, panelas, e coifa acima da cabeça |
| 96 × 41–42 | bloco | Estante baixa de panelas + frigideiras penduradas na parede |
| 96–99 × 44 | bloco | Pia de duas cubas com torneiras de parede |
| Câmara fria | parede e porta comuns | Painel frigorífico por fora, porta própria com alavanca, evaporador por dentro |

**O que eu não fiz, de propósito:** paredes, piso, teto e as outras portas da
cozinha continuam os do kit cinza com o revestimento que já existia. Refazer a
arquitetura dobraria a entrega; preferi trocar o que mais pesa na leitura
(os blocos) e parar para você ver.

Regras que mantive:
- a **grade continua sendo a colisão**: nenhum colisor novo, nenhum removido;
- cada móvel cabe nas suas células `%`; o que passa de 0,90 m está colado na
  parede (frigideiras, torneiras) ou acima da cabeça (coifa a 2,03 m);
- a chave no gancho do fogão, a faca e a mesa do cultista não mudaram de lugar.

Fonte: `godot-3d/tools/blender/cozinha.py`. Integração:
`capitulo1/mapa/cozinha_visual.gd`. Editável: `arte/cenarios/cozinha-20261113/`.
Para ver o cinza de novo: `-- --cozinha-sem-arte --sem-luz-assada`.

## Verificação

- **QA de malha** (`blender-asset-qa`, perfil `game`) em todos os grupos: a
  primeira passada achou dezenas de defeitos reais (faces coincidentes em pés e
  cubas, bandejas e frigideiras soltas, peças com normal invertida); corrigi.
  Sobraram 7 avisos que conferi e considero falsos: 6 de "normal para dentro" em peças pequenas encaixadas noutras (medi o volume com sinal das 377 peças: nenhuma invertida) e o balde, dado como "solto" porque fica no chão.
- **Teste novo** `tests/cozinha_visual_test.gd` (6 verificações, na suíte):
  móveis sobre células `%`, nenhum avança sobre o chão livre, blocos cobertos
  continuam sólidos, porta da câmara com a folha nova. Ele **pegou um defeito
  meu**: o fogão avançava 14 cm sobre o chão; recuei.
- Suíte do capítulo: 36 suítes rodadas sobre a versão final, nenhuma verificação falhada. O script devolve erro por causa de `ERROR: resources still in use at exit` numa suíte: é o defeito antigo e intermitente do som de passo ao sair (4 de 8 execuções na branch base), não é desta entrega.
- Percurso (modo rota): 22 passed, 0 failed, sobre a versão final.
- Modelado no **Blender 4.0** (apt), não no 4.5.

**O que isso não prova:** que parece uma cozinha de escola de Fortaleza (sem
foto, não tenho como saber); furtividade (o modo rota desliga a percepção);
celular, navegador e Mac (não testei).

## Desempenho (noite)

Média dos 10 ângulos da cozinha:

| | Cinza | Com a arte |
|---|---:|---:|
| Desenhos por quadro | 323 | 335 (+4%) |
| Triângulos por quadro | 168.439 | 184.725 (+10%) |

Os móveis somam ~15 mil triângulos e 12 materiais. Mesma ressalva de sempre:
medidor interno do Godot, sem placa de vídeo; não refiz a medição na build web.

## Autocrítica

- **É inox genérico.** Lê como cozinha industrial, mas não tem nada que diga
  "escola pública de Fortaleza": sem foto, não sei o que a real tem. É a
  maior fraqueza e não se resolve com mais modelagem.
- **As paredes e o teto continuam do kit cinza**, com dois revestimentos
  diferentes lado a lado (azulejo branco e bege). Ao lado dos móveis novos o
  contraste de acabamento ficou mais evidente (`clara-05`).
- **Bancada da faixa da frente brilha demais à noite** (`noite-03`): a
  estrutura de inox estoura em branco sob a luz fria. Baixei o metálico e ainda
  aparece.
- **Os móveis soltos do minigame antigo** (geladeira, fogão e armário Kenney)
  continuam na faixa da frente e agora destoam mais. O `ESPACO.md` já dizia que
  saem quando a cozinha virar furtividade livre; não mexi.
- **Tudo limpo demais.** Sem sujeira, gordura, ferrugem nem sinal de abandono
  ou do culto. Para terror, está neutro.
- **Câmara fria vazia por dentro** (só o evaporador). Não pus prateleiras
  porque ali não há bloco de colisão: Miguel atravessaria o móvel.
- **Coifa e frigideiras não bloqueiam a visão dos cultistas** (ficam acima da
  colisão de 0,90 m). É coerente com a regra, mas vale você saber.
- A mancha clara na parede atrás do cultista e a salinha mais escura, da
  etapa 1, seguem pendentes.
