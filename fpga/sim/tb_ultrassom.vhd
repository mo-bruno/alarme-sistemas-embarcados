-- tb_ultrassom.vhd
-- Testa a zona 2: o bloco Mede da aula ligado ao cond_z2, com um HC-SR04 simulado.
-- O HC-SR04 responde ao TRIG com um pulso de eco de 58 us por centimetro.
-- (Aqui o TRIG vem a cada 2 ms, em vez dos 0,1 s do bloco disparo, para a
-- simulacao andar rapido. O cond_z2 conta leituras, nao tempo.)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_ultrassom is
end tb_ultrassom;

architecture sim of tb_ultrassom is

signal clk, ms : std_logic := '0';
signal trigger, echo : std_logic := '0';
signal reed, pres, capta : std_logic := '0';
signal cont2 : std_logic_vector(31 downto 0);
signal a, b, f, diag : std_logic;
signal tcorr : std_logic_vector(15 downto 0);
signal dist_cm : integer := 10;        -- distancia que o sensor simulado "ve"
signal mudo : boolean := false;        -- true = sensor sem eco
signal fim : boolean := false;

begin

clk <= not clk after 5 ns when not fim else '0';

process(clk)
variable n : integer := 0;
begin
if rising_edge(clk) then
    if n = 99 then n := 0; ms <= '1'; else n := n + 1; ms <= '0'; end if;
end if;
end process;

-- TRIG: pulso de 10 us a cada 2 ms
process
begin
    while not fim loop
        trigger <= '1'; wait for 10 us;
        trigger <= '0'; wait for 1990 us;
    end loop;
    wait;
end process;

-- HC-SR04 simulado
process
variable k : integer := 0;
begin
    wait until falling_edge(trigger);
    if not mudo then
        wait for 200 us;
        echo <= '1';
        wait for dist_cm * 58 us + (k mod 7) * 30 ns;    -- um sensor de verdade nunca repete o valor exato
        echo <= '0';
        k := k + 3;
    end if;
end process;

medidor : entity work.Mede port map (trigger => trigger, clk => clk, echo => echo, cont2 => cont2, led => open);

dut : entity work.cond_z2 port map (
    clk => clk, ms => ms, reed => reed, pres => pres, trigger => trigger, cont2 => cont2, capta => capta,
    a => a, b => b, f => f, diag => diag, tcorr => tcorr);

process

    procedure leituras(n : integer) is
    begin
        for i in 1 to n loop
            wait until rising_edge(trigger);
        end loop;
        wait for 50 us;
    end procedure;

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

begin
    leituras(4);
    confere(diag = '1' and b = '0' and f = '0', "a 10 cm: referencia d0 guardada, sem evidencia e sem falha");

    dist_cm <= 11;
    leituras(6);
    confere(b = '0', "a 11 cm (1 cm de diferenca): abaixo do limiar de 2 cm, sem evidencia");

    dist_cm <= 13;
    leituras(2);
    confere(b = '0', "a 13 cm (3 cm de diferenca): duas leituras ainda nao valem");
    leituras(3);
    confere(b = '1', "a 13 cm: depois de 3 leituras seguidas, evidencia");

    dist_cm <= 7;
    leituras(5);
    confere(b = '1', "a 7 cm (3 cm mais perto que d0): tambem e evidencia");

    dist_cm <= 10;
    leituras(3);
    confere(b = '0', "de volta a 10 cm: evidencia some");

    mudo <= true;
    leituras(6);
    confere(f = '0', "sem eco: 6 leituras ainda nao sao falha");
    leituras(8);
    confere(f = '1', "sem eco por mais de 10 leituras: falha (leitura travada)");

    mudo <= false;
    leituras(4);
    confere(f = '0' and b = '0', "eco de volta: falha some");

    -- nova referencia com o botao (BTNL)
    dist_cm <= 20;
    leituras(5);
    confere(b = '1', "a 20 cm com d0 de 10 cm: evidencia");
    wait until rising_edge(clk); capta <= '1';
    wait until rising_edge(clk); capta <= '0';
    leituras(3);
    confere(b = '0' and diag = '1', "BTNL guarda 20 cm como nova referencia: sem evidencia");

    -- reed e laco de presenca passam pelo filtro
    reed <= '1';
    wait for 100 us;
    confere(a = '1', "reed em 1 (porta aberta): sensor A acusa");
    reed <= '0'; pres <= '1';
    wait for 100 us;
    confere(a = '0' and f = '1', "conector solto: falha da zona");

    report "FIM: tb_ultrassom passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
