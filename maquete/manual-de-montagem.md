# Manual de montagem da maquete G6

A maquete monta em 21 passos, da base aos plugues, e tudo é encaixe: nenhuma peça impressa precisa de cola instantânea. Vai cola quente só no tubo do LDR e fita dupla face nos componentes. Em cada imagem, a peça laranja é a que entra naquele passo, e a seta vermelha mostra o sentido do encaixe.

A ordem importa em dois pontos. Os cabos das zonas entram com a base ainda de cabeça para baixo, e os três pórticos entram antes do painel, que desce por trás deles e os trava.

![A maquete G6 montada: base preta com muro, casa branca de quatro cômodos, quadro técnico ao fundo e luminária do estrobo sobre três pórticos](figuras/manual-de-montagem/image1.png)

## Antes de começar

São 32 peças impressas e 14 clipes, em 11 mesas de impressão. A coluna Mesa diz em qual arquivo da pasta mesas a peça sai, e a última coluna mostra o passo em que ela entra.

| Peça                           | Qtde. | Cor    | Mesa        | Passo   |
|--------------------------------|-------|--------|-------------|---------|
| Placas da base A1, A2, B1 e B2 | 4     | preto  | 01 a 04     | 1       |
| Placas da base C1 e C2         | 2     | preto  | 05 e 06     | 1       |
| Clipe, o de um risco           | 14    | preto  | 04          | 2       |
| Tiras do muro F1 e F2          | 2     | preto  | 01          | 4       |
| Tiras do muro E1 e E2          | 2     | preto  | 02          | 4       |
| Tiras do muro D1 e D2          | 2     | preto  | 03          | 4       |
| Pórtico                        | 3     | preto  | 07, 08 e 09 | 6 e 7   |
| Painel do quadro, metade E     | 1     | preto  | 07          | 8       |
| Painel do quadro, metade D     | 1     | preto  | 08          | 9       |
| Cantoneira da Basys            | 4     | preto  | 02          | 11      |
| Luminária, metades E e D       | 2     | preto  | 05 e 06     | 12      |
| Módulos das zonas 1 e 2        | 2     | branco | 10          | 14 a 17 |
| Módulos das zonas 3 e 4        | 2     | branco | 11          | 18 e 19 |
| Sela do PIR                    | 1     | preto  | 04          | 14      |
| Tubo do LDR                    | 1     | preto  | 04          | 15      |
| Porta                          | 1     | branco | 11          | 16      |
| Placa de pisada                | 1     | branco | 11          | 18      |
| Pedestal                       | 1     | branco | 11          | 19      |

Do clipe imprimem-se 16, então dois sobram.

O que não é impresso:

- **Do guia de solda:** os quatro cabos de zona com plugue de 8 pinos, as quatro caixas de passagem, a placa de potência, os três módulos MOSFET, a entrada de 12 V e os quatro plugues Pmod.

- **Sensores:** PIR, módulo LDR, laser, reed com ímã, ultrassom, SW-420, FSR402, toque TTP223 e sensor de som.

- **Quadro:** protoboard com a ESP32 e a Basys 3.

- **Fita de LED:** 77 cm para a cerca e seis fileiras de 33 cm para o estrobo, 2,75 m ao todo.

- **Janela:** folha de 55 × 43 mm cortada da capa de CD.

Para prender:

- **Cola instantânea:** só se algum encaixe sair frouxo: uma gota na lingueta.

- **Fita dupla face de espuma, 12 mm:** sensores, caixas de passagem, placa de potência e MOSFETs.

- **Cola quente:** tubo do LDR e ajuste fino do laser.

- **Fita crepe:** cabos sob a base.

- **EVA de 2 mm:** calço do sensor de força.

- **Papel adesivo:** as oito etiquetas do painel.

- **Abraçadeiras de 2,5 mm, se houver:** cabos e fios no painel.

## Base

A base é montada de cabeça para baixo, e os cabos das zonas entram antes de virar.

### Passo 1: juntar as seis placas

![Passo 1: as seis placas da base de cabeça para baixo, A1 e A2 atrás, B1 e B2 no meio, C1 e C2 na frente, com setas juntando todas](figuras/manual-de-montagem/image2.png)

1.  Numa mesa plana, vire as seis placas com o tampo liso para baixo.

2.  Arrume como na figura. As saias cheias ficam sempre para fora, e as abas de dentro encostam duas a duas.

3.  Para reconhecer cada uma: as A têm quatro janelas na saia, as B não têm janela e as C não têm baia. A C2 é a do rasgo comprido no tampo.

### Passo 2: prender os 14 clipes

![Passo 2: os 14 clipes descendo sobre as emendas da base virada, seis na emenda do meio e quatro em cada emenda atravessada](figuras/manual-de-montagem/image3.png)

1.  Cada clipe abraça as duas abas de uma emenda. Empurre até o fundo do clipe encostar na borda das abas.

2.  São seis na emenda comprida do meio e quatro em cada emenda atravessada.

3.  Deixe livres os recortes das abas: é por eles que os cabos passam no passo 3.

Confere: empurrando uma placa pela ponta, as seis andam juntas.

### Passo 3: deitar os quatro cabos das zonas

![Passo 3: a base virada com os quatro cabos nos recortes das abas; Z1 e Z2 pelas margens, Z3 e Z4 pelo meio, todos chegando ao rasgo da placa C2](figuras/manual-de-montagem/image4.png)

Com a base virada, os recortes das abas ficam à mostra e o cabo entra por cima, sem enfiar ponta por furo.

1.  Empurre o plugue de cada cabo pelo rasgo comprido da placa C2 e passe uns 12 cm para o outro lado.

2.  Deite o cabo nos recortes das abas, pelo caminho da tabela.

3.  A outra ponta sai pela baia da zona. Sobram de 24 a 36 cm ali: é a folga para o módulo sair da base depois.

4.  Prenda cada cabo no tampo com dois pedaços de fita crepe.

5.  Vire a base: apoie um papelão por cima, segure como um sanduíche e vire. Os clipes alinham as placas, mas não confie neles para segurar a base no ar.

| Zona | Cabo  | Sai pela baia da placa | Caminho                                   |
|------|-------|------------------------|-------------------------------------------|
| Z1   | 90 cm | A1                     | margem de fora de A1 e B1, depois C1 e C2 |
| Z2   | 90 cm | A2                     | margem de fora de A2 e B2, depois C2      |
| Z3   | 70 cm | B1                     | direto para a C1, depois C2               |
| Z4   | 70 cm | B2                     | direto para a C2                          |

## Muro e cerca

### Passo 4: encaixar o muro

![Passo 4: as seis tiras do muro descendo nos rasgos do tampo: E1 e E2 à esquerda, F1 e F2 na frente, D1 e D2 à direita](figuras/manual-de-montagem/image5.png)

1.  Com a base de pé, desça cada tira com as três linguetas nos rasgos do tampo.

2.  A face lisa, a que saiu da mesa da impressora, fica para fora.

3.  E é esquerda, F é frente e D é direita. Com a face lisa para fora, cada tira só entra no seu lugar: se as linguetas não acharem os rasgos, troque de lado ou gire a tira.

4.  Se alguma ficar frouxa, pingue cola instantânea em cada lingueta.

### Passo 5: colar a fita de LED da cerca

![Passo 5: a fita de LED da cerca colada na face de dentro do muro, começando pela ponta de trás do muro direito](figuras/manual-de-montagem/image6.png)

1.  Corte 14 segmentos de fita, uns 77 cm, sempre na marca de corte.

2.  Cole na face de dentro do muro, a 2 mm do topo.

3.  Comece pela ponta de trás do muro direito, a mais perto da placa de potência, e dobre a fita nos dois cantos da frente.

4.  Os fios dessa ponta vão ao MOSFET da cerca, que entra no passo 10.

## Estrutura e quadro técnico

Três pórticos iguais seguram a luminária e o painel. Eles entram primeiro; o painel desce por trás deles e os trava.

### Passo 6: levar os três pórticos à base

![Passo 6: os três pórticos, inclinados, descendo sobre a faixa do fundo da base; cada um tem um rasgo para a ponta do pé e outro para o dente de trás](figuras/manual-de-montagem/image7.png)

1.  Cada pórtico tem dois rasgos em linha no tampo da faixa do fundo: o da frente recebe a ponta do pé e o de trás, o dente de trás. Há um par na ponta esquerda, um ao lado da emenda das placas C1 e C2 e um na ponta direita.

2.  Segure o pórtico em pé, com a viga de cima apontando para a frente, por cima da casa.

3.  Os três são iguais: qualquer um serve em qualquer lugar.

### Passo 7: encaixar o pé de cada pórtico

![Passo 7: o pé do pórtico de lado, com a base em corte, em três posições: inclinado com a ponta no rasgo da frente; empurrado para a frente, com o gancho debaixo do tampo; e abaixado, com o dente de trás no rasgo](figuras/manual-de-montagem/image8.png)

A figura mostra o pé visto de lado, com a base em corte.

1.  Incline o pórtico para a frente, com a parte de trás do pé uns 15 mm no ar, e desça a ponta do pé no rasgo da frente.

2.  Empurre para a frente até parar. O gancho da ponta entra debaixo do tampo.

3.  Abaixe a parte de trás. O dente de trás entra no rasgo dele, e o pórtico não corre mais.

4.  Repita nos outros dois.

Confere: puxando a ponta do pé para cima, ela não sai. O pórtico ainda balança de lado: quem o firma é o painel, nos próximos passos.

### Passo 8: descer a metade esquerda do painel

![Passo 8: a metade esquerda do painel descendo por trás dos pórticos da esquerda e do meio, com o recorte do cabo USB embaixo](figuras/manual-de-montagem/image9.png)

1.  A metade E é a do recorte comprido embaixo, por onde passa o cabo USB. A frente é a face com os rebaixos das etiquetas e fica virada para a casa.

2.  Leve a metade por cima dos pórticos da esquerda e do meio e desça reto, por trás dos pilares. Cada ponta do painel entra no garfo do pórtico, entre o pilar e o dedo de trás.

3.  Se um pórtico estiver torto, endireite com a mão: o entalhe de baixo do painel abraça o pé dele.

4.  No fim da descida, as três linguetas de baixo entram nos rasgos da placa C1.

Confere: a borda de baixo encosta no tampo de ponta a ponta.

### Passo 9: descer a metade direita do painel

![Passo 9: a metade direita do painel descendo entre o pórtico do meio e o da direita; a emenda fica atrás do pórtico do meio](figuras/manual-de-montagem/image10.png)

1.  Deixe as quatro pontas de cabo que saem do rasgo da C2 na frente do painel.

2.  Desça a metade D do mesmo jeito, entre o pórtico do meio e o da direita. As duas metades se encontram atrás do pórtico do meio.

Confere: o painel fica em pé e não balança, e os pórticos não levantam quando se empurra o painel para trás. Para desmontar, o painel sai puxando para cima; só depois saem os pórticos.

### Passo 10: prender a eletrônica no painel

![Passo 10: protoboard com a ESP32 à esquerda do painel; placa de potência, três MOSFETs e entrada de 12 V à direita](figuras/manual-de-montagem/image11.png)

1.  Cole as oito etiquetas nos rebaixos. Eles medem 82 × 12, 60 × 9, 52 × 9 e 30 × 9 mm, mais quatro de 14 × 7 mm. Corte cada etiqueta 1 mm menor.

2.  Protoboard com a ESP32: na metade esquerda, com a borda de baixo a 40 mm do tampo, entre o pórtico da esquerda e o do meio. Cabe uma protoboard de até 168 mm.

3.  Placa de potência: à direita, no alto, com a borda de cima a 18 mm do topo do painel.

4.  Módulos MOSFET: em coluna abaixo dela, com o da sirene embaixo, o do estrobo no meio e o da cerca em cima.

5.  Entrada de 12 V: embaixo, à direita dos MOSFETs.

Os 12 V ficam só na metade direita, e nenhum fio de 12 V passa pela protoboard. As ligações entre essas peças são as do [guia de solda](guia-de-solda.md).

### Passo 11: montar o berço da Basys

![Passo 11: quatro cantoneiras nos rasgos da placa C1, a Basys descendo entre elas e os plugues Pmod entrando pelos lados: JA e JXADC à esquerda, JB e JC à direita](figuras/manual-de-montagem/image12.png)

1.  Encaixe as quatro cantoneiras nos rasgos em L da placa C1. São iguais: gire cada uma até o L abraçar o canto. A lingueta entra justa e não leva cola.

2.  Pouse a Basys entre elas, sobre os próprios pés de borracha, com a borda do conector USB virada para o painel.

3.  Passe o cabo USB pelo recorte de baixo do painel.

4.  Encaixe os quatro plugues Pmod pelos lados, cada um no conector de mesmo nome impresso na placa.

A Basys é do laboratório: ela só pousa no berço, e nada é colado nela.

## Estrobo

### Passo 12: colar as fitas de LED na luminária

![Passo 12: a luminária deitada com as bordas para cima e as seis fileiras de LED descendo sobre ela; a saída dos fios fica na ponta do lado da potência](figuras/manual-de-montagem/image13.png)

Na bancada é mais fácil do que com a luminária no alto.

1.  Deite as duas metades com as bordas para cima, encostadas pela ponta sem borda.

2.  Cole as seis fileiras de 33 cm lado a lado, atravessando a emenda. Comece cada uma logo depois do recorte da ponta, o do pórtico.

3.  Numa das pontas, ligue as seis fileiras em paralelo, + com + e − com −, e solde os dois fios que vão ao MOSFET do estrobo. Passa 1,1 A: use dois condutores do cabo de rede juntos em cada fio.

4.  Tire os fios pelo recorte largo da borda de trás, a que tem um recorte a mais em cada ponta. Essa ponta vai ficar do lado direito do quadro, o da potência.

### Passo 13: apoiar a luminária nos pórticos

![Passo 13: a luminária com as fitas descendo sobre os três pórticos](figuras/manual-de-montagem/image14.png)

1.  Vire a luminária com os LEDs para baixo, apoiando a emenda com a mão.

2.  Desça sobre os três pórticos. Os recortes das bordas encaixam na viga de cada um, a emenda fica sobre o do meio, e a borda da saída dos fios fica do lado do painel.

3.  Leve os fios pelo pórtico da direita até o MOSFET do estrobo.

Confere: a luminária não desliza para os lados nem para a frente. Ela só apoia e sai levantando.

## Zonas

Cada módulo é montado ao lado da base, ao alcance da ponta do seu cabo. Em todos vale a mesma regra: o rabicho passa pelo rasgo do piso antes de a segunda ponta ser soldada. Os sensores vão colados com fita dupla face, e as ligações são as das figuras do [guia de solda](guia-de-solda.md).

### Passo 14: zona 1, PIR e sela

![Passo 14: o PIR entrando por fora na parede esquerda do módulo da zona 1 e a sela descendo por cima da parede; os fios descem por fora](figuras/manual-de-montagem/image15.png)

1.  Por fora da parede esquerda do hall, passe a cúpula do PIR pelo rasgo, até a placa encostar na parede.

2.  Prenda a placa com duas tirinhas de fita dupla face, uma de cada lado da cúpula.

3.  Deixe os três fios descendo por fora da parede.

4.  Desça a sela por cima da parede: a tampa cobre o PIR por fora, a viseira fica por dentro e as duas chavetas entram no rasgo. Não leva cola.

A viseira tem 25 mm e limita o campo do PIR ao hall. Pode ser encurtada depois do teste.

### Passo 15: zona 1, barreira do laser

![Passo 15: dentro do hall, o módulo LDR e o tubo indo para a parede esquerda, o laser indo para a parede do fundo e a caixa de passagem subindo por baixo do piso](figuras/manual-de-montagem/image16.png)

1.  Dobre as pernas do LDR em 90°, para ele olhar para dentro do cômodo.

2.  Cole o módulo LDR deitado na parede esquerda, por dentro, com o LDR a 20 mm do piso e a 4 mm da parede do fundo.

3.  Enfie o tubo no LDR e prenda com um pingo de cola quente.

4.  Cole o laser deitado na parede do fundo, a 20 mm do piso, apontado para o tubo. Ligue-o antes de fixar de vez e ajuste até o ponto vermelho sumir dentro do tubo.

5.  Desça os rabichos pelos dois rasgos do piso, um ao pé de cada peça.

6.  Solde os três rabichos da zona na caixa de passagem e prenda a plaquinha sob o piso.

### Passo 16: zona 2, porta e reed

![Passo 16: por dentro da sala, a porta chegando aos dois olhais da dobradiça, o reed indo para o batente e o ímã na ponta livre da folha](figuras/manual-de-montagem/image17.png)

1.  Por dentro da sala, segure a porta uns 7 mm acima do piso, com os dois pinos sobre os furos dos olhais, e desça. Ela abre para dentro e sai puxando para cima.

2.  Cole o reed, a parte que tem fios, no batente, por dentro, do lado oposto à dobradiça e a 26 mm do piso.

3.  Cole o ímã na ponta livre da folha, na mesma altura, a menos de 5 mm do reed com a porta fechada.

4.  Desça os fios do reed pelo rasgo do piso ao pé dele.

Confere: com o multímetro no bip, o reed muda de estado quando a porta abre uns 2 cm.

### Passo 17: zona 2, ultrassom

![Passo 17: o ultrassom indo para a parede do fundo da sala, de frente para a porta, e a caixa de passagem subindo por baixo do piso](figuras/manual-de-montagem/image18.png)

1.  Cole o HC-SR04 deitado na parede do fundo da sala, por dentro, de frente para a porta, com os pinos para baixo e a borda de baixo a 28 mm do piso.

2.  Centralize com a porta.

3.  Desça o rabicho de quatro fios pelo rasgo do piso ao pé do sensor.

4.  Solde os rabichos na caixa de passagem, que leva o divisor de 1 kΩ e 2 kΩ do ECHO, e prenda a plaquinha sob o piso.

### Passo 18: zona 3, janela e piso

![Passo 18: a folha da janela com o SW-420 descendo pelos trilhos; a placa de pisada descendo sobre o FSR; a caixa de passagem subindo por baixo](figuras/manual-de-montagem/image19.png)

1.  Cole o SW-420 no meio da folha da janela, com fita dupla face ou cola quente. Cola instantânea embaça o plástico.

2.  Desça a folha pelos dois trilhos da parede esquerda, com o sensor virado para dentro do quarto.

3.  Cole o FSR no piso, sob a janela, com o centro a 22 mm da parede e a cauda apontada para o rasgo do fundo. Não vinque a cauda.

4.  Ponha um disco de EVA de 2 mm sobre a área redonda do FSR e a placa de pisada por cima, presa só no EVA.

5.  Desça o rabicho do SW-420 pelo rasgo ao lado do trilho da frente, e a cauda do FSR pelo outro.

6.  Solde na caixa de passagem, que leva o resistor de 10 kΩ do FSR, e prenda a plaquinha sob o piso. As pernas do FSR não levam solda: use dois jumpers fêmea.

### Passo 19: zona 4, pedestal e som

![Passo 19: o pedestal descendo sobre o rasgo do piso, com o sensor de toque e o objeto por cima; o sensor de som indo para a parede direita; a caixa de passagem subindo por baixo](figuras/manual-de-montagem/image20.png)

1.  Passe os três fios do sensor de toque pelo furo do tampo do pedestal e pelo rasgo quadrado do piso. Só depois solde a outra ponta.

2.  Cole o pedestal no piso, centrado no rasgo, e o sensor de toque no tampo do pedestal.

3.  Pouse o objeto protegido sobre o sensor de toque.

4.  Cole o sensor de som deitado na parede direita, por dentro, com o microfone virado para o objeto e a borda de baixo a 33 mm do piso.

5.  Desça o rabicho do som pelo rasgo ao pé dele.

6.  Solde os rabichos na caixa de passagem e prenda a plaquinha sob o piso.

Confere: tocar no objeto muda a saída do sensor de toque. Se não mudar, troque por um objeto de metal ou forre o objeto com papel-alumínio. Ligue a alimentação com o objeto já pousado e sem encostar nele: o sensor de toque toma como normal o que estiver em cima dele ao ligar. Se a saída ficar presa em 1 depois de pousar o objeto, desligue e ligue a zona de novo.

### Passo 20: descer os quatro módulos

![Passo 20: os quatro módulos das zonas descendo nas baias da base: Z1 e Z2 na frente, Z3 e Z4 atrás](figuras/manual-de-montagem/image21.png)

1.  Confira em cada módulo: caixa de passagem presa sob o piso e nenhum fio fora dos rasgos.

2.  Acomode a sobra do cabo dentro da baia.

3.  Desça o módulo reto. Ele assenta no chanfro da baia, fica rente ao tampo e não leva cola.

4.  Na zona 1, guie os fios do PIR para o recorte da base que fica ao lado da parede esquerda.

Confere: os quatro módulos ficam na mesma altura e nenhum balança.

## Ligação

### Passo 21: encaixar os plugues e conferir

![Passo 21: os quatro plugues das zonas chegando ao painel: Z1 e Z2 embaixo, Z3 e Z4 em cima](figuras/manual-de-montagem/image22.png)

1.  Leve o plugue de cada cabo até a etiqueta da sua zona no painel: Z1 e Z2 embaixo, Z3 e Z4 em cima.

2.  Ligue cada plugue à protoboard com oito jumpers macho-fêmea, a fêmea no plugue e o macho na protoboard. São 32 jumpers, nas colunas das figuras 6 e 7 do guia de solda (seção Protoboard da central).

3.  Prenda os cabos com uma abraçadeira em cada par de furos do painel, logo abaixo dos plugues.

4.  Confira a ordem dos oito pinos pela cor dos fios, como na figura do cabo no guia de solda.

O modelo define o lugar de cada plugue, mas não o conector do outro lado. Os jumpers são a saída com o material que vocês já têm, e ainda não foram testados.

Antes de ligar:

- [ ] O +12 V não apita com nenhum ponto do lado da Basys.

- [ ] Cada plugue de zona está sob a etiqueta certa, com o pino 1 do lado marcado.

- [ ] Só a Basys ligada, com SW0 a SW3 para cima: LD4 a LD7 apagam.

- [ ] Puxar o plugue de uma zona acende o LED de DEG dela.

- [ ] ESP32 no USB: é ela que dá os 5 V dos sensores das zonas 1 e 2.

- [ ] Por último, a fonte de 12 V na tomada.

Se algum LED de DEG continuar aceso, o passo a passo está em [Como usar o alarme na Basys](../docs/como-usar.md).

## O que foi conferido e o que só a impressão mostra

Nenhuma peça desta versão foi impressa. A única impressão até hoje é a peça de teste preta do lote 1, que deu o encaixe de 2,0 em 2,3 mm usado no muro, no painel e nos pórticos. O resto foi conferido no modelo: nenhuma peça invade outra, cada encaixe fica preso, cada peça chega ao lugar pelo caminho deste manual, e os pórticos ficam em pé com a luminária em cima.

O projeto não depende mais de medir componente nem de peça de teste. Onde faltava uma medida, a peça aceita a faixa inteira.

| O quê                                                                                   | Margem do projeto                                                                              | Se mesmo assim não servir                        |
|-----------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------|--------------------------------------------------|
| Cabo USB da Basys                                                                       | Recorte de 76 mm no painel E: pega o conector em qualquer ponto da metade esquerda da borda    | Alargar o recorte com estilete: a chapa tem 2 mm |
| Altura da Basys                                                                         | Cantoneiras de 10 mm, só nos cantos: seguram a placa com pés de 2 a 8 mm                       | Calçar a placa por baixo                         |
| Fita de LED                                                                             | 64 mm livres na largura da luminária e 344 mm no comprimento: cabem seis fileiras de até 10 mm | Usar cinco fileiras                              |
| Módulos brancos na baia                                                                 | A mesma folga de 0,25 mm por lado que encaixou certo em preto                                  | Lixar de leve o chanfro de baixo do módulo       |
| Encaixes de tipo novo: pórtico, painel no garfo, luminária, janela, porta e sela do PIR | Folga igual ou maior que a do muro, que já foi testada: 0,15 a 0,3 mm por lado                 | Raspar com estilete a rebarba da primeira camada |

Duas coisas não dependem da impressão e continuam por testar:

- **Plugue da zona na protoboard:** oito jumpers macho-fêmea por zona. Monte uma zona, repita o teste do DEG e só então ligue as outras. Se der mau contato, troque os jumpers por um conector fêmea soldado.

- **Ultrassom na sala de 10 cm:** o sensor fica a uns 8 cm da porta, e com o limiar antigo, de 5 cm, só um objeto a menos de 3 cm dele mudava a leitura o bastante. Em 3/12 o limiar do bloco cond_z2 baixou para 2 cm (11600): agora acusa qualquer coisa a até 6 cm do sensor. Vale só com o bitstream gerado depois dessa data; falta conferir na maquete montada.

As presilhas impressas dos outros sensores não foram desenhadas: eles vão com fita dupla face, como previsto na lista de compras.
