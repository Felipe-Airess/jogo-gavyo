# Luta lateral: mapa do código (10/12/2026)

| Arquivo | O que tem | Quando mexer |
|---|---|---|
| `dados_luta.gd` | tabelas de golpes, combos, pares, quedas, defesas | ajustar dano, instante do contato, ordem do combo, golpe novo |
| `patio.gd` | lógica: entrada, estados, acerto, inimigo, efeitos, câmera | mudar comportamento |
| `teste_luta.gd` | teste automático por cenas | cada comportamento novo ganha uma checagem |
| `importar_luta.gd` | monta `luta.res` a partir dos FBX | animação nova ou corte |

Rodar o jogo: `Godot --path godot-3d res://lateral/patio.tscn`
Testar só o que mudou: `Godot --path godot-3d res://lateral/teste_luta.tscn -- teste <pasta> cenas 6,18`

## Próximas etapas (uma por vez, testando cada uma)

1. ~~Máquina de estados do Miguel~~ **Feito.** `estado` tem um valor por vez e só `_mudar()` troca;
   sair de um estado apaga os dados dele. O cultista ainda usa variáveis soltas (item 3).
2. ~~Tempo próprio por golpe~~ **Feito.** `TEMPOS` em `dados_luta.gd`: leve, médio e pesado, pelo dano.
   Para um golpe específico, pôr `"ativo"` ou `"cancela"` na linha dele.
3. ~~Cultista com máquina de estados~~ **Feito.** `dele` (livre, atacando, atordoado, caído, agarrado),
   trocado só por `_mudar_cultista()`. A decisão da IA está isolada em `_decidir_cultista()`.
4. ~~Cultista mais esperto~~ **Feito.** Bloqueia, emenda um segundo soco e recua. Ajuste em `patio.gd`:
   `chance_bloqueio`, `chance_emenda`, `chance_recuo`.
5. **Lutador como classe.** Miguel e cultista com o mesmo código, se um dia houver mais de um inimigo.
