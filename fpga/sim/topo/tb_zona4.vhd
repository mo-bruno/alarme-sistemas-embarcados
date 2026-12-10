-- tb_zona4.vhd
-- Simula o alarme inteiro (alarme_top, com o tempo_rapido: 1 s = 1 ms de simulacao)
-- so com a ZONA 4 habilitada, usando os pinos dos sensores de verdade:
-- som (pulso para baixo) e toque (nivel alto).
-- Existe por causa do defeito achado na bancada em 3/12: com atraso zero a sirene
-- comecava no primeiro sensor e APAGAVA o som que estava guardado, entao a zona 4
-- sempre terminava em alarme degradado.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_zona4 is
end tb_zona4;

architecture sim of tb_zona4 is

constant MS : time := 1 us;        -- 1 ms do alarme nesta simulacao
constant SEM_ATRASO : std_logic_vector(15 downto 0) := "0000000000001000";   -- so a zona 4, atraso 0
constant ATRASO_5S  : std_logic_vector(15 downto 0) := "0000101000001000";   -- so a zona 4, atraso 5 s
constant ATRASO_3S  : std_logic_vector(15 downto 0) := "0000011000001000";   -- so a zona 4, atraso 3 s
constant ATRASO_2S  : std_logic_vector(15 downto 0) := "0000010000001000";   -- so a zona 4, atraso 2 s
-- espera do de_novo, em ms: LONGA quando ha um som guardado ha pouco (ele dura 11 s);
-- CURTA quando o som ja venceu ou nem houve. A simulacao inteira tem de caber em
-- 200 ms: depois disso um bloco da aula estoura a faixa de um inteiro no simulador.
constant LONGA : integer := 11300;
constant CURTA : integer := 1000;

signal clk : std_logic := '0';
signal sw  : std_logic_vector(15 downto 0) := SEM_ATRASO;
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
signal fim : boolean := false;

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

    procedure barulho is                 -- um som forte: pulso curto para baixo
    begin
        som <= '0'; wait for 3 * MS; som <= '1';
    end procedure;

    -- solta os sensores, desarma, espera o som guardado vencer, reconhece o DEG e arma de novo
    procedure de_novo(chaves : std_logic_vector(15 downto 0); espera : integer) is
    begin
        toque <= '0';
        aperta(btnD);
        wait for espera * MS;
        aperta(btnC);
        sw <= chaves;
        wait for 30 * MS;
        assert led(3) = '0' and led(7) = '0' and led(8) = '0' report "ERRO: a zona 4 nao voltou ao repouso" severity failure;
        aperta(btnU);
        assert led(8) = '1' and led(3) = '0' report "ERRO: nao armou" severity failure;
    end procedure;

    -- espera ate faltarem "falta" ms para o proximo pulso de 1 s do alarme
    procedure ate_faltar(falta : integer) is
        variable passou : time;              -- quanto ja passou do segundo atual
    begin
        passou := now - (now / (1000 * MS)) * (1000 * MS);
        if passou <= (1000 - falta) * MS then
            wait for (1000 - falta) * MS - passou;
        else
            wait for (2000 - falta) * MS - passou;
        end if;
    end procedure;

begin
    wait for 100 * MS;
    confere(led(7) = '0' and led(4) = '1' and led(5) = '1' and led(6) = '1',
            "so a zona 4 habilitada: ela sem DEG, as outras tres isoladas");
    aperta(btnU);
    confere(led(8) = '1' and led(3) = '0', "armada, atraso zero");

    -- 1. som primeiro, toque meio segundo depois, atraso zero (o caso que falhava na bancada)
    barulho;
    wait for 40 * MS;
    confere(led(3) = '1' and led(10) = '1' and sirene = '1', "som: alarme da zona 4 e disparo imediato, com sirene");
    wait for 460 * MS;
    toque <= '1';
    wait for 40 * MS;
    wait for 10200 * MS;                 -- passa do Tcorr de 10 s
    confere(led(3) = '1' and led(7) = '0', "atraso zero, som e depois toque: alarme NORMAL, sem DEG");

    -- 2. os dois "ao mesmo tempo": o som chega 20 ms antes do toque
    de_novo(SEM_ATRASO, CURTA);
    barulho;
    wait for 20 * MS;
    toque <= '1';
    wait for 10300 * MS;
    confere(led(3) = '1' and led(7) = '0', "atraso zero, som e toque juntos: alarme NORMAL");

    -- 3. toque primeiro com atraso zero: a sirene ja toca, o microfone e ignorado
    de_novo(SEM_ATRASO, CURTA);
    toque <= '1';
    wait for 500 * MS;
    confere(led(3) = '1' and led(7) = '0' and sirene = '1', "toque: alarme e sirene na hora, ainda sem DEG");
    barulho;
    wait for 9300 * MS;
    assert led(7) = '0' report "ERRO: zona 4 degradou antes do Tcorr de 10 s" severity failure;
    wait for 400 * MS;
    confere(led(3) = '1' and led(7) = '1', "atraso zero, toque e depois som: degradado (o microfone nao ouve com a sirene)");

    -- 4. a mesma ordem com atraso de 5 s: a sirene ainda nao toca, o som confirma
    de_novo(ATRASO_5S, CURTA);
    toque <= '1';
    wait for 500 * MS;
    barulho;
    wait for 2100 * MS;
    confere(led(3) = '1' and led(7) = '0' and led(9) = '1' and sirene = '0', "atraso de 5 s, toque e depois som: alarme NORMAL");

    -- 5. som primeiro e o toque so 8 s depois: ainda dentro do Tcorr de 10 s
    de_novo(ATRASO_5S, LONGA);
    barulho;
    wait for 8000 * MS;
    toque <= '1';
    wait for 2600 * MS;
    confere(led(3) = '1' and led(7) = '0', "som e toque 8 s depois: dentro do Tcorr de 10 s, alarme NORMAL");

    -- 6 e 7. um sensor so: degradado depois do Tcorr (10 s)
    de_novo(SEM_ATRASO, CURTA);
    barulho;
    wait for 9900 * MS;
    confere(led(3) = '1' and led(7) = '0', "so o som: alarme, ainda dentro do Tcorr");
    wait for 300 * MS;
    confere(led(3) = '1' and led(7) = '1', "so o som ate o Tcorr: degradado");
    de_novo(SEM_ATRASO, CURTA);
    toque <= '1';
    wait for 10200 * MS;
    confere(led(3) = '1' and led(7) = '1', "so o toque ate o Tcorr: degradado");

    -- 8. toque fora do prazo: o som guardado dura 11 s, mas o Tcorr e 10 s
    de_novo(SEM_ATRASO, CURTA);
    barulho;
    wait for 10500 * MS;
    toque <= '1';
    wait for 300 * MS;
    confere(led(3) = '1' and led(7) = '1', "toque 10,5 s depois do som: fora do Tcorr, degradado");

    -- 9. a sirene acabou de parar: o som dela ainda na sala nao pode virar evidencia
    de_novo(SEM_ATRASO, CURTA);
    toque <= '1';
    wait for 10200 * MS;                 -- so o toque: degradado, com a sirene tocando
    toque <= '0';
    aperta(btnD);                        -- o desarme acontece uns 20 ms depois do aperto
    confere(led(8) = '0' and sirene = '0' and led(7) = '1', "desarme: sirene desligada, DEG ainda guardado");
    barulho;                             -- uns 100 ms depois de a sirene parar
    wait for 40 * MS;
    aperta(btnC);
    confere(led(7) = '0', "som 0,1 s depois de a sirene parar: ignorado, e o BTNC reconhece o DEG");
    wait for 400 * MS;
    barulho;                             -- uns 0,7 s depois de a sirene parar
    wait for 40 * MS;
    aperta(btnU);
    confere(led(8) = '0', "som 0,7 s depois: ja vale, e o arme e recusado com o sensor acusando");
    wait for 11300 * MS;
    aperta(btnU);
    confere(led(8) = '1' and led(3) = '0', "11 s depois o som guardado vence e o arme e aceito");
    aperta(btnD);
    confere(led(3) = '0' and led(7) = '0' and led(8) = '0' and sirene = '0', "desarme: zona 4 de volta ao repouso");

    -- 10. toque primeiro: o som tem de chegar ANTES da sirene. O atraso conta nos
    -- pulsos de 1 s, entao "3 s" nas chaves duram de 2 a 3 s. Em tres pontos do
    -- segundo (o ultimo logo antes de um pulso, que da o atraso mais curto) o som
    -- 1,95 s depois do toque ainda chega antes da sirene e confirma.
    for k in 0 to 2 loop
        de_novo(ATRASO_3S, LONGA);
        ate_faltar(840 - 400 * k);           -- faltam 840, 440 e 40 ms
        toque <= '1';
        wait for 1950 * MS;
        assert sirene = '0' report "ERRO: atraso de 3 s, a sirene ligou antes de 1,95 s" severity failure;
        barulho;
        wait for 250 * MS;
        assert led(3) = '1' and led(7) = '0' report "ERRO: atraso de 3 s, toque e depois som: saiu degradado" severity failure;
    end loop;
    confere(true, "atraso de 3 s, toque e som 1,95 s depois, em 3 pontos do segundo: sempre NORMAL");

    -- 11. contraprova: com 2 s nas chaves o atraso pode durar pouco mais de 1 s, a
    -- sirene chega antes do som e a mesma manobra sai degradada
    de_novo(ATRASO_2S, LONGA);
    ate_faltar(40);
    toque <= '1';
    wait for 1950 * MS;
    assert sirene = '1' report "ERRO: atraso de 2 s, a sirene devia estar ligada em 1,95 s" severity failure;
    barulho;
    wait for 8200 * MS;                  -- o DEG so aparece no fim do Tcorr de 10 s
    confere(led(3) = '1' and led(7) = '1', "atraso de 2 s, a mesma manobra: a sirene chega antes do som, degradado");
    toque <= '0';
    aperta(btnD);

    report "FIM: tb_zona4 passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
