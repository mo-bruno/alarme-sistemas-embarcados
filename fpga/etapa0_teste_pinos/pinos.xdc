## pinos.xdc do alarme G6
## Feito a partir do arquivo mestre da Basys 3, como nas aulas: as linhas usadas
## foram descomentadas e os nomes trocados pelos sinais do projeto.
## Os lacos de presenca e o reed tem PULLUP; as entradas que vem da ESP32 tem PULLDOWN.

## This file is a general .xdc for the Basys3 rev B board
## To use it in a project:
## - uncomment the lines corresponding to used pins
## - rename the used ports (in each line, after get_ports) according to the top level signal names in the project

## Clock signal
set_property PACKAGE_PIN W5 [get_ports clk]
	set_property IOSTANDARD LVCMOS33 [get_ports clk]
	create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## Igual ao projeto de ultrassom das aulas: o bloco Mede usa o echo como relogio
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets echo_IBUF]

## Switches
set_property PACKAGE_PIN V17 [get_ports {sw[0]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[0]}]
set_property PACKAGE_PIN V16 [get_ports {sw[1]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[1]}]
set_property PACKAGE_PIN W16 [get_ports {sw[2]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[2]}]
set_property PACKAGE_PIN W17 [get_ports {sw[3]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[3]}]
set_property PACKAGE_PIN W15 [get_ports {sw[4]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[4]}]
set_property PACKAGE_PIN V15 [get_ports {sw[5]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[5]}]
set_property PACKAGE_PIN W14 [get_ports {sw[6]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[6]}]
set_property PACKAGE_PIN W13 [get_ports {sw[7]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[7]}]
set_property PACKAGE_PIN V2 [get_ports {sw[8]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[8]}]
set_property PACKAGE_PIN T3 [get_ports {sw[9]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[9]}]
set_property PACKAGE_PIN T2 [get_ports {sw[10]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[10]}]
set_property PACKAGE_PIN R3 [get_ports {sw[11]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[11]}]
set_property PACKAGE_PIN W2 [get_ports {sw[12]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[12]}]
set_property PACKAGE_PIN U1 [get_ports {sw[13]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[13]}]
set_property PACKAGE_PIN T1 [get_ports {sw[14]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[14]}]
set_property PACKAGE_PIN R2 [get_ports {sw[15]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {sw[15]}]


## LEDs
set_property PACKAGE_PIN U16 [get_ports {led[0]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[0]}]
set_property PACKAGE_PIN E19 [get_ports {led[1]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[1]}]
set_property PACKAGE_PIN U19 [get_ports {led[2]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[2]}]
set_property PACKAGE_PIN V19 [get_ports {led[3]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[3]}]
set_property PACKAGE_PIN W18 [get_ports {led[4]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[4]}]
set_property PACKAGE_PIN U15 [get_ports {led[5]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[5]}]
set_property PACKAGE_PIN U14 [get_ports {led[6]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[6]}]
set_property PACKAGE_PIN V14 [get_ports {led[7]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[7]}]
set_property PACKAGE_PIN V13 [get_ports {led[8]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[8]}]
set_property PACKAGE_PIN V3 [get_ports {led[9]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[9]}]
set_property PACKAGE_PIN W3 [get_ports {led[10]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[10]}]
set_property PACKAGE_PIN U3 [get_ports {led[11]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[11]}]
set_property PACKAGE_PIN P3 [get_ports {led[12]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[12]}]
set_property PACKAGE_PIN N3 [get_ports {led[13]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[13]}]
set_property PACKAGE_PIN P1 [get_ports {led[14]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[14]}]
set_property PACKAGE_PIN L1 [get_ports {led[15]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {led[15]}]


##7 segment display
set_property PACKAGE_PIN W7 [get_ports {seg[0]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[0]}]
set_property PACKAGE_PIN W6 [get_ports {seg[1]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[1]}]
set_property PACKAGE_PIN U8 [get_ports {seg[2]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[2]}]
set_property PACKAGE_PIN V8 [get_ports {seg[3]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[3]}]
set_property PACKAGE_PIN U5 [get_ports {seg[4]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[4]}]
set_property PACKAGE_PIN V5 [get_ports {seg[5]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[5]}]
set_property PACKAGE_PIN U7 [get_ports {seg[6]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {seg[6]}]

set_property PACKAGE_PIN V7 [get_ports dp]
	set_property IOSTANDARD LVCMOS33 [get_ports dp]

set_property PACKAGE_PIN U2 [get_ports {an[0]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {an[0]}]
set_property PACKAGE_PIN U4 [get_ports {an[1]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {an[1]}]
set_property PACKAGE_PIN V4 [get_ports {an[2]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {an[2]}]
set_property PACKAGE_PIN W4 [get_ports {an[3]}]
	set_property IOSTANDARD LVCMOS33 [get_ports {an[3]}]


##Buttons
set_property PACKAGE_PIN U18 [get_ports btnC]
	set_property IOSTANDARD LVCMOS33 [get_ports btnC]
set_property PACKAGE_PIN T18 [get_ports btnU]
	set_property IOSTANDARD LVCMOS33 [get_ports btnU]
set_property PACKAGE_PIN W19 [get_ports btnL]
	set_property IOSTANDARD LVCMOS33 [get_ports btnL]
set_property PACKAGE_PIN T17 [get_ports btnR]
	set_property IOSTANDARD LVCMOS33 [get_ports btnR]
set_property PACKAGE_PIN U17 [get_ports btnD]
	set_property IOSTANDARD LVCMOS33 [get_ports btnD]



##Pmod Header JA
##Sch name = JA1
## Zona 1, sensor A: PIR
set_property PACKAGE_PIN J1 [get_ports pir]
	set_property IOSTANDARD LVCMOS33 [get_ports pir]
##Sch name = JA2
## Zona 1, sensor B: receptor da barreira
set_property PACKAGE_PIN L2 [get_ports barreira]
	set_property IOSTANDARD LVCMOS33 [get_ports barreira]
##Sch name = JA3
## Zona 1: laco de presenca do conector
set_property PACKAGE_PIN J2 [get_ports pres1]
	set_property IOSTANDARD LVCMOS33 [get_ports pres1]
	set_property PULLUP true [get_ports pres1]
##Sch name = JA4
## Zona 1: liga o laser (opcional, por transistor)
set_property PACKAGE_PIN G2 [get_ports laser]
	set_property IOSTANDARD LVCMOS33 [get_ports laser]
##Sch name = JA7
## Zona 2, sensor A: reed da porta
set_property PACKAGE_PIN H1 [get_ports reed]
	set_property IOSTANDARD LVCMOS33 [get_ports reed]
	set_property PULLUP true [get_ports reed]
##Sch name = JA8
## Zona 2, sensor B: ECHO do ultrassom, ja em 3,3 V
set_property PACKAGE_PIN K2 [get_ports echo]
	set_property IOSTANDARD LVCMOS33 [get_ports echo]
##Sch name = JA9
## Zona 2: laco de presenca
set_property PACKAGE_PIN H2 [get_ports pres2]
	set_property IOSTANDARD LVCMOS33 [get_ports pres2]
	set_property PULLUP true [get_ports pres2]
##Sch name = JA10
## Zona 2: TRIG do ultrassom
set_property PACKAGE_PIN G3 [get_ports trigger]
	set_property IOSTANDARD LVCMOS33 [get_ports trigger]



##Pmod Header JB
##Sch name = JB1
## Zona 3, sensor A: vibracao
set_property PACKAGE_PIN A14 [get_ports vibra]
	set_property IOSTANDARD LVCMOS33 [get_ports vibra]
##Sch name = JB2
## Zona 3, sensor B: comparador do sensor de forca
set_property PACKAGE_PIN A16 [get_ports forca]
	set_property IOSTANDARD LVCMOS33 [get_ports forca]
##Sch name = JB3
## Zona 3: laco de presenca
set_property PACKAGE_PIN B15 [get_ports pres3]
	set_property IOSTANDARD LVCMOS33 [get_ports pres3]
	set_property PULLUP true [get_ports pres3]
##Sch name = JB4
#set_property PACKAGE_PIN B16 [get_ports {JB[3]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {JB[3]}]
##Sch name = JB7
## Zona 4, sensor A: som
set_property PACKAGE_PIN A15 [get_ports som]
	set_property IOSTANDARD LVCMOS33 [get_ports som]
##Sch name = JB8
## Zona 4, sensor B: toque
set_property PACKAGE_PIN A17 [get_ports toque]
	set_property IOSTANDARD LVCMOS33 [get_ports toque]
##Sch name = JB9
## Zona 4: laco de presenca
set_property PACKAGE_PIN C15 [get_ports pres4]
	set_property IOSTANDARD LVCMOS33 [get_ports pres4]
	set_property PULLUP true [get_ports pres4]
##Sch name = JB10
#set_property PACKAGE_PIN C16 [get_ports {JB[7]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {JB[7]}]



##Pmod Header JC
##Sch name = JC1
## ESP32 GPIO14: quadro serial (RX da Serial2)
set_property PACKAGE_PIN K17 [get_ports dados_tx]
	set_property IOSTANDARD LVCMOS33 [get_ports dados_tx]
##Sch name = JC2
## ESP32 GPIO34
set_property PACKAGE_PIN M18 [get_ports evt_req]
	set_property IOSTANDARD LVCMOS33 [get_ports evt_req]
##Sch name = JC3
## ESP32 GPIO32
set_property PACKAGE_PIN N17 [get_ports cmd_ack]
	set_property IOSTANDARD LVCMOS33 [get_ports cmd_ack]
##Sch name = JC4
## ESP32 GPIO33
set_property PACKAGE_PIN P18 [get_ports cmd_res]
	set_property IOSTANDARD LVCMOS33 [get_ports cmd_res]
##Sch name = JC7
## ESP32 GPIO25
set_property PACKAGE_PIN L17 [get_ports evt_ack]
	set_property IOSTANDARD LVCMOS33 [get_ports evt_ack]
	set_property PULLDOWN true [get_ports evt_ack]
##Sch name = JC8
## ESP32 GPIO26
set_property PACKAGE_PIN M19 [get_ports arm_req]
	set_property IOSTANDARD LVCMOS33 [get_ports arm_req]
	set_property PULLDOWN true [get_ports arm_req]
##Sch name = JC9
## ESP32 GPIO27
set_property PACKAGE_PIN P17 [get_ports disarm_req]
	set_property IOSTANDARD LVCMOS33 [get_ports disarm_req]
	set_property PULLDOWN true [get_ports disarm_req]
##Sch name = JC10
## ESP32 GPIO13: heartbeat
set_property PACKAGE_PIN R18 [get_ports hb]
	set_property IOSTANDARD LVCMOS33 [get_ports hb]
	set_property PULLDOWN true [get_ports hb]


##Pmod Header JXADC
##Sch name = XA1_P
## ESP32 GPIO35
set_property PACKAGE_PIN J3 [get_ports modo_deg]
	set_property IOSTANDARD LVCMOS33 [get_ports modo_deg]
##Sch name = XA2_P
## LED de um PC817 que puxa o EN da ESP32 para o GND
set_property PACKAGE_PIN L3 [get_ports reinicia_esp]
	set_property IOSTANDARD LVCMOS33 [get_ports reinicia_esp]
##Sch name = XA3_P
#set_property PACKAGE_PIN M2 [get_ports {JXADC[2]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {JXADC[2]}]
##Sch name = XA4_P
#set_property PACKAGE_PIN N2 [get_ports {JXADC[3]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {JXADC[3]}]
##Sch name = XA1_N
## optoacoplador da sirene
set_property PACKAGE_PIN K3 [get_ports sirene]
	set_property IOSTANDARD LVCMOS33 [get_ports sirene]
##Sch name = XA2_N
## optoacoplador do estrobo
set_property PACKAGE_PIN M3 [get_ports estrobo]
	set_property IOSTANDARD LVCMOS33 [get_ports estrobo]
##Sch name = XA3_N
## LED indicador da nevoa
set_property PACKAGE_PIN M1 [get_ports nevoa]
	set_property IOSTANDARD LVCMOS33 [get_ports nevoa]
##Sch name = XA4_N
## optoacoplador da cerca
set_property PACKAGE_PIN N1 [get_ports cerca]
	set_property IOSTANDARD LVCMOS33 [get_ports cerca]



##VGA Connector
#set_property PACKAGE_PIN G19 [get_ports {vgaRed[0]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaRed[0]}]
#set_property PACKAGE_PIN H19 [get_ports {vgaRed[1]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaRed[1]}]
#set_property PACKAGE_PIN J19 [get_ports {vgaRed[2]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaRed[2]}]
#set_property PACKAGE_PIN N19 [get_ports {vgaRed[3]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaRed[3]}]
#set_property PACKAGE_PIN N18 [get_ports {vgaBlue[0]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaBlue[0]}]
#set_property PACKAGE_PIN L18 [get_ports {vgaBlue[1]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaBlue[1]}]
#set_property PACKAGE_PIN K18 [get_ports {vgaBlue[2]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaBlue[2]}]
#set_property PACKAGE_PIN J18 [get_ports {vgaBlue[3]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaBlue[3]}]
#set_property PACKAGE_PIN J17 [get_ports {vgaGreen[0]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaGreen[0]}]
#set_property PACKAGE_PIN H17 [get_ports {vgaGreen[1]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaGreen[1]}]
#set_property PACKAGE_PIN G17 [get_ports {vgaGreen[2]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaGreen[2]}]
#set_property PACKAGE_PIN D17 [get_ports {vgaGreen[3]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {vgaGreen[3]}]
#set_property PACKAGE_PIN P19 [get_ports Hsync]
	#set_property IOSTANDARD LVCMOS33 [get_ports Hsync]
#set_property PACKAGE_PIN R19 [get_ports Vsync]
	#set_property IOSTANDARD LVCMOS33 [get_ports Vsync]


##USB-RS232 Interface
#set_property PACKAGE_PIN B18 [get_ports RsRx]
	#set_property IOSTANDARD LVCMOS33 [get_ports RsRx]
#set_property PACKAGE_PIN A18 [get_ports RsTx]
	#set_property IOSTANDARD LVCMOS33 [get_ports RsTx]


##USB HID (PS/2)
#set_property PACKAGE_PIN C17 [get_ports PS2Clk]
	#set_property IOSTANDARD LVCMOS33 [get_ports PS2Clk]
	#set_property PULLUP true [get_ports PS2Clk]
#set_property PACKAGE_PIN B17 [get_ports PS2Data]
	#set_property IOSTANDARD LVCMOS33 [get_ports PS2Data]
	#set_property PULLUP true [get_ports PS2Data]


##Quad SPI Flash
##Note that CCLK_0 cannot be placed in 7 series devices. You can access it using the
##STARTUPE2 primitive.
#set_property PACKAGE_PIN D18 [get_ports {QspiDB[0]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {QspiDB[0]}]
#set_property PACKAGE_PIN D19 [get_ports {QspiDB[1]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {QspiDB[1]}]
#set_property PACKAGE_PIN G18 [get_ports {QspiDB[2]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {QspiDB[2]}]
#set_property PACKAGE_PIN F18 [get_ports {QspiDB[3]}]
	#set_property IOSTANDARD LVCMOS33 [get_ports {QspiDB[3]}]
#set_property PACKAGE_PIN K19 [get_ports QspiCSn]
	#set_property IOSTANDARD LVCMOS33 [get_ports QspiCSn]


## Configuration options, can be used for all designs
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]
