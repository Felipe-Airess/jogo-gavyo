# Mapa definitivo da escola — decisões do Felipe (29/11/2026)

Aprovado por Felipe em 29/11/2026. Fonte das decisões: conversa de 29/11 com as fotos de
`docs/referencias/escola-fotos/` e os riscados sobre a planta.

Planta aprovada: `docs/mapa-para-riscar/redesenhos/escola-20261129/terreo.png` e `superior.png`
(geradas por `docs/mapa-para-riscar/redesenhos/10-escola-inteira.py`; é só desenho, o jogo ainda
não foi alterado). Regra geral: **seguir as fotos reais**. Onde há foto com azulejo, vai azulejo.

## Planta — térreo

1. **Escada em U, corredor da escada, pátio de química**: como já combinado (escada em frente à
   2 Informática; sobe, vira, sobe e chega de frente para a 3 Informática; sem vão entre os lances;
   apoio da escada em trapézio, acompanhando o lance).
2. **Corredor da 2 Contabilidade / 2 Enfermagem até a química**: céu aberto, concreto áspero.
   Parede das salas (esquerda): azulejo 1,5 m + verde. Direita: estacionamento de bicicleta,
   aberto. A parede entre o estacionamento e os laboratórios (Info 1, Info 2, Hardware) fica.
3. **Banheiros masculino e feminino**: dois, em pé, lado a lado, porta em cima (para a rampa).
4. **Quadra**: parecer quadra de verdade — piso pintado (verde/vermelho) com linhas brancas,
   rede, cobertura de telha metálica em treliça com pilares só na borda. Sem blocos e sem pilares
   no meio. **O vestiário não existe**: o canto é quadra.
5. **Pátio aberto**: concreto áspero, céu aberto. Em volta, calçada **um degrau** acima, coberta
   com telha inclinada (beiral) e pilares na beirada (foto `patio-varanda`).
6. **Refeitório e auditório**: fechado, como já está no jogo; área elevada com pilares **só na
   beirada**, nenhum por dentro. Mesas verdes (as atuais). Mesas brancas de plástico só guardadas,
   empilhadas.
7. **Entrada** (fotos `entrada-7/8`): portão 1 (grade verde) → passarela pintada de verde, reta →
   fachada branca com faixa laranja e letreiro JOAQUIM ANTÔNIO ALBANO → direto no refeitório.
   Esquerda da passarela: mato. Direita: areia onde param os carros; portão dos carros na borda
   leste (lado direito).
8. **Extintores**: só 2 — um no pátio, um no corredor que leva ao pátio de química.
9. **Armários de metal** (vários empilhados, estilo escola brasileira): ao lado da
   1 Contabilidade, e em frente à 3 Informática no corredor de cima.
10. **Corredor da rampa**: segue com a largura do corredor aberto até embaixo; parede de baixo
    reta até a quina da Sala dos professores.
11. **Coordenação**: porta em cima, na ponta leste (virada para o pátio); embaixo não tem porta.
    Uma parede desce da Coordenação até a 1 Contabilidade; o canto leste é da Coordenação.
12. **Sala dos professores**: vai até a fachada, porta para a passagem do refeitório. A faixa
    entre ela e as Contabilidades é fechada (não é nada).
13. **Planejamento** em cima, **Secretaria** embaixo (a faixa entre os dois é Secretaria).
    **Banheiros dos professores**: dois (masculino e feminino), perto da cozinha.
14. **Borda leste reta**: a câmara fria e o canto da cozinha saem. A área ao lado da Secretaria
    é areia, junto com a dos carros.
15. **Blocos cinza soltos** (esconderijos de teste) saem do pátio, corredores e quadra. A
    furtividade precisa de outro apoio (decidir depois).

16. **Nomes**: só existe uma 2 Contabilidade (a do corredor aberto, antes "2 Contabilidade ·
    oeste"). A sala ao lado da 1 Contabilidade (antes "2 Contabilidade · sul") é a **1 Enfermagem**.

17. **Portas das salas de aula** (30/11, `docs/moveis-por-sala-20261129.md`): uma por sala, onde
    Felipe marcou. Consequência: o armário-esconderijo do corredor aberto em frente à porta nova da
    2 Contabilidade desceu 2 m, de (38,22) para (38,24).

18. **Corredor aberto da 2 Contabilidade / 2 Enfermagem** (30/11, sobre a captura do corredor): calçada
    **coberta de 2 m** encostada nas salas, no corredor todo (colunas 38–39), com os **pilares na beirada**
    (coluna 40; antes estavam na 41). O resto do corredor segue a céu aberto. A coluna da ponta (41,16)
    não existe e saiu. O degrau da calçada entra na Fase D, junto com as varandas do pátio.
    Telhado **reto, de 3 m**: a beirada passa por cima dos pilares (faixa da coluna 40 coberta em todas
    as linhas; piso dela = concreto do corredor). Em código: `COBERTURA_EXTRA` em `escola_grade.gd`.

## Planta — andar de cima

- Só 3 Enfermagem e 3 Informática, com o corredor em frente e a chegada da escada.
- **O corredor longo e o corredor de cima da cantina não existem**: saem do mapa.
- **Miguel sobe e desce só pela escada.** A **grade com cadeado sai** (não tem tranca).
- Consequência: a rota da história (telhado da cantina → corredor longo → bolsa) e os testes que
  dependem dela precisam ser refeitos quando o mapa for aplicado.

## Materiais

- **Cor**: o verde atual do jogo é a cor de hoje (o amarelo das fotos é pintura antiga). Paredes
  com azulejo até 1,5 m e verde em cima: corredor da escada, corredor que leva à química (só o lado
  das salas; o outro lado é só parede), fachadas das salas viradas para o pátio, corredor de cima,
  refeitório por dentro. **Dentro das salas de aula: azulejo + parede branca** (não verde).
  Laboratório de química: azulejo. Pátio de química: azulejo.
- **Piso**: pátio de química todo azulejo, exceto uma partezinha de concreto áspero na beirada
  direita (foto `patio-quimica`); andar de cima: azulejo; pátio aberto e corredor aberto: concreto
  áspero; calçadas das varandas: concreto mais liso.
- **Portas**: como nas fotos — verde-escuras, lisas, com batente.

## Telhados e altura

- Pátio de química: telhado de **duas águas com tesouras de madeira** à vista (foto).
- Varandas do pátio: telha colonial inclinada com beiral e pilares.
- Escada: telha vã simples (sem madeiramento grosso); parede com cobogó de **buraquinhos**
  (não é bloco de vidro) no alto.
- Altura: os tetos estão baixos demais — subir para uma altura decente. Antes, medir o Miguel
  e a câmera e propor números.

## Defeitos conhecidos (corrigir de qualquer jeito)

- Faixas de 40 cm entre a parede (20 cm) e a célula de 1 m aparecendo com material do kit (pé
  das paredes, batentes, vão ao lado da escada, bordas do telhado). Regra a aplicar: cada ambiente
  vai até a face da parede (piso, rodapé, parede, teto).
- Texturas das fotos só na área nova; o resto ainda usa o kit — unificar.
- Telha aparecendo dentro do refeitório (causa ainda não confirmada).
