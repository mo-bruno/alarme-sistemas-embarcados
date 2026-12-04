-- chaves.vhd
-- Separa as 16 chaves da Basys nos sinais do alarme.
--   SW0 a SW3   habilita as zonas 1 a 4 (em 0 a zona fica ISOLADA)
--   SW4 e SW5   zona escolhida para o teste (00 = zona 1 ... 11 = zona 4)
--   SW6 a SW8   modo de teste (000 = sem teste)
--   SW9 a SW15  atraso do disparo, em segundos (0 a 120)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity chaves is
    Port ( clk    : in STD_LOGIC;
           sw     : in STD_LOGIC_VECTOR (15 downto 0);
           en1    : out STD_LOGIC;
           en2    : out STD_LOGIC;
           en3    : out STD_LOGIC;
           en4    : out STD_LOGIC;
           tz     : out STD_LOGIC_VECTOR (1 downto 0);   -- zona em teste
           tm     : out STD_LOGIC_VECTOR (2 downto 0);   -- modo de teste
           atraso : out STD_LOGIC_VECTOR (6 downto 0));  -- segundos
end chaves;

architecture Behavioral of chaves is

signal s1, s2 : std_logic_vector(15 downto 0) := (others => '0');

begin

-- dois registradores, para a chave nao mudar no meio de um ciclo do clk
process(clk)
begin
if rising_edge(clk) then
    s1 <= sw;
    s2 <= s1;
end if;
end process;

en1    <= s2(0);
en2    <= s2(1);
en3    <= s2(2);
en4    <= s2(3);
tz     <= s2(5 downto 4);
tm     <= s2(8 downto 6);
atraso <= s2(15 downto 9);

end Behavioral;
