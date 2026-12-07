# Alarme perimetral de 4 zonas (G6)

Projeto Final de Sistemas Embarcados, Universidade Presbiteriana Mackenzie, Prof. Newton Licciardi. Apresentação em 10/12/2026.

Uma casa em maquete com quatro zonas e dois sensores por zona. O FPGA (Basys 3) decide o alarme sozinho, em tempo determinado. A ESP32 e a nuvem só supervisionam, guardam o histórico e levam pedidos de arme e desarme: sem internet, o alarme continua funcionando.

![Arquitetura: sensores, FPGA, saídas, ESP32, Adafruit IO, backend e painel](docs/figuras/relatorio/image1.png)

## Estrutura

| Pasta | Conteúdo |
| --- | --- |
| [`fpga/`](fpga) | VHDL dos blocos (novos e das aulas), Block Design em Tcl, `.bd` e PDF, `pinos.xdc`, testbenches e teste de pinos |
| [`esp32/`](esp32) | Firmware da ESP32 (Arduino IDE) e testes no PC |
| [`backend/`](backend) | Coletor MQTT, API, banco, alertas, estatísticas e agente (Python) |
| [`app/`](app) | Painel web (HTML, CSS e JavaScript), servido pelo backend |
| [`maquete/`](maquete) | Arquivos de impressão (STL), fonte CAD, manual de montagem, guia de solda e visão geral dos fios |
| [`docs/`](docs) | Relatório, uso na Basys e explicação dos blocos do FPGA |

A aplicação do painel ([`app/`](app), com o [LEIAME](app/LEIAME.md)) está em construção (falta testar num celular de verdade, pelo túnel https, e a voz): login, estado da central, arme e desarme (com a lista dos últimos comandos), histórico de eventos (com filtros e a marca de teste), números (estatísticas por zona e período), agente por texto e por voz (pergunta, resposta com as consultas que a produziram e proposta de comando com Confirmar; a voz usa o microfone do navegador, só em `localhost` ou https, e o celular abre o painel pelo túnel da Cloudflare) e aviso de disparo em qualquer aba do painel (faixa, som e vibração, com a página aberta e visível; fora dela valem o e-mail e o WhatsApp) prontos, em `http://localhost:8000`.

## Como reproduzir

1. **Teste de pinos:** [`fpga/etapa0_teste_pinos/LEIAME.txt`](fpga/etapa0_teste_pinos/LEIAME.txt).
2. **Bitstream:** Vivado 2018.2 com `fpga/scripts/cria_projeto.tcl`; detalhes em [`fpga/LEIAME.txt`](fpga/LEIAME.txt).
3. **Solda e montagem:** [guia de solda](maquete/guia-de-solda.md), [arquivos de impressão](maquete/impressao/LEIAME.txt) e [manual de montagem](maquete/manual-de-montagem.md).
4. **Firmware:** copie `segredos_exemplo.h` para `segredos.h` e siga [`esp32/LEIAME.txt`](esp32/LEIAME.txt).
5. **Backend:** copie `.env.exemplo` para `.env` e siga [`backend/LEIAME.md`](backend/LEIAME.md).
6. **Aplicação:** com o backend rodando, abra `http://localhost:8000`; para o celular, `cloudflared tunnel --url http://localhost:8000` imprime o endereço https. As telas, as rotas e o túnel estão em [`app/LEIAME.md`](app/LEIAME.md).
7. **Uso:** [como usar o alarme na Basys](docs/como-usar.md).

Nenhuma chave vai para o repositório: `segredos.h` e `.env` ficam só na máquina de cada um.

## Testes

| Parte | Como rodar | Resultado |
| --- | --- | --- |
| FPGA | `bash fpga/ferramentas/roda_tudo.sh` (GHDL) | 167 casos, [`fpga/sim/RESULTADO.txt`](fpga/sim/RESULTADO.txt) |
| Firmware | `bash esp32/testes_pc/roda_testes.sh` (g++) | 140 casos, [`esp32/testes_pc/RESULTADO.txt`](esp32/testes_pc/RESULTADO.txt) |
| Backend | `cd backend && python -m pytest testes` | 53 testes |

## Documentação

- [Relatório](docs/relatorio.md): MEFs, temporizações, testes e decisões de projeto.
- [Por dentro do alarme](docs/por-dentro-do-alarme.md): o que cada bloco do FPGA faz.
- [Visão geral dos fios](maquete/visao-geral-dos-fios.md): do sensor até a Basys, em figuras.
- Vídeo no YouTube: a preencher.

## Como contribuir

- O que falta está nas [issues](https://github.com/mo-bruno/alarme-sistemas-embarcados/issues), com um [índice na #62](https://github.com/mo-bruno/alarme-sistemas-embarcados/issues/62). Uma issue por PR, sempre numa branch, nunca direto na `main`.
- Todo PR roda os testes das três partes e recebe uma revisão do Claude. Para pedir algo ao Claude numa issue ou num PR, comente `@claude` e o pedido.
- As regras de código e de revisão estão no [CLAUDE.md](CLAUDE.md).

## Grupo

Bruno Marques de Oliveira, Cauê Adaniya, Rafael Benites e Sabrina.
