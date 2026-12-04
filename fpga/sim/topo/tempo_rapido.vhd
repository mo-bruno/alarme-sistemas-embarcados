-- tempo_rapido.vhd  (SO PARA SIMULAR O CONJUNTO)
-- Mesma entidade do bloco "tempo", mas mil vezes mais rapida: o pulso "ms"
-- sai a cada 100 ciclos de clk (1 us) e o "um_seg" a cada 1000 desses.
-- Assim 1 segundo do alarme dura 1 ms de simulacao.
-- No Vivado, usar este arquivo NO LUGAR do tempo.vhd apenas na simulacao.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tempo is
    Port ( clk    : in STD_LOGIC;
           ms     : out STD_LOGIC;
           um_seg : out STD_LOGIC);
end tempo;

architecture Behavioral of tempo is

signal cont  : integer range 0 to 99 := 0;
signal cont2 : integer range 0 to 999 := 0;

begin

process(clk)
begin
if rising_edge(clk) then
    ms     <= '0';
    um_seg <= '0';
    if cont >= 99 then
        cont <= 0;
        ms   <= '1';
        if cont2 >= 999 then
            cont2  <= 0;
            um_seg <= '1';
        else
            cont2 <= cont2 + 1;
        end if;
    else
        cont <= cont + 1;
    end if;
end if;
end process;

end Behavioral;
