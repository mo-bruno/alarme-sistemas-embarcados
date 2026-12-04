-- alarme_top.vhd
-- Topo do alarme G6 em VHDL: liga os blocos exatamente como o Block Design.
-- Serve para simular o conjunto e como plano B, se o Block Design der problema:
-- basta por este arquivo como "top" do projeto.
-- GERADO pela mesma lista de ligacoes do scripts/monta_bd.tcl. Nao editar a mao.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity alarme_top is
    Port (
           clk          : in  STD_LOGIC;
           sw           : in  STD_LOGIC_VECTOR (15 downto 0);
           btnC         : in  STD_LOGIC;
           btnU         : in  STD_LOGIC;
           btnL         : in  STD_LOGIC;
           btnR         : in  STD_LOGIC;
           btnD         : in  STD_LOGIC;
           led          : out STD_LOGIC_VECTOR (15 downto 0);
           seg          : out STD_LOGIC_VECTOR (6 downto 0);
           an           : out STD_LOGIC_VECTOR (3 downto 0);
           dp           : out STD_LOGIC;
           pir          : in  STD_LOGIC;
           barreira     : in  STD_LOGIC;
           pres1        : in  STD_LOGIC;
           laser        : out STD_LOGIC;
           reed         : in  STD_LOGIC;
           echo         : in  STD_LOGIC;
           pres2        : in  STD_LOGIC;
           trigger      : out STD_LOGIC;
           vibra        : in  STD_LOGIC;
           forca        : in  STD_LOGIC;
           pres3        : in  STD_LOGIC;
           som          : in  STD_LOGIC;
           toque        : in  STD_LOGIC;
           pres4        : in  STD_LOGIC;
           dados_tx     : out STD_LOGIC;
           evt_req      : out STD_LOGIC;
           cmd_ack      : out STD_LOGIC;
           cmd_res      : out STD_LOGIC;
           evt_ack      : in  STD_LOGIC;
           arm_req      : in  STD_LOGIC;
           disarm_req   : in  STD_LOGIC;
           hb           : in  STD_LOGIC;
           modo_deg     : out STD_LOGIC;
           reinicia_esp : out STD_LOGIC;
           sirene       : out STD_LOGIC;
           estrobo      : out STD_LOGIC;
           nevoa        : out STD_LOGIC;
           cerca        : out STD_LOGIC);
end alarme_top;

architecture Behavioral of alarme_top is

signal ms : STD_LOGIC;
signal um_seg : STD_LOGIC;
signal tz : STD_LOGIC_VECTOR (1 downto 0);
signal tm : STD_LOGIC_VECTOR (2 downto 0);
signal atraso : STD_LOGIC_VECTOR (6 downto 0);
signal en1 : STD_LOGIC;
signal en2 : STD_LOGIC;
signal en3 : STD_LOGIC;
signal en4 : STD_LOGIC;
signal arma : STD_LOGIC;
signal desarma : STD_LOGIC;
signal reconhece : STD_LOGIC;
signal capta : STD_LOGIC;
signal aplica : STD_LOGIC;
signal trigger_i : STD_LOGIC;
signal clkout : STD_LOGIC;
signal cont2 : STD_LOGIC_VECTOR (31 downto 0);
signal dist2 : STD_LOGIC_VECTOR (3 downto 0);
signal dist1 : STD_LOGIC_VECTOR (3 downto 0);
signal dist0 : STD_LOGIC_VECTOR (3 downto 0);
signal a1 : STD_LOGIC;
signal b1 : STD_LOGIC;
signal f1 : STD_LOGIC;
signal diag1 : STD_LOGIC;
signal tcorr1 : STD_LOGIC_VECTOR (15 downto 0);
signal a2 : STD_LOGIC;
signal b2 : STD_LOGIC;
signal f2 : STD_LOGIC;
signal diag2 : STD_LOGIC;
signal tcorr2 : STD_LOGIC_VECTOR (15 downto 0);
signal a3 : STD_LOGIC;
signal b3 : STD_LOGIC;
signal f3 : STD_LOGIC;
signal diag3 : STD_LOGIC;
signal tcorr3 : STD_LOGIC_VECTOR (15 downto 0);
signal sirene_i : STD_LOGIC;
signal a4 : STD_LOGIC;
signal b4 : STD_LOGIC;
signal f4 : STD_LOGIC;
signal diag4 : STD_LOGIC;
signal tcorr4 : STD_LOGIC_VECTOR (15 downto 0);
signal armada : STD_LOGIC;
signal t1 : STD_LOGIC_VECTOR (2 downto 0);
signal al1 : STD_LOGIC;
signal deg1 : STD_LOGIC;
signal ev1 : STD_LOGIC;
signal est1 : STD_LOGIC_VECTOR (2 downto 0);
signal t2 : STD_LOGIC_VECTOR (2 downto 0);
signal al2 : STD_LOGIC;
signal deg2 : STD_LOGIC;
signal ev2 : STD_LOGIC;
signal est2 : STD_LOGIC_VECTOR (2 downto 0);
signal t3 : STD_LOGIC_VECTOR (2 downto 0);
signal al3 : STD_LOGIC;
signal deg3 : STD_LOGIC;
signal ev3 : STD_LOGIC;
signal est3 : STD_LOGIC_VECTOR (2 downto 0);
signal t4 : STD_LOGIC_VECTOR (2 downto 0);
signal al4 : STD_LOGIC;
signal deg4 : STD_LOGIC;
signal ev4 : STD_LOGIC;
signal est4 : STD_LOGIC_VECTOR (2 downto 0);
signal arma_esp : STD_LOGIC;
signal desarma_esp : STD_LOGIC;
signal disparo : STD_LOGIC;
signal est_c : STD_LOGIC_VECTOR (1 downto 0);
signal resta : STD_LOGIC_VECTOR (6 downto 0);
signal zona : STD_LOGIC_VECTOR (2 downto 0);
signal feito : STD_LOGIC;
signal aceito : STD_LOGIC;
signal em_teste : STD_LOGIC;
signal esp_viva : STD_LOGIC;
signal dq3 : STD_LOGIC_VECTOR (3 downto 0);
signal dq2 : STD_LOGIC_VECTOR (3 downto 0);
signal dq1 : STD_LOGIC_VECTOR (3 downto 0);
signal dq0 : STD_LOGIC_VECTOR (3 downto 0);

begin

trigger <= trigger_i;
sirene <= sirene_i;

tempo_0 : entity work.tempo port map (
    clk => clk,
    ms => ms,
    um_seg => um_seg);

chaves_0 : entity work.chaves port map (
    clk => clk,
    sw => sw,
    tz => tz,
    tm => tm,
    atraso => atraso,
    en1 => en1,
    en2 => en2,
    en3 => en3,
    en4 => en4);

botoes_0 : entity work.botoes port map (
    clk => clk,
    ms => ms,
    btnU => btnU,
    btnD => btnD,
    btnC => btnC,
    btnL => btnL,
    btnR => btnR,
    arma => arma,
    desarma => desarma,
    reconhece => reconhece,
    capta => capta,
    aplica => aplica);

disparo_0 : entity work.disparo port map (
    clk => clk,
    trigger => trigger_i,
    clkout => clkout);

Mede_0 : entity work.Mede port map (
    trigger => trigger_i,
    clk => clk,
    echo => echo,
    cont2 => cont2,
    led => open);

gerador_cte_0 : entity work.gerador_cte port map (
    clk => clkout,
    cont2 => cont2,
    q3 => open,
    q2 => dist2,
    q1 => dist1,
    q0 => dist0);

cond_z1_0 : entity work.cond_z1 port map (
    clk => clk,
    ms => ms,
    pir => pir,
    barreira => barreira,
    pres => pres1,
    a => a1,
    b => b1,
    f => f1,
    diag => diag1,
    tcorr => tcorr1,
    laser => laser);

cond_z2_0 : entity work.cond_z2 port map (
    clk => clk,
    ms => ms,
    reed => reed,
    pres => pres2,
    trigger => trigger_i,
    cont2 => cont2,
    capta => capta,
    a => a2,
    b => b2,
    f => f2,
    diag => diag2,
    tcorr => tcorr2);

cond_z3_0 : entity work.cond_z3 port map (
    clk => clk,
    ms => ms,
    vibra => vibra,
    forca => forca,
    pres => pres3,
    a => a3,
    b => b3,
    f => f3,
    diag => diag3,
    tcorr => tcorr3);

cond_z4_0 : entity work.cond_z4 port map (
    clk => clk,
    ms => ms,
    som => som,
    toque => toque,
    pres => pres4,
    sirene => sirene_i,
    a => a4,
    b => b4,
    f => f4,
    diag => diag4,
    tcorr => tcorr4);

zona1 : entity work.mef_zona port map (
    clk => clk,
    ms => ms,
    en => en1,
    armada => armada,
    diag => diag1,
    a => a1,
    b => b1,
    f => f1,
    t => t1,
    tcorr => tcorr1,
    reconhece => reconhece,
    al => al1,
    deg => deg1,
    ev => ev1,
    estado => est1);

zona2 : entity work.mef_zona port map (
    clk => clk,
    ms => ms,
    en => en2,
    armada => armada,
    diag => diag2,
    a => a2,
    b => b2,
    f => f2,
    t => t2,
    tcorr => tcorr2,
    reconhece => reconhece,
    al => al2,
    deg => deg2,
    ev => ev2,
    estado => est2);

zona3 : entity work.mef_zona port map (
    clk => clk,
    ms => ms,
    en => en3,
    armada => armada,
    diag => diag3,
    a => a3,
    b => b3,
    f => f3,
    t => t3,
    tcorr => tcorr3,
    reconhece => reconhece,
    al => al3,
    deg => deg3,
    ev => ev3,
    estado => est3);

zona4 : entity work.mef_zona port map (
    clk => clk,
    ms => ms,
    en => en4,
    armada => armada,
    diag => diag4,
    a => a4,
    b => b4,
    f => f4,
    t => t4,
    tcorr => tcorr4,
    reconhece => reconhece,
    al => al4,
    deg => deg4,
    ev => ev4,
    estado => est4);

central_0 : entity work.mef_central port map (
    clk => clk,
    um_seg => um_seg,
    arma => arma,
    desarma => desarma,
    arma_esp => arma_esp,
    desarma_esp => desarma_esp,
    atraso => atraso,
    armada => armada,
    disparo => disparo,
    estado => est_c,
    resta => resta,
    zona => zona,
    feito => feito,
    aceito => aceito,
    en1 => en1,
    en2 => en2,
    en3 => en3,
    en4 => en4,
    ev1 => ev1,
    ev2 => ev2,
    ev3 => ev3,
    ev4 => ev4,
    diag1 => diag1,
    diag2 => diag2,
    diag3 => diag3,
    diag4 => diag4,
    al1 => al1,
    al2 => al2,
    al3 => al3,
    al4 => al4);

atuadores_0 : entity work.atuadores port map (
    clk => clk,
    ms => ms,
    disparo => disparo,
    sirene => sirene_i,
    estrobo => estrobo,
    cerca => cerca,
    nevoa => nevoa);

teste_0 : entity work.teste port map (
    clk => clk,
    ms => ms,
    tz => tz,
    tm => tm,
    aplica => aplica,
    em_teste => em_teste,
    tcorr1 => tcorr1,
    tcorr2 => tcorr2,
    tcorr3 => tcorr3,
    tcorr4 => tcorr4,
    t1 => t1,
    t2 => t2,
    t3 => t3,
    t4 => t4);

painel_0 : entity work.painel port map (
    central => est_c,
    resta => resta,
    zona => zona,
    dist2 => dist2,
    dist1 => dist1,
    dist0 => dist0,
    em_teste => em_teste,
    esp_viva => esp_viva,
    q3 => dq3,
    q2 => dq2,
    q1 => dq1,
    q0 => dq0,
    led => led,
    dp => dp,
    modo_deg => modo_deg,
    al1 => al1,
    al2 => al2,
    al3 => al3,
    al4 => al4,
    deg1 => deg1,
    deg2 => deg2,
    deg3 => deg3,
    deg4 => deg4);

DISP_0 : entity work.DISP port map (
    q0 => dq0,
    q1 => dq1,
    q2 => dq2,
    q3 => dq3,
    seg => seg,
    an => an,
    clk => clk);

quadro_0 : entity work.quadro port map (
    clk => clk,
    um_seg => um_seg,
    central => est_c,
    resta => resta,
    zona => zona,
    em_teste => em_teste,
    tz => tz,
    tm => tm,
    evt_ack => evt_ack,
    dados_tx => dados_tx,
    evt_req => evt_req,
    est1 => est1,
    est2 => est2,
    est3 => est3,
    est4 => est4,
    deg1 => deg1,
    deg2 => deg2,
    deg3 => deg3,
    deg4 => deg4,
    f1 => f1,
    f2 => f2,
    f3 => f3,
    f4 => f4,
    en1 => en1,
    en2 => en2,
    en3 => en3,
    en4 => en4,
    a1 => a1,
    a2 => a2,
    a3 => a3,
    a4 => a4,
    b1 => b1,
    b2 => b2,
    b3 => b3,
    b4 => b4);

comandos_0 : entity work.comandos port map (
    clk => clk,
    ms => ms,
    arm_req => arm_req,
    disarm_req => disarm_req,
    hb => hb,
    feito => feito,
    aceito => aceito,
    cmd_ack => cmd_ack,
    cmd_res => cmd_res,
    arma_esp => arma_esp,
    desarma_esp => desarma_esp,
    esp_viva => esp_viva,
    reinicia_esp => reinicia_esp);

end Behavioral;
