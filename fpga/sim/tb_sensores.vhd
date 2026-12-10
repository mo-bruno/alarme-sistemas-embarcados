-- tb_sensores.vhd
-- Testa os dois blocos que limpam os sinais dos sensores:
--   filtro : nivel (ignora repique; so aceita 20 ms estaveis)
--   pulsos : pulso (conta na janela de 200 ms e guarda a evidencia por 11 s)
-- Aqui 1 ms = 10 ciclos de clk.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_sensores is
end tb_sensores;

architecture sim of tb_sensores is

signal clk, ms : std_logic := '0';
signal d_n, q_n : std_logic := '0';                 -- filtro normal
signal d_i : std_logic := '1';                      -- filtro invertido (repouso em 1)
signal q_i : std_logic;
signal d_v, q_v, inibe : std_logic := '0';          -- pulsos de vibracao (minimo 3)
signal d_s : std_logic := '1';                      -- pulsos de som (para baixo, minimo 1)
signal q_s : std_logic;
signal fim : boolean := false;

begin

clk <= not clk after 5 ns when not fim else '0';

process(clk)
variable n : integer := 0;
begin
if rising_edge(clk) then
    if n = 9 then n := 0; ms <= '1'; else n := n + 1; ms <= '0'; end if;
end if;
end process;

f1 : entity work.filtro port map (clk => clk, ms => ms, d => d_n, inverte => '0', q => q_n);
f2 : entity work.filtro port map (clk => clk, ms => ms, d => d_i, inverte => '1', q => q_i);
p1 : entity work.pulsos port map (clk => clk, ms => ms, d => d_v, inverte => '0', minimo => "0011", inibe => '0', q => q_v);
p2 : entity work.pulsos port map (clk => clk, ms => ms, d => d_s, inverte => '1', minimo => "0001", inibe => inibe, q => q_s);

process

    procedure espera_ms(n : integer) is
    begin
        for i in 1 to n loop
            wait until rising_edge(clk) and ms = '1';
        end loop;
        wait until rising_edge(clk);
    end procedure;

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

    procedure batida(signal s : out std_logic; ativo : std_logic) is    -- um pulso de 2 ms
    begin
        s <= ativo;
        espera_ms(2);
        s <= not ativo;
    end procedure;

begin
    espera_ms(30);
    confere(q_n = '0' and q_i = '0' and q_v = '0' and q_s = '0', "ao ligar, nenhum sensor acusa (nem o de repouso em 1)");

    -- filtro: repique de 3 em 3 ms nao passa
    for i in 1 to 5 loop
        d_n <= '1'; espera_ms(3);
        d_n <= '0'; espera_ms(3);
    end loop;
    confere(q_n = '0', "filtro: repique nao passa");
    d_n <= '1';
    espera_ms(15);
    confere(q_n = '0', "filtro: 15 ms estavel ainda nao vale");
    espera_ms(10);
    confere(q_n = '1', "filtro: 25 ms estavel vale");
    d_n <= '0';
    espera_ms(25);
    confere(q_n = '0', "filtro: volta a 0 depois de 25 ms");

    -- filtro invertido: acusa em nivel baixo
    d_i <= '0';
    espera_ms(25);
    confere(q_i = '1', "filtro invertido: nivel baixo = acusando");
    d_i <= '1';
    espera_ms(25);
    confere(q_i = '0', "filtro invertido: nivel alto = repouso");

    -- pulsos (vibracao, minimo 3): dois pulsos nao bastam
    batida(d_v, '1'); espera_ms(20);
    batida(d_v, '1'); espera_ms(20);
    confere(q_v = '0', "vibracao: 2 pulsos na janela nao valem");
    espera_ms(250);                                   -- a janela fecha
    -- pulsos espacados alem da janela nao se somam
    batida(d_v, '1'); espera_ms(250);
    batida(d_v, '1'); espera_ms(250);
    batida(d_v, '1'); espera_ms(250);
    confere(q_v = '0', "vibracao: pulsos espacados alem de 200 ms nao se somam");
    -- tres pulsos em 200 ms valem, e a evidencia fica 11 s
    batida(d_v, '1'); espera_ms(20);
    batida(d_v, '1'); espera_ms(20);
    batida(d_v, '1'); espera_ms(5);
    confere(q_v = '1', "vibracao: 3 pulsos em 200 ms valem");
    espera_ms(10900);
    confere(q_v = '1', "vibracao: evidencia ainda guardada perto de 11 s");
    espera_ms(200);
    confere(q_v = '0', "vibracao: evidencia some depois de 11 s");

    -- som (pulso para baixo, minimo 1)
    batida(d_s, '0'); espera_ms(5);
    confere(q_s = '1', "som: um pulso para baixo vale");
    inibe <= '1';
    espera_ms(3);
    confere(q_s = '1', "som: a sirene liga, mas o som que veio antes continua guardado");
    espera_ms(11100);
    confere(q_s = '0', "som: a evidencia guardada vence nos 11 s de sempre");
    batida(d_s, '0'); espera_ms(5);
    confere(q_s = '0', "som: pulso novo ignorado com a sirene ligada");
    inibe <= '0';
    espera_ms(300);
    batida(d_s, '0'); espera_ms(5);
    confere(q_s = '1', "som: volta a valer sem a inibicao");

    report "FIM: tb_sensores passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
