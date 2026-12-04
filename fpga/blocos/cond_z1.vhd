-- cond_z1.vhd
-- Condicionamento da ZONA 1 (hall): PIR (sensor A) e barreira optica (sensor B).
-- Entrega para a maquina de estados da zona os sinais ja limpos:
--   a, b  : '1' quando o sensor acusa
--   f     : '1' quando ha falha (conector da zona solto)
--   diag  : '1' quando o diagnostico da zona esta concluido
--   tcorr : janela de confirmacao desta zona, em ms
-- Para trocar o par de sensores da zona, e este arquivo (e o pinos.xdc) que muda.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cond_z1 is
    Port ( clk      : in STD_LOGIC;
           ms       : in STD_LOGIC;
           pir      : in STD_LOGIC;    -- 3,3 V quando ha movimento
           barreira : in STD_LOGIC;    -- nivel alto quando o feixe e cortado
           pres     : in STD_LOGIC;    -- laco do conector: '0' = zona ligada
           a        : out STD_LOGIC;
           b        : out STD_LOGIC;
           f        : out STD_LOGIC;
           diag     : out STD_LOGIC;
           tcorr    : out STD_LOGIC_VECTOR (15 downto 0);
           laser    : out STD_LOGIC);  -- liga o laser da barreira
end cond_z1;

architecture Behavioral of cond_z1 is
begin

-- Tcorr da zona 1, em ms (provisorio: medir em bancada)
tcorr <= std_logic_vector(to_unsigned(2000, 16));

diag  <= '1';     -- esta zona nao tem diagnostico demorado
laser <= '1';     -- laser sempre ligado

fa : entity work.filtro port map (clk => clk, ms => ms, d => pir,      inverte => '0', q => a);
fb : entity work.filtro port map (clk => clk, ms => ms, d => barreira, inverte => '0', q => b);
fp : entity work.filtro port map (clk => clk, ms => ms, d => pres,     inverte => '0', q => f);

end Behavioral;
