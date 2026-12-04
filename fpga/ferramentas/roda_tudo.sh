#!/bin/bash
# Roda todos os testbenches no GHDL (VHDL-93) e guarda o resultado em sim/RESULTADO.txt
cd "$(dirname "$0")/.."
G="--std=93 --ieee=synopsys"
W=/tmp/gw_reg; W2=/tmp/gw_reg2
rm -rf $W $W2; mkdir -p $W $W2
BASE="aulas/Cont.vhd aulas/Decod.vhd aulas/Demux.vhd aulas/DISP.vhd aulas/disparo.vhd aulas/Mede.vhd aulas/gerador_cte.vhd blocos/tempo.vhd blocos/filtro.vhd blocos/pulsos.vhd blocos/chaves.vhd blocos/botoes.vhd blocos/cond_z1.vhd blocos/cond_z2.vhd blocos/cond_z3.vhd blocos/cond_z4.vhd blocos/mef_zona.vhd blocos/mef_central.vhd blocos/atuadores.vhd blocos/teste.vhd blocos/painel.vhd blocos/quadro.vhd blocos/comandos.vhd topo/alarme_top.vhd etapa0_teste_pinos/teste_pinos.vhd"
for f in $BASE; do ghdl -a $G --workdir=$W $f || { echo "FALHA NA ANALISE: $f"; exit 1; }; done
OUT=sim/RESULTADO.txt
echo "RESULTADO DAS SIMULACOES (GHDL 4.1.0, VHDL-93)" > $OUT
echo "Cada linha 'ok' e um caso conferido automaticamente pelo testbench." >> $OUT
falhas=0
for tb in tb_sensores tb_mef_zona tb_teste_zona tb_ultrassom tb_central tb_painel tb_quadro tb_comandos; do
  ghdl -a $G --workdir=$W sim/$tb.vhd && ghdl -e $G --workdir=$W $tb
  r=$(ghdl -r $G --workdir=$W $tb --stop-time=900ms 2>&1 | grep -v -E "^$|metavalue|vector truncated" | sed 's/^.*(report note): //; s/^.*(assertion /(assertion /')
  echo "" >> $OUT; echo "== $tb" >> $OUT; echo "$r" >> $OUT
  if echo "$r" | grep -q "^FIM: $tb passou"; then echo "$tb: passou ($(echo "$r" | grep -c '^ok:') casos)"; else echo "$tb: FALHOU"; falhas=$((falhas+1)); fi
done
SIMTOPO=$(echo $BASE | sed 's#aulas/Cont.vhd#sim/topo/Cont_sim.vhd#; s#blocos/tempo.vhd#sim/topo/tempo_rapido.vhd#; s#etapa0_teste_pinos/teste_pinos.vhd##')
for f in $SIMTOPO sim/topo/tb_alarme_top.vhd; do ghdl -a $G --workdir=$W2 $f || { echo "FALHA NA ANALISE: $f"; exit 1; }; done
ghdl -e $G --workdir=$W2 tb_alarme_top
r=$(ghdl -r $G --workdir=$W2 tb_alarme_top --stop-time=100ms 2>&1 | grep -v -E "^$|metavalue|vector truncated" | sed 's/^.*(report note): //; s/^.*(assertion /(assertion /')
echo "" >> $OUT; echo "== tb_alarme_top (alarme inteiro, com tempo_rapido)" >> $OUT; echo "$r" >> $OUT
if echo "$r" | grep -q "^FIM: tb_alarme_top passou"; then echo "tb_alarme_top: passou ($(echo "$r" | grep -c '^ok:') casos)"; else echo "tb_alarme_top: FALHOU"; falhas=$((falhas+1)); fi
ghdl -a $G --workdir=$W2 sim/topo/tb_zona4.vhd && ghdl -e $G --workdir=$W2 tb_zona4
r=$(ghdl -r $G --workdir=$W2 tb_zona4 --stop-time=400ms 2>&1 | grep -v -E "^$|metavalue|vector truncated" | sed 's/^.*(report note): //; s/^.*(assertion /(assertion /')
echo "" >> $OUT; echo "== tb_zona4 (alarme inteiro, so a zona 4, sensores de verdade)" >> $OUT; echo "$r" >> $OUT
if echo "$r" | grep -q "^FIM: tb_zona4 passou"; then echo "tb_zona4: passou ($(echo "$r" | grep -c '^ok:') casos)"; else echo "tb_zona4: FALHOU"; falhas=$((falhas+1)); fi
echo "falhas: $falhas | total de casos ok: $(grep -c '^ok:' $OUT)"
exit $falhas
