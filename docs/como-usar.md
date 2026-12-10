# Como usar o alarme na Basys: passo a passo

O alarme tem três estados, e o display mostra em qual ele está: d desarmado, A armado e U disparado. O botão de cima arma, o de baixo desarma e o do meio apaga o aviso de sensor suspeito.

## Como funciona, em um minuto

O alarme está sempre em um de três estados, e o display diz qual.

| Display       | Estado    | O que quer dizer                                                                         |
|---------------|-----------|------------------------------------------------------------------------------------------|
| d e um número | desarmado | Alarme desligado: nenhum sensor dispara nada. O número é a distância do ultrassom, em cm |
| A             | armado    | Alarme ligado, vigiando                                                                  |
| U e um número | disparado | Um sensor acusou. O número é a zona que disparou                                         |

Armar é ligar o alarme, como ao sair de casa. Desarmar é desligar, e é também o que faz o disparo parar.

A casa tem quatro zonas, e cada zona tem dois sensores. Se os dois acusam quase juntos, o alarme é normal: tem gente ali. Se só um acusa, o alarme dispara do mesmo jeito, mas a zona fica marcada com o LED DEG (degradado), porque pode ser um sensor com defeito.

A marca DEG continua acesa depois de desarmar, para alguém ver. O botão do meio, o de reconhecer, apaga a marca.

Cada zona é ligada por uma chave. Zona com a chave para baixo está fora do alarme e fica com o LED DEG aceso: por isso, com todas as chaves para baixo, quatro LEDs DEG ficam acesos.

## Onde fica cada coisa na placa

Tudo o que o alarme usa tem o nome impresso na Basys. Os cinco botões formam uma cruz; as chaves e os LEDs são contados a partir da ponta direita.

![A placa no alarme: o display, os cinco botões em cruz, os LEDs de alarme e de DEG e as quatro chaves das zonas](figuras/como-usar/image1.png)

| Na placa  | Onde fica                         | O que faz                                      |
|-----------|-----------------------------------|------------------------------------------------|
| BTNU      | botão de cima da cruz             | arma                                           |
| BTND      | botão de baixo                    | desarma                                        |
| BTNC      | botão do meio                     | reconhece: apaga a marca DEG                   |
| BTNL      | botão da esquerda                 | guarda a distância do ultrassom, para a zona 2 |
| SW0 a SW3 | as quatro chaves da ponta direita | ligam as zonas 1 a 4                           |
| LD0 a LD3 | os quatro LEDs da ponta direita   | alarme das zonas 1 a 4                         |
| LD4 a LD7 | os quatro LEDs seguintes          | DEG das zonas 1 a 4                            |
| LD8       | o LED seguinte                    | aceso quando está armado                       |
| LD10      | dois LEDs depois                  | aceso quando disparou                          |

As outras chaves ficam para baixo. O LD14 só repete que alguma zona está em DEG ou desligada, e o botão da direita não entra agora.

## Zona 1, passo a passo

A zona 1 usa o PIR e a barreira do laser. Façam nesta ordem; embaixo de cada passo está o que tem de aparecer na placa.

1.  Gravem o alarme_top.bit, com as 16 chaves para baixo.

    - Aparece: display com d e um número; LEDs LD4, LD5, LD6, LD7 e LD14 acesos.

    - Se o display acender todos os segmentos, o que está gravado é o teste de pinos.

2.  Subam a chave SW0, a da ponta direita.

    - Aparece: o LD4 apaga. A zona 1 entrou no alarme.

3.  Cubram o PIR com o copo de papel, deixem o laser em cima do LDR e esperem 10 segundos sem mexer.

4.  Apertem o botão de cima (BTNU).

    - Aparece: display em A e LD8 aceso. Está armado.

5.  Tirem o copo e mexam a mão na frente do PIR.

    - Aparece na hora: LD0 e LD10 acesos e display em U 1. Disparou a zona 1.

    - Dois segundos depois: o LD4 acende. Só um sensor acusou, então o alarme é degradado.

6.  Apertem o botão de baixo (BTND).

    - Aparece: display de volta em d; LD0, LD8 e LD10 apagam. O LD4 continua aceso: é a marca guardada.

7.  Cubram o PIR de novo, esperem 10 segundos e apertem o botão do meio (BTNC).

    - Aparece: o LD4 apaga.

8.  Agora o alarme normal. Apertem o botão de cima (BTNU) de novo.

    - Aparece: display em A.

9.  Tirem o copo, mexam a mão na frente do PIR e, em menos de 2 segundos, cortem o feixe do laser com a outra mão.

    - Aparece: LD0 aceso e LD4 apagado. Os dois sensores acusaram: alarme normal.

10. Apertem o botão de baixo (BTND) e desçam a SW0.

A sirene e o estrobo ainda não estão ligados, então hoje o disparo aparece só no display e nos LEDs.

## Zonas 2, 3 e 4

O roteiro é o mesmo da zona 1: subir a chave, armar, acionar um sensor, desarmar, reconhecer, armar de novo e acionar os dois. Só mudam a chave, os LEDs e os sensores.

| Zona | Chave | LED de alarme | LED DEG | Primeiro sensor                   | Segundo sensor                           | Prazo |
|------|-------|---------------|---------|-----------------------------------|------------------------------------------|-------|
| 2    | SW1   | LD1           | LD5     | reed: afastar o ímã               | ultrassom: pôr a mão entre ele e a caixa | 3 s   |
| 3    | SW2   | LD2           | LD6     | vibração: batida firme na mesa    | força: apertar o FSR com força           | 10 s  |
| 4    | SW3   | LD3           | LD7     | som: uma palma perto do microfone | toque: dedo no sensor                    | 10 s  |

- Zona 2: antes de armar, encostem o ímã no reed, deixem a caixa parada na frente do ultrassom e apertem o botão da esquerda (BTNL). Ele guarda a distância atual como normal; a mão na frente muda a leitura e conta como invasão.

- Zonas 3 e 4: depois de uma batida ou de um barulho, esperem 11 segundos antes de armar ou de reconhecer. Na zona 4, façam o som primeiro e o toque depois: com o atraso em zero, o contrário dá degradado, porque a sirene já está tocando e o microfone é ignorado.

- Em todas: o segundo sensor tem de acusar enquanto o primeiro ainda está acusando, por exemplo com o ímã ainda afastado.

No fim, subam as quatro chaves juntas, armem e acionem qualquer sensor. O display mostra o número da zona que disparou primeiro.

## O painel no celular

O painel mostra o estado do alarme, o histórico e pede armar e desarmar, mas quem decide é a Basys: sem o painel, o alarme funciona igual. No dia da apresentação:

1.  No notebook do backend, deixem o backend rodando e, em outro terminal, liguem o túnel: `cloudflared tunnel --url http://localhost:8000`.

2.  O terminal imprime um endereço que começa com `https://` e termina em `.trycloudflare.com`. Ele muda toda vez que o túnel liga: mandem o endereço no grupo.

3.  No celular, abram o endereço e entrem com o usuário e a senha do grupo. O celular pode estar no 4G ou no Wi-Fi, e o microfone do agente só funciona por esse endereço https.

Se o túnel cair ou o endereço não abrir, ligue o túnel de novo e mande o endereço novo. Para encerrar o acesso, feche o terminal do túnel. A instalação e os cuidados estão em [`app/LEIAME.md`](../app/LEIAME.md).

## Se não acontecer o que está escrito

| O que aconteceu                                    | Por quê                                                                                                                             | O que fazer                                                                                                                   |
|----------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------|
| Apertei o botão de cima e o display continuou em d | algum sensor da zona ligada está acusando                                                                                           | PIR coberto, laser no LDR, ímã encostado e 3 s de silêncio; na zona 2, botão da esquerda antes. Depois, botão de cima de novo |
| Subi a chave e o LED DEG da zona não apagou        | falta o jumper de presença da zona; na zona 2, ultrassom sem leitura                                                                | conferir JA3, JA9, JB3 ou JB9 no GND; na zona 2, o número do display tem de ser diferente de 0                                |
| O botão do meio não apagou o LED DEG               | ele só funciona desarmado e com os sensores quietos                                                                                 | botão de baixo, 3 s com tudo em repouso e botão do meio                                                                       |
| Disparou sozinho logo depois de armar              | PIR vendo gente ou microfone pegando a conversa                                                                                     | cobrir o PIR; baixar a sensibilidade do som no trimpot                                                                        |
| Na zona 4, o alarme sempre sai degradado           | o toque veio antes do som com o atraso em zero; ou o bitstream é anterior a 3/12, que apagava o som guardado quando a sirene ligava | som primeiro e toque em até 10 s, ou atraso nas chaves (SW9 e SW10 para cima dão 3 s) e o som antes de a sirene ligar; gravar o bitstream novo          |
| Não dá para saber qual sensor está acusando        | o alarme não mostra sensor parado                                                                                                   | gravar o teste_pinos.bit e olhar os LEDs: cada sensor acende um                                                               |
| O display acende todos os segmentos                | o que está gravado é o teste de pinos                                                                                               | gravar o alarme_top.bit                                                                                                       |
