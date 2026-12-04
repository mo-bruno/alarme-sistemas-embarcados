-- botoes.vhd
-- Trata os cinco botoes da Basys. Cada um passa pelo filtro (tira o repique)
-- e vira UM pulso de um ciclo de clk no momento em que e apertado.
--   BTNU arma       BTND desarma      BTNC reconhece o DEG
--   BTNL guarda a distancia de referencia do ultrassom (d0)
--   BTNR aplica o teste: este fica em NIVEL, vale enquanto estiver apertado

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity botoes is
    Port ( clk       : in STD_LOGIC;
           ms        : in STD_LOGIC;
           btnU      : in STD_LOGIC;
           btnD      : in STD_LOGIC;
           btnC      : in STD_LOGIC;
           btnL      : in STD_LOGIC;
           btnR      : in STD_LOGIC;
           arma      : out STD_LOGIC;    -- pulso
           desarma   : out STD_LOGIC;    -- pulso
           reconhece : out STD_LOGIC;    -- pulso
           capta     : out STD_LOGIC;    -- pulso
           aplica    : out STD_LOGIC);   -- nivel
end botoes;

architecture Behavioral of botoes is

signal u, d, c, l, r : std_logic;                         -- botoes filtrados
signal u_ant, d_ant, c_ant, l_ant : std_logic := '0';     -- valor no ciclo anterior

begin

fu : entity work.filtro port map (clk => clk, ms => ms, d => btnU, inverte => '0', q => u);
fd : entity work.filtro port map (clk => clk, ms => ms, d => btnD, inverte => '0', q => d);
fc : entity work.filtro port map (clk => clk, ms => ms, d => btnC, inverte => '0', q => c);
fl : entity work.filtro port map (clk => clk, ms => ms, d => btnL, inverte => '0', q => l);
fr : entity work.filtro port map (clk => clk, ms => ms, d => btnR, inverte => '0', q => r);

process(clk)
begin
if rising_edge(clk) then
    u_ant <= u;
    d_ant <= d;
    c_ant <= c;
    l_ant <= l;
end if;
end process;

-- pulso = esta em 1 agora e estava em 0 no ciclo anterior
arma      <= u and not u_ant;
desarma   <= d and not d_ant;
reconhece <= c and not c_ant;
capta     <= l and not l_ant;
aplica    <= r;

end Behavioral;
