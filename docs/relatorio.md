# Relatório G6 — Alarme perimetral de 4 zonas (rascunho)

## Capa e resumo

A central de alarme G6 decide no FPGA, em tempo determinado, e continua decidindo sem Wi-Fi, nuvem ou agente: a ESP32 e a nuvem só supervisionam, guardam o histórico e levam pedidos autorizados.

| Item                | Conteúdo                                                                                                                                               |
|---------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------|
| Disciplina          | Projeto Final de Sistemas Embarcados — Universidade Presbiteriana Mackenzie, Engenharia                                                                |
| Professor           | Prof. Newton Licciardi                                                                                                                                 |
| Grupo               | G6 — Bruno Marques de Oliveira (RA 10426464), Cauê Adaniya (RA a preencher), Rafael Benites (RA a preencher), Sabrina (nome completo e RA a preencher) |
| Apresentação        | 10/12/2026                                                                                                                                             |
| Repositório público | a preencher (link do GitHub)                                                                                                                           |
| Vídeo               | a preencher (link do YouTube)                                                                                                                          |

Cada uma das quatro zonas usa um par exclusivo de sensores da turma (G6: PIR + barreira óptica, reed + ultrassom, vibração + força, microfone + toque) e uma MEF própria. Qualquer evidência válida dispara o alarme da zona na hora; se o segundo sensor não confirmar dentro de Tcorr, a zona entra em modo degradado e avisa que a cobertura ficou reduzida. A MEF central conta o atraso de entrada (0 a 120 s) e aciona a sirene de 12 V e as contramedidas por estágio de potência isolado.

A ESP32 recebe o estado do FPGA por serial e GPIOs, guarda os eventos numa fila e publica por MQTT com TLS no Adafruit IO. Um backend grava o histórico sem duplicar eventos, manda o alerta do disparo, calcula as estatísticas e atende o painel e o agente por texto ou voz. O agente só consulta e propõe: quem calcula é o backend e quem confirma um comando é o usuário.

## Requisitos e arquitetura

O sistema divide a responsabilidade em quatro camadas, cada uma com um limite de confiança: o FPGA decide e aciona, a ESP32 só observa e pede, a nuvem transporta e guarda, e o agente só consulta e propõe. Se a ESP32, a rede ou o agente falharem, o alarme local continua igual.

![Arquitetura · do sensor ao painel](figuras/relatorio/image1.png)

Arquitetura · do sensor ao painel

As setas duplas têm os dois sentidos: estado e eventos sobem até o painel; os pedidos autorizados descem, e quem aceita ou recusa é a MEF central.

| Camada         | Papel no G6                                                                                   | Limite tratado                                                                                         |
|----------------|-----------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------|
| FPGA (Basys 3) | 4 MEFs de zona + MEF central, condicionamento dos 8 sensores, atraso, sirene e contramedidas  | Decide em tempo determinado, contado em ciclos do clock de 100 MHz                                     |
| ESP32          | Lê o estado do FPGA, gera os eventos, guarda numa fila e publica; leva arme e desarme ao FPGA | Pode travar: watchdog de tarefa, vigia da rede e heartbeat com reset pelo FPGA, sem desarmar a central |
| MQTT + nuvem   | Adafruit IO (MQTT com TLS) e backend próprio com banco SQLite                                 | A rede atrasa e cai: QoS 1, event_id, cmd_id com validade, fila local e aviso de central fora do ar    |
| Agente (LLM)   | Responde por texto ou voz com números calculados pelo backend e propõe comandos               | Pode errar: não calcula, não executa; o desarme exige senha no app                                     |

| Requisito do enunciado                                                                                               | Como o G6 atende                                                                          | Evidência                                     |
|----------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------|-----------------------------------------------|
| Quatro zonas com pares exclusivos                                                                                    | G6: PIR + óptico, reed + ultrassom, vibração + força, microfone + capacitivo              | Tabela de zonas; maquete                      |
| Qualquer evidência gera alarme; sem confirmação até Tcorr, modo degradado                                            | mef_zona com os seis estados do enunciado                                                 | tb_mef_zona, tb_teste_zona                    |
| Injeção de falhas por zona, com indicação de TESTE                                                                   | Bloco teste: zona em SW4–SW5, modo em SW6–SW8, aplicado com BTNR; LD11 e ponto do display | tb_teste_zona; ensaio na placa                |
| Atraso de 0 a 120 s; display A, d e U                                                                                | mef_central e painel                                                                      | tb_central, tb_painel                         |
| Alarme sonoro e duas contramedidas com estágio de potência                                                           | Sirene 12 V, estrobo e cerca por optoacoplador PC817 + módulo MOSFET                      | Ensaio com o professor (a fazer)              |
| Interface GPIO com a ESP32: dados com REQ/ACK, ARM_REQ, DISARM_REQ, CMD_ACK, heartbeat, reset por EN, MODO_DEGRADADO | Quadro serial de 13 bytes + 9 sinais no Pmod JC e no JXADC                                | tb_quadro, tb_comandos, testes do firmware    |
| Watchdog da ESP32 testado                                                                                            | Task Watchdog de 8 s, vigia da rede de 90 s, heartbeat de 500 ms vigiado pelo FPGA        | Testes do firmware no PC; recuperação a medir |
| MQTT com TLS, autenticação, QoS 1, event_id, cmd_id e fila                                                           | Firmware e backend                                                                        | Testes do firmware e do backend               |
| Histórico com os campos pedidos, sem duplicar, incidente único                                                       | Backend com SQLite                                                                        | 53 testes do backend                          |
| Alerta do disparo ao usuário                                                                                         | E-mail (SMTP) e WhatsApp (CallMeBot), uma vez por incidente                               | Teste do backend; envio real a fazer          |
| Painel em PC e celular, histórico, estatísticas, voz                                                                 | API pronta; app: login, estado, comandos, aviso, histórico, números, agente, voz, túnel   | A completar                                   |
| Operação local sem internet                                                                                          | O FPGA não depende da ESP32 para decidir                                                  | Ensaio a fazer                                |

## Zonas e sensores

Cada zona junta dois sensores de natureza diferente, para que uma invasão real acuse os dois e uma falha de sensor acuse só um. O condicionamento fica em um bloco por zona (cond_z1 a cond_z4), que entrega à MEF os sinais A e B já limpos, a falha F, o diagnóstico concluído e o Tcorr da zona.

| Zona | Cômodo     | Sensor A                                                     | Sensor B                                                                    | Condicionamento                                                                                                      | Tcorr | Falha F                                                              |
|------|------------|--------------------------------------------------------------|-----------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------|-------|----------------------------------------------------------------------|
| Z1   | Hall       | PIR HC-SR501 (nível alto com movimento)                      | Barreira óptica: laser KY-008 + módulo LDR (nível alto com o feixe cortado) | Filtro de nível de 20 ms nos dois                                                                                    | 2 s   | Laço de presença do conector aberto                                  |
| Z2   | Sala       | Reed MC-38 da porta (nível alto com a porta aberta, pull-up) | Ultrassom HC-SR04: acusa com 3 leituras seguidas fora de d0 ± 2 cm          | Reed: filtro de 20 ms. Ultrassom: TRIG de 10 µs a cada 0,1 s, d0 gravado com BTNL; ECHO de 5 V por divisor 1 k / 2 k | 3 s   | Laço aberto ou 10 leituras idênticas (1 s sem eco ou sensor travado) |
| Z3   | Quarto     | Vibração SW-420 na janela (pulsos)                           | Força FSR402 no piso, por comparador (nível baixo ao pisar)                 | Vibração: 3 pulsos em 200 ms, evidência guardada 11 s. Força: filtro de 20 ms, invertido                             | 10 s  | Laço de presença aberto                                              |
| Z4   | Escritório | Microfone HW-484 (pulso para baixo)                          | Toque TTP223 no objeto protegido (nível alto ao tocar)                      | Som: 1 pulso em 200 ms, guardado 11 s, ignorado com a sirene ligada e por 0,5 s depois. Toque: filtro de 20 ms       | 10 s  | Laço de presença aberto                                              |

- **Diagnóstico concluído:** só a zona 2 espera, porque não arma sem a referência d0 do ultrassom; as outras ficam prontas ao ligar.

- **Laço de presença:** cada conector de zona liga um pino do FPGA ao GND (pres1 a pres4). Sem o cabo, o pino sobe por pull-up e a zona entra em falha. É o diagnóstico de conexão separado da comunicação que o enunciado pede.

- **Proteção elétrica:** resistor de 1 k em série em todo sinal de sensor; todos os sinais chegam à Basys em 3,3 V (o ECHO de 5 V passa pelo divisor).

- **Polaridades:** PIR, barreira, reed, vibração e microfone foram medidas em 30/11. Força e toque se confirmaram na placa em 2/12: com a polaridade trocada, as zonas 3 e 4 teriam evidência em repouso e o arme seria recusado, e as duas armaram. As zonas 1 a 3 funcionaram; a zona 4 revelou o defeito descrito em Testes e resultados.

- **Toque:** a zona dispara quando alguém toca o objeto. O TTP223 recalibra a referência depois de cerca de 4 s sem toque, então “tirar o objeto” não daria um sinal confiável.

## MEF da zona

A mesma MEF (mef_zona.vhd) é usada quatro vezes, com os seis estados do enunciado: o alarme da zona (AL) sobe na primeira evidência e, se o segundo sensor não confirmar até Tcorr, a zona vai para alarme degradado (DEG = 1). R e U do enunciado são aqui os sensores A e B qualificados; o teste injetado entra por OU em A, B e F.

![MEF da zona · 6 estados, usada nas 4 zonas](figuras/relatorio/image2.png)

MEF da zona · 6 estados, usada nas 4 zonas

O desarme vale de qualquer estado dentro da caixa de central armada; a chave da zona em 0 leva qualquer estado a ISOLADA.

| Código | Estado    | Quando                                            | AL  | DEG |
|--------|-----------|---------------------------------------------------|-----|-----|
| 000    | ISOLADA   | Chave da zona em 0                                | 0   | 1   |
| 001    | MONITORA  | Central desarmada                                 | 0   | F   |
| 010    | VIGIA     | Armada, sensores em repouso                       | 0   | F   |
| 011    | CONFIRMA  | Um sensor acusou; conta o tempo até Tcorr         | 1   | 0   |
| 100    | AL_NORMAL | Os dois sensores acusaram dentro do prazo         | 1   | 0   |
| 101    | AL_DEG    | Só um acusou até Tcorr, ou há falha com evidência | 1   | 1   |

A tabela de transições segue a ordem de prioridade do código: a primeira linha que valer, de cima para baixo, decide o próximo estado no mesmo ciclo de clock.

| Prioridade | Estado atual                       | Condição                                       | Próximo estado | Ação                                       |
|------------|------------------------------------|------------------------------------------------|----------------|--------------------------------------------|
| 1          | Qualquer                           | EN = 0 (chave da zona)                         | ISOLADA        | Zera o contador                            |
| 2          | ISOLADA                            | Central desarmada                              | MONITORA       | —                                          |
| 3          | MONITORA                           | Arme aceito, diagnóstico concluído e A = B = 0 | VIGIA          | —                                          |
| 4          | VIGIA, CONFIRMA, AL_NORMAL, AL_DEG | Desarme                                        | MONITORA       | Solta o AL, zera o contador                |
| 5          | VIGIA                              | F = 1 e (A ou B)                               | AL_DEG         | Guarda o DEG, sem esperar Tcorr            |
| 6          | VIGIA                              | A = B = 1                                      | AL_NORMAL      | —                                          |
| 7          | VIGIA                              | A ou B (um só)                                 | CONFIRMA       | Contador = 0                               |
| 8          | CONFIRMA                           | F = 1                                          | AL_DEG         | Guarda o DEG (o AL já está retido)         |
| 9          | CONFIRMA                           | A = B = 1 e contador ≤ Tcorr                   | AL_NORMAL      | Para a contagem                            |
| 10         | CONFIRMA                           | Contador ≥ Tcorr                               | AL_DEG         | Guarda o DEG; a ESP32 recebe o evento      |
| 11         | CONFIRMA                           | Nenhuma das anteriores                         | CONFIRMA       | Soma 1 a cada ms, com A, B ou nenhum ativo |
| 12         | AL_NORMAL                          | F = 1                                          | AL_DEG         | Guarda o DEG                               |
| —          | AL_DEG                             | —                                              | AL_DEG         | Fica até o desarme                         |

- **No limite, a confirmação vence:** a linha 9 vem antes da 10, então A = B = 1 exatamente em Tcorr ainda dá alarme normal, como pede o enunciado.

- **A contagem não reinicia:** trocar de sensor (01 para 10) ou voltar a 00 dentro de CONFIRMA só continua a contar (linha 11).

- **Falha não espera:** com F = 1, qualquer evidência vai direto a AL_DEG (linhas 5, 8 e 12). Em MONITORA e VIGIA, a falha acende o DEG sem alarme.

- **Retido até quando:** o AL fica retido até o desarme. O DEG de um alarme degradado fica retido até o reconhecimento (BTNC), que só vale como teste válido: central desarmada, F = 0 e os dois sensores em repouso.

- **Por que Tcorr de segundos e não 0,1 s:** os dois sensores de uma zona olham coisas diferentes (porta e distância, janela e piso), e uma pessoa leva segundos para ir de um ao outro. Com 0,1 s, quase toda invasão real terminaria degradada. Nas zonas 1 e 2 ficaram 2 s e 3 s. Nas zonas 3 e 4 o valor subiu para 10 s no ensaio da maquete, em 10/12: entre a batida na janela e o pé no piso, ou entre o som e o toque no objeto, 2 s não bastavam.

## MEF da central

A MEF central (mef_central.vhd) recebe os quatro AL das zonas, os pedidos de arme e desarme (botões da Basys ou ESP32) e o atraso das chaves, e controla o disparo. O desarme vale em qualquer estado e tem a maior prioridade.

![MEF da central · 4 estados](figuras/relatorio/image3.png)

MEF da central · 4 estados

Com o atraso em 0, a central pula o ATRASO e vai de ARMADA direto para DISPARO.

| Código | Estado    | Display                          | Saídas                                                                         |
|--------|-----------|----------------------------------|--------------------------------------------------------------------------------|
| 00     | DESARMADA | d + distância do ultrassom em cm | Zonas em MONITORA                                                              |
| 01     | ARMADA    | A                                | Zonas vigiando                                                                 |
| 10     | ATRASO    | A + segundos que faltam          | Saídas desligadas, contagem regressiva                                         |
| 11     | DISPARO   | U + primeira zona                | Sirene, estrobo e cerca ligados até o desarme (a névoa só acende um indicador) |

| Prioridade | Estado atual | Condição                            | Próximo estado | Ação                                                       |
|------------|--------------|-------------------------------------|----------------|------------------------------------------------------------|
| 1          | Qualquer     | Desarme (BTND ou DISARM_REQ)        | DESARMADA      | Zera atraso e primeira zona; responde aceito               |
| 2          | DESARMADA    | Arme (BTNU ou ARM_REQ) e pode armar | ARMADA         | Responde aceito                                            |
| 3          | DESARMADA    | Arme e não pode armar               | DESARMADA      | Responde recusado                                          |
| 4          | ARMADA       | Algum AL e atraso = 0               | DISPARO        | Guarda a primeira zona                                     |
| 5          | ARMADA       | Algum AL e atraso \> 0              | ATRASO         | Guarda a primeira zona; contador = atraso, no máximo 120 s |
| 6          | ATRASO       | Contador = 0                        | DISPARO        | —                                                          |
| 7          | ATRASO       | Pulso de 1 s                        | ATRASO         | Contador − 1                                               |
| —          | DISPARO      | —                                   | DISPARO        | Fica até o desarme                                         |

- **Pode armar** quando há ao menos uma zona habilitada e nenhuma zona habilitada está com evidência (porta aberta, por exemplo) ou sem diagnóstico. Uma zona com falha arma: fica com DEG aceso e qualquer evidência dela vai direto a AL_DEG.

- **Todo pedido tem resposta:** o pulso feito sai junto com aceito ou recusado e vira o CMD_ACK e o CMD_RES da ESP32. Arme com a central já armada responde aceito sem mudar nada.

- **Duas zonas no mesmo ciclo:** a primeira zona registrada é a de menor número.

- **Atraso de 0 a 120 s:** vem de SW9 a SW15 em binário; acima de 120 vale 120; com 0 o disparo sai no ciclo seguinte ao AL. Alarmes de outras zonas durante o atraso não mudam a contagem.

- **Precisão do atraso:** o pulso de 1 s corre livre, então um atraso de N s dura entre N − 1 e N s. Para contar exatamente, o contador teria de partir na entrada em ATRASO (contar ms dentro da MEF).

## Temporizações

Todo tempo do FPGA é contado no mesmo clock de 100 MHz (10 ns), por dois pulsos de habilitação do bloco tempo: um a cada 1 ms e um a cada 1 s. Só o estrobo conta os ciclos de 10 ns direto, porque 30 Hz pede meio período de 16,67 ms, que não cabe em ms inteiros. Pelo código, a latência do sensor até a sirene, com atraso zero, é de cerca de 20 ms nos sensores com filtro e de 0,3 a 0,4 s no ultrassom; essas duas medidas ainda serão feitas com osciloscópio.

| Tempo ou limite                                                                      | Valor                                                                                                                                 | Onde muda                     | Verificado por                                   |
|--------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------|-------------------------------|--------------------------------------------------|
| Clock                                                                                | 100 MHz; create_clock de 10 ns                                                                                                        | pinos.xdc                     | WNS de 2,436 ns no Vivado                        |
| Filtro de nível (PIR, barreira, reed, força, toque, laços, botões, pedidos da ESP32) | 20 ms estável                                                                                                                         | filtro.vhd                    | tb_sensores                                      |
| Sensor de pulso (vibração, som)                                                      | Janela de 200 ms; mínimo 3 pulsos (vibração) e 1 (som); evidência guardada 11 s                                                       | pulsos.vhd, cond_z3, cond_z4  | tb_sensores                                      |
| Ultrassom                                                                            | TRIG de 10 µs a cada 0,1 s; 3 leituras fora de d0 ± 2 cm; travado com 10 leituras iguais (1 s)                                        | disparo.vhd (aula), cond_z2   | tb_ultrassom                                     |
| Tcorr                                                                                | Z1 2 s, Z2 3 s, Z3 10 s, Z4 10 s                                                                                                      | cond_z1 a cond_z4             | tb_mef_zona, tb_teste_zona                       |
| Atraso de entrada                                                                    | 0 a 120 s pelas chaves; dura de N − 1 a N s                                                                                           | mef_central                   | tb_central                                       |
| Microfone ignorado                                                                   | Sirene ligada + 0,5 s                                                                                                                 | cond_z4 (eco_sirene)          | tb_zona4                                         |
| Estrobo                                                                              | 30 Hz (16,67 ms aceso, 16,67 ms apagado), contado em ciclos de 10 ns                                                                  | atuadores.vhd (meio_estrobo)  | tb_central e tb_alarme_top; osciloscópio a medir |
| Cerca                                                                                | 1 pulso por segundo, 150 ms                                                                                                           | atuadores.vhd (largura_cerca) | tb_central; osciloscópio a medir                 |
| Quadro serial                                                                        | 115200 bps, 13 bytes (cerca de 1,1 ms); a cada mudança e 1 vez por segundo                                                            | quadro.vhd                    | tb_quadro                                        |
| Pedido da ESP32                                                                      | A ESP32 desiste depois de 500 ms sem CMD_ACK                                                                                          | firmware                      | Testes do firmware                               |
| Heartbeat                                                                            | Borda a cada 500 ms. Sem borda por 3 s: LD15 apaga e o FPGA recusa pedidos. Mais 10 s: pulso de 200 ms no reset da ESP32, até 3 vezes | comandos.vhd; firmware        | tb_comandos                                      |
| Watchdogs da ESP32                                                                   | Tarefa crítica: 8 s. Tarefa da rede: 90 s                                                                                             | firmware (vigia.h)            | Testes do firmware; recuperação a medir          |
| Publicação                                                                           | No máximo 24 por minuto (o plano gratuito aceita 30); estado no máximo a cada 2 s; fila de 32 eventos                                 | firmware                      | Testes do firmware                               |
| Conexão                                                                              | Mensagem a cada 20 s; sem mensagem por 50 s = central fora do ar                                                                      | firmware; backend             | Testes do firmware e do backend                  |
| Reconexão MQTT                                                                       | Espera de 5 a 60 s, crescente                                                                                                         | firmware                      | Testes do firmware                               |
| Validade do comando                                                                  | 30 s criada pelo backend (o firmware aceita até 300 s); sem resposta até a validade + 5 s = sem confirmação                           | backend (config.py)           | Testes do backend                                |
| Alerta                                                                               | Só para disparo com até 10 min, para um evento antigo recuperado não mandar alerta atrasado                                           | backend (config.py)           | Testes do backend                                |

O enunciado pede também o teste dos limites de 0 e 120 s e de duas zonas disparando no mesmo ciclo. Os três casos estão no tb_central (o de duas zonas foi acrescentado em 3/12: com as zonas 2 e 4 juntas, a primeira registrada é a 2) e entram no roteiro de ensaios na placa.

## FPGA e Block Design

O alarme roda numa Basys 3 (Artix-7 xc7a35tcpg236-1), no Vivado 2018.2. O Block Design “alarme” liga 21 módulos VHDL no IP Integrator, foi montado pelos scripts cria_projeto.tcl e monta_bd.tcl, e o bitstream de 1/12 saiu dele, com o wrapper como topo.

| Etapa                      | Módulos no Block Design                           | Função                                                                               |
|----------------------------|---------------------------------------------------|--------------------------------------------------------------------------------------|
| Tempo e entradas           | tempo, chaves, botoes                             | Pulsos de 1 ms e 1 s; separa as 16 chaves (zonas, teste, atraso); filtra os 5 botões |
| Ultrassom (blocos da aula) | disparo, Mede, gerador_cte                        | TRIG, largura do eco em ciclos de 10 ns, distância em cm para o display              |
| Condicionamento            | cond_z1, cond_z2, cond_z3, cond_z4                | Sinais A, B, F, diagnóstico e Tcorr de cada zona (usam filtro e pulsos por dentro)   |
| Decisão                    | zona1 a zona4 (mef_zona), central_0 (mef_central) | As cinco MEFs                                                                        |
| Saídas locais              | atuadores, teste, painel, DISP                    | Sirene, estrobo, cerca e névoa; injeção de falhas; display e LEDs                    |
| ESP32                      | quadro, comandos                                  | Quadro serial com REQ/ACK; pedidos, heartbeat e reset                                |

Nada no Block Design depende de relógio derivado: todos os blocos usam o clock de 100 MHz e avançam nos pulsos de habilitação (só o estrobo conta os ciclos direto), o que deixa uma única restrição de clock (create_clock de 10 ns no pinos.xdc). O mesmo circuito existe em VHDL puro (topo/alarme_top.vhd), usado na simulação do alarme inteiro e como plano B.

| Conector              | Pinos (Basys) e sinais                                                                                                                        |
|-----------------------|-----------------------------------------------------------------------------------------------------------------------------------------------|
| Pmod JA (zonas 1 e 2) | JA1 J1 PIR · JA2 L2 barreira · JA3 J2 laço Z1 · JA4 G2 laser · JA7 H1 reed · JA8 K2 ECHO · JA9 H2 laço Z2 · JA10 G3 TRIG                      |
| Pmod JB (zonas 3 e 4) | JB1 A14 vibração · JB2 A16 força · JB3 B15 laço Z3 · JB7 A15 som · JB8 A17 toque · JB9 C15 laço Z4                                            |
| Pmod JC (ESP32)       | JC1 K17 DADOS_TX · JC2 M18 EVT_REQ · JC3 N17 CMD_ACK · JC4 P18 CMD_RES · JC7 L17 EVT_ACK · JC8 M19 ARM_REQ · JC9 P17 DISARM_REQ · JC10 R18 HB |
| JXADC (saídas)        | JXADC1 J3 MODO_DEG · JXADC2 L3 REINICIA_ESP · JXADC7 K3 sirene · JXADC8 M3 estrobo · JXADC9 M1 névoa (sem fio) · JXADC10 N1 cerca             |

**Estágio de potência.** Cada saída (sirene, estrobo, cerca) acende o LED de um optoacoplador PC817 por 330 Ω; o transistor do PC817 leva os 12 V ao gatilho de um módulo MOSFET, com 10 k do gatilho ao GND dos 12 V para a carga ficar desligada com a Basys solta. O GND da Basys e o dos 12 V não se encontram. A fonte de 12 V tem pelo menos 2 A.

| Saída          | Carga no protótipo                                                                                                                                     | Comando                                                                           |
|----------------|--------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------|
| Sirene         | Sirene de 12 V                                                                                                                                         | Ligada direto durante o disparo                                                   |
| Estrobo        | Fita de LED de 12 V em 6 fileiras paralelas; uma fileira mediu 0,177 A, então as 6 somam cerca de 1,06 A, ou 12,7 W (o enunciado pede pelo menos 10 W) | 30 Hz gerados no FPGA, sem 555                                                    |
| Cerca          | Carga de baixa tensão, como pede o ensaio da interface                                                                                                 | 1 pulso de 150 ms por segundo, sinal de habilitação para um energizador comercial |
| Névoa          | Sem carga (só indicação)                                                                                                                               | Mesma lógica do disparo                                                           |
| Reset da ESP32 | PC817 entre o EN e o GND da ESP32                                                                                                                      | Pulso de 200 ms vindo do bloco comandos                                           |

**Painel local.** SW0–SW3 habilitam as zonas; SW4–SW8 escolhem a zona e o modo de teste; SW9–SW15 dão o atraso. BTNU arma, BTND desarma, BTNC reconhece o DEG, BTNL grava o d0 do ultrassom e BTNR aplica o teste. O display mostra d, A ou U; LD0–LD3 são os alarmes das zonas, LD4–LD7 os DEG, LD8–LD11 armada, atraso, disparo e teste, LD14 o modo degradado e LD15 a ESP32 viva.

**Validação e timing.** Em 4/12 o Validate Design do Block Design “alarme” passou sem erros nem critical warnings, e a implementação fechou com WNS de 2,436 ns, WHS de 0,074 ns, TNS e THS de 0 ns e nenhum endpoint falhando (“All user specified timing constraints are met”). Os prints estão em [validacao.png](figuras/vivado/validacao.png) e [timing.png](figuras/vivado/timing.png), e o `.bd` gerado pelo Vivado está em `fpga/bd/alarme.bd`.

**Pendências do FPGA.** Confirmar com o professor se o Block Design só com módulos VHDL atende ao slide 5, que cita Clocking Wizard, Binary Counter, Utility Vector Logic, Concat, Slice e ILA; se ele pedir IPs da Xilinx, uma ILA nos sinais de sensor e sirene também serviria para mostrar a latência na tela.

## Comunicação FPGA ↔ ESP32 e firmware

A ESP32 só observa e pede: ela recebe o estado completo do FPGA por um quadro serial e leva ao FPGA os pedidos de arme e desarme, que a MEF central aceita ou recusa. Se a ESP32 reiniciar, o próximo quadro já traz tudo de novo.

| Sinal               | Sentido                     | Função                                                                           |
|---------------------|-----------------------------|----------------------------------------------------------------------------------|
| DADOS_TX            | FPGA → ESP32 (GPIO14)       | Quadro serial de 13 bytes, 115200 bps                                            |
| EVT_REQ / EVT_ACK   | FPGA → ESP32 / ESP32 → FPGA | O estado mudou; a ESP32 confirma com um pulso de 1 ms depois de um quadro válido |
| ARM_REQ, DISARM_REQ | ESP32 → FPGA                | Pedido autorizado pela aplicação, segurado até a resposta                        |
| CMD_ACK + CMD_RES   | FPGA → ESP32                | Pedido processado; 1 = aceito, 0 = recusado                                      |
| HB                  | ESP32 → FPGA (GPIO13)       | Heartbeat: o pino inverte a cada 500 ms                                          |
| MODO_DEG            | FPGA → ESP32                | Em 1 enquanto houver zona degradada ou isolada                                   |
| REINICIA_ESP        | FPGA → PC817 no EN da ESP32 | Reset externo quando o heartbeat para                                            |

Todos os sinais passam por resistor de 1 k em série e as entradas do FPGA têm pull-down (com a ESP32 desligada, ficam em 0). O GND é comum entre a Basys e a ESP32, mas os 3,3 V de cada uma nunca se juntam.

| Byte   | Conteúdo do quadro                                                                                                                 |
|--------|------------------------------------------------------------------------------------------------------------------------------------|
| 0      | Cabeçalho 0xA5                                                                                                                     |
| 1      | Sequência (0 a 255)                                                                                                                |
| 2      | Central: estado (2 bits), modo degradado, teste, primeira zona (3 bits)                                                            |
| 3 a 10 | Dois bytes por zona: estado da MEF (3 bits), DEG, falha, habilitada, A e B já acusaram desde o arme; zona em teste e modo de teste |
| 11     | Segundos que faltam do atraso                                                                                                      |
| 12     | XOR dos bytes 0 a 11 (quadro com XOR errado é descartado)                                                                          |

**Comando, passo a passo.** A ESP32 sobe ARM_REQ (ou DISARM_REQ); o FPGA filtra 20 ms, passa o pedido à central e responde CMD_ACK com CMD_RES; a ESP32 lê o resultado e solta a linha; o FPGA solta o CMD_ACK. O FPGA ignora o pedido se o heartbeat estiver parado ou se as duas linhas estiverem em 1, e a ESP32 desiste depois de 500 ms sem resposta.

**Firmware.** Duas tarefas que só conversam por filas: a crítica, com um ciclo por milissegundo, recebe os quadros, confirma o EVT_ACK, gera o heartbeat e faz os pedidos; a da rede cuida do Wi-Fi, do relógio (NTP) e do MQTT. Assim a rede pode demorar ou cair sem atrasar a conversa com o FPGA. Cada diferença entre dois quadros vira um evento numerado.

| Mecanismo          | Como funciona                                                                                                                                                                                     |
|--------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Identificadores    | event_id = b(boot)-(número), nunca se repete; incident_id = b(boot)-i(número), do primeiro alarme de zona até o desarme                                                                           |
| Hora do evento     | Hora do NTP; sem relógio, vai 0 e o campo espera_ms permite ao backend calcular a hora pela chegada                                                                                               |
| MQTT               | TLS em io.adafruit.com:8883 com o certificado do servidor conferido, usuário e chave, QoS 1, sessão limpa                                                                                         |
| Fila e limite      | Fila de 32 eventos; no máximo 24 publicações por minuto. Fila cheia: saem os mais antigos e a contagem vai no campo perdidos                                                                      |
| Comandos           | Validade de até 300 s; vencido, sem relógio, inválido ou ocupado não chegam ao FPGA. O mesmo cmd_id devolve o resultado conhecido (repetido = 1) sem pedir de novo                                |
| Watchdog interno   | Task Watchdog de 8 s na tarefa crítica; a tarefa crítica reinicia a ESP32 se a da rede ficar 90 s sem dar uma volta                                                                               |
| Watchdog externo   | O FPGA vigia o heartbeat: 3 s sem borda, apaga o LD15 e recusa pedidos; mais 10 s, reinicia a ESP32 (até 3 vezes)                                                                                 |
| Depois de um reset | Guarda o motivo e o número do boot, relê o estado do FPGA no primeiro quadro (evento sincronizou), reconecta e não executa comando antigo (sessão limpa + validade). A central não muda de estado |
| Rede fora do ar    | Reconexão com espera de 5 a 60 s; mensagem de conexão a cada 20 s para o backend saber que a central está no ar                                                                                   |

O firmware foi testado no PC (8 cenários, 140 casos), inclusive com 14 quadros reais gerados pela simulação do VHDL. Falta compilá-lo e gravá-lo numa ESP32 de verdade e conferir qual raiz de certificado o io.adafruit.com usa hoje (o firmware leva seis raízes comuns).

## Nuvem, backend e aplicação

A nuvem é o Adafruit IO Free e um backend próprio em Python. O painel e o agente conversam só com o backend, com login; a chave do Adafruit IO fica no backend e na ESP32 e nunca chega ao usuário, o que separa o acesso do dispositivo do acesso da pessoa.

**Adafruit IO Free.** O plano gratuito tem 10 feeds, 30 dias de histórico e 30 pontos por minuto (valores do enunciado, de 07/11/2026). O G6 usa 5 feeds: estado, eventos, comando, resposta e conexao. Os quatro feeds de zona sugeridos viraram um campo do feed estado, para gastar menos da cota.

| Parte do backend | O que faz                                                                                                                                                                                                                         |
|------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Coletor          | Assina os 4 feeds da ESP32 por MQTT com TLS (QoS 1). Ao ligar e a cada reconexão, busca no histórico HTTP do Adafruit IO o que passou enquanto estava fora                                                                        |
| Banco (SQLite)   | Eventos com event_id, incident_id, sequência, hora do evento e de recebimento, zona, tipo, estado, degradação, motivo e indicador TESTE; incidentes; comandos; mensagens de conexão                                               |
| Sem duplicar     | Evento com event_id já gravado é ignorado. No teste de rede do firmware, o evento b1-30 chegou 6 vezes e virou 1 registro                                                                                                         |
| Incidente        | A confirmação do segundo sensor e outras zonas atualizam o mesmo incidente; o disparo conta uma vez                                                                                                                               |
| Alerta           | No disparo, e-mail (SMTP) e WhatsApp (CallMeBot), uma vez por incidente, e um segundo aviso quando a zona confirma ou degrada. Texto na hora de Brasília, com \[TESTE\] quando o evento é de teste                                |
| Comandos         | Autoriza, cria cmd_id e validade de 30 s e publica por MQTT com QoS 1, esperando a confirmação do broker. Desarmar pede a senha de novo. Central sem notícia há 50 s: recusa antes de publicar                                    |
| Estatísticas     | Por zona e período: alarmes, confirmados, degradados, proporção de degradados, falhas, tempo em falha, isolamentos; disparos por incidente e proporção de disparos degradados; quedas de conexão, tempo fora e reinícios da ESP32 |
| Login            | Senha guardada como hash PBKDF2 (200 mil iterações) e token de 12 h                                                                                                                                                               |

O comando segue: painel → backend (pendente) → MQTT → ESP32 → FPGA → resposta pelo feed resposta → aceito ou recusado (ou o motivo de não ter ido ao FPGA). Sem resposta até a validade + 5 s, o painel mostra sem confirmação; uma resposta tardia ainda corrige o status. O mesmo pedido repetido pelo app devolve o mesmo comando.

**Agente.** Um modelo de linguagem (o Claude Haiku 5.5, pela API da Anthropic; o Ollama no PC do grupo fica de reserva, pela mesma interface) recebe a pergunta por texto ou voz e só pode chamar cinco ferramentas do backend: estado_atual, consultar_eventos e calcular_estatisticas (com zona e período), consultar_comandos e propor_comando. Os limites da LLM ficam no desenho:

- todo número da resposta vem de uma ferramenta, e o resultado traz o período e as horas já escritas, para o modelo não fazer contas nem converter horários;

- propor_comando só devolve uma proposta: quem executa é o usuário, confirmando no painel (desarme com senha);

- argumento errado ou ferramenta inexistente volta para o modelo como erro, e depois de 4 rodadas ele desiste;

- se o modelo estiver fora do ar, o painel e os comandos continuam funcionando.

Para “Qual zona mais entrou em modo degradado?”, o agente chama calcular_estatisticas e responde com o período, os números e uma ação, como conferir o cabo, o alinhamento ou o sensor que não acusou.

**Aplicação.** Uma página web servida pelo próprio backend (HTML, CSS e JavaScript, sem framework), com login, que abre no PC e, no celular, pelo endereço https de um túnel da Cloudflare, e fala só com a API. Prontos:
- **Estado:** a central, as quatro zonas (com o estado da MEF, os sensores que já acusaram, DEG, falha, teste e isolamento) e a conexão. A idade do dado fica sempre escrita, e sem notícia por mais de 50 s a tela fica cinza, com a faixa vermelha de central fora do ar.
- **Arme e desarme:** o desarme pede a senha de novo, e o pedido fica pendente até a central responder (aceito, recusado, vencido ou sem confirmação). A lista dos últimos 10 comandos mostra quem pediu, por onde, o caminho (MQTT ou HTTP), o cmd_id e o resultado: é a evidência de que um pedido repetido vira um comando só.
- **Aviso de disparo:** a faixa vermelha do disparo (com a primeira zona) e a de central fora do ar ficam coladas no topo, em qualquer aba do painel (Estado, Histórico, Números ou Agente), no PC e no celular; a tela lê o estado a cada 2 s mesmo com outra aba do painel aberta. Isso vale com a página aberta e visível: fora dela, o aviso é o e-mail e o WhatsApp do backend. Na virada para disparo o painel toca dois bipes e vibra o celular (o navegador só libera o som depois do primeiro toque na página, e no iPhone não vibra). A faixa fica até a central sair de disparo.
- **Histórico:** os eventos da central (`GET /api/eventos`, os 100 mais recentes) numa tabela no PC e numa lista de duas linhas no celular. Cada evento mostra a hora, a zona, o que aconteceu, o estado depois dele e o motivo, com os sensores pelo nome da zona (um disparo aparece com a primeira zona; um alarme de zona, com o sensor que acusou). DEG e TESTE saem como etiquetas rosa. Filtros: período (1, 7 ou 30 dias), zona, tipo de evento e "Mostrar eventos de teste". A lista se atualiza a cada 10 s enquanto a aba está aberta.
- **Números:** as estatísticas de `GET /api/estatisticas`, por período (1, 7 ou 30 dias, ou de uma data a outra, com o dia final inteiro) e sem os eventos de teste. Três frases dizem quantas vezes a central disparou (por incidente), a proporção de disparos em modo degradado e a zona mais degradada. Uma tabela mostra, por zona, os alarmes, os confirmados, os degradados, a proporção de degradados, as falhas, o tempo em falha e os isolamentos (no celular, cada zona vira um bloco). Embaixo, a conexão: quedas, tempo fora e reinícios da ESP32. Os números são os da API, calculados pelo backend; a tela só os escreve, e se atualiza a cada 30 s enquanto a aba está aberta.
- **Agente, por texto e por voz:** uma caixa de pergunta e o registro da conversa (`POST /api/agente`). A resposta do modelo é escrita como texto, e uma legenda diz quais consultas do backend a produziram ("Consultou: estatísticas"): é a prova de que os números vieram do backend. Quando o modelo propõe armar ou desarmar, a resposta traz um cartão com CONFIRMAR e DESCARTAR e nada é enviado antes do toque; o desarme pede a senha no próprio cartão, e o CONFIRMAR usa o mesmo caminho do botão da tela Estado, com `cmd_id` e validade. O cartão mostra o pedido pendente até a central responder. Só uma proposta fica aberta: a pergunta seguinte descarta a anterior. Se o agente está desligado (503) ou o modelo não responde (502), um aviso diz o que fazer e a pergunta continua na caixa. Testado com um modelo falso que responde no formato do chat/completions; falta testar com o modelo de verdade (#27), com dados conhecidos.
- **Voz:** um botão de microfone ao lado da caixa usa o reconhecimento de fala do navegador (Web Speech API, em português do Brasil). O texto reconhecido vai para a mesma caixa e para o mesmo `POST /api/agente`, com `origem: "voz"`; o registro marca a pergunta com "Por voz". A proposta que nasce de uma pergunta falada, quando confirmada, manda `origem: "voz"` para `POST /api/comandos`, e a lista de comandos diz "pela voz". O texto, a proposta e a confirmação são os mesmos do agente por texto: o agente só propõe e quem confirma é o usuário. Sem a API (Firefox, alguns iPhones) o botão não aparece, e o ditado do teclado do celular serve de reserva. O Chrome só libera o microfone em `localhost` ou em https: no celular, usa-se o endereço https do túnel (#29). Testado no Chrome do PC com um reconhecimento falso (o Chrome sem tela não ouve), nos dois tamanhos de tela; falta falar de verdade no celular, pelo túnel.
- **Túnel para o celular:** o Chrome só libera o microfone em `localhost` ou em https, e o `http://IP-DO-PC:8000` só abre na mesma rede. Por isso o notebook do backend liga um Quick Tunnel da Cloudflare (`cloudflared tunnel --url http://localhost:8000`), que dá um endereço `https://….trycloudflare.com` sem conta. O endereço é aleatório e muda a cada vez (é divulgado no grupo no dia), e a Cloudflare não garante que o túnel fique no ar. Quem tem o endereço vê a tela de login e a rota `/api/saude`, e pode tentar o `POST /api/login`; o resto de `/api` pede o token. Como o login não limita tentativas, a senha tem de ser uma frase longa, e a opção `--allowed-mail` da Cloudflare (`cloudflared` 2026.9.2 ou mais novo) pede antes um PIN de uso único enviado aos e-mails da lista (não testada com o painel e uma caixa de e-mail de verdade). O alarme não depende do túnel nem do painel. Testado pelo PC, pelo endereço público: o painel abre em https, o login dá o token, o estado responde 200 com o token e 401 sem ele, `window.isSecureContext` é verdadeiro e as telas Estado, Histórico e Agente carregam sem erro nem aviso de conteúdo misto. Falta abri-lo num celular de verdade, no 4G.

Faltam o teste do agente com o modelo de verdade (#27) e o teste do painel e da voz num celular de verdade, no 4G, pelo túnel (#29).

## Maquete e cabeamento

A casa é impressa em PLA numa Creality K1C (mesa de 22 × 22 cm), em peças pequenas que encaixam sem cola: base em placas, um módulo removível por zona, muro, quadro técnico em pé e a luminária do estrobo sobre a parede do fundo. Cada zona sai da casa com o seu cabo e o seu plugue, sem mexer nas outras.

| Parte                  | Como é                                                                                                                                                                                                                                                                              |
|------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Módulos dos cômodos    | Z1 hall, Z2 sala, Z3 quarto, Z4 escritório; cerca de 149 × 99 mm cada, paredes de 64 mm, assentados em baías da base com folga de 0,25 mm. Porta da sala com dobradiça; janela do quarto com folha transparente (capa de CD de 1,1 mm) presa em trilhos                             |
| Caixa de passagem      | Placa ilhada no cômodo: os fios dos sensores chegam soldados direto nos pinos e saem pelo cabo da zona; resistores do divisor do ECHO e do FSR ficam nela                                                                                                                           |
| Cabo da zona           | Cabo de rede de 8 fios (ordem T568B): 90 cm nas zonas 1 e 2, 70 cm nas zonas 3 e 4. Leva +5 V, +3,3 V e GND, os sinais A e B (na zona 2, o B é o ECHO já dividido), um fio auxiliar (o TRIG na zona 2) e fecha o laço de presença                                                   |
| Plugue da zona         | 8 pinos, etiquetado Z1 a Z4 no quadro técnico. Tirar o plugue abre o laço de presença e o FPGA acusa a falha da zona                                                                                                                                                                |
| Quadro técnico         | Basys 3 num berço de cantoneiras, com os quatro plugues Pmod (placa ilhada + barra 2 × 6) entrando pelos lados; protoboard de 830 furos como central de fiação, com os resistores de proteção e a ESP32; placa de potência, três módulos MOSFET e a entrada de 12 V do lado direito |
| Separação              | Os 12 V ficam só do lado da potência; etiquetas SINAL 3,3 V, ZONAS e POTÊNCIA 12 V no painel                                                                                                                                                                                        |
| Sirene                 | 12 V, 0,2 A, na mesa ao lado da casa, para a vibração dela não disparar o sensor da janela                                                                                                                                                                                          |
| Identificação dos fios | Fio listrado = positivo, fio liso = negativo; etiquetas nas duas pontas de cada cabo                                                                                                                                                                                                |

**Roteiro de desconexão (enunciado).** Desarmar, isolar a zona pela chave, retirar o plugue (ele leva junto a alimentação dos sensores da zona). Ao reconectar, o laço fecha, F volta a 0 e a zona volta a MONITORA; na zona 2, gravar de novo o d0 com BTNL antes de armar.

**Estado.** A placa de potência foi soldada em 2/12; a impressão da casa sai no fim de semana de 5 e 6/12. O guia de solda conta cerca de 250 pontos (placa de potência, MOSFET, plugues Pmod, cabos, caixas de passagem, rabichos e fitas), e o manual de montagem tem 21 passos ilustrados; os dois vão para o repositório.

## Testes e resultados

Os testes automáticos somam 360 casos, todos passando: 167 no FPGA, 140 no firmware e 53 no backend. Na placa, as zonas 1 a 3 já funcionaram com os sensores reais; o que só a bancada mostra (latência, frequências, watchdog, rede) está no roteiro abaixo, com a coluna do valor medido a preencher.

| Teste            | Casos | O que confere                                                                                                                                                         |
|------------------|-------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| tb_sensores      | 17    | Filtro de 20 ms (repique), janela de pulsos, evidência guardada 11 s, inibição                                                                                        |
| tb_mef_zona      | 27    | A tabela do enunciado: só A, só B, A e B no prazo, juntos, 01 → 00 → 10 sem reiniciar, falha, isolamento, reconhecimento                                              |
| tb_teste_zona    | 6     | Confirmação antes, no limite e depois do Tcorr pela injeção de falhas                                                                                                 |
| tb_ultrassom     | 13    | Mede da aula + cond_z2 com um HC-SR04 simulado: 11 cm sem evidência, 13 cm com evidência em 3 leituras, travado                                                       |
| tb_central       | 20    | Arme aceito e recusado, atraso, limites de 0 e 120 s, disparo, estrobo de 30 Hz (33,33 ms), cerca (150 ms por segundo), duas zonas no mesmo ciclo                     |
| tb_painel        | 9     | O que o display mostra em cada estado                                                                                                                                 |
| tb_quadro        | 10    | Os 13 bytes do quadro e o EVT_REQ / EVT_ACK                                                                                                                           |
| tb_comandos      | 16    | Pedidos da ESP32, heartbeat parado e reset                                                                                                                            |
| tb_alarme_top    | 29    | O alarme inteiro, do pino do sensor até as saídas e o quadro serial, e o período do estrobo medido                                                                    |
| tb_zona4         | 20    | A zona 4 com a sirene: som e toque nas duas ordens, com e sem atraso                                                                                                  |
| Firmware no PC   | 140   | 8 cenários com Arduino simulado e modelo do FPGA: quadros, eventos, fila, limite de envios, reconexão, comandos, watchdogs; inclui 14 quadros reais gerados pelo VHDL |
| Backend (pytest) | 53    | As 157 mensagens reais do teste de rede do firmware, duplicatas, incidentes, alertas, comandos, estatísticas, agente, login, o app em `/` e o servidor rodando de verdade |

**Diagnóstico da zona 4.** Na placa, em 2/12, a zona 4 alarmava e terminava sempre degradada, mesmo com som e toque juntos; as outras zonas estavam normais.

1.  Causa: com atraso zero, a sirene liga no primeiro sensor. Para a sirene não disparar o microfone, o bloco pulsos ficava inibido, mas a inibição também apagava o som já guardado. O toque chegava depois e nunca encontrava A = B = 1.

2.  Correção: a inibição passou a ignorar só os pulsos novos, mantendo a evidência guardada; e o microfone fica surdo também por 0,5 s depois que a sirene para, para o fim do som dela não disparar a zona.

3.  Evidência: o tb_zona4 falha com o pulsos antigo e com o cond_z4 sem os 0,5 s, e passa com a correção. A regra que fica: com atraso zero e o toque primeiro, a zona termina degradada, porque o microfone já não ouve; com atraso nas chaves, o som confirma o toque se chegar antes de a sirene ligar.

**Limiar do ultrassom.** Na maquete, o sensor fica a cerca de 8 cm da porta e o eco forte continua vindo da parede quando a porta abre. O limiar baixou de 5 cm para 2 cm, e o tb_ultrassom ganhou os casos de 11 e 13 cm (falha com o limiar antigo). As duas correções ainda precisam ser conferidas na placa.

| Ensaio na placa e na maquete      | Como                                                  | Esperado                                                                                         | Medido |
|-----------------------------------|-------------------------------------------------------|--------------------------------------------------------------------------------------------------|--------|
| Cada zona, só um sensor           | Armar, acionar só A (depois só B)                     | AL na hora; DEG depois do Tcorr                                                                  |        |
| Cada zona, dois sensores no prazo | Acionar A e depois B antes do Tcorr                   | Alarme normal, DEG = 0                                                                           |        |
| Injeção de falhas                 | SW4–SW8 + BTNR, os 7 modos em cada zona               | Como na tabela do enunciado; LD11 e ponto do display acesos                                      |        |
| Desconexão de zona                | Tirar o plugue com a central armada                   | DEG e falha da zona; alarme se houver evidência                                                  |        |
| Reconhecimento                    | Desarmar, sensores em repouso, BTNC                   | DEG apaga                                                                                        |        |
| Isolamento de várias zonas        | SW0–SW3 em 0                                          | Zonas em ISOLADA, LD14 e MODO_DEG em 1                                                           |        |
| Atraso 0 e 120 s                  | SW9–SW15                                              | 0: disparo imediato; 120: display A120                                                           |        |
| Duas zonas juntas                 | Acionar duas zonas ao mesmo tempo                     | U com a zona de menor número                                                                     |        |
| Latência                          | Osciloscópio no sensor e na saída da sirene, atraso 0 | Cerca de 20 ms; ultrassom 0,3 a 0,4 s                                                            |        |
| Estrobo                           | Osciloscópio no JXADC8                                | 30 Hz, 16,7 ms aceso                                                                             |        |
| Cerca                             | Osciloscópio no JXADC10 e carga de baixa tensão       | 1 pulso de 150 ms por segundo                                                                    |        |
| Timing                            | Vivado, Project Summary                               | WNS ≥ 0                                                                                          | WNS 2,436 ns (4/12) |
| Sem internet                      | Desligar o Wi-Fi com a central armada e disparar      | Alarme local igual; painel mostra central fora do ar em até 50 s; eventos chegam depois, da fila |        |
| Watchdog                          | Teclas t, T e r no monitor serial; heartbeat parado   | ESP32 reinicia sem mudar a central; recuperação medida em recuperacao_s; sem comando antigo      |        |
| Comando vencido                   | Comando com validade já passada                       | Resposta vencido, nada no FPGA                                                                   |        |
| Comando pelo painel e por voz     | Armar e desarmar                                      | Pendente, depois aceito; desarme pede senha                                                      |        |
| Alerta                            | Disparo com a central armada                          | E-mail e WhatsApp com zona e situação; tempo até chegar                                          |        |
| Agente                            | Pergunta com dados conhecidos                         | Mesmos números da API, com período e ação sugerida                                               |        |

## Decisões de projeto

A regra que guiou as decisões: o que decide o alarme fica no FPGA e é simples de provar; o que pode falhar (ESP32, rede, nuvem, LLM) fica do lado de fora, com um limite claro.

| Decisão                                                                          | Alternativa                                                                   | Por quê                                                                                                                                                                                                                                                                                        |
|----------------------------------------------------------------------------------|-------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Toda decisão e todo acionamento no FPGA; a ESP32 só observa e pede               | ESP32 decidir ou acionar saídas                                               | Tempo determinado e alarme funcionando sem ESP32, Wi-Fi ou nuvem                                                                                                                                                                                                                               |
| Block Design só com módulos VHDL, clock único de 100 MHz e pulsos de habilitação | Clocking Wizard e contadores da Xilinx                                        | Uma só restrição de clock, nenhum cruzamento de domínios, e os blocos das aulas entram sem mudança (a confirmar com o professor)                                                                                                                                                               |
| Quadro serial com o estado completo (13 bytes + XOR) e EVT_REQ / EVT_ACK         | Fila de eventos no FPGA ou barramento paralelo                                | A ESP32 que reinicia se ressincroniza no próximo quadro; o FPGA não guarda histórico; poucos fios                                                                                                                                                                                              |
| Eventos, event_id e incident_id criados na ESP32                                 | O FPGA numerar eventos                                                        | A ESP32 tem relógio, fila e memória; o FPGA fica só com a decisão                                                                                                                                                                                                                              |
| Laço de presença em cada conector de zona                                        | Só olhar os sensores                                                          | Cabo solto vira falha diagnosticada, separada da comunicação                                                                                                                                                                                                                                   |
| Ultrassom com referência d0 (BTNL), limiar de 2 cm e 3 leituras                  | Distância absoluta fixa                                                       | O d0 calibra o cômodo de verdade; 3 leituras seguidas tiram o ruído                                                                                                                                                                                                                            |
| Microfone surdo com a sirene ligada e por mais 0,5 s                             | Deixar o microfone sempre ouvindo                                             | A própria sirene dispararia a zona 4                                                                                                                                                                                                                                                           |
| Toque: tocar no objeto dispara                                                   | Tirar o objeto dispara                                                        | O TTP223 recalibra em cerca de 4 s sem toque; tirar o objeto não dá sinal confiável                                                                                                                                                                                                            |
| Tcorr de 2 a 10 s, por zona                                                      | 0,1 s do exemplo do enunciado                                                 | Os dois sensores de uma zona ficam em pontos diferentes do cômodo                                                                                                                                                                                                                              |
| Reset da ESP32 por PC817 no EN                                                   | Pino do FPGA ligado direto ao EN                                              | Um módulo do Block Design não gera alta impedância; o PC817 isola as duas placas                                                                                                                                                                                                               |
| Saídas por PC817 + módulo MOSFET, com 12 V separados                             | Transistor ligado direto no pino                                              | Isolação do FPGA; a carga fica desligada com a Basys solta                                                                                                                                                                                                                                     |
| Estrobo de 30 Hz gerado no FPGA, contando ciclos de clock                        | 555 com o reset comandado pelo FPGA; ou contar ms (17 + 16 ms dariam 30,3 Hz) | Frequência exata (29,99999 Hz), mudada numa constante: meio_estrobo = 50.000.000 ÷ Hz. Fica dentro da faixa do enunciado (de alguns Hz a 30 ou 40 Hz). Como 30 Hz está na faixa que mais provoca crises fotossensíveis, a luz fica confinada e sem exposição do público, como o enunciado pede |
| Cerca: só o sinal de habilitação, ensaiado em carga de baixa tensão              | Montar a alta tensão                                                          | O enunciado deixa a alta tensão no energizador comercial; no grupo ela fica como extra                                                                                                                                                                                                         |
| Adafruit IO Free                                                                 | Arduino Cloud Free, Azure for Students                                        | MQTT com TLS, 30 dias de histórico e API HTTP de graça, em 5 feeds                                                                                                                                                                                                                             |
| Backend próprio com SQLite                                                       | Supabase                                                                      | Um arquivo e nenhum servidor de banco; o volume é de dezenas de eventos por dia                                                                                                                                                                                                                |
| Comando por MQTT com QoS 1, e HTTP só de reserva                                 | Só HTTP                                                                       | O enunciado pede MQTT; o HTTP cobre o backend com o MQTT dele caído                                                                                                                                                                                                                            |
| Validade de 30 s e desarme com senha                                             | Validade longa, desarme com um toque                                          | Comando antigo não executa; o desarme exige confirmação autenticada                                                                                                                                                                                                                            |
| Agente só com ferramentas e propostas                                            | LLM com acesso direto ao banco ou aos comandos                                | A LLM pode errar; o backend calcula, autoriza e valida                                                                                                                                                                                                                                         |
| Alerta por e-mail e WhatsApp (CallMeBot)                                         | SMS pago                                                                      | Grátis para uso pessoal, e dois canais independentes                                                                                                                                                                                                                                           |

## Limitações, reprodução e referências

**Limitações conhecidas.** Ficam registradas para a arguição e para quem reproduzir o projeto.

| Limitação                                                                           | Efeito                                                                   | Como resolver                                                                                        |
|-------------------------------------------------------------------------------------|--------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------|
| O pulso de 1 s corre livre                                                          | Um atraso de N s dura entre N − 1 e N s                                  | Contar ms dentro da MEF central a partir da entrada em ATRASO                                        |
| Evidência de pulso guardada por 11 s (zonas 3 e 4) | Depois de uma batida ou de um som, o arme e o reconhecimento esperam 11 s; em ambiente barulhento a zona 4 demora a ficar em repouso | Baixar a sensibilidade do microfone no trimpot; ou guardar a evidência só com a central armada |
| Zona 4 com atraso zero e toque primeiro                                             | Termina degradada: o microfone já não ouve com a sirene ligada           | Usar atraso nas chaves e fazer o som antes de a sirene ligar; ou a sirene esperar o Tcorr da zona 4 (pede um fio novo no Block Design) |
| Ultrassom travado = 10 leituras iguais                                              | Um alvo parado pode, em tese, repetir a leitura                          | Detectar a falta de borda de eco entre dois disparos                                                 |
| Sem indicação do motivo da recusa do arme                                           | O usuário não vê qual zona impediu o arme (LD12 e LD13 estão livres)     | Acender um LED de “pronta para armar” e um de “sensor acusando”                                      |
| PIR sem a espera de estabilização ao ligar; laser sem autoteste                     | Logo depois de ligar, o PIR pode acusar sozinho                          | Esperar cerca de 1 min antes de armar                                                                |
| Reinício da ESP32 no meio de um alarme                                              | O incidente continua com outro incident_id                               | Guardar o contador de incidentes na flash                                                            |
| Firmware ainda não gravado numa ESP32; MQTT do backend testado com cliente simulado | Os testes no PC não pegam erro de compilação da placa nem do broker real | Primeiro ensaio de integração na bancada                                                             |
| Adafruit IO Free                                                                    | 30 pontos por minuto, 30 dias de histórico, 1000 pontos por consulta     | Suficiente para o projeto; o backend guarda o histórico próprio                                      |

**Repositório público (estrutura proposta).** Nenhuma chave vai para o GitHub: segredos.h da ESP32 e .env do backend ficam fora, com um exemplo de cada.

| Pasta     | Conteúdo                                                                                                                                                  |
|-----------|-----------------------------------------------------------------------------------------------------------------------------------------------------------|
| fpga/     | Blocos VHDL, blocos das aulas, pinos.xdc, cria_projeto.tcl e monta_bd.tcl, Block Design exportado, topo em VHDL, testbenches e resultados, teste de pinos |
| esp32/    | Sketch do firmware, testes no PC, ferramentas, segredos_exemplo.h                                                                                         |
| backend/  | Código, testes, requirements.txt, .env.exemplo                                                                                                            |
| app/      | Painel servido pelo backend, com LEIAME.md: login, estado, comandos, aviso, histórico, números e agente (texto e voz)                                     |
| maquete/  | Arquivos de impressão por lote, manual de montagem, guia de solda                                                                                         |
| docs/     | Este relatório, figuras, datasheets e o link do vídeo                                                                                                     |
| README.md | A ordem para reproduzir: teste de pinos, bitstream, solda e montagem, firmware, backend, aplicação                                                        |

**Vídeo no YouTube (roteiro).** O enunciado pede que o vídeo explique os estados e mostre a transição causada por cada sensor, o modo degradado e a recuperação.

1.  A casa, o quadro técnico e as camadas do sistema.

2.  Arme, atraso, disparo e desarme, com o display em d, A e U.

3.  Em cada zona: só um sensor (alarme e, depois do Tcorr, degradado) e os dois sensores no prazo (alarme normal).

4.  Injeção de falha, desconexão de uma zona e recuperação com BTNC.

5.  O painel no celular: evento chegando, comando por voz, pergunta ao agente e alerta no WhatsApp.

6.  Sem internet e com a ESP32 travada: o alarme local continua.

**Referências.**

- Enunciado: Projeto Final de Sistemas Embarcados — Sistema embarcado perimétrico de detecção, dissuasão e contenção de ameaças de alta confiabilidade (v8, quatro zonas), Prof. Newton Licciardi, Universidade Presbiteriana Mackenzie.

- [Adafruit IO — documentação da API](https://io.adafruit.com/api/docs)

- [Eclipse Paho MQTT Python — migração para a versão 2.0](https://eclipse.dev/paho/files/paho.mqtt.python/html/migrations.html)

- [CallMeBot — API gratuita de WhatsApp](https://www.callmebot.com/blog/free-api-whatsapp-messages)

- [Epilepsy Society — Photosensitive epilepsy (abril de 2025)](https://epilepsysociety.org.uk/sites/default/files/2025-04/PhotosensitiveepilepsyApril2025.pdf): frequências de 3 a 30 Hz são as que mais provocam crises; por isso o estrobo de 30 Hz fica confinado na demonstração.

- Datasheets dos sensores, do PC817 e manual da Basys 3 (Digilent), na pasta docs/ do repositório.
