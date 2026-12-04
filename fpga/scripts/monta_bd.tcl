# monta_bd.tcl - monta o Block Design do alarme G6 no Vivado 2018.2.
# Usa os mesmos comandos do Block Design do projeto de ultrassom das aulas:
# cada bloco VHDL entra como modulo (create_bd_cell -type module -reference).
# Antes de rodar: todos os .vhd das pastas aulas/ e blocos/ ja adicionados ao projeto.
# Como rodar: no Tcl Console do Vivado,  source <caminho>/monta_bd.tcl

update_compile_order -fileset sources_1
create_bd_design "alarme"

# portas externas
create_bd_port -dir I clk
create_bd_port -dir I -from 15 -to 0 sw
create_bd_port -dir I btnC
create_bd_port -dir I btnU
create_bd_port -dir I btnL
create_bd_port -dir I btnR
create_bd_port -dir I btnD
create_bd_port -dir O -from 15 -to 0 led
create_bd_port -dir O -from 6 -to 0 seg
create_bd_port -dir O -from 3 -to 0 an
create_bd_port -dir O dp
create_bd_port -dir I pir
create_bd_port -dir I barreira
create_bd_port -dir I pres1
create_bd_port -dir O laser
create_bd_port -dir I reed
create_bd_port -dir I echo
create_bd_port -dir I pres2
create_bd_port -dir O trigger
create_bd_port -dir I vibra
create_bd_port -dir I forca
create_bd_port -dir I pres3
create_bd_port -dir I som
create_bd_port -dir I toque
create_bd_port -dir I pres4
create_bd_port -dir O dados_tx
create_bd_port -dir O evt_req
create_bd_port -dir O cmd_ack
create_bd_port -dir O cmd_res
create_bd_port -dir I evt_ack
create_bd_port -dir I arm_req
create_bd_port -dir I disarm_req
create_bd_port -dir I hb
create_bd_port -dir O modo_deg
create_bd_port -dir O reinicia_esp
create_bd_port -dir O sirene
create_bd_port -dir O estrobo
create_bd_port -dir O nevoa
create_bd_port -dir O cerca

# blocos
create_bd_cell -type module -reference tempo tempo_0
create_bd_cell -type module -reference chaves chaves_0
create_bd_cell -type module -reference botoes botoes_0
create_bd_cell -type module -reference disparo disparo_0
create_bd_cell -type module -reference Mede Mede_0
create_bd_cell -type module -reference gerador_cte gerador_cte_0
create_bd_cell -type module -reference cond_z1 cond_z1_0
create_bd_cell -type module -reference cond_z2 cond_z2_0
create_bd_cell -type module -reference cond_z3 cond_z3_0
create_bd_cell -type module -reference cond_z4 cond_z4_0
create_bd_cell -type module -reference mef_zona zona1
create_bd_cell -type module -reference mef_zona zona2
create_bd_cell -type module -reference mef_zona zona3
create_bd_cell -type module -reference mef_zona zona4
create_bd_cell -type module -reference mef_central central_0
create_bd_cell -type module -reference atuadores atuadores_0
create_bd_cell -type module -reference teste teste_0
create_bd_cell -type module -reference painel painel_0
create_bd_cell -type module -reference DISP DISP_0
create_bd_cell -type module -reference quadro quadro_0
create_bd_cell -type module -reference comandos comandos_0

# ligacoes
connect_bd_net -net clk_1 [get_bd_ports clk] [get_bd_pins tempo_0/clk] [get_bd_pins chaves_0/clk] [get_bd_pins botoes_0/clk] [get_bd_pins disparo_0/clk] [get_bd_pins Mede_0/clk] [get_bd_pins cond_z1_0/clk] [get_bd_pins cond_z2_0/clk] [get_bd_pins cond_z3_0/clk] [get_bd_pins cond_z4_0/clk] [get_bd_pins zona1/clk] [get_bd_pins zona2/clk] [get_bd_pins zona3/clk] [get_bd_pins zona4/clk] [get_bd_pins central_0/clk] [get_bd_pins atuadores_0/clk] [get_bd_pins teste_0/clk] [get_bd_pins DISP_0/clk] [get_bd_pins quadro_0/clk] [get_bd_pins comandos_0/clk]
connect_bd_net -net ms [get_bd_pins tempo_0/ms] [get_bd_pins botoes_0/ms] [get_bd_pins cond_z1_0/ms] [get_bd_pins cond_z2_0/ms] [get_bd_pins cond_z3_0/ms] [get_bd_pins cond_z4_0/ms] [get_bd_pins zona1/ms] [get_bd_pins zona2/ms] [get_bd_pins zona3/ms] [get_bd_pins zona4/ms] [get_bd_pins atuadores_0/ms] [get_bd_pins teste_0/ms] [get_bd_pins comandos_0/ms]
connect_bd_net -net um_seg [get_bd_pins tempo_0/um_seg] [get_bd_pins central_0/um_seg] [get_bd_pins quadro_0/um_seg]
connect_bd_net -net sw_1 [get_bd_ports sw] [get_bd_pins chaves_0/sw]
connect_bd_net -net tz [get_bd_pins chaves_0/tz] [get_bd_pins teste_0/tz] [get_bd_pins quadro_0/tz]
connect_bd_net -net tm [get_bd_pins chaves_0/tm] [get_bd_pins teste_0/tm] [get_bd_pins quadro_0/tm]
connect_bd_net -net atraso [get_bd_pins chaves_0/atraso] [get_bd_pins central_0/atraso]
connect_bd_net -net en1 [get_bd_pins chaves_0/en1] [get_bd_pins zona1/en] [get_bd_pins central_0/en1] [get_bd_pins quadro_0/en1]
connect_bd_net -net en2 [get_bd_pins chaves_0/en2] [get_bd_pins zona2/en] [get_bd_pins central_0/en2] [get_bd_pins quadro_0/en2]
connect_bd_net -net en3 [get_bd_pins chaves_0/en3] [get_bd_pins zona3/en] [get_bd_pins central_0/en3] [get_bd_pins quadro_0/en3]
connect_bd_net -net en4 [get_bd_pins chaves_0/en4] [get_bd_pins zona4/en] [get_bd_pins central_0/en4] [get_bd_pins quadro_0/en4]
connect_bd_net -net btnU_1 [get_bd_ports btnU] [get_bd_pins botoes_0/btnU]
connect_bd_net -net btnD_1 [get_bd_ports btnD] [get_bd_pins botoes_0/btnD]
connect_bd_net -net btnC_1 [get_bd_ports btnC] [get_bd_pins botoes_0/btnC]
connect_bd_net -net btnL_1 [get_bd_ports btnL] [get_bd_pins botoes_0/btnL]
connect_bd_net -net btnR_1 [get_bd_ports btnR] [get_bd_pins botoes_0/btnR]
connect_bd_net -net arma [get_bd_pins botoes_0/arma] [get_bd_pins central_0/arma]
connect_bd_net -net desarma [get_bd_pins botoes_0/desarma] [get_bd_pins central_0/desarma]
connect_bd_net -net reconhece [get_bd_pins botoes_0/reconhece] [get_bd_pins zona1/reconhece] [get_bd_pins zona2/reconhece] [get_bd_pins zona3/reconhece] [get_bd_pins zona4/reconhece]
connect_bd_net -net capta [get_bd_pins botoes_0/capta] [get_bd_pins cond_z2_0/capta]
connect_bd_net -net aplica [get_bd_pins botoes_0/aplica] [get_bd_pins teste_0/aplica]
connect_bd_net -net trigger_1 [get_bd_ports trigger] [get_bd_pins disparo_0/trigger] [get_bd_pins Mede_0/trigger] [get_bd_pins cond_z2_0/trigger]
connect_bd_net -net clkout [get_bd_pins disparo_0/clkout] [get_bd_pins gerador_cte_0/clk]
connect_bd_net -net echo_1 [get_bd_ports echo] [get_bd_pins Mede_0/echo]
connect_bd_net -net cont2 [get_bd_pins Mede_0/cont2] [get_bd_pins gerador_cte_0/cont2] [get_bd_pins cond_z2_0/cont2]
connect_bd_net -net dist2 [get_bd_pins gerador_cte_0/q2] [get_bd_pins painel_0/dist2]
connect_bd_net -net dist1 [get_bd_pins gerador_cte_0/q1] [get_bd_pins painel_0/dist1]
connect_bd_net -net dist0 [get_bd_pins gerador_cte_0/q0] [get_bd_pins painel_0/dist0]
connect_bd_net -net pir_1 [get_bd_ports pir] [get_bd_pins cond_z1_0/pir]
connect_bd_net -net barreira_1 [get_bd_ports barreira] [get_bd_pins cond_z1_0/barreira]
connect_bd_net -net pres1_1 [get_bd_ports pres1] [get_bd_pins cond_z1_0/pres]
connect_bd_net -net a1 [get_bd_pins cond_z1_0/a] [get_bd_pins zona1/a] [get_bd_pins quadro_0/a1]
connect_bd_net -net b1 [get_bd_pins cond_z1_0/b] [get_bd_pins zona1/b] [get_bd_pins quadro_0/b1]
connect_bd_net -net f1 [get_bd_pins cond_z1_0/f] [get_bd_pins zona1/f] [get_bd_pins quadro_0/f1]
connect_bd_net -net diag1 [get_bd_pins cond_z1_0/diag] [get_bd_pins zona1/diag] [get_bd_pins central_0/diag1]
connect_bd_net -net tcorr1 [get_bd_pins cond_z1_0/tcorr] [get_bd_pins zona1/tcorr] [get_bd_pins teste_0/tcorr1]
connect_bd_net -net laser_1 [get_bd_ports laser] [get_bd_pins cond_z1_0/laser]
connect_bd_net -net reed_1 [get_bd_ports reed] [get_bd_pins cond_z2_0/reed]
connect_bd_net -net pres2_1 [get_bd_ports pres2] [get_bd_pins cond_z2_0/pres]
connect_bd_net -net a2 [get_bd_pins cond_z2_0/a] [get_bd_pins zona2/a] [get_bd_pins quadro_0/a2]
connect_bd_net -net b2 [get_bd_pins cond_z2_0/b] [get_bd_pins zona2/b] [get_bd_pins quadro_0/b2]
connect_bd_net -net f2 [get_bd_pins cond_z2_0/f] [get_bd_pins zona2/f] [get_bd_pins quadro_0/f2]
connect_bd_net -net diag2 [get_bd_pins cond_z2_0/diag] [get_bd_pins zona2/diag] [get_bd_pins central_0/diag2]
connect_bd_net -net tcorr2 [get_bd_pins cond_z2_0/tcorr] [get_bd_pins zona2/tcorr] [get_bd_pins teste_0/tcorr2]
connect_bd_net -net vibra_1 [get_bd_ports vibra] [get_bd_pins cond_z3_0/vibra]
connect_bd_net -net forca_1 [get_bd_ports forca] [get_bd_pins cond_z3_0/forca]
connect_bd_net -net pres3_1 [get_bd_ports pres3] [get_bd_pins cond_z3_0/pres]
connect_bd_net -net a3 [get_bd_pins cond_z3_0/a] [get_bd_pins zona3/a] [get_bd_pins quadro_0/a3]
connect_bd_net -net b3 [get_bd_pins cond_z3_0/b] [get_bd_pins zona3/b] [get_bd_pins quadro_0/b3]
connect_bd_net -net f3 [get_bd_pins cond_z3_0/f] [get_bd_pins zona3/f] [get_bd_pins quadro_0/f3]
connect_bd_net -net diag3 [get_bd_pins cond_z3_0/diag] [get_bd_pins zona3/diag] [get_bd_pins central_0/diag3]
connect_bd_net -net tcorr3 [get_bd_pins cond_z3_0/tcorr] [get_bd_pins zona3/tcorr] [get_bd_pins teste_0/tcorr3]
connect_bd_net -net som_1 [get_bd_ports som] [get_bd_pins cond_z4_0/som]
connect_bd_net -net toque_1 [get_bd_ports toque] [get_bd_pins cond_z4_0/toque]
connect_bd_net -net pres4_1 [get_bd_ports pres4] [get_bd_pins cond_z4_0/pres]
connect_bd_net -net sirene_1 [get_bd_ports sirene] [get_bd_pins atuadores_0/sirene] [get_bd_pins cond_z4_0/sirene]
connect_bd_net -net a4 [get_bd_pins cond_z4_0/a] [get_bd_pins zona4/a] [get_bd_pins quadro_0/a4]
connect_bd_net -net b4 [get_bd_pins cond_z4_0/b] [get_bd_pins zona4/b] [get_bd_pins quadro_0/b4]
connect_bd_net -net f4 [get_bd_pins cond_z4_0/f] [get_bd_pins zona4/f] [get_bd_pins quadro_0/f4]
connect_bd_net -net diag4 [get_bd_pins cond_z4_0/diag] [get_bd_pins zona4/diag] [get_bd_pins central_0/diag4]
connect_bd_net -net tcorr4 [get_bd_pins cond_z4_0/tcorr] [get_bd_pins zona4/tcorr] [get_bd_pins teste_0/tcorr4]
connect_bd_net -net armada [get_bd_pins central_0/armada] [get_bd_pins zona1/armada] [get_bd_pins zona2/armada] [get_bd_pins zona3/armada] [get_bd_pins zona4/armada]
connect_bd_net -net t1 [get_bd_pins teste_0/t1] [get_bd_pins zona1/t]
connect_bd_net -net al1 [get_bd_pins zona1/al] [get_bd_pins central_0/al1] [get_bd_pins painel_0/al1]
connect_bd_net -net deg1 [get_bd_pins zona1/deg] [get_bd_pins painel_0/deg1] [get_bd_pins quadro_0/deg1]
connect_bd_net -net ev1 [get_bd_pins zona1/ev] [get_bd_pins central_0/ev1]
connect_bd_net -net est1 [get_bd_pins zona1/estado] [get_bd_pins quadro_0/est1]
connect_bd_net -net t2 [get_bd_pins teste_0/t2] [get_bd_pins zona2/t]
connect_bd_net -net al2 [get_bd_pins zona2/al] [get_bd_pins central_0/al2] [get_bd_pins painel_0/al2]
connect_bd_net -net deg2 [get_bd_pins zona2/deg] [get_bd_pins painel_0/deg2] [get_bd_pins quadro_0/deg2]
connect_bd_net -net ev2 [get_bd_pins zona2/ev] [get_bd_pins central_0/ev2]
connect_bd_net -net est2 [get_bd_pins zona2/estado] [get_bd_pins quadro_0/est2]
connect_bd_net -net t3 [get_bd_pins teste_0/t3] [get_bd_pins zona3/t]
connect_bd_net -net al3 [get_bd_pins zona3/al] [get_bd_pins central_0/al3] [get_bd_pins painel_0/al3]
connect_bd_net -net deg3 [get_bd_pins zona3/deg] [get_bd_pins painel_0/deg3] [get_bd_pins quadro_0/deg3]
connect_bd_net -net ev3 [get_bd_pins zona3/ev] [get_bd_pins central_0/ev3]
connect_bd_net -net est3 [get_bd_pins zona3/estado] [get_bd_pins quadro_0/est3]
connect_bd_net -net t4 [get_bd_pins teste_0/t4] [get_bd_pins zona4/t]
connect_bd_net -net al4 [get_bd_pins zona4/al] [get_bd_pins central_0/al4] [get_bd_pins painel_0/al4]
connect_bd_net -net deg4 [get_bd_pins zona4/deg] [get_bd_pins painel_0/deg4] [get_bd_pins quadro_0/deg4]
connect_bd_net -net ev4 [get_bd_pins zona4/ev] [get_bd_pins central_0/ev4]
connect_bd_net -net est4 [get_bd_pins zona4/estado] [get_bd_pins quadro_0/est4]
connect_bd_net -net arma_esp [get_bd_pins comandos_0/arma_esp] [get_bd_pins central_0/arma_esp]
connect_bd_net -net desarma_esp [get_bd_pins comandos_0/desarma_esp] [get_bd_pins central_0/desarma_esp]
connect_bd_net -net disparo [get_bd_pins central_0/disparo] [get_bd_pins atuadores_0/disparo]
connect_bd_net -net est_c [get_bd_pins central_0/estado] [get_bd_pins painel_0/central] [get_bd_pins quadro_0/central]
connect_bd_net -net resta [get_bd_pins central_0/resta] [get_bd_pins painel_0/resta] [get_bd_pins quadro_0/resta]
connect_bd_net -net zona [get_bd_pins central_0/zona] [get_bd_pins painel_0/zona] [get_bd_pins quadro_0/zona]
connect_bd_net -net feito [get_bd_pins central_0/feito] [get_bd_pins comandos_0/feito]
connect_bd_net -net aceito [get_bd_pins central_0/aceito] [get_bd_pins comandos_0/aceito]
connect_bd_net -net estrobo_1 [get_bd_ports estrobo] [get_bd_pins atuadores_0/estrobo]
connect_bd_net -net cerca_1 [get_bd_ports cerca] [get_bd_pins atuadores_0/cerca]
connect_bd_net -net nevoa_1 [get_bd_ports nevoa] [get_bd_pins atuadores_0/nevoa]
connect_bd_net -net em_teste [get_bd_pins teste_0/em_teste] [get_bd_pins painel_0/em_teste] [get_bd_pins quadro_0/em_teste]
connect_bd_net -net esp_viva [get_bd_pins comandos_0/esp_viva] [get_bd_pins painel_0/esp_viva]
connect_bd_net -net dq3 [get_bd_pins painel_0/q3] [get_bd_pins DISP_0/q3]
connect_bd_net -net dq2 [get_bd_pins painel_0/q2] [get_bd_pins DISP_0/q2]
connect_bd_net -net dq1 [get_bd_pins painel_0/q1] [get_bd_pins DISP_0/q1]
connect_bd_net -net dq0 [get_bd_pins painel_0/q0] [get_bd_pins DISP_0/q0]
connect_bd_net -net led_1 [get_bd_ports led] [get_bd_pins painel_0/led]
connect_bd_net -net dp_1 [get_bd_ports dp] [get_bd_pins painel_0/dp]
connect_bd_net -net modo_deg_1 [get_bd_ports modo_deg] [get_bd_pins painel_0/modo_deg]
connect_bd_net -net seg_1 [get_bd_ports seg] [get_bd_pins DISP_0/seg]
connect_bd_net -net an_1 [get_bd_ports an] [get_bd_pins DISP_0/an]
connect_bd_net -net evt_ack_1 [get_bd_ports evt_ack] [get_bd_pins quadro_0/evt_ack]
connect_bd_net -net dados_tx_1 [get_bd_ports dados_tx] [get_bd_pins quadro_0/dados_tx]
connect_bd_net -net evt_req_1 [get_bd_ports evt_req] [get_bd_pins quadro_0/evt_req]
connect_bd_net -net arm_req_1 [get_bd_ports arm_req] [get_bd_pins comandos_0/arm_req]
connect_bd_net -net disarm_req_1 [get_bd_ports disarm_req] [get_bd_pins comandos_0/disarm_req]
connect_bd_net -net hb_1 [get_bd_ports hb] [get_bd_pins comandos_0/hb]
connect_bd_net -net cmd_ack_1 [get_bd_ports cmd_ack] [get_bd_pins comandos_0/cmd_ack]
connect_bd_net -net cmd_res_1 [get_bd_ports cmd_res] [get_bd_pins comandos_0/cmd_res]
connect_bd_net -net reinicia_esp_1 [get_bd_ports reinicia_esp] [get_bd_pins comandos_0/reinicia_esp]

regenerate_bd_layout
validate_bd_design
save_bd_design

# cria o wrapper em VHDL e poe como topo, como o "Create HDL Wrapper" do menu
set_property target_language VHDL [current_project]
set arq_bd [get_files alarme.bd]
make_wrapper -files $arq_bd -top
set pasta [file dirname [get_property NAME $arq_bd]]
add_files -norecurse [glob [file join $pasta hdl alarme_wrapper.*]]
set_property top alarme_wrapper [current_fileset]
update_compile_order -fileset sources_1
puts "Block Design montado. Agora: Generate Bitstream."
