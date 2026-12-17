# Referência de Comandos para 7 Days to Die

## Objetivo do arquivo

Este arquivo documenta os comandos de console (F1) nos servidores de 7 Days to Die.

Use este documento como referência para explicar comandos, montar exemplos e ajudar a executar.

PrismaCore: Mod de expansão de comandos.
Vanilla: Funcionam independente de mods estarem ou não instalados.

---

## 1. Comando `sayadmin` (PrismaCore)

Descrição:
Envia uma mensagem privada para todos os jogadores que atendem ao nível mínimo de permissão para recebimento.

Parâmetros e funcionamento:
O comando é dividido em 4 partes:

1. Comando.
2. Nome de exibição. Entre aspas se usar espaços ou tag de cores.
3. Nível de permissão alcançado (0-99). No jogo a permissão vai de 0 a 1000, mas somente duas casas decimais podem ser configuradas nesse comando. O servidor precisa implementar 99 como padrão pra novos jogadores ou eles não vão receber a mensagem. 0 é o nivel de admin.
4. Mensagem.

Sintaxe:
```text
sayadmin "<chatName>" <levelReceipients> "<message>"
```

Exemplo prático:
```text
sayadmin "[39FF14]Alita[-]" 0 "Siga as Regras! Monitorando..."
```

## 2. Comando `llp` (Vanilla)

Descrição:
Lista os blocos de proteção ativos e suas respectivas coordenadas.

Exemplo de resultado:
```text
Player "JogadorComMultiplasBases (EOS_0002e8257f9647c087bf3edcc36f55e4)" owns 3 keystones (protected: True, current hardness multiplier: 20)
(459, 38, 743)
(344, 93, 750)
(515, 77, 1)
Player " (EOS_00028ecb0afd48e2be8102f4e1624b71)" owns 1 keystones (protected: False, current hardness multiplier: 1)
(476, 61, 579)
Player " (EOS_000242b8dbd4427a8aebd0780ee0580a)" owns 1 keystones (protected: False, current hardness multiplier: 1)
(489, 71, 336)
Player "JogadorOffline (EOS_00025e8f622e40bea47f21539033738e)" owns 1 keystones (protected: True, current hardness multiplier: 6.66609)
(528, 76, 531)
```
OBS: Não é possivel definir se existe ou não quebra de linha real, pois copiar e colar pode resultar em colagem de todo o conteudo em uma única linha, mas na interface do app e do console de jogo esta como no exemplo.

Explicação do resultado:

1. Começa chamando pelo jogador com sua ID, Player "NomeJogador (ID EOS)".
2. Comunica quantas bases ele tem `owns 1 keystones`.
3. Comunica a situação da proteção e seu multiplicador entre () de acorodo com a configuração do servidor. Inativo muito tempo perde proteção, e degradação ativa reduz o multiplicador com o tempo.
4. Comunica as coordenadas de cada bloco de proteção entre ().

