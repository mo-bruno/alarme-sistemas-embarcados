-- Cont_sim.vhd (SO PARA SIMULAR O CONJUNTO): copia do Cont da aula com a faixa do contador
-- comecando em -1. No Cont original a conta "num - 1" passa por -1 antes de ser trocada por
-- 99999, e o simulador acusa valor fora da faixa. Na placa isso nao faz diferenca.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use ieee.std_logic_arith.all;

entity Cont is
    Port ( clk : in STD_LOGIC;
           e : out STD_LOGIC_VECTOR (1 downto 0):="00");
    signal  ee : STD_LOGIC_VECTOR (1 downto 0):="00";
    signal num : integer range -1 to 99999 :=0;   -- SO NA SIMULACAO: aceita o -1 que aparece por um instante
    signal clk2: STD_LOGIC :='0';
end Cont;
architecture Behavioral of Cont is
begin

process(clk)
begin
 if rising_edge(clk) then
    num <= num -1;
       if (num <= 0) then
             num  <= 99999;
             clk2 <= not(clk2);
       end if;
  end if;
end process;
             

process(clk2)
    begin
    if rising_edge(clk2) then
         case ee is
                   when "00" => ee <= "01";
                   when "01" => ee <= "10";
                   when "10" => ee <= "11";
                   when "11" => ee <= "00";
                   when others => ee <= "00";
          end case;
     end if;
end process;
e<=ee;
end Behavioral;
