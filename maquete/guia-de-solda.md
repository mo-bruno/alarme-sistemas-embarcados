# Guia de solda completo do G6

## Resumo

Faltam cerca de 250 pontos de solda, em nove tipos de peça. Para uma pessoa são umas 7 horas; com dois ferros, perto de 4. Só os rabichos que passam pelo piso e as fitas de LED dependem da maquete impressa.

| Peça                                          | Qtde.      | Pontos de solda | Quando                              | Seção              |
|-----------------------------------------------|------------|-----------------|-------------------------------------|--------------------|
| Placa de potência: PC817 e resistores         | 1          | feita em 2/12   | —                                   | Placa de potência  |
| Placa de potência: fios de entrada e de saída | 1          | 15              | agora                               | Placa de potência  |
| Módulos MOSFET: só o gatilho; o resto é borne | 3          | 3               | agora                               | MOSFET e 12 V      |
| Diodo da sirene, no borne                     | 1          | 0               | agora                               | MOSFET e 12 V      |
| Plugues Pmod                                  | 4          | 80              | agora                               | Plugues Pmod       |
| Plugue do cabo de cada zona                   | 4          | 32              | agora                               | Cabos das zonas    |
| Resistor na ponta dos fios da ESP32           | 10         | 10              | agora                               | Protoboard         |
| Caixas de passagem: placa, cabo e resistores  | 4          | 38              | agora                               | Caixas de passagem |
| Rabichos, no lado do sensor                   | 7 sensores | 21              | depois de cada zona passar no teste | Rabichos           |
| Rabichos, no lado da caixa                    | 4 zonas    | 25              | depois da impressão                 | Caixas de passagem |
| Fitas de LED do estrobo e da cerca            | 2          | 24              | depois da impressão                 | Fitas de LED       |

Não leva solda: a Basys, a ESP32, a própria protoboard, as pernas do FSR e o reed, que já vem com os dois fios.

A ordem sugerida:

1.  **Primeira noite:** plugues Pmod, plugues dos cabos e a parte de potência. Com isso, sirene e estrobo já dá para testar na bancada, antes da maquete.

2.  **Segunda noite:** as quatro caixas com o cabo e os resistores, e os rabichos nos sensores.

3.  **Depois da impressão:** rabichos soldados nas caixas, passando pelos rasgos do piso, e as fitas de LED.

## Material e lista de corte

Cortem e descasquem tudo antes de ligar o ferro: soldar fica sendo só soldar. Todo fio é condutor do cabo de rede.

Confiram o cabo antes de cortar. No cabo rígido, cada condutor é um fio só e entra direto na protoboard. No cabo flexível, cada condutor são vários fios finos: a ponta desfia, entra torta e o contato falha quando o fio mexe. Com cabo flexível, toda ponta que entra na protoboard (os 28 fios dos plugues Pmod) leva um pino macho soldado, com termorretrátil por cima; sem tempo para isso, torçam a ponta e estanhem com pouco estanho. São 28 pinos a mais, além das duas barras da tabela. Na solda e no borne de parafuso o cabo flexível serve igual: é só torcer a ponta antes.

| Peça                             | Qtde.         | Para quê                                                                                          |
|----------------------------------|---------------|---------------------------------------------------------------------------------------------------|
| Barra de pinos 1 × 40            | 2             | 8 pedaços de 6 pinos (plugues Pmod) e 4 de 8 pinos (cabos das zonas): usa as duas barras inteiras |
| Placa ilhada                     | 2 de 5 × 7 cm | 4 pedaços de 3 × 6 furos (plugues Pmod) e 4 de 13 × 8 furos (caixas)                              |
| Resistor 1 kΩ                    | 1             | divisor do ECHO, caixa da zona 2                                                                  |
| Resistor 2 kΩ                    | 1             | divisor do ECHO, caixa da zona 2 (2,2 kΩ também serve)                                            |
| Resistor 10 kΩ                   | 1             | FSR, caixa da zona 3                                                                              |
| Diodo 1N4007                     | 1             | sirene                                                                                            |
| Jumper macho-fêmea               | 2             | pernas do FSR                                                                                     |
| Termorretrátil de 2 mm           | uns 60 cm     | um pedaço de 1 cm em cada solda de fio solto                                                      |
| Termorretrátil de 4 a 6 mm       | uns 20 cm     | emendas com dois fios juntos                                                                      |
| Cola quente, fita crepe e caneta | —             | alívio de tração e etiquetas                                                                      |

Lista de corte:

| Fio                                                         | Qtde. | Comprimento                     | Descascar                                        |
|-------------------------------------------------------------|-------|---------------------------------|--------------------------------------------------|
| Plugues Pmod até a protoboard                               | 28    | 25 cm                           | 3 mm no plugue, 7 mm na protoboard               |
| JXADC até a placa de potência: sirene, estrobo, cerca e GND | 4     | 50 cm                           | 3 mm nas duas pontas                             |
| Cabos das zonas, inteiros                                   | 4     | 90 cm (Z1, Z2) e 70 cm (Z3, Z4) | 3 cm de capa e 3 mm de cada fio, nas duas pontas |
| Rabichos dos sensores                                       | 21    | 25 cm                           | 3 mm nas duas pontas                             |
| Placa de potência até cada MOSFET: +12 V, GND e gatilho     | 9     | 15 cm                           | 3 mm na placa e no TRIG; 6 mm no borne           |
| MOSFET do estrobo até a luminária                           | 4     | 60 cm                           | 6 mm no borne, 3 mm na fita; dois por polo       |
| MOSFET da cerca até a fita                                  | 2     | 60 cm                           | 6 mm no borne, 3 mm na fita                      |
| Barramentos das caixas, sem capa                            | 19    | 3 cm                            | inteiro                                          |
| Pontes entre as fileiras do estrobo                         | 10    | 2 cm                            | 2 mm em cada ponta                               |

No total são uns 6 m de cabo de rede, contando os 3,2 m dos cabos das zonas.

Uma regra de cor vale para tudo: **em fio de alimentação, o listrado é o + e o liso é o −.** É a mesma do cabo da zona, onde o branco-laranja é +5 V e o laranja é GND. Nos rabichos, repitam a cor do fio do cabo em que ele vai soldar; nos fios dos plugues Pmod, a etiqueta de fita crepe diz o sinal.

**Como cortar a placa ilhada.** Estilete de lâmina larga (18 mm), com lâmina nova, e régua de metal: risca e quebra, sem serra. Cada corte passa pelo meio de uma fileira de furos, que se perde. O desenho mostra onde cortar as duas placas de 5 × 7 cm (18 × 24 furos).

1.  Marquem com caneta as fileiras de corte e contem os furos duas vezes.

2.  Risquem pelo centro dos furos, com a régua firme, de 10 a 20 passadas. Virem a placa e risquem a mesma fileira do outro lado.

3.  Ponham o risco na quina da mesa e dobrem a parte de fora de uma vez. Nos plugues, um alicate de cada lado do risco.

4.  Com a placa ainda dobrada, passem o estilete na quebra para soltar o cobre: preso, ele arranca a ilha da borda.

5.  Lixem a borda e confiram que nenhuma ilha ficou solta ou encostando na vizinha. O pó de fibra sai com pano úmido, sem soprar; lavem as mãos.

A placa verde (fibra de vidro) pede mais passadas que a marrom (fenolite); se não quebrar, serrinha de dente fino pela mesma fileira. A caixa B sai com 9 linhas: usem 8 e deixem a última vazia. Cortem tudo antes de soldar.

![Plano de corte de uma placa 5 × 7 cm: caixas A e B de 13 colunas à esquerda, quatro plugues de 3 × 6 furos à direita, os seis cortes numerados pela ordem, e o estilete passando pelo meio da fileira de furos](figuras/guia-de-solda/image1.png)

## Como fazer uma solda boa

A solda certa é um cone liso e brilhante que cobre a ilha inteira e deixa a perna aparecer. Ela sai quando o ferro aquece a ilha e a perna juntas por 2 a 3 segundos e o estanho entra do outro lado, não na ponta do ferro.

São três tipos de solda neste projeto, todos no desenho abaixo:

- **Furo de placa ilhada:** perna ou fio passa pelo furo e a solda fica por baixo, na ilha de cobre. Plugues Pmod e caixas de passagem.

- **Fio no pino:** o fio encosta no pino, lado a lado, e o termorretrátil cobre tudo. Plugue do cabo das zonas e rabichos dos sensores.

- **Barramento:** um fio sem capa, por baixo da placa, liga os furos de uma mesma coluna. Caixas de passagem.

A solda fria é o defeito que mais engana: a peça funciona na bancada e falha quando o cabo mexe. Se a solda ficou fosca ou em bola, reaqueça com um pouco de estanho até virar cone.

No desenho: a solda certa, as quatro erradas com o conserto de cada uma, o fio no pino em quatro passos e o barramento.

![Corte de um furo de placa ilhada com a solda certa e as quatro erradas, o fio soldado no pino em quatro passos e o barramento de fio sem capa por baixo da placa](figuras/guia-de-solda/image2.png)

## Placa de potência

Tudo desta seção e da próxima se faz na bancada, antes de colar qualquer peça no painel:

1.  Conferir a placa com o multímetro (abaixo).

2.  Soldar os 15 fios na placa: primeiro os 9 curtos, depois os 2 da fonte e por último os 4 compridos, que assim não atrapalham.

3.  Testar a placa com a fonte ligada, ainda sem os MOSFET.

4.  Preparar os módulos MOSFET e ligar as cargas (próxima seção), testando canal por canal.

5.  Só então colar tudo no painel, como no passo 10 do manual de montagem.

Nenhum fio desta placa vai para a protoboard. Os 4 de 50 cm são os mesmos do plugue JXADC: uma ponta no plugue, a outra aqui.

A placa soldada em 2/12 precisa de duas conferências e dos 15 fios que saem dela: 4 vêm do plugue JXADC, 2 da fonte de 12 V e 9 vão para os três módulos MOSFET.

Antes de qualquer fio, com o multímetro no bip e nada ligado:

1.  Comparem a placa furo a furo com os dois desenhos abaixo. A bolinha de cada PC817 fica na coluna 7, e as colunas 8 e 9 não têm nenhuma solda.

2.  O +12 V, coluna 12, não apita com o GND dos 12 V, coluna 15.

3.  Nenhum ponto das colunas 1 a 7 apita com as colunas 10 a 16. É essa separação que protege a Basys.

Os 15 fios, um por anel do desenho:

| Furo (coluna, linha)     | Fio          | Vem de ou vai para                               | Comprimento  |
|--------------------------|--------------|--------------------------------------------------|--------------|
| 1, 3                     | sirene       | pino JXADC7 do plugue                            | 50 cm        |
| 1, 8                     | estrobo      | pino JXADC8 do plugue                            | 50 cm        |
| 1, 13                    | cerca        | pino JXADC10 do plugue                           | 50 cm        |
| 4, 16                    | GND da Basys | GND do plugue JXADC                              | 50 cm        |
| 10, 1                    | +12 V        | fio + do rabicho da fonte                        | o do rabicho |
| 10, 17                   | GND dos 12 V | fio − do rabicho da fonte                        | o do rabicho |
| 11, 1 · 13, 1 · 14, 1    | +12 V        | VIN+ dos MOSFET da sirene, do estrobo e da cerca | 15 cm        |
| 11, 17 · 12, 17 · 13, 17 | GND dos 12 V | VIN− dos mesmos três                             | 15 cm        |
| 11, 5 · 11, 10 · 11, 15  | gatilho      | TRIG dos MOSFET da sirene, do estrobo e da cerca | 15 cm        |

O furo 14, 17 sobra. O rabicho da fonte é o do conector que veio na fita de LED: meçam qual fio é o + antes de soldar e marquem com fita vermelha.

Teste com a fonte ligada e ainda sem os MOSFET, multímetro em tensão contínua entre cada furo de gatilho e o GND dos 12 V:

1.  Parado, o gatilho mostra 0 V.

2.  Liguem o GND da Basys da placa num GND de Pmod e encostem o fio de entrada daquele canal no 3,3 V do mesmo Pmod: o gatilho sobe para 11 a 12 V.

3.  Soltou, volta a 0 V. Repitam nos três canais.

Nos desenhos, a placa por cima com o destino de cada fio e por baixo, do lado da solda.

![Placa de potência vista por cima: três PC817 nas linhas 3, 8 e 13, com o destino de cada um dos 15 fios: entradas do JXADC na coluna 1, GND da Basys no furo 4, 16, +12 V na linha 1, GND dos 12 V na linha 17 e gatilhos no furo 11 das linhas 5, 10 e 15](figuras/guia-de-solda/image3.png)

![A mesma placa por baixo, do lado da solda, espelhada, com as colunas numeradas de 16 a 1](figuras/guia-de-solda/image4.png)

No desenho seguinte, o caminho inteiro: do plugue JXADC e da fonte até cada carga, com o comprimento de cada fio e onde é solda ou parafuso.

![Caminho dos fios de potência: 4 fios de 50 cm do plugue JXADC e 2 do rabicho da fonte até a placa de potência; 3 fios de 15 cm (+12 V, GND e gatilho) da placa até cada um dos três módulos MOSFET; e do OUT de cada módulo à fita do muro (2 fios de 60 cm), à luminária (4 fios de 60 cm) e à sirene, com o diodo no borne](figuras/guia-de-solda/potencia-caminho.png)

## MOSFET, sirene e fonte de 12 V

Os módulos são XY-MOS, cada um com dois MOSFET. O VIN e o OUT são bornes de parafuso, e a única solda é a do gatilho, no J1. Os nomes (VIN+, VIN−, OUT+, OUT−, GND e TRIG/PWM) estão impressos só atrás; pela frente, cada borne fica em cima dos furos de mesmo nome. Os três módulos são iguais.

Em cada módulo:

1.  Separem os módulos que vieram juntos dobrando na linha branca, com um alicate de cada lado: eles vão em coluna no painel.

2.  Multímetro no bip entre o GND do J1 e o VIN−. Se apitar, que é o normal nesse módulo, o GND do J1 fica sem fio. Se não apitar, soldem um fio curto do GND do J1 ao VIN−.

3.  Soldem o fio azul (gatilho) que vem da placa de potência num furo TRIG/PWM: ele entra pela frente e a solda fica atrás.

4.  Parafusem os outros dois fios de 15 cm: branco-laranja no VIN+ e laranja no VIN−. Descasquem 6 mm, apertem e puxem o fio para conferir.

5.  Parafusem a carga no OUT+ e no OUT−, como na tabela.

| Módulo  | OUT+                                                  | OUT−                                         | Fio                                                  | Quando                                            |
|---------|-------------------------------------------------------|----------------------------------------------|------------------------------------------------------|---------------------------------------------------|
| sirene  | fio vermelho da sirene e a perna do diodo com a faixa | fio preto da sirene e a outra perna do diodo | os da própria sirene; se não chegarem, emendem 30 cm | agora                                             |
| estrobo | \+ das seis fileiras                                  | − das seis fileiras                          | 4 de 60 cm: dois condutores juntos em cada polo      | agora no módulo; na luminária depois da impressão |
| cerca   | \+ da fita do muro                                    | − da fita do muro                            | 2 de 60 cm                                           | agora no módulo e na ponta da fita                |

O diodo 1N4007 da sirene vai no próprio borne, sem solda: a perna do lado da faixa no OUT+, junto com o fio vermelho, e a outra no OUT−, junto com o preto. Ele absorve o pico de tensão que a sirene devolve ao desligar; virado ao contrário, vira um curto no instante em que ela liga.

A fonte precisa dar pelo menos 2 A: o estrobo puxa 1,1 A, a cerca 0,4 A e a sirene o resto. Confiram na etiqueta dela.

Teste de cada canal, com a fonte ligada: encostem o fio de entrada do canal na placa de potência no 3,3 V de um Pmod, com o GND da Basys ligado. A carga liga enquanto encosta e desliga quando solta, e o LED do módulo deve acender junto. Na sirene, um segundo basta.

No desenho: o módulo visto por trás, com o nome de cada furo, os cinco passos e o diodo da sirene no borne.

![Módulo XY-MOS visto por trás: VIN+ e VIN− de um lado, OUT+ e OUT− do outro, e no J1 os furos de GND e de TRIG/PWM; os cinco passos de cada módulo; e a sirene com o diodo 1N4007 no borne OUT, com a faixa no OUT+](figuras/guia-de-solda/mosfet-xy-mos.png)

## Plugues Pmod

Cada plugue é um pedaço de placa ilhada de 3 × 6 furos com duas barras de 6 pinos: o lado comprido dos pinos entra na Basys e os fios saem por trás. São 48 pinos e 32 fios nos quatro plugues.

A placa tem uma fileira de folga em cima, para segurar, e nenhuma embaixo. Assim ela não bate na placa da Basys; o guia de 2/12 falava em 4 × 8 furos, e este tamanho substitui aquele.

Em cada plugue:

1.  Cortem a placa com 3 × 6 furos e duas barras de 6 pinos.

2.  Passem o lado curto das barras pelas duas fileiras de baixo, com o plástico encostado na face sem cobre. Soldem os 12 pinos do lado do cobre.

3.  Marquem a bolinha no pino de 3,3 V da fileira de cima, como no primeiro desenho. É ela que impede o plugue de ser soldado ou encaixado ao contrário.

4.  Soldem cada fio no seu pino, por trás, contando a partir da bolinha. O fio encosta ao lado do pino, com 3 mm descascados, e sai para trás. Pino sem fio no desenho fica só com a solda.

5.  Teste com o multímetro, plugue fora da Basys: nenhum pino apita com o vizinho, cada fio apita da ponta até o seu pino e o 3,3 V não apita com o GND.

6.  Cubram todas as soldas de trás com cola quente, com os fios saindo juntos. Escrevam o nome do plugue na fileira de folga e ponham uma etiqueta de fita crepe com o sinal na outra ponta de cada fio.

| Plugue | Fios | Comprimento                                                  | Vão para                                            |
|--------|------|--------------------------------------------------------------|-----------------------------------------------------|
| JA     | 9    | 25 cm                                                        | protoboard: zonas 1 e 2 e as trilhas de 3,3 V e GND |
| JB     | 8    | 25 cm                                                        | protoboard: zonas 3 e 4 e as trilhas de 3,3 V e GND |
| JC     | 9    | 25 cm                                                        | protoboard, nos pinos da ESP32                      |
| JXADC  | 6    | 50 cm os quatro da placa de potência, 25 cm os dois da ESP32 | placa de potência e protoboard                      |

O JC e o JXADC não levam fio no 3,3 V: o 3,3 V da Basys nunca encontra o da ESP32, e a placa de potência só usa o GND. Na protoboard, cada fio entra com 7 mm descascados.

Para encaixar: Basys desligada, bolinha na ponta do 3,3 V da fileira de cima e os 12 pinos dentro do conector.

Nos desenhos: como o plugue fica encaixado e onde vai a bolinha, e depois os quatro plugues vistos por trás, cada fio com o seu destino.

![Plugue Pmod de lado, encaixado no conector da Basys, e os passos para marcar a bolinha no pino de 3,3 V da fileira de cima](figuras/guia-de-solda/image6.png)

![Plugue JA visto por trás: 3,3 V, GND, presença Z1, barreira e PIR na fileira de cima; TRIG, presença Z2, ECHO e reed na de baixo](figuras/guia-de-solda/image7.png)

![Plugue JB visto por trás: 3,3 V, GND, presença Z3, força e vibração na fileira de cima; presença Z4, toque e som na de baixo](figuras/guia-de-solda/image8.png)

![Plugue JC visto por trás: GND, CMD_RES, CMD_ACK, EVT_REQ e DADOS_TX na fileira de cima; HB, DISARM_REQ, ARM_REQ e EVT_ACK na de baixo](figuras/guia-de-solda/image9.png)

![Plugue JXADC visto por trás: GND para a placa de potência, reinicia ESP e modo degradado na fileira de cima; cerca, estrobo e sirene na de baixo](figuras/guia-de-solda/image10.png)

## Cabos das zonas

Cada zona tem um cabo de rede inteiro, com uma barra de 8 pinos soldada numa ponta. A outra ponta vai na caixa de passagem, na próxima seção. Os quatro cabos são iguais; só muda o comprimento.

1.  Cortem 90 cm para as zonas 1 e 2 e 70 cm para as zonas 3 e 4.

2.  Tirem 3 cm de capa numa ponta, desenrolem os pares e ponham os fios na ordem do desenho, do branco-laranja ao marrom.

3.  Enfiem um tubo de 1 cm em cada fio, longe da ponta. Estanhem os 8 fios e o lado curto dos 8 pinos.

4.  Soldem cada fio no pino do seu número, lado a lado, e desçam o tubo por cima da solda.

5.  Ponham cola quente da barra até a capa do cabo, pintem o lado do pino 1 e escrevam a zona no plástico.

Teste: cada fio apita de uma ponta do cabo até o seu pino, e nenhum pino apita com o vizinho.

O lado comprido dos pinos fica livre: na central, é nele que encaixam os oito jumpers macho-fêmea que levam a zona até a protoboard, como no passo 21 do manual da maquete.

No desenho: a ordem das cores e o plugue pronto, visto de cima.

![Plugue de 8 pinos do cabo da zona na ordem T568B, do branco-laranja +5 V ao marrom presença, e o plugue pronto com termorretrátil em cada pino e cola quente até a capa](figuras/guia-de-solda/image11.png)

## Protoboard da central

A protoboard junta tudo o que não é de 12 V. Por cima chegam os jumpers dos plugues das zonas, por baixo os fios de 25 cm dos plugues Pmod, e na ponta direita fica a ESP32. Nenhum fio de 12 V passa por ela.

As trilhas de cima são o 5 V e o GND das zonas; as de baixo, o 3,3 V e o GND da Basys. Um fio liga as duas trilhas de GND na ponta esquerda. O 5 V vem do pino de 5 V da ESP32 (V5 na placa do grupo; VIN nas de 30 pinos): sem ela no USB, os sensores das zonas 1 e 2 ficam sem alimentação.

Material: 8 resistores de 1 kΩ para as zonas, 9 de 1 kΩ para os sinais da ESP32, um PC817 e um resistor de 330 Ω para o reset.

1.  Meçam cada trilha com o bip, de uma ponta à outra. Em algumas protoboards a trilha é cortada no meio; nesse caso, uma ponte de fio liga as duas metades.

2.  Montem as zonas 1 e 2 pela figura 6 (colunas 1 a 18) e as zonas 3 e 4 pela figura 7 (colunas 19 a 36).

3.  Encaixem a ESP32 pela figura 8: é a do grupo, de 38 pinos, com o USB-C para a direita e os pinos nas fileiras a e i, das colunas 43 a 61. Ela é larga e só deixa furo livre embaixo, na fileira j, rente à borda da placa. Por isso o firmware usa só pinos do lado do EN: o JC1 vai no G14 e o JC10 no G13, e nada é ligado no lado de cima.

4.  Liguem o V5 (j61) na trilha de 5 V, com um fio por cima da placa, sem apertar o RST, e o GND (j56) no GND de baixo. Ficam vazios: o 3V3 (j43), que nunca vai na trilha de 3,3 V da Basys; o G12 (j55), que é pino de boot; e o SD2, o SD3 e o CMD (j58 a j60), que são da memória.

5.  Soldem um resistor de 1 kΩ na ponta de cada um dos 9 sinais (os 8 do JC e o JXADC1): termorretrátil cobrindo a solda e o corpo do resistor, e a outra perna cortada com 7 mm. Essa perna é o pino, então estes fios não precisam do pino macho. Todos entram embaixo: de j47 a j54 e em j57. O GND do JC vai na trilha de GND de baixo.

6.  Encaixem o PC817 do reset nas colunas 39 e 40, atravessando o vão, com a bolinha (pino 1) em cima, à direita, no e40. O JXADC2 leva 330 Ω na ponta, do mesmo jeito, e entra no a40. Um jumper liga o a39 (pino 2) ao GND de cima, outro liga o j39 (pino 3) ao GND de baixo, e um terceiro liga o j40 (pino 4) ao j44, que é o EN da ESP32. É o mesmo circuito dos canais da placa de potência. Sem um PC817 sobrando, o JXADC2 fica solto: a ESP32 funciona igual e só perde o reset pela Basys.

Teste, tudo desligado: o V5 não apita com o GND; o 3V3 da ESP32 não apita com a trilha de 3,3 V; o V5 apita até a trilha de 5 V na coluna 3; e cada sinal mede cerca de 1 kΩ do pino do plugue Pmod até o pino da ESP32.

Nos desenhos: como a protoboard liga as coisas, as zonas 1 e 2, as zonas 3 e 4 e a ESP32.

![Tirinhas internas da protoboard, o padrão de cada coluna de sinal e as quatro trilhas](figuras/fios/5_protoboard.png)

![Mapa furo a furo da protoboard para as zonas 1 e 2, colunas 1 a 18](figuras/fios/6_protoboard_JA.png)

![Mapa furo a furo da protoboard para as zonas 3 e 4, colunas 19 a 36](figuras/fios/7_protoboard_JB.png)

![ESP32 de 38 pinos nas colunas 43 a 61, com o USB-C para a direita: os 9 sinais do JC e do JXADC1 com 1 kΩ na ponta, nos furos j47 a j54 e j57; V5 na trilha de 5 V por cima da placa, GND no GND de baixo; 3V3, G12, SD2, SD3 e CMD vazios; e o PC817 do reset nas colunas 39 e 40, com o JXADC2 e 330 Ω no pino 1 e o pino 4 no EN](figuras/fios/8_protoboard_ESP32.png)

## Caixas de passagem

Cada caixa é um pedaço de placa ilhada de 13 × 8 furos, preso sob o piso do módulo, onde o cabo da zona encontra os rabichos dos dois sensores. Cada coluna ímpar leva um sinal; as pares ficam vazias, como margem contra ponte de solda.

Os 8 fios do cabo entram nos mesmos furos nas quatro caixas:

| Coluna | Sinal    | Fio do cabo, na linha                                                  |
|--------|----------|------------------------------------------------------------------------|
| 1      | +5 V     | fio 1, branco-laranja, linha 1                                         |
| 3      | GND      | fio 2, laranja, linha 1; fio 6, verde, linha 2; fio 8, marrom, linha 3 |
| 5      | +3,3 V   | fio 3, branco-verde, linha 1                                           |
| 7      | sensor A | fio 4, azul, linha 1                                                   |
| 9      | sensor B | fio 5, branco-azul, linha 1                                            |
| 11     | auxiliar | fio 7, branco-marrom, linha 1                                          |
| 13     | ECHO     | só na zona 2, sem fio do cabo                                          |

O fio 8 no GND é a presença: com o cabo encaixado, a Basys vê o GND por ele e sabe que a zona está ligada. Fio sem uso na zona também entra e é soldado no seu furo, para ficar preso.

Agora, sem a maquete:

1.  Cortem a placa com 13 × 8 furos e escrevam a zona nela.

2.  Tirem 3 cm de capa da ponta solta do cabo. Cada fio entra por cima, no furo da tabela, e é soldado por baixo.

3.  Nas zonas 2 e 3, soldem os resistores deitados por cima, nos furos do desenho.

4.  Por baixo, liguem com um fio sem capa os três furos de GND da coluna 3, nas linhas 1 a 3. Os outros fios sem capa ficam para depois dos rabichos, para não tampar os furos deles.

5.  Um pingo de cola quente prende a capa do cabo na borda da placa.

Teste, com o multímetro no bip e o plugue do cabo na mão: o pino 8 apita com os pinos 2 e 6; o pino 1 e o pino 3 não apitam com nenhum dos GND; os pinos 4 e 5 não apitam com nada.

Depois da impressão: passem cada rabicho pelo rasgo do piso, como nos passos 14 a 19 do manual da maquete, e soldem no furo que tem o nome dele no desenho, entrando por cima. Depois, por baixo, completem os fios sem capa: em cada coluna, do primeiro ao último furo usado, como na vista de baixo. Por último, prendam a caixa sob o piso.

Teste final da zona: ligada na Basys pelo próprio cabo, ela se comporta como na montagem com jumpers. O LED de DEG fica apagado com o plugue encaixado e acende ao puxar o plugue.

Nos desenhos, uma caixa por zona: por cima, com o cabo, os rabichos e os resistores; por baixo, com as soldas e os fios sem capa.

![Caixa da zona 1 por cima e por baixo: PIR, LDR e laser nas colunas de +5 V, GND, +3,3 V, sensor A e sensor B](figuras/guia-de-solda/image12.png)

![Caixa da zona 2 por cima e por baixo: reed e ultrassom, com o ECHO na coluna 13, o 1 kΩ até o sensor B e o 2 kΩ até o GND](figuras/guia-de-solda/image13.png)

![Caixa da zona 3 por cima e por baixo: vibração e FSR, com o 10 kΩ do sensor B ao +3,3 V](figuras/guia-de-solda/image14.png)

![Caixa da zona 4 por cima e por baixo: sensor de som e toque, os dois no +3,3 V](figuras/guia-de-solda/image15.png)

## Rabichos dos sensores

Rabicho é o fio de 25 cm que leva cada pino de sensor até a caixa da zona. São 21 fios soldados direto nos pinos de sete sensores; o reed já vem com os dois fios dele e o FSR não leva solda.

O guia de 2/12 sugeria jumper fêmea cortado nos sensores com pinos. Não dá: dos 40 jumpers macho-fêmea, 32 vão nos plugues das zonas e 2 no FSR. Solda direta no pino também não solta com o tempo.

1.  Só soldem os rabichos de uma zona depois que ela passou no teste com jumpers. As zonas 1, 2 e 3 já passaram; a 4 espera o bitstream novo.

2.  Cortem os fios com 25 cm, na cor que o desenho mostra: é a cor do fio do cabo onde ele vai soldar. Ponham uma etiqueta na ponta solta com o sensor e o pino.

3.  Soldem como no desenho da técnica: tubo de 1 cm no fio, fio e pino estanhados, lado a lado, e o tubo por cima.

4.  Pino que o desenho marca sem fio fica livre: o AO do LDR e do som, e o pino do meio do laser.

5.  Teste: cada fio apita da ponta até o seu pino, e nenhum apita com o vizinho.

A outra ponta só vai na caixa depois da impressão, porque antes ela passa pelo rasgo do piso do módulo.

Quatro cuidados:

- **PIR:** os nomes dos pinos ficam sob a cúpula branca, que sai puxando. Ele fica entre a parede e o muro, onde um jumper não cabe: os fios saem rentes ao pino.

- **Ultrassom:** o Echo vai no furo 13, 5, o da coluna extra. Quem leva o sinal ao sensor B é o divisor de 1 kΩ e 2 kΩ.

- **FSR:** o calor do ferro deforma a película. Encaixem dois jumpers macho-fêmea nas pernas, cortem a ponta macho e soldem o fio na caixa. Um pingo de cola quente segura cada fêmea.

- **Toque:** se o TTP223 já tem pinos soldados, os fios vão neles; se não tem, soldem os fios direto nos furos VCC, I/O e GND da plaquinha.

No desenho: cada sensor com os seus pinos, a cor de cada fio e o furo da caixa onde ele termina.

![Os nove sensores com os seus pinos, a cor do fio de cada pino e o furo da caixa onde ele termina](figuras/guia-de-solda/image16.png)

## Fitas de LED

As duas fitas são de 12 V e se cortam a cada 3 LEDs, uns 5,5 cm, sempre na marca entre dois pares de ilhas. O estrobo são seis fileiras de 33 cm ligadas lado a lado; a cerca é uma fita só, de 77 cm.

Estrobo, depois da impressão, com a luminária deitada na bancada (passo 12 do manual da maquete):

1.  Cortem seis fileiras de 6 trechos, 33 cm cada.

2.  Colem as seis com o + do mesmo lado e as ilhas da ponta alinhadas, do lado da saída dos fios.

3.  Façam as 10 pontes com fio com capa de 2 cm e 2 mm descascados em cada ponta: as 5 do + passam por cima da ponta da fita, as 5 do − passam por fora, depois das ilhas. Assim nenhuma cruza a outra.

4.  Na fileira 6, a do fundo, soldem os dois fios que vão ao MOSFET do estrobo: o par listrado no +, o par liso no −, com os dois condutores de cada par torcidos juntos.

5.  Teste: + e − não apitam entre si, e as seis fileiras acendem com 12 V.

Cerca, que dá para fazer agora:

1.  Cortem 14 trechos, uns 77 cm, na marca.

2.  Na ponta que vai ficar atrás, no muro direito, soldem dois fios de 60 cm: listrado no +, liso no −.

3.  Teste antes de colar, como no estrobo. Os dois cantos da frente se fazem dobrando a fita, sem corte e sem solda.

Se a fita tiver capa de silicone, raspem a capa em cima da ilha antes de estanhar. Ilha de fita aquece rápido: 2 segundos de ferro bastam.

No desenho: onde cortar, as pontes do estrobo e a ponta da cerca.

![Onde cortar a fita de LED, as seis fileiras do estrobo com as pontes do + por cima e do − por fora, e a ponta da fita da cerca com os dois fios](figuras/guia-de-solda/image17.png)

## Conferência final

Nenhuma peça encosta na Basys antes de passar pelo bip do multímetro. Na hora de ligar tudo, a Basys vai primeiro, sozinha no USB; depois a ESP32 no USB, que dá os 5 V das zonas 1 e 2; e a fonte de 12 V por último.

| Peça                       | Com o bip, sem energia                                                            | Com energia                                                                 |
|----------------------------|-----------------------------------------------------------------------------------|-----------------------------------------------------------------------------|
| Placa de potência          | +12 V não apita com GND dos 12 V; colunas 1 a 7 não apitam com 10 a 16            | gatilho com 0 V parado e 11 a 12 V com 3,3 V na entrada do canal            |
| MOSFET                     | VIN− com GND do gatilho decide se este leva fio                                   | a carga liga com 3,3 V na entrada do canal e desliga ao soltar              |
| Plugues Pmod               | vizinhos não apitam; 3,3 V não apita com GND; cada fio apita até o seu pino       | encaixado pela bolinha, o alarme liga como antes                            |
| Protoboard da ESP32        | V5 não apita com GND; 3V3 da ESP32 não apita com a trilha de 3,3 V; 1 kΩ por sinal | ESP32 no USB: a trilha de 5 V fica entre 4,5 e 5 V                          |
| Cabos das zonas            | cada fio apita de ponta a ponta; pinos vizinhos não apitam                        | —                                                                           |
| Caixas, antes dos rabichos | pino 8 apita com 2 e 6; pinos 1 e 3 não apitam com GND; 4 e 5 não apitam com nada | —                                                                           |
| Rabichos                   | cada fio apita até o seu pino; vizinhos não apitam                                | —                                                                           |
| Zona pronta                | —                                                                                 | DEG apaga com o plugue encaixado e acende ao puxar; os dois sensores acusam |
| Fitas de LED               | \+ não apita com −                                                                | acendem inteiras com 12 V                                                   |

O teste que fecha tudo: alarme armado, um sensor acionado, e no disparo a sirene toca, o estrobo pisca e a cerca pulsa. Com a sirene ligando, deixem o atraso em pelo menos 3 s se a zona 4 estiver no teste.
