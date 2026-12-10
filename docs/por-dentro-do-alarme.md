# Por dentro do alarme: o que cada bloco do FPGA faz

## A ideia em um minuto

O alarme inteiro é uma fila de quatro etapas, mais um painel que só observa. O sinal de um sensor entra numa ponta e, se virar disparo, sai na outra como sirene.

1.  **Limpar.** Cada zona tem um bloco que lê seus dois sensores, tira o ruído e entrega três sinais: A e B, um para cada sensor, e F, que avisa falha.

2.  **Decidir a zona.** Uma máquina de estados por zona olha A, B e F e diz se a zona está em alarme (AL) e se está degradada (DEG), isto é, sem a proteção inteira.

3.  **Decidir a central.** Uma máquina de estados só junta os quatro AL e controla armada, atraso e disparo.

4.  **Atuar.** No disparo, um bloco liga sirene, estrobo, cerca e névoa. O enunciado chama os três últimos de contramedidas.

**Para falar em voz alta:** “Cada zona tem dois sensores. Um bloco limpa os sinais e uma máquina de estados por zona decide. O primeiro sensor que acusa já dá alarme. Se o outro confirma dentro de um prazo, o alarme é normal; se não confirma, é degradado. A central junta as quatro zonas, conta o atraso e dispara a sirene. Quem decide tudo é o FPGA; a ESP32 só avisa a nuvem e pede arme e desarme.”

São 24 arquivos, mas não são 24 coisas para decorar:

- 7 são os blocos da aula, que vocês já usaram no lab do ultrassom e do display;

- as etapas 1 e 2 são o mesmo desenho repetido quatro vezes, então quem entende a zona 1 entende as quatro;

- 1 é o topo, que só liga um bloco no outro e não tem lógica. Ele é o Block Design escrito em VHDL e serve para a simulação;

- os blocos novos são curtos: sete têm menos de 60 linhas e o maior tem 191.

Para hoje bastam quatro partes: esta, as palavras logo abaixo, as duas máquinas de estados e o fim, que diz o que já foi testado. As duas máquinas tomam todas as decisões, cada uma cabe numa figura, e a rubrica da arguição começa por elas. O resto é para consultar quando surgir um detalhe.

## As palavras que aparecem o tempo todo

Com estas treze palavras dá para ler o resto. As outras estão explicadas onde aparecem.

| Palavra                  | O que quer dizer aqui                                                                                                                                                                                    |
|--------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Bloco                    | Um pedaço de circuito escrito em um arquivo VHDL, com entradas e saídas. Todos funcionam ao mesmo tempo, não um depois do outro como num programa.                                                       |
| Sinal                    | Um fio dentro do FPGA, que vale 0 ou 1. Vários fios juntos formam um número.                                                                                                                             |
| Clock                    | O sinal de 100 MHz da Basys, que bate 100 milhões de vezes por segundo. As máquinas de estados e os contadores só mudam na batida, e é contando batidas que o FPGA mede tempo.                           |
| Máquina de estados (MEF) | Um bloco que está sempre em uma situação de uma lista fixa, o estado, e só troca quando uma condição acontece. Um semáforo é uma: verde, amarelo, vermelho. MEF é a sigla de máquina de estados finitos. |
| Acusar                   | O sensor detectou alguma coisa e o sinal dele foi a 1. O enunciado chama isso de evidência.                                                                                                              |
| Armada e disparo         | Armada: o alarme está valendo. Disparo: a central mandou ligar a sirene.                                                                                                                                 |
| Alarme normal            | Os dois sensores da zona acusaram dentro do prazo, um confirmando o outro.                                                                                                                               |
| Alarme degradado         | Um alarme com menos certeza: só um sensor acusou até o fim do prazo, ou a zona está com falha. A sirene toca do mesmo jeito.                                                                             |
| Zona isolada             | Zona desligada pela chave dela. A central ignora essa zona, e o LED DEG dela fica aceso para avisar.                                                                                                     |
| Nível e pulso            | Sensor de nível fica em 1 enquanto acusa, como o reed com a porta aberta. Sensor de pulso dá toques muito curtos, como o de vibração numa batida.                                                        |
| Limiar                   | O valor de corte: passou dele, conta como acusando. No ultrassom são 2 cm de diferença para a referência.                                                                                                |
| Block Design             | A tela do Vivado em que os blocos são ligados por desenho: cada caixa é um bloco e cada linha é um fio.                                                                                                  |
| Bitstream                | O arquivo que o Vivado gera a partir do projeto e que é gravado na placa.                                                                                                                                |

## O caminho do sinal, do sensor à sirene

Siga a coluna do meio de cima para baixo: é o caminho que um sensor percorre até virar sirene. À esquerda está o que entra pela placa, e à direita o que só mostra ou avisa.

![caminho do sinal · 4 etapas, 3 entradas da placa e 2 saídas de aviso](figuras/por-dentro-do-alarme/image1.png)

caminho do sinal · 4 etapas, 3 entradas da placa e 2 saídas de aviso

O painel, o quadro e o comandos ficam fora das decisões. O painel mostra o estado nos LEDs e no display. O quadro manda esse estado para a ESP32, e o comandos recebe dela os pedidos de arme e desarme. Um pedido da ESP32 entra na central igual a um botão, e o arme pode ser recusado.

Os sinais que passam de uma etapa para a outra:

- **A e B**: os dois sensores da zona, já limpos. Em 1, o sensor está acusando. No enunciado eles aparecem como R e U, e “RU = 11” quer dizer os dois acusando juntos.

- **F**: falha da zona, como conector solto ou ultrassom travado.

- **diag**: diagnóstico pronto, ou seja, a zona já pode ser armada. Só a zona 2 demora, porque antes precisa guardar a distância de referência.

- **Tcorr**: quanto tempo o segundo sensor tem para confirmar o primeiro. O enunciado chama de janela de confirmação.

- **AL e DEG**: a zona está em alarme; a zona está degradada.

- **armada e disparo**: saem da central. O armada volta para as zonas, e o disparo liga os atuadores.

### O mesmo caminho na tela do Vivado

O Block Design do Vivado mostra esses mesmos blocos, só que com todos os fios. Foi dele que saiu o bitstream testado na placa em 1/12. Pintado por etapa, ele fica assim:

![Block Design do alarme exportado do Vivado, com cada bloco pintado pela etapa: limpar em azul, zona em verde, central em vermelho, atuar em laranja, painel e ESP32 em roxo, apoio em cinza e blocos da aula em marrom](figuras/por-dentro-do-alarme/image2.png)

Três coisas ajudam a ler essa tela:

- **Cada caixa é um arquivo VHDL nosso.** O selo RTL no meio da caixa quer dizer isso. O nome de cima é o da cópia no desenho, como zona1, e o de baixo é o do arquivo, como mef_zona.

- **O Vivado embaralha a ordem.** As zonas aparecem como 1, 3, 4 e 2, de cima para baixo. A posição não quer dizer nada; vale o que está ligado em quê.

- **Parece um novelo porque todo bloco recebe o clock, e cada zona manda seus sinais para três lugares**: a central, o painel e o quadro. O caminho continua sendo um só.

## A máquina de estados da zona

É um bloco só, o mef_zona, usado quatro vezes. Cada caixa da figura é um estado, com o que os LEDs AL e DEG da zona mostram nele. A zona está sempre em uma caixa só, e cada seta diz o que faz ela trocar. Na placa, o AL das zonas 1 a 4 fica em LD0 a LD3 e o DEG em LD4 a LD7.

![mef_zona · 6 estados; os 4 de dentro da caixa só existem com a central armada](figuras/por-dentro-do-alarme/image3.png)

mef_zona · 6 estados; os 4 de dentro da caixa só existem com a central armada

**Um exemplo na zona 1**, com o Tcorr de 2 s:

1.  Só a SW0 está para cima e a central está desarmada: a zona 1 está em MONITORA.

2.  Alguém aperta o BTNU. Com o PIR e a barreira em repouso, o arme é aceito e a zona vai para VIGIA.

3.  Uma pessoa passa na frente do PIR. O LD0 acende na hora e a zona vai para CONFIRMA, contando os 2 s.

4.  Se a pessoa cortar o feixe do laser antes dos 2 s, com o PIR ainda acusando, a zona vai para AL_NORMAL.

5.  Se os 2 s acabarem sem isso, a zona vai para AL_DEG e o LD4 acende.

6.  O BTND desarma: a zona volta para MONITORA e o LD0 apaga. Depois de um AL_DEG, o LD4 só apaga com o BTNC.

As regras que a figura não mostra sozinha:

- **O AL acende no primeiro sensor e fica aceso até o desarme.** É a regra "qualquer sensor dispara": a zona não espera o segundo sensor para avisar a central. O enunciado diz que o AL fica retido.

- **O Tcorr começa no primeiro sensor e não recomeça.** Se o A parar de acusar e o B começar, ou se os dois pararem, a contagem continua.

- **Para confirmar, A e B têm que estar em 1 ao mesmo tempo.** No limite exato do Tcorr ainda vale alarme normal.

- **Falha com sensor acusando leva direto a AL_DEG**, sem esperar o Tcorr.

- **A chave da zona em 0 leva a ISOLADA de qualquer estado.**

O DEG tem três causas: zona isolada, falha, ou um alarme que terminou degradado. No terceiro caso ele fica guardado depois do desarme. Só o BTNC apaga, e só com a central desarmada, sem falha e com os dois sensores em repouso. Apertar o BTNC é o que o enunciado chama de reconhecimento.

## A máquina de estados da central

A central é o mef_central. Ela não olha sensor nenhum: só recebe o AL das quatro zonas, os botões e o pedido da ESP32. Na placa, LD8 acende quando ela está armada, LD9 no atraso e LD10 no disparo.

![mef_central · 4 estados, um atalho quando o atraso é 0 e uma volta pelo desarme](figuras/por-dentro-do-alarme/image4.png)

mef_central · 4 estados, um atalho quando o atraso é 0 e uma volta pelo desarme

**Um exemplo**, com 4 s de atraso, que é a SW11 para cima e as outras chaves de atraso para baixo:

1.  O BTNU arma. O LD8 acende e o display mostra A.

2.  Uma zona alarma. A central vai para ATRASO, o LD9 acende e o display conta A 4, A 3, A 2, A 1.

3.  No zero ela vai para DISPARO: o LD10 acende, o display mostra U com o número da zona, e a saída da sirene liga.

4.  O BTND desarma em qualquer um desses passos, e a central volta para DESARMADA.

O arme é recusado em três casos: uma zona ligada com sensor acusando, como uma porta aberta; uma zona ligada sem diagnóstico pronto, como a zona 2 antes de ter a distância de referência; ou todas as zonas isoladas. Zona isolada sozinha não impede o arme, e falha também não: a zona arma com o DEG aceso.

- **O atraso vem das chaves SW9 a SW15**, em segundos. Cada chave para cima soma o seu valor: a SW9 vale 1, a SW10 vale 2, a SW11 vale 4, e assim dobrando até a SW15, que vale 64. O teto é 120, e com todas em 0 o disparo é imediato.

- **A zona mostrada no disparo é a primeira que alarmou.** Se duas alarmarem juntas, vale a de menor número.

- **O desarme vale em qualquer estado**, pelo BTND ou pela ESP32, e sempre é aceito.

- **Um pedido de arme com a central já armada** é respondido como aceito e não muda nada.

## Como cada zona lê seus dois sensores

Cada zona tem o seu bloco cond_z, e os quatro fazem a mesma coisa: transformam o sinal cru do sensor em A, B e F. O que muda de uma zona para a outra é só o tipo de sensor.

| Zona | Sensor A        | Sensor B        | Como viram A e B                                                                                                                       | Tcorr | Quando há falha (F)                                    |
|------|-----------------|-----------------|----------------------------------------------------------------------------------------------------------------------------------------|-------|--------------------------------------------------------|
| 1    | PIR             | barreira óptica | os dois passam pelo filtro                                                                                                             | 2 s   | jumper de presença aberto                              |
| 2    | reed da porta   | ultrassom       | o reed passa pelo filtro; o ultrassom acusa com 3 leituras seguidas a mais de 2 cm da referência                                       | 3 s   | jumper aberto, ou 10 leituras idênticas seguidas (1 s) |
| 3    | vibração SW-420 | força FSR       | a vibração passa pelo pulsos e precisa de 3 pulsos em 200 ms; a força passa pelo filtro e acusa quando o pino vai a 0                  | 10 s  | jumper aberto                                          |
| 4    | som             | toque TTP223    | o som passa pelo pulsos: basta o pino descer a 0 uma vez, e os sons novos são ignorados com a sirene ligada; o toque passa pelo filtro | 10 s  | jumper aberto                                          |

O jumper de presença é um fio no conector de cada zona que liga um pino da Basys ao GND. Se o conector soltar, o pino deixa de ver o GND e a zona acusa falha.

Os dois ajudantes, que aparecem em todas as zonas:

- **filtro** serve para sensor de nível, que fica em 1 enquanto acusa. A saída só muda depois de a entrada ficar 20 ms firme no novo valor. Isso tira o ruído do cabo e o repique, que é o contato do reed tremendo entre 0 e 1 quando a porta bate. O enunciado chama esse filtro de debounce.

- **pulsos** serve para sensor que só dá pulsos curtos, como vibração e som. Ele conta os pulsos numa janela de 200 ms e, se chegar ao mínimo, põe a saída em 1 e segura por 11 s.

Os 11 s do pulsos existem por causa da regra da zona: para confirmar, A e B têm que estar em 1 ao mesmo tempo. Uma batida dura milissegundos; guardada por 11 s, ela ainda está lá quando o outro sensor acusa. Por isso o Tcorr dessas zonas (10 s) tem que ser menor que 11 s.

Na zona 2, a referência do ultrassom é a primeira leitura depois de ligar, ou a do momento em que alguém aperta BTNL. Antes de ter essa referência a zona não fica pronta, e a central recusa o arme.

Todos esses números são provisórios. Só os da zona 1 já foram vistos funcionando com sensor de verdade.

## Todos os blocos, em uma frase cada

São 7 blocos da aula, 16 novos e o topo. Os da aula ficam na pasta aulas, os novos na pasta blocos.

| Bloco             | De onde veio   | O que faz                                                                                                                               |
|-------------------|----------------|-----------------------------------------------------------------------------------------------------------------------------------------|
| disparo           | aula           | manda o pulso de disparo do ultrassom, o TRIG, 10 vezes por segundo; não confundir com o sinal disparo da central                       |
| Mede              | aula           | mede quanto tempo o eco leva para voltar, contando batidas do clock, de 10 ns cada                                                      |
| gerador_cte       | aula           | converte a medida em centímetros, em três dígitos                                                                                       |
| DISP              | aula           | mostra quatro dígitos no display, um de cada vez                                                                                        |
| Cont              | aula           | contador que escolhe o dígito aceso, dentro do DISP                                                                                     |
| Decod             | aula           | acende só o dígito escolhido, dentro do DISP                                                                                            |
| Demux             | aula, alterado | converte o dígito em segmentos; ganhou a letra U, o traço e o apagado                                                                   |
| tempo             | novo           | dá um pulso a cada 1 ms e outro a cada 1 s; os outros blocos contam tempo por eles                                                      |
| filtro            | novo           | limpa sinal de nível: a saída só muda depois de 20 ms firmes                                                                            |
| pulsos            | novo           | limpa sinal de pulso: conta pulsos em 200 ms e, se forem suficientes, segura a saída em 1 por 11 s                                      |
| chaves            | novo           | separa as 16 chaves em zonas ligadas, teste e atraso                                                                                    |
| botoes            | novo           | filtra os 5 botões e transforma cada aperto em um pulso                                                                                 |
| cond_z1 a cond_z4 | novos          | leem os sensores de uma zona e entregam A, B, F, diag e Tcorr                                                                           |
| mef_zona          | novo           | máquina de estados de uma zona, usada 4 vezes                                                                                           |
| mef_central       | novo           | máquina de estados da central                                                                                                           |
| atuadores         | novo           | liga sirene, estrobo, cerca e névoa no disparo                                                                                          |
| teste             | novo           | injeção de falhas: finge pelo painel que um sensor acusou ou falhou, forçando A, B ou F na zona escolhida enquanto o BTNR está apertado |
| painel            | novo           | monta o que aparece nos LEDs e no display                                                                                               |
| quadro            | novo           | manda o estado inteiro para a ESP32 pela serial, em 13 bytes                                                                            |
| comandos          | novo           | recebe arme e desarme da ESP32 e vigia se ela está viva                                                                                 |
| alarme_top        | topo           | as mesmas ligações do Block Design, escritas em VHDL e sem lógica; serve para a simulação e de plano B                                  |

Os blocos novos seguem o jeito da aula: um process(clk) com if rising_edge(clk), contadores inteiros e o estado guardado num sinal ea, de estado atual. Lido em português: a cada batida do clock, o bloco olha as entradas e escolhe o próximo valor.

## Onde muda o quê

Na arguição o professor pede uma mudança na hora: um tempo, um limiar, o par de sensores de uma zona, uma indicação ou um comportamento do painel. Cada uma mora num lugar só. As linhas valem para os arquivos do pacote G6_fpga_alarme.

| Se ele pedir para mudar                                        | Arquivo e linha                                                                        | O que mexer                                                                                                                                                |
|----------------------------------------------------------------|----------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------|
| o tempo de confirmação de uma zona                             | cond_z1.vhd linha 32, cond_z2.vhd linha 46, cond_z3.vhd linha 26, cond_z4.vhd linha 55 | o número em ms dentro de to_unsigned(2000, 16)                                                                                                             |
| o atraso antes do disparo                                      | nenhum: chaves SW9 a SW15                                                              | a soma das chaves para cima, com a SW9 valendo 1 s, a SW10 valendo 2, a SW11 valendo 4 e assim dobrando; o teto de 120 s está em mef_central.vhd linha 101 |
| o limiar do ultrassom                                          | cond_z2.vhd linha 30                                                                   | limiar = centímetros × 5800; hoje é 11600, que são 2 cm (eram 5 cm até 3/12; na sala de 10 cm da maquete só um objeto colado no sensor passava de 5)       |
| a sensibilidade da vibração                                    | cond_z3.vhd linha 32                                                                   | minimo: quantos pulsos em 200 ms; hoje é "0011", que são 3                                                                                                 |
| se um sensor acusa em 1 ou em 0, a polaridade                  | a linha do sensor no cond_z da zona                                                    | inverte: '1' se o sensor acusa em 0                                                                                                                        |
| o tempo do filtro                                              | filtro.vhd linha 37                                                                    | o 19, que dá 20 ms                                                                                                                                         |
| o tempo que um pulso fica guardado                             | pulsos.vhd linha 30, a constante guarda_ms                                             | o 11000, em ms; tem que continuar maior que o Tcorr                                                                                                         |
| o tempo que o microfone fica ignorado depois que a sirene para | cond_z4.vhd linha 34                                                                   | eco_sirene, em ms; hoje é 500                                                                                                                              |
| a frequência do estrobo                                        | atuadores.vhd linha 26                                                                 | meio_estrobo em ciclos de 10 ns = 50.000.000 ÷ frequência em Hz (hoje 1666667 = 30 Hz)                                                                     |
| a largura do pulso da cerca                                    | atuadores.vhd linha 28                                                                 | largura_cerca, em ms                                                                                                                                       |
| uma indicação nova num LED                                     | painel.vhd linhas 106 e 107                                                            | LD12 e LD13 estão livres                                                                                                                                   |
| o que o display mostra                                         | painel.vhd, no processo do display                                                     | os dígitos q3 a q0; os códigos das letras estão em Demux.vhd, linhas 44 a 49                                                                               |
| trocar o sensor A com o B numa zona                            | o cond_z da zona                                                                       | trocar q =\> a com q =\> b nas duas linhas dos sensores                                                                                                    |
| pôr outro sensor numa zona                                     | o cond_z da zona e o pinos.xdc                                                         | a linha do sensor, com filtro se for de nível ou pulsos se for de pulso                                                                                    |

Depois de qualquer mudança no código é preciso gerar o bitstream de novo, do mesmo jeito do dia 1/12. O enunciado pede para reproduzir o cenário antes e depois, então vale gravar um vídeo curto do antes.

As partes principais têm simulação na pasta sim. Para um tempo ou um limiar, dá para ver o efeito na simulação antes de ir para a placa.

## Perguntas que o professor pode fazer

São as perguntas mais prováveis, cada uma com a resposta curta. Vale mais conseguir dizer com as suas palavras, apontando para a figura, do que decorar a frase.

- **O que é uma máquina de estados, e por que usar uma aqui?** É um bloco que está sempre em um estado de uma lista fixa e só troca quando uma condição acontece. Serve aqui porque o alarme precisa lembrar o que já aconteceu: que um sensor acusou, que o prazo está contando, que o alarme já foi dado.

- **Por que quatro máquinas de zona iguais e mais uma central?** O enunciado pede uma por zona e uma central. E fica mais simples: o que foi testado numa zona vale para as outras, e a central só precisa olhar quatro sinais de alarme.

- **Por que a leitura dos sensores fica separada da máquina de estados?** Porque só a leitura muda de uma zona para a outra. O cond_z de cada zona entrega sempre A, B e F, e assim a máquina de estados é uma só, usada quatro vezes.

- **Por que dois sensores por zona?** Sozinho, um sensor dispara à toa de vez em quando, e isso é alarme falso. Dois sensores de tipos diferentes se confirmam: se os dois acusam dentro do Tcorr, o alarme é normal. Se só um acusa, o alarme sai do mesmo jeito, marcado como degradado.

- **O que é o Tcorr?** É a janela que o segundo sensor tem para confirmar o primeiro. Hoje são 2 s na zona 1, 3 s na zona 2 e 10 s nas zonas 3 e 4, ajustados na bancada em 10/12.

- **O que quer dizer o DEG aceso?** Que a zona não está inteira: foi isolada pela chave, está com falha, ou teve um alarme em que o segundo sensor não confirmou no prazo.

- **Um sensor quebrado impede o alarme?** Não. Qualquer um dos dois leva a zona a alarme sozinho; o que muda é que o alarme sai degradado.

- **Quando a central recusa o arme?** Com sensor acusando numa zona ligada, com uma zona ligada ainda sem diagnóstico, ou com todas as zonas isoladas.

- **Por que a sirene não dispara a zona 4, que tem microfone?** O cond_z4 ignora o microfone enquanto a sirene está tocando, e por mais meio segundo depois que ela para. O som que chegou antes da sirene continua guardado pelos 11 s do pulsos. Por isso, com atraso zero, som e depois toque dá alarme normal, e toque e depois som dá degradado: a sirene já toca e o microfone não confirma.

- **Para que servem os dois registradores na entrada do filtro?** O sensor muda a qualquer hora, sem combinar com o clock. Um registrador é uma memória de 1 bit que copia a entrada a cada batida. Dois em fila fazem o sinal entrar no passo do clock antes de a lógica usar; o nome disso é sincronizador. Depois, os 20 ms tiram o repique.

- **Como uma batida de milissegundos confirma com outro sensor?** O pulsos segura a saída em 1 por 11 s, então ela ainda está em 1 quando o outro sensor acusa.

- **Quem decide o alarme, o FPGA ou a ESP32?** O FPGA. A ESP32 só lê o estado e pede arme ou desarme, e a central pode recusar o arme. Sem Wi-Fi ou com a ESP32 travada, o alarme continua.

- **Como testar um alarme sem invasor?** Pela injeção de falhas, que é fingir o sensor pelo painel: SW4 e SW5 escolhem a zona, SW6 a SW8 o modo, e o BTNR aplica enquanto estiver apertado. O LD11 e o ponto do display avisam que é teste.

- **E se o segundo sensor chegar exatamente no fim do Tcorr?** Ainda é alarme normal: o limite conta como dentro do prazo. Um milissegundo depois já é degradado. Os modos de teste 100 e 101 mostram os dois casos.

- **Que zona aparece no display durante o disparo?** A primeira que alarmou. Se duas alarmarem no mesmo instante, a de menor número.

- **De onde vem o tempo de tudo isso?** Do bloco tempo, que conta o clock de 100 MHz e dá um pulso a cada 1 ms e outro a cada 1 s. Todos os blocos contam esses pulsos, no mesmo clock, menos o estrobo: ele conta as batidas do clock direto, porque 30 Hz pede meio período de 16,67 ms, que não cabe em ms inteiros.

- **O atraso de 4 s dura exatamente 4 s?** Dura entre 3 e 4 s. O pulso de 1 s do bloco tempo bate sem parar, então o primeiro segundo da contagem pode sair mais curto.

- **Qual é a latência, do sensor até a sirene?** Com o atraso em zero, cerca de 20 ms nos sensores que passam pelo filtro: é o tempo do próprio filtro, e depois a zona e a central gastam só algumas batidas do clock. No ultrassom são de 0,3 a 0,4 s, por causa das 3 leituras seguidas, a 10 por segundo. Esses números saem do código; na placa ainda não foram medidos.

- **Onde estão as prioridades?** A chave da zona em 0 ganha de tudo e isola a zona. Depois vem o desarme, que vale em qualquer estado. Na zona, a falha não espera o Tcorr e, no limite exato do prazo, os dois sensores juntos ganham do prazo vencido. Na central, se duas zonas alarmam juntas, vale a de menor número.

## O que já foi testado e o que falta

Se o professor perguntar como está o projeto, a resposta honesta é esta: a lógica inteira passa na simulação, o Block Design gerou o bitstream e as zonas 1, 2 e 3 já funcionaram na placa, com os sensores de verdade. A zona 4 alarmava, mas saía sempre degradada por um defeito no bloco pulsos, corrigido em 3/12 na simulação; falta gravar o bitstream novo e repetir o teste dela na placa.

Já visto funcionando:

- a simulação, com 167 casos conferidos automaticamente, nos blocos e no conjunto. Ela rodou no GHDL, um simulador de VHDL gratuito, e não no simulador do Vivado;

- o Block Design no Vivado 2018.2: o projeto alarme_g6, com os 21 blocos ligados, gerou o bitstream em 1/12;

- as zonas 1, 2 e 3 na placa, com os sensores de verdade;

- a distância do ultrassom no display, que bateu com a distância real.

Ainda não testado na placa:

- a zona 4 com o bitstream corrigido em 3/12. Com o anterior ela alarmava, mas saía sempre degradada, porque a sirene apagava o som guardado;

- a sirene, o estrobo e a cerca ligados de verdade, porque a placa de potência não foi montada;

- a ligação com a ESP32.

Em aberto no Block Design:

- o número de timing. A rubrica pede timing validado: o Vivado confere se todo sinal chega antes da próxima batida do clock. O resultado é o WNS, no quadro Timing do Project Summary; ele não pode ser negativo e ainda não está anotado aqui;

- uma pergunta para o professor. O enunciado cita blocos prontos do catálogo do Vivado, os IPs, como Clocking Wizard, Concat e Slice, e o nosso Block Design só tem blocos nossos em VHDL, como no lab do ultrassom. Falta saber se ele aceita assim.

Números que só a bancada confirma: o Tcorr de cada zona, os 2 cm do ultrassom, os 3 pulsos da vibração e se a força e o toque acusam em 1 ou em 0.
