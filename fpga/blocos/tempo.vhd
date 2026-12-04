-- tempo.vhd
-- Base de tempo do alarme: da um pulso a cada 1 ms (ms) e um a cada 1 s (um_seg).
-- Os outros blocos contam tempo por esses pulsos, todos no mesmo clk de 100 MHz.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tempo is
    Port ( clk    : in STD_LOGIC;
           ms     : out STD_LOGIC;    -- um pulso a cada 1 ms
           um_seg : out STD_LOGIC);   -- um pulso a cada 1 s
end tempo;

architecture Behavioral of tempo is

signal cont  : integer range 0 to 99999 := 0;  -- 100 mil ciclos de 10 ns = 1 ms
signal cont2 : integer range 0 to 999 := 0;    -- mil pulsos de 1 ms = 1 s

begin

process(clk)
begin
if rising_edge(clk) then
    ms     <= '0';
    um_seg <= '0';
    if cont >= 99999 then
        cont <= 0;
        ms   <= '1';                  -- passou 1 ms
        if cont2 >= 999 then
            cont2  <= 0;
            um_seg <= '1';            -- passou 1 s
        else
            cont2 <= cont2 + 1;
        end if;
    else
        cont <= cont + 1;
    end if;
end if;
end process;

end Behavioral;
