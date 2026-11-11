# Padrão da morte por punhalada (capítulo 1)

Método da skill `game-dev-combat-animation`, adaptado ao Godot 4.5.1 deste
projeto. Cada regra é **teste** (medida em `tests/capitulo1_morte_test.gd`) ou
revisada (pelos quadros em `docs/capturas/`). Não se afrouxa limite para passar;
quando um limite muda, o motivo fica escrito ao lado.

Referências usadas:
- Clipes de captura da Uthana gerados por Felipe:
  - `14_morte_punhal`: vítima leva as mãos à barriga (0,5 s), dobra o tronco até 58° (1,7 s), ajoelha (1,9–2,3 s) e cai de bruços (3,2 s);
  - `15_cultista_punhal`: só a subida das mãos é aproveitada.
- Mecânica de golpe descendente com as duas mãos: o tronco flexiona e leva os ombros à frente antes dos braços descerem; o cotovelo nunca trava.

## Fases (relógio do jogo, `morte.gd`)

1. **Antecipação.** O cultista ergue o punhal acima da cabeça (0,9–1,8 s). Miguel fica paralisado, de frente, em pé (Idle), sem reagir antes do golpe.
2. **Golpe.**
   - A descida é a parte mais rápida, com no máximo 0,35 s do alto ao contato.
   - O tronco do cultista começa a flexionar pelo menos 2 quadros antes dos braços (o quadril e o tronco conduzem).
3. **Contato.**
   - A ponta da lâmina termina dentro do tronco de Miguel, a até 12 cm de um osso do tronco (**teste**).
   - A reação de Miguel (U_MortePunhal em 0,45 s) começa a até 0,1 s do contato (**teste**).
4. **Recuo.**
   - O cultista puxa o punhal de volta ao próprio peito, sem baixar os braços ao lado do corpo.
   - Ele recua enquanto Miguel dobra para a frente.
   - Nenhuma pose fica parada por mais de 0,25 s: o corpo respira ou se ajusta.
5. **Queda.** Miguel ajoelha e cai de bruços. Corte para o preto só depois que ele está no chão.

## Dois corpos

6. A cabeça e o tronco de Miguel nunca entram no volume do cultista, um cilindro de 0,32 m em torno do eixo dele (**teste**).
7. A lâmina não atravessa a cabeça de Miguel: fica a mais de 8 cm do crânio fora do contato (**teste**).

## Braços

8. O cotovelo fica entre 10° e 152°. No golpe e no contato, o braço do punhal mantém pelo menos 20° (**teste**).
9. Fica registrada uma exceção da fonte: a subida acima da cabeça vem do clipe da Uthana. O manto cobre o ombro, então o limite de 105° de elevação não se aplica a essa fase.
10. As duas mãos ficam juntas no cabo durante o golpe, a até 15 cm uma da outra (**teste**).

## Câmeras

11. O golpe é visto em ângulo reverso, por cima do ombro do cultista, com o rosto e o peito de Miguel e o punhal no quadro. A queda é vista em plano lateral aberto. As duas câmeras são revisadas nas capturas.
