-- tb_alarme_top.vhd
-- Simula o alarme inteiro (alarme_top), do pino do sensor ate as saidas, com o
-- tempo_rapido: aqui 1 s do alarme = 1 ms de simulacao.
-- Roteiro: arma pelo botao, zona 1 dispara e confirma, atraso de 2 s, disparo com
-- sirene, estrobo e cerca, zona 3 degrada, desarme, comandos da ESP32 e teste.
-- A zona 2 fica isolada (SW1 = 0): o ultrassom e testado no tb_ultrassom.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_alarme_top is
end tb_alarme_top;

architecture sim of tb_alarme_top is

constant MS    : time := 1 us;        -- 1 ms do alarme nesta simulacao
constant T_BIT : time := 8680 ns;     -- bit da serial (este nao e acelerado)

signal clk : std_logic := '0';
signal sw  : std_logic_vector(15 downto 0) := "0000010000001101";   -- atraso 2 s; zonas 1, 3 e 4
signal btnC, btnU, btnL, btnR, btnD : std_logic := '0';
signal led : std_logic_vector(15 downto 0);
signal seg : std_logic_vector(6 downto 0);
signal an  : std_logic_vector(3 downto 0);
signal dp  : std_logic;
signal pir, barreira, pres1, reed, echo, pres2, vibra, pres3, toque, pres4 : std_logic := '0';
signal forca, som : std_logic := '1';                               -- repouso em nivel alto
signal laser, trigger : std_logic;
signal dados_tx, evt_req, cmd_ack, cmd_res : std_logic;
signal evt_ack, arm_req, disarm_req, hb : std_logic := '0';
signal modo_deg, reinicia_esp, sirene, estrobo, nevoa, cerca : std_logic;
signal hb_ligado : boolean := false;
signal fim : boolean := false;

type bytes is array (0 to 12) of std_logic_vector(7 downto 0);
signal ultimo : bytes := (others => (others => '0'));               -- ultimo quadro valido recebido
signal n_quadros : integer := 0;
signal n_cerca : integer := 0;

begin

clk <= not clk after 5 ns when not fim else '0';

dut : entity work.alarme_top port map (
    clk => clk, sw => sw, btnC => btnC, btnU => btnU, btnL => btnL, btnR => btnR, btnD => btnD,
    led => led, seg => seg, an => an, dp => dp,
    pir => pir, barreira => barreira, pres1 => pres1, laser => laser,
    reed => reed, echo => echo, pres2 => pres2, trigger => trigger,
    vibra => vibra, forca => forca, pres3 => pres3, som => som, toque => toque, pres4 => pres4,
    dados_tx => dados_tx, evt_req => evt_req, cmd_ack => cmd_ack, cmd_res => cmd_res,
    evt_ack => evt_ack, arm_req => arm_req, disarm_req => disarm_req, hb => hb,
    modo_deg => modo_deg, reinicia_esp => reinicia_esp,
    sirene => sirene, estrobo => estrobo, nevoa => nevoa, cerca => cerca);

-- faz o papel da ESP32 na serial: recebe os quadros e guarda o ultimo valido
process
variable q : bytes;
variable x : std_logic_vector(7 downto 0);
begin
    for i in 0 to 12 loop
        wait until falling_edge(dados_tx);
        wait for T_BIT / 2;
        for n in 0 to 7 loop
            wait for T_BIT;
            q(i)(n) := dados_tx;
        end loop;
        wait for T_BIT;
        assert dados_tx = '1' report "ERRO: stop da serial" severity failure;
    end loop;
    x := "00000000";
    for i in 0 to 11 loop
        x := x xor q(i);
    end loop;
    assert q(0) = "10100101" and q(12) = x report "ERRO: quadro serial invalido" severity failure;
    ultimo <= q;
    n_quadros <= n_quadros + 1;
end process;

-- heartbeat da ESP32
process
begin
    while not fim loop
        wait for 50 * MS;
        if hb_ligado then hb <= not hb; end if;
    end loop;
    wait;
end process;

-- conta os pulsos da cerca
process(cerca)   begin if rising_edge(cerca)   then n_cerca   <= n_cerca + 1;   end if; end process;

process

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

    procedure aperta(signal bt : out std_logic) is
    begin
        bt <= '1'; wait for 60 * MS;
        bt <= '0'; wait for 60 * MS;
    end procedure;

    variable c0 : integer;
    variable t0, t1, t2 : time;

begin
    wait for 100 * MS;
    confere(led(8) = '0' and sirene = '0' and estrobo = '0' and cerca = '0' and nevoa = '0' and laser = '1',
            "ao ligar: desarmada, saidas em 0, laser ligado");
    confere(led(4) = '0' and led(5) = '1' and led(6) = '0' and led(7) = '0' and modo_deg = '1',
            "zona 2 isolada pela chave: so ela em DEG, modo degradado em 1");

    aperta(btnU);
    confere(led(8) = '1' and led(3 downto 0) = "0000", "BTNU: armada, sem alarme");

    -- zona 1: PIR acusa, barreira confirma dentro do Tcorr (2 s)
    pir <= '1';
    wait for 40 * MS;
    confere(led(0) = '1' and led(9) = '1' and sirene = '0', "PIR: alarme da zona 1 e inicio do atraso, sem som ainda");
    wait for 500 * MS;
    barreira <= '1';
    wait for 40 * MS;
    pir <= '0'; barreira <= '0';
    confere(led(0) = '1' and led(4) = '0', "barreira confirmou no prazo: zona 1 em alarme normal, sem DEG");

    -- fim do atraso de 2 s
    wait for 1900 * MS;
    confere(led(10) = '1' and sirene = '1' and nevoa = '1', "fim do atraso: DISPARO com sirene e nevoa");
    c0 := n_cerca;
    wait for 2000 * MS;
    confere(estrobo = '1' and n_cerca - c0 = 2, "em 2 s: estrobo aceso e 2 pulsos da cerca");

    -- zona 4: com a sirene tocando o microfone e ignorado
    som <= '0'; wait for 3 * MS; som <= '1';
    wait for 40 * MS;
    confere(led(3) = '0', "som durante a sirene: zona 4 nao dispara");

    -- zona 3: tres batidas na janela; sem o sensor de forca, degrada depois do Tcorr
    for i in 1 to 3 loop
        vibra <= '1'; wait for 3 * MS; vibra <= '0'; wait for 20 * MS;
    end loop;
    wait for 20 * MS;
    confere(led(2) = '1' and led(6) = '0', "tres batidas: alarme da zona 3, ainda sem DEG");
    wait for 9700 * MS;
    assert led(6) = '0' report "ERRO: zona 3 degradou antes do Tcorr de 10 s" severity failure;
    wait for 400 * MS;
    confere(led(2) = '1' and led(6) = '1' and led(14) = '1', "zona 3 sem confirmacao ate o Tcorr: alarme degradado");

    -- o que a ESP32 esta recebendo. Nesta simulacao acelerada um quadro dura mais
    -- de "1 s", entao espera dois quadros para ver o estado novo.
    wait for 2500 * MS;
    confere(n_quadros > 3 and ultimo(2)(1 downto 0) = "11" and ultimo(2)(6 downto 4) = "001" and ultimo(2)(2) = '1',
            "quadro serial: central em DISPARO, primeira zona = 1, modo degradado");
    confere(ultimo(3) = "11100100" and ultimo(7)(4 downto 0) = "01101" and ultimo(7)(6) = '1' and ultimo(7)(7) = '0',
            "quadro serial: zona 1 normal com A e B guardados; zona 3 degradada so com A");
    confere(evt_req = '1', "EVT_REQ em 1: ninguem confirmou ainda");
    evt_ack <= '1'; wait for 2 * MS; evt_ack <= '0';

    -- desarme
    aperta(btnD);
    confere(led(8) = '0' and led(10) = '0' and sirene = '0' and estrobo = '0' and cerca = '0' and nevoa = '0'
            and led(3 downto 0) = "0000", "BTND: desarmada, saidas em 0, alarmes soltos");
    confere(led(6) = '1', "DEG da zona 3 continua guardado depois do desarme");
    wait for 3200 * MS;                              -- a evidencia de vibracao expira
    aperta(btnC);
    confere(led(6) = '0', "BTNC com os sensores em repouso: DEG reconhecido");

    -- comandos da ESP32
    arm_req <= '1';
    wait for 100 * MS;
    confere(led(8) = '0' and cmd_ack = '0', "pedido da ESP32 sem heartbeat: ignorado");
    arm_req <= '0';
    hb_ligado <= true;
    wait for 300 * MS;
    confere(led(15) = '1', "heartbeat: LD15 aceso, ESP32 viva");
    arm_req <= '1';
    wait for 60 * MS;
    confere(led(8) = '1' and cmd_ack = '1' and cmd_res = '1', "arme pedido pela ESP32: aceito e respondido");
    arm_req <= '0';
    wait for 60 * MS;
    disarm_req <= '1';
    wait for 60 * MS;
    confere(led(8) = '0' and cmd_ack = '1' and cmd_res = '1', "desarme pedido pela ESP32: feito e respondido");
    disarm_req <= '0';
    wait for 60 * MS;

    -- arme recusado: toque ativo na zona 4
    toque <= '1';
    wait for 40 * MS;
    arm_req <= '1';
    wait for 60 * MS;
    confere(led(8) = '0' and cmd_ack = '1' and cmd_res = '0', "arme com sensor acusando: recusado (CMD_RES = 0)");
    arm_req <= '0'; toque <= '0';
    wait for 60 * MS;

    -- injecao de falha: zona 1, modo 101 (B depois do Tcorr), com atraso zero
    sw <= "0000000101001101";
    wait for 10 * MS;
    confere(led(11) = '1' and dp = '0', "modo de teste nas chaves: LD11 e ponto do display acesos");
    aperta(btnU);
    confere(led(8) = '1', "armada para o teste");
    btnR <= '1';
    wait for 100 * MS;
    confere(led(0) = '1' and led(4) = '0' and sirene = '1', "BTNR, teste na zona 1: alarme na hora e disparo imediato (atraso 0)");
    wait for 2100 * MS;
    confere(led(4) = '1', "teste com B depois do Tcorr: zona 1 degradada");
    btnR <= '0';
    aperta(btnD);
    sw <= "0000010000001101";
    wait for 30 * MS;
    aperta(btnC);
    confere(led(8) = '0' and led(4) = '0' and led(11) = '0' and dp = '1' and sirene = '0', "fim do teste: tudo de volta ao repouso");

    -- estrobo de 30 Hz medido no alarme inteiro. Ele conta ciclos de clk e nao acelera
    -- nesta simulacao: o meio periodo e de 16,67 ms de verdade (16 mil "ms" do alarme).
    sw <= "0000000000001101";                       -- zonas 1, 3 e 4, sem teste, atraso zero
    wait for 30 * MS;
    aperta(btnU);
    pir <= '1';
    wait for 40 * MS;
    confere(sirene = '1' and estrobo = '1', "atraso zero: DISPARO com o estrobo aceso");
    wait until falling_edge(estrobo); t0 := now;
    wait until rising_edge(estrobo);  t1 := now;
    wait until falling_edge(estrobo); t2 := now;
    confere(t2 - t0 = 33333340 ns and t1 - t0 = 16666670 ns, "estrobo no alarme inteiro: 30 Hz (periodo de 33,33 ms, metade aceso)");
    pir <= '0';
    aperta(btnD);
    confere(sirene = '0' and estrobo = '0', "desarme: sirene e estrobo apagados");

    report "FIM: tb_alarme_top passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
