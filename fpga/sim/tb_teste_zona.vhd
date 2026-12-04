-- tb_teste_zona.vhd
-- Testa o bloco "teste" ligado a uma mef_zona: os modos de injecao do slide 15,
-- incluindo a confirmacao ANTES, NO LIMITE e DEPOIS do Tcorr.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_teste_zona is
end tb_teste_zona;

architecture sim of tb_teste_zona is

constant TCORR : integer := 100;

signal clk : std_logic := '0';
signal ms  : std_logic := '0';
signal armada, aplica, reconhece : std_logic := '0';
signal tz : std_logic_vector(1 downto 0) := "01";      -- zona 2 em teste
signal tm : std_logic_vector(2 downto 0) := "000";
signal tc : std_logic_vector(15 downto 0);
signal t1, t2, t3, t4 : std_logic_vector(2 downto 0);
signal em_teste, al, deg, ev : std_logic;
signal estado : std_logic_vector(2 downto 0);
signal fim : boolean := false;

begin

clk <= not clk after 5 ns when not fim else '0';
tc  <= std_logic_vector(to_unsigned(TCORR, 16));

process(clk)
variable n : integer := 0;
begin
if rising_edge(clk) then
    if n = 9 then n := 0; ms <= '1'; else n := n + 1; ms <= '0'; end if;
end if;
end process;

inj : entity work.teste port map (
    clk => clk, ms => ms, tz => tz, tm => tm, aplica => aplica,
    tcorr1 => tc, tcorr2 => tc, tcorr3 => tc, tcorr4 => tc,
    t1 => t1, t2 => t2, t3 => t3, t4 => t4, em_teste => em_teste);

zona : entity work.mef_zona port map (
    clk => clk, ms => ms, en => '1', armada => armada, diag => '1', a => '0', b => '0', f => '0',
    t => t2, tcorr => tc, reconhece => reconhece, al => al, deg => deg, ev => ev, estado => estado);

process

    procedure espera_ms(n : integer) is
    begin
        for i in 1 to n loop
            wait until rising_edge(clk) and ms = '1';
        end loop;
        wait until rising_edge(clk);
        wait until rising_edge(clk);
    end procedure;

    -- arma, aplica o modo de teste por um tempo e confere o resultado
    procedure roda(modo : std_logic_vector(2 downto 0); est : std_logic_vector(2 downto 0);
                   v_al, v_deg : std_logic; txt : string) is
    begin
        tm <= modo;
        armada <= '1';
        espera_ms(3);
        aplica <= '1';
        espera_ms(TCORR * 2);
        assert estado = est and al = v_al and deg = v_deg report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
        aplica <= '0'; armada <= '0';
        espera_ms(3);
        reconhece <= '1'; wait until rising_edge(clk); reconhece <= '0';
        espera_ms(3);
        assert estado = "001" and al = '0' and deg = '0' report "ERRO: nao voltou ao repouso depois de " & txt severity failure;
    end procedure;

begin
    espera_ms(3);
    assert t1 = "000" and t3 = "000" and t4 = "000" report "ERRO: teste vazou para outra zona" severity failure;

    roda("001", "101", '1', '1', "modo 001, so A: alarme e DEG depois do Tcorr");
    roda("010", "101", '1', '1', "modo 010, so B: alarme e DEG depois do Tcorr");
    roda("011", "100", '1', '0', "modo 011, B ANTES do fim do Tcorr: alarme normal, DEG = 0");
    roda("100", "100", '1', '0', "modo 100, B NO LIMITE do Tcorr: alarme normal, DEG = 0");
    roda("101", "101", '1', '1', "modo 101, B DEPOIS do Tcorr: alarme degradado");

    -- falha injetada sem evidencia: so DEG, sem alarme
    tm <= "110"; armada <= '1';
    espera_ms(3);
    aplica <= '1';
    espera_ms(10);
    assert estado = "010" and al = '0' and deg = '1' report "ERRO em: modo 110, falha sem evidencia" severity failure;
    report "ok: modo 110, sensor travado: DEG = 1 sem alarme";
    assert em_teste = '1' report "ERRO: indicacao de TESTE" severity failure;
    assert t1 = "000" and t3 = "000" and t4 = "000" report "ERRO: teste vazou para outra zona" severity failure;
    aplica <= '0'; armada <= '0'; tm <= "000";
    espera_ms(3);
    assert em_teste = '0' report "ERRO: TESTE nao apagou" severity failure;

    report "FIM: tb_teste_zona passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
