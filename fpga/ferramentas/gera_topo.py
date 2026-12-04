"""Gera, a partir de UMA lista de ligacoes, o topo em VHDL (para simular e como plano B)
e o script Tcl que monta o Block Design no Vivado 2018.2. Assim os dois ficam iguais."""
import os, re, sys

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..') + '/'
FONTES = {'tempo': 'blocos', 'chaves': 'blocos', 'botoes': 'blocos', 'cond_z1': 'blocos', 'cond_z2': 'blocos', 'cond_z3': 'blocos',
          'cond_z4': 'blocos', 'mef_zona': 'blocos', 'mef_central': 'blocos', 'atuadores': 'blocos', 'teste': 'blocos', 'painel': 'blocos',
          'quadro': 'blocos', 'comandos': 'blocos', 'DISP': 'aulas', 'disparo': 'aulas', 'Mede': 'aulas', 'gerador_cte': 'aulas'}

def portas(mod):
    s = re.sub(r'--[^\n]*', '', open(R + FONTES[mod] + '/' + mod + '.vhd').read())
    m = re.search(r'entity\s+%s\s+is\s+Port\s*\((.*?)\)\s*;\s*(signal|end)' % mod, s, re.S | re.I)
    assert m, mod
    corpo = re.sub(r'--[^\n]*', '', m.group(1))
    out = {}
    for item in corpo.split(';'):
        item = item.strip()
        if not item:
            continue
        mm = re.match(r'([\w\s,]+):\s*(in|out)\s+STD_LOGIC(?:_VECTOR\s*\(\s*(\d+)\s+downto\s+0\s*\))?', item, re.I)
        assert mm, (mod, item)
        for n in mm.group(1).split(','):
            out[n.strip()] = (mm.group(2).lower(), int(mm.group(3)) + 1 if mm.group(3) else 1)
    return out

TOPO = [  # (nome, sentido, largura)
    ('clk', 'in', 1), ('sw', 'in', 16), ('btnC', 'in', 1), ('btnU', 'in', 1), ('btnL', 'in', 1), ('btnR', 'in', 1), ('btnD', 'in', 1),
    ('led', 'out', 16), ('seg', 'out', 7), ('an', 'out', 4), ('dp', 'out', 1),
    ('pir', 'in', 1), ('barreira', 'in', 1), ('pres1', 'in', 1), ('laser', 'out', 1),
    ('reed', 'in', 1), ('echo', 'in', 1), ('pres2', 'in', 1), ('trigger', 'out', 1),
    ('vibra', 'in', 1), ('forca', 'in', 1), ('pres3', 'in', 1),
    ('som', 'in', 1), ('toque', 'in', 1), ('pres4', 'in', 1),
    ('dados_tx', 'out', 1), ('evt_req', 'out', 1), ('cmd_ack', 'out', 1), ('cmd_res', 'out', 1),
    ('evt_ack', 'in', 1), ('arm_req', 'in', 1), ('disarm_req', 'in', 1), ('hb', 'in', 1),
    ('modo_deg', 'out', 1), ('reinicia_esp', 'out', 1),
    ('sirene', 'out', 1), ('estrobo', 'out', 1), ('nevoa', 'out', 1), ('cerca', 'out', 1)]

def z(n):  # ligacoes de uma mef_zona
    return {'clk': 'clk', 'ms': 'ms', 'en': 'en%d' % n, 'armada': 'armada', 'diag': 'diag%d' % n, 'a': 'a%d' % n, 'b': 'b%d' % n,
            'f': 'f%d' % n, 't': 't%d' % n, 'tcorr': 'tcorr%d' % n, 'reconhece': 'reconhece', 'al': 'al%d' % n, 'deg': 'deg%d' % n,
            'ev': 'ev%d' % n, 'estado': 'est%d' % n}

def quatro(*prefs):
    return {'%s%d' % (p, i): '%s%d' % (p, i) for p in prefs for i in (1, 2, 3, 4)}

INST = [  # (instancia, modulo, {porta: rede}); rede None = saida sem ligacao
    ('tempo_0', 'tempo', {'clk': 'clk', 'ms': 'ms', 'um_seg': 'um_seg'}),
    ('chaves_0', 'chaves', dict({'clk': 'clk', 'sw': 'sw', 'tz': 'tz', 'tm': 'tm', 'atraso': 'atraso'}, **quatro('en'))),
    ('botoes_0', 'botoes', {'clk': 'clk', 'ms': 'ms', 'btnU': 'btnU', 'btnD': 'btnD', 'btnC': 'btnC', 'btnL': 'btnL', 'btnR': 'btnR',
                            'arma': 'arma', 'desarma': 'desarma', 'reconhece': 'reconhece', 'capta': 'capta', 'aplica': 'aplica'}),
    ('disparo_0', 'disparo', {'clk': 'clk', 'trigger': 'trigger', 'clkout': 'clkout'}),
    ('Mede_0', 'Mede', {'trigger': 'trigger', 'clk': 'clk', 'echo': 'echo', 'cont2': 'cont2', 'led': None}),
    ('gerador_cte_0', 'gerador_cte', {'clk': 'clkout', 'cont2': 'cont2', 'q3': None, 'q2': 'dist2', 'q1': 'dist1', 'q0': 'dist0'}),
    ('cond_z1_0', 'cond_z1', {'clk': 'clk', 'ms': 'ms', 'pir': 'pir', 'barreira': 'barreira', 'pres': 'pres1', 'a': 'a1', 'b': 'b1',
                              'f': 'f1', 'diag': 'diag1', 'tcorr': 'tcorr1', 'laser': 'laser'}),
    ('cond_z2_0', 'cond_z2', {'clk': 'clk', 'ms': 'ms', 'reed': 'reed', 'pres': 'pres2', 'trigger': 'trigger', 'cont2': 'cont2',
                              'capta': 'capta', 'a': 'a2', 'b': 'b2', 'f': 'f2', 'diag': 'diag2', 'tcorr': 'tcorr2'}),
    ('cond_z3_0', 'cond_z3', {'clk': 'clk', 'ms': 'ms', 'vibra': 'vibra', 'forca': 'forca', 'pres': 'pres3', 'a': 'a3', 'b': 'b3',
                              'f': 'f3', 'diag': 'diag3', 'tcorr': 'tcorr3'}),
    ('cond_z4_0', 'cond_z4', {'clk': 'clk', 'ms': 'ms', 'som': 'som', 'toque': 'toque', 'pres': 'pres4', 'sirene': 'sirene', 'a': 'a4',
                              'b': 'b4', 'f': 'f4', 'diag': 'diag4', 'tcorr': 'tcorr4'}),
    ('zona1', 'mef_zona', z(1)), ('zona2', 'mef_zona', z(2)), ('zona3', 'mef_zona', z(3)), ('zona4', 'mef_zona', z(4)),
    ('central_0', 'mef_central', dict({'clk': 'clk', 'um_seg': 'um_seg', 'arma': 'arma', 'desarma': 'desarma', 'arma_esp': 'arma_esp',
                                       'desarma_esp': 'desarma_esp', 'atraso': 'atraso', 'armada': 'armada', 'disparo': 'disparo',
                                       'estado': 'est_c', 'resta': 'resta', 'zona': 'zona', 'feito': 'feito', 'aceito': 'aceito'},
                                      **quatro('en', 'ev', 'diag', 'al'))),
    ('atuadores_0', 'atuadores', {'clk': 'clk', 'ms': 'ms', 'disparo': 'disparo', 'sirene': 'sirene', 'estrobo': 'estrobo',
                                  'cerca': 'cerca', 'nevoa': 'nevoa'}),
    ('teste_0', 'teste', dict({'clk': 'clk', 'ms': 'ms', 'tz': 'tz', 'tm': 'tm', 'aplica': 'aplica', 'em_teste': 'em_teste'},
                              **quatro('tcorr', 't'))),
    ('painel_0', 'painel', dict({'central': 'est_c', 'resta': 'resta', 'zona': 'zona', 'dist2': 'dist2', 'dist1': 'dist1', 'dist0': 'dist0',
                                 'em_teste': 'em_teste', 'esp_viva': 'esp_viva', 'q3': 'dq3', 'q2': 'dq2', 'q1': 'dq1', 'q0': 'dq0',
                                 'led': 'led', 'dp': 'dp', 'modo_deg': 'modo_deg'}, **quatro('al', 'deg'))),
    ('DISP_0', 'DISP', {'q0': 'dq0', 'q1': 'dq1', 'q2': 'dq2', 'q3': 'dq3', 'seg': 'seg', 'an': 'an', 'clk': 'clk'}),
    ('quadro_0', 'quadro', dict({'clk': 'clk', 'um_seg': 'um_seg', 'central': 'est_c', 'resta': 'resta', 'zona': 'zona', 'em_teste': 'em_teste',
                                 'tz': 'tz', 'tm': 'tm', 'evt_ack': 'evt_ack', 'dados_tx': 'dados_tx', 'evt_req': 'evt_req'},
                                **quatro('est', 'deg', 'f', 'en', 'a', 'b'))),
    ('comandos_0', 'comandos', {'clk': 'clk', 'ms': 'ms', 'arm_req': 'arm_req', 'disarm_req': 'disarm_req', 'hb': 'hb', 'feito': 'feito',
                                'aceito': 'aceito', 'cmd_ack': 'cmd_ack', 'cmd_res': 'cmd_res', 'arma_esp': 'arma_esp',
                                'desarma_esp': 'desarma_esp', 'esp_viva': 'esp_viva', 'reinicia_esp': 'reinicia_esp'}),
]

P = {m: portas(m) for m in FONTES}
topo = {n: (d, w) for n, d, w in TOPO}
redes = {}   # rede -> {'w': largura, 'fontes': [...], 'destinos': [...]}
for inst, mod, lig in INST:
    assert set(lig) == set(P[mod]), (inst, set(lig) ^ set(P[mod]))
    for porta, rede in lig.items():
        d, w = P[mod][porta]
        if rede is None:
            assert d == 'out', (inst, porta)
            continue
        r = redes.setdefault(rede, {'w': w, 'fontes': [], 'destinos': []})
        assert r['w'] == w, ('largura diferente', rede, inst, porta, r['w'], w)
        (r['fontes'] if d == 'out' else r['destinos']).append((inst, porta))
for n, (d, w) in topo.items():
    assert n in redes, ('porta do topo sem uso', n)
    assert redes[n]['w'] == w, ('largura do topo', n)
    if d == 'in':
        assert not redes[n]['fontes'], ('entrada do topo com fonte interna', n)
    else:
        assert len(redes[n]['fontes']) == 1, ('saida do topo sem fonte unica', n)
for n, r in redes.items():
    if n not in topo:
        assert len(r['fontes']) == 1, ('rede sem fonte unica', n, r['fontes'])
        assert r['destinos'], ('rede sem destino', n)
    elif topo[n][0] == 'in':
        assert r['destinos'], n

def tipo(w):
    return 'STD_LOGIC' if w == 1 else 'STD_LOGIC_VECTOR (%d downto 0)' % (w - 1)

# ---------------------------------------------------------------- VHDL
o = ['-- alarme_top.vhd',
     '-- Topo do alarme G6 em VHDL: liga os blocos exatamente como o Block Design.',
     '-- Serve para simular o conjunto e como plano B, se o Block Design der problema:',
     '-- basta por este arquivo como "top" do projeto.',
     '-- GERADO pela mesma lista de ligacoes do scripts/monta_bd.tcl. Nao editar a mao.', '',
     'library IEEE;', 'use IEEE.STD_LOGIC_1164.ALL;', '', 'entity alarme_top is', '    Port (']
o += ['           %-12s : %-3s %s%s' % (n, d, tipo(w), ';' if i < len(TOPO) - 1 else ');') for i, (n, d, w) in enumerate(TOPO)]
o += ['end alarme_top;', '', 'architecture Behavioral of alarme_top is', '']
interno = {}   # rede -> nome do sinal usado dentro
for n, r in redes.items():
    if n in topo and topo[n][0] == 'out' and r['destinos']:
        interno[n] = n + '_i'          # saida do topo que tambem e lida aqui dentro
        o.append('signal %s : %s;' % (n + '_i', tipo(r['w'])))
    elif n not in topo:
        interno[n] = n
        o.append('signal %s : %s;' % (n, tipo(r['w'])))
    else:
        interno[n] = n
o += ['', 'begin', '']
for n in interno:
    if interno[n] != n:
        o.append('%s <= %s;' % (n, interno[n]))
o.append('')
for inst, mod, lig in INST:
    o.append('%s : entity work.%s port map (' % (inst, mod))
    itens = ['    %s => %s' % (p, 'open' if r is None else interno[r]) for p, r in lig.items()]
    o.append(',\n'.join(itens) + ');')
    o.append('')
o.append('end Behavioral;')
open(R + 'topo/alarme_top.vhd', 'w').write('\n'.join(o) + '\n')

# ---------------------------------------------------------------- Tcl do Block Design
t = ['# monta_bd.tcl - monta o Block Design do alarme G6 no Vivado 2018.2.',
     '# Usa os mesmos comandos do Block Design do projeto de ultrassom das aulas:',
     '# cada bloco VHDL entra como modulo (create_bd_cell -type module -reference).',
     '# Antes de rodar: todos os .vhd das pastas aulas/ e blocos/ ja adicionados ao projeto.',
     '# Como rodar: no Tcl Console do Vivado,  source <caminho>/monta_bd.tcl', '',
     'update_compile_order -fileset sources_1',
     'create_bd_design "alarme"', '', '# portas externas']
for n, d, w in TOPO:
    t.append('create_bd_port -dir %s %s%s' % ('I' if d == 'in' else 'O', '' if w == 1 else '-from %d -to 0 ' % (w - 1), n))
t += ['', '# blocos']
for inst, mod, lig in INST:
    t.append('create_bd_cell -type module -reference %s %s' % (mod, inst))
t += ['', '# ligacoes']
for n, r in redes.items():
    pinos = ['[get_bd_ports %s]' % n] if n in topo else []
    pinos += ['[get_bd_pins %s/%s]' % x for x in r['fontes'] + r['destinos']]
    # rede ligada a uma porta externa leva _1 no nome, como no Block Design das aulas (clk_1)
    t.append('connect_bd_net -net %s %s' % (n + '_1' if n in topo else n, ' '.join(pinos)))
t += ['', 'regenerate_bd_layout', 'validate_bd_design', 'save_bd_design', '',
      '# cria o wrapper em VHDL e poe como topo, como o "Create HDL Wrapper" do menu',
      'set_property target_language VHDL [current_project]',
      'set arq_bd [get_files alarme.bd]',
      'make_wrapper -files $arq_bd -top',
      'set pasta [file dirname [get_property NAME $arq_bd]]',
      'add_files -norecurse [glob [file join $pasta hdl alarme_wrapper.*]]',
      'set_property top alarme_wrapper [current_fileset]',
      'update_compile_order -fileset sources_1',
      'puts "Block Design montado. Agora: Generate Bitstream."']
open(R + 'scripts/monta_bd.tcl', 'w').write('\n'.join(t) + '\n')

# ---------------------------------------------------------------- tabela de ligacoes
l = ['LIGACOES DO BLOCK DESIGN DO ALARME G6', 'Cada linha e um fio: de onde sai -> onde entra.', '']
for n, r in redes.items():
    de = ('porta ' + n) if (n in topo and topo[n][0] == 'in') else '%s/%s' % r['fontes'][0]
    para = ['%s/%s' % x for x in r['destinos']] + (['porta ' + n] if (n in topo and topo[n][0] == 'out') else [])
    l.append('%-14s %-24s -> %s' % (n + (' [%d]' % r['w'] if r['w'] > 1 else ''), de, ', '.join(para)))
open(R + 'scripts/ligacoes.txt', 'w').write('\n'.join(l) + '\n')
print('instancias', len(INST), '| redes', len(redes), '| portas do topo', len(TOPO))
