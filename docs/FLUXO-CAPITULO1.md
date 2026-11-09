# Capítulo 1 — nova sequência (proposta para aprovação de Felipe)

Montada a partir dos formulários de 09/11/2026. Nada disso está implementado:
é para Felipe aprovar ou corrigir antes. Pontos em aberto estão marcados com **?**.

```mermaid
flowchart TD
  A[Abertura de dia<br/>Miguel e Felipe] --> B[Acorda na salinha<br/>materiais de esporte · noite]
  B --> C[Cozinha<br/>cultista cortando · timing nas paredes]
  C -->|chave da cozinha| D[Perseguidor observa de longe]
  D --> E{Molho de chaves<br/>3 salas do térreo}
  E --> E1[Chave 1 · Secretaria]
  E --> E2[Chave 2 · Coordenação]
  E --> E3[Chave 3 · Sala dos professores]
  E1 & E2 & E3 --> F[Escada principal:<br/>grade com cadeado — fechada]
  F --> G[Porta dos fundos da cantina<br/>abre com a chave da cozinha]
  G --> H[Escala pela lateral da cantina<br/>chuta o telhado, quebra e cai no corredor de cima]
  H --> I[3º Informática<br/>3 fechaduras = 3 chaves]
  I --> J[Pega a bolsa e o celular]
  J --> K[Sala vizinha:<br/>senha rabiscada na lousa]
  K --> L[Abre a grade da escada por cima<br/>atalho para descer]
  L --> M[Pátio de química<br/>grava o ritual]
  M --> N[Fuga final<br/>perseguidor · placas de SAÍDA]
  N --> O[Pula o portão 1]
  O --> P[Final: envia o vídeo<br/>Felipe e Bola recebem]
  P --> Q[Créditos no celular<br/>dança do empanado]

  subgraph Opcional
    X1[Biblioteca · o leitor · pista da ave 1]
    X2[Laboratório · trancado por dentro · pista 2<br/>toque do Bola: silenciar rápido]
    X3[5 empanados · dança · modo cabeça grande]
    X4[Palco do refeitório · sofá · música]
    X5[Ventilações · atalhos]
  end
```

## Passo a passo

1. **Abertura de dia** (já existe) → corte para a noite, Miguel acorda na salinha.
2. **Cozinha** (já existe): o cultista da cozinha tem que ser o PRIMEIRO
   que o jogador vê. Hoje há 2 ou mais cultistas visíveis na região do pátio
   logo no começo (quebra isso): até a cena da cozinha terminar, nenhum
   outro cultista pode aparecer no caminho da salinha até a cozinha. Fome; cultista cortando; passar pelas paredes no
   timing; pega a **chave da cozinha**. O perseguidor aparece observando.
3. **Molho de chaves (térreo):** 3 chaves em 3 salas do térreo, todas
   obrigatórias: **Secretaria, Coordenação e Sala dos professores**. Todas
   calmas (achar a chave em gavetas/quadro de chaves), com dica do Miguel após 1 min.
4. **Escada principal bloqueada:** grade de ferro com cadeado (não abre ainda).
5. **Cantina:** a chave da cozinha abre a porta dos fundos → **escalada por
   fora** pela lateral da cantina até o telhado; Miguel **dá um chute no
   telhado, quebra e entra**, caindo no corredor do andar de cima. Não faz barulho (ninguém vem).
6. **3º Informática:** porta com 3 fechaduras (as 3 chaves) → bolsa e celular.
7. **Sala vizinha:** senha do cadeado rabiscada na lousa.
8. **Grade da escada:** abre por cima com a senha → desce pela escada (atalho).
9. **Pátio de química:** grava o ritual (celular).
10. **Fuga final** → **portão 1** → **final** → **créditos no celular**.

## Pontos em aberto
- Biblioteca e laboratório continuam opcionais (pistas da ave) — decidido.
- Fluxograma ainda não revisado por Felipe.
