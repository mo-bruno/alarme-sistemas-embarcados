
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


entity gerador_cte is
    Port ( clk : in STD_LOGIC;
            cont2: in STD_LOGIC_VECTOR (31 downto 0);
           q3, q2, q1, q0 : out STD_LOGIC_VECTOR (3 downto 0));
           
    signal tempo, dist: integer; 
    signal tempo0: integer range 0 to 9;
    signal tempo1: integer range 0 to 9; 
    signal tempo2: integer range 0 to 9;   
    signal tempo3: integer range 0 to 9; 
    signal status: boolean :=FALSE;           
               
end gerador_cte;

architecture Behavioral of gerador_cte is

begin

process(clk)
begin
if (falling_edge(clk)) then
    dist <= to_integer(unsigned(cont2));
    tempo <= dist *17/100000; -- dist  tempo em 10E-5 e tempo  cm
    tempo3 <= tempo/1000;
    tempo2 <= (tempo - tempo3*1000)/100;
    tempo1 <= (tempo - tempo3*1000 - tempo2*100)/10;
    tempo0 <= tempo - tempo3*1000 - tempo2*100 - tempo1*10;
    --status <= TRUE;
end if;
end process;

q3 <= std_logic_vector(to_unsigned(tempo3,4));
q2 <= std_logic_vector(to_unsigned(tempo2,4));
q1 <= std_logic_vector(to_unsigned(tempo1,4));
q0 <= std_logic_vector(to_unsigned(tempo0,4));

end Behavioral;
