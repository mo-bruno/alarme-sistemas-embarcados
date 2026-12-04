# Alarme perimetral G6: guia para o Claude

Projeto Final de Sistemas Embarcados (Mackenzie, Prof. Newton Licciardi), com apresentação em 10/12/2026. É uma casa em maquete com 4 zonas e 2 sensores por zona. O FPGA (Basys 3) decide o alarme sozinho. A ESP32, a nuvem (Adafruit IO), o backend e o agente só observam, guardam e pedem; sem internet, o alarme continua funcionando.

Requisitos, MEFs, tempos e decisões estão em `docs/relatorio.md`. O que falta fazer está na issue #62.

## Testes

Rodar antes de abrir PR. A CI roda os três em todo PR.

| Parte | Comando | Hoje |
|---|---|---|
| FPGA | `bash fpga/ferramentas/roda_tudo.sh` (GHDL 4) | 167 casos |
| Firmware | `bash esp32/testes_pc/roda_testes.sh` (g++) | 140 casos |
| Backend | `cd backend && python -m pytest testes` | 49 testes |

## Regras por pasta

**fpga/**: Basys 3 (xc7a35tcpg236-1), Vivado 2018.2, VHDL-93.
- Estilo das aulas: código simples, sem generics, sem packages e sem abstração que o grupo não saiba explicar na arguição.
- Comentários sem acento (ASCII).
- Um clock só, de 100 MHz. Tempo se conta com os pulsos de habilitação do bloco `tempo` (1 ms e 1 s) ou com ciclos de clock, nunca com clock derivado.
- `aulas/` são os blocos das aulas e não mudam.
- Ligações do Block Design: editar a lista em `ferramentas/gera_topo.py` e rodar o script. Ele refaz `scripts/monta_bd.tcl`, `topo/alarme_top.vhd` e `scripts/ligacoes.txt`, que não se editam à mão. Pinos só em `scripts/pinos.xdc`.
- Comportamento novo ou bug corrigido ganha caso no testbench em `sim/`, e o caso tem de falhar com o código antigo.
- `PROTOCOLO_ESP32.txt` é o contrato com a ESP32: mudou de um lado, muda do outro e nos testes dos dois.

**esp32/**: Arduino IDE 2.x, ESP32 DevKit (WROOM), um `.h` por assunto. O `segredos.h` nunca vai para o git; só o `segredos_exemplo.h`.

**backend/**: Python 3.11+, Starlette, SQLite e paho-mqtt, sem ORM. Rota ou regra nova ganha teste em `testes/`. O agente só chama ferramentas e só propõe comando: quem executa é o usuário, confirmando no app. O `.env` nunca vai para o git.

**app/**: HTML, CSS e JavaScript puros, sem framework e sem build, servidos pelo backend. Fala só com `/api`. Um `.js` por tela.

**docs/ e maquete/**: Markdown em português. Se o PR muda um comportamento, atualiza o LEIAME da pasta e o relatório.

## Segurança

- Nenhuma chave, senha, token ou telefone no repositório, nas issues ou nos PRs.
- GPIO da Basys e da ESP32 em 3,3 V. Os 12 V ficam no estágio de potência (PC817 e MOSFET). Nunca ligar o 3,3 V de uma placa no da outra.
- Alta tensão (cerca de verdade) é extra e não entra sem aprovação do professor.

## Ao revisar um PR

Em português, curto e só o que importa, citando arquivo e linha:
1. Bug, ou requisito do enunciado quebrado: qualquer evidência dá AL na hora; sem os dois sensores até o Tcorr, DEG; falha diagnosticada não espera; atraso de 0 a 120 s; display A, d e U; o alarme funciona sem rede; comando com cmd_id e validade; desarme autenticado; o agente não executa nada.
2. Comportamento novo sem teste, ou teste que deixou de rodar.
3. Código mais complexo que o necessário ou fora das regras acima.
4. Segredo no código.
5. Documentação que o PR deixou desatualizada.

Sem elogio genérico e sem sugestão só de estilo.

## Ao implementar uma issue

Seguir os passos e o "Pronto quando" da issue. Uma issue por PR, PR pequeno, testes passando.
