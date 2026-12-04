

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Demux is
    Port ( q0 : in STD_LOGIC_VECTOR (3 downto 0);
           q1 : in STD_LOGIC_VECTOR (3 downto 0);
           q2 : in STD_LOGIC_VECTOR (3 downto 0);
           q3 : in STD_LOGIC_VECTOR (3 downto 0);
           e : in STD_LOGIC_VECTOR (1 downto 0);
           seg : out STD_LOGIC_VECTOR (6 downto 0));

signal ent : STD_LOGIC_VECTOR (3 downto 0);

end Demux;

architecture Behavioral of Demux is

begin

with e select

    ent <= q0 when "00",
          q1 when "01",
          q2 when "10",
          q3 when "11",
          "0000" when others;

-- repare que SEG (6 ..0) --> gf.....ba - segmentos do Display

with ent select

seg <= "1000000" when "0000", -- digito 0
       "1111001" when "0001", -- digito 1
       "0100100" when "0010", -- digito 2
       "0110000" when "0011", -- digito 3
       "0011001" when "0100", -- digito 4
       "0010010" when "0101", -- digito 5
       "0000010" when "0110", -- digito 6
       "1111000" when "0111", -- digito 7
       "0000000" when "1000", -- digito 8
       "0010000" when "1001", -- digito 9
       "0001000" when "1010", -- digito A
       "1000001" when "1011", -- letra U (ALTERADO: era o B)
       "1000110" when "1100", -- digito C
       "0100001" when "1101", -- digito D
       "0111111" when "1110", -- traco  (ALTERADO: era o E)
       "1111111" when others; -- apagado (ALTERADO: era o F)

end Behavioral;

