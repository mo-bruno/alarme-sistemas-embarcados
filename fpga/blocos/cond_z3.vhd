-- cond_z3.vhd
-- Condicionamento da ZONA 3 (quarto): vibracao SW-420 (sensor A, em pulsos)
-- e sensor de forca com comparador (sensor B, em nivel).

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cond_z3 is
    Port ( clk   : in STD_LOGIC;
           ms    : in STD_LOGIC;
           vibra : in STD_LOGIC;    -- pulsos para cima a cada batida
           forca : in STD_LOGIC;    -- saida do comparador do sensor de forca
           pres  : in STD_LOGIC;    -- laco do conector: '0' = zona ligada
           a     : out STD_LOGIC;
           b     : out STD_LOGIC;
           f     : out STD_LOGIC;
           diag  : out STD_LOGIC;
           tcorr : out STD_LOGIC_VECTOR (15 downto 0));
end cond_z3;

architecture Behavioral of cond_z3 is
begin

-- Tcorr da zona 3, em ms (provisorio; tem de ser menor que os 3 s do bloco pulsos)
tcorr <= std_logic_vector(to_unsigned(2000, 16));

diag <= '1';

-- vibracao: 3 pulsos em 200 ms para valer (uma batida da varios pulsos)
pa : entity work.pulsos port map (clk => clk, ms => ms, d => vibra, inverte => '0',
                                  minimo => "0011", inibe => '0', q => a);

-- forca: o comparador vai a 0 quando pisa (CONFERIR no teste de pinos, LD7).
-- Se for ao contrario, trocar inverte para '0'.
fb : entity work.filtro port map (clk => clk, ms => ms, d => forca, inverte => '1', q => b);

fp : entity work.filtro port map (clk => clk, ms => ms, d => pres,  inverte => '0', q => f);

end Behavioral;
