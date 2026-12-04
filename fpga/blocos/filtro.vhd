-- filtro.vhd
-- Limpa um sinal de NIVEL (PIR, barreira, reed, forca, toque, presenca e botoes).
-- A saida so muda depois de a entrada ficar 20 ms no novo nivel.
-- Isso tira o repique do reed e dos botoes e os picos de ruido dos cabos.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity filtro is
    Port ( clk     : in STD_LOGIC;
           ms      : in STD_LOGIC;    -- pulso de 1 ms
           d       : in STD_LOGIC;    -- pino do sensor
           inverte : in STD_LOGIC;    -- '1' se o sensor acusa em nivel BAIXO
           q       : out STD_LOGIC);  -- '1' = sensor acusando, ja filtrado
end filtro;

architecture Behavioral of filtro is

signal d1, d2 : std_logic := '0';     -- dois registradores: trazem o pino para o clk
signal x      : std_logic := '0';     -- entrada ja com a polaridade acertada
signal qi     : std_logic := '0';
signal cont   : integer range 0 to 31 := 0;

begin

process(clk)
begin
if rising_edge(clk) then
    d1 <= d;
    d2 <= d1;
    x  <= d2 xor inverte;

    if x = qi then
        cont <= 0;                    -- entrada igual a saida: nada a fazer
    elsif ms = '1' then
        cont <= cont + 1;
        if cont >= 19 then            -- 20 ms seguidos no novo nivel
            qi   <= x;
            cont <= 0;
        end if;
    end if;
end if;
end process;

q <= qi;

end Behavioral;
