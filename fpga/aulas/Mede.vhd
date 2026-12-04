----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 17.04.2022 21:46:03
-- Design Name: 
-- Module Name: Mede - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Mede is
    Port ( trigger : in STD_LOGIC;
           clk : in STD_LOGIC;
           echo : in STD_LOGIC;
           cont2 : out std_logic_vector(31 downto 0);
           led : out STD_LOGIC_VECTOR (15 downto 0));
           
    signal cont, status: integer:=0;
    signal clk2: std_logic;
end Mede;

architecture Behavioral of Mede is

begin

clk2 <= clk and echo;



--process(clk2)
--begin
--if status=1 then
--    status<=0;
--    cont<=0;
--end if;
--if rising_edge(clk2)then
--    cont <= cont+1;
--end if;
--end process;

--process(echo)
--begin
--    if falling_edge(echo) then
--    status<=1;
--    led (15 downto 0)<= std_logic_vector(to_unsigned(cont,16));
--    cont2 <= std_logic_vector(to_unsigned(cont,32));
--    end if;


--end process;


process(clk, clk2, echo, trigger)
begin

if (echo = '0' AND trigger ='1') then
    cont <= 0;
    status <= 0;
    elsif (echo='1') then 
        if rising_edge(clk2) then
            cont <= cont +1;
            status <= 1;
        end if;
   else
      if (status=1) then
         led (15 downto 0)<= std_logic_vector(to_unsigned(cont,16));
         cont2 <= std_logic_vector(to_unsigned(cont,32));
         status <= 0;
      end if;
end if;

end process;
               
                   


end Behavioral;
