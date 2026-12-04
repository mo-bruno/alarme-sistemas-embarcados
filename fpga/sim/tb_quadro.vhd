-- tb_quadro.vhd
-- Testa o quadro serial: recebe os 13 bytes como a ESP32 receberia
-- (115200 bps) e confere cabecalho, sequencia, campos e XOR, alem do
-- par EVT_REQ / EVT_ACK.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_quadro is
end tb_quadro;

architecture sim of tb_quadro is

constant T_BIT : time := 8680 ns;     -- 868 ciclos de 10 ns

signal clk, um_seg : std_logic := '0';
signal central : std_logic_vector(1 downto 0) := "00";
signal resta : std_logic_vector(6 downto 0) := "0000000";
signal zona : std_logic_vector(2 downto 0) := "000";
signal est1, est2, est3, est4 : std_logic_vector(2 downto 0) := "000";
signal deg, f, en, a, b : std_logic_vector(4 downto 1) := "0000";
signal em_teste, evt_ack : std_logic := '0';
signal tz : std_logic_vector(1 downto 0) := "00";
signal tm : std_logic_vector(2 downto 0) := "000";
signal dados_tx, evt_req : std_logic;
signal fim : boolean := false;

type bytes is array (0 to 12) of std_logic_vector(7 downto 0);

begin

clk <= not clk after 5 ns when not fim else '0';

dut : entity work.quadro port map (
    clk => clk, um_seg => um_seg, central => central, resta => resta, zona => zona,
    est1 => est1, est2 => est2, est3 => est3, est4 => est4,
    deg1 => deg(1), deg2 => deg(2), deg3 => deg(3), deg4 => deg(4), f1 => f(1), f2 => f(2), f3 => f(3), f4 => f(4),
    en1 => en(1), en2 => en(2), en3 => en(3), en4 => en(4), a1 => a(1), a2 => a(2), a3 => a(3), a4 => a(4),
    b1 => b(1), b2 => b(2), b3 => b(3), b4 => b(4), em_teste => em_teste, tz => tz, tm => tm,
    evt_ack => evt_ack, dados_tx => dados_tx, evt_req => evt_req);

process

    variable q : bytes;
    variable x : std_logic_vector(7 downto 0);
    variable seq_ant : integer := -1;

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

    -- recebe um quadro inteiro e confere cabecalho, XOR e sequencia
    procedure recebe is
    begin
        for i in 0 to 12 loop
            wait until falling_edge(dados_tx);            -- bit de start
            wait for T_BIT / 2;
            assert dados_tx = '0' report "ERRO: start" severity failure;
            for n in 0 to 7 loop
                wait for T_BIT;
                q(i)(n) := dados_tx;                      -- bit 0 primeiro
            end loop;
            wait for T_BIT;
            assert dados_tx = '1' report "ERRO: stop" severity failure;
        end loop;
        x := "00000000";
        for i in 0 to 11 loop
            x := x xor q(i);
        end loop;
        assert q(0) = "10100101" report "ERRO: cabecalho" severity failure;
        assert q(12) = x report "ERRO: XOR do quadro" severity failure;
        if seq_ant >= 0 then
            assert to_integer(unsigned(q(1))) = (seq_ant + 1) mod 256 report "ERRO: sequencia" severity failure;
        end if;
        seq_ant := to_integer(unsigned(q(1)));
    end procedure;

    procedure pulso(signal s : out std_logic) is
    begin
        wait until rising_edge(clk); s <= '1';
        wait until rising_edge(clk); s <= '0';
    end procedure;

begin
    wait for 1 us;
    confere(dados_tx = '1' and evt_req = '0', "sem mudanca: linha em repouso e EVT_REQ em 0");

    -- mudanca de estado: sai um quadro e EVT_REQ sobe
    central <= "01"; est1 <= "010"; en(1) <= '1';
    recebe;
    confere(q(2) = "00000001" and q(3) = "00100010" and q(4) = "00000000" and q(5) = "00000000",
            "mudanca: quadro com central ARMADA e zona 1 habilitada em VIGIA");
    confere(evt_req = '1', "mudanca: EVT_REQ em 1 ate a ESP32 confirmar");
    pulso(evt_ack);
    wait for 100 ns;
    confere(evt_req = '0', "pulso em EVT_ACK: EVT_REQ volta a 0");

    -- quadro de 1 s: sai mesmo sem mudanca, e nao pede confirmacao
    resta <= std_logic_vector(to_unsigned(45, 7));
    wait for 20 us;
    pulso(um_seg);
    recebe;
    confere(q(11) = "00101101" and evt_req = '0', "quadro de 1 s: traz o atraso (45) e nao levanta EVT_REQ");

    -- zona 1 dispara pelo sensor A: o bit "A ja acusou" fica guardado.
    -- Saem dois quadros: o da mudanca de estado e, um ciclo depois, o do bit guardado.
    wait for 20 us;                       -- deixa o quadro anterior terminar
    est1 <= "011"; a(1) <= '1';
    recebe;
    a(1) <= '0';
    recebe;
    confere(q(3) = "01100011", "zona 1 em CONFIRMA: bit de A guardado mesmo depois de o sensor voltar a 0");
    confere(evt_req = '1', "nova mudanca: EVT_REQ em 1");
    pulso(evt_ack);
    wait for 20 us;

    -- central em disparo, zona 3 degradada com falha, teste na zona 3 em modo 101
    central <= "11"; zona <= "011"; est3 <= "101"; deg(3) <= '1'; f(3) <= '1'; en(3) <= '1'; b(3) <= '1';
    em_teste <= '1'; tz <= "10"; tm <= "101";
    recebe;
    recebe;
    confere(q(2) = "00111111", "byte da central: DISPARO, modo degradado, teste e primeira zona = 3");
    confere(q(7) = "10111101" and q(8) = "00001011", "zona 3: AL_DEG com DEG, falha, B guardado e teste em modo 101");
    confere(q(9) = "00000000" and q(10) = "00000000", "zona 4 fora de tudo: bytes em zero");

    report "FIM: tb_quadro passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
