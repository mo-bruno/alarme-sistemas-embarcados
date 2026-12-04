-- atuadores.vhd
-- Gera as quatro saidas do disparo. Todas ficam em 0 fora do DISPARO.
--   sirene  : ligada direto
--   estrobo : pisca a 30 Hz; a frequencia sai daqui, sem 555
--   cerca   : um pulso por segundo
--   nevoa   : so um LED indicador (a saida fica na matriz de atuacao)
-- Cada saida vai a um optoacoplador e um MOSFET na placa de potencia.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity atuadores is
    Port ( clk     : in STD_LOGIC;
           ms      : in STD_LOGIC;    -- pulso de 1 ms
           disparo : in STD_LOGIC;    -- '1' = central em DISPARO
           sirene  : out STD_LOGIC;
           estrobo : out STD_LOGIC;
           cerca   : out STD_LOGIC;
           nevoa   : out STD_LOGIC);
end atuadores;

architecture Behavioral of atuadores is

-- estrobo: 30 Hz. O meio periodo e contado em ciclos de clk (10 ns), e nao em
-- pulsos de 1 ms como o resto: 30 Hz pede 16,67 ms aceso e 16,67 ms apagado,
-- que nao cabe em ms inteiros. Para mudar a frequencia, mude este numero:
--   meio_estrobo = 50.000.000 / frequencia em Hz
--   30 Hz -> 1666667 (periodo de 33,33 ms)   40 Hz -> 1250000   10 Hz -> 5000000
constant meio_estrobo : integer := 1666667;
-- cerca: largura do pulso em ms; o periodo e sempre 1 s
constant largura_cerca : integer := 150;

signal cont_e : integer range 0 to 134217727 := 0;   -- 27 bits: serve de 0,4 Hz para cima
signal cont_c : integer range 0 to 999 := 0;
signal pisca  : std_logic := '0';

begin

process(clk)
begin
if rising_edge(clk) then
    if disparo = '0' then
        cont_e <= 0;
        cont_c <= 0;
        pisca  <= '0';
    else
        -- estrobo: conta ciclos de clk e inverte a cada meio periodo
        if cont_e >= meio_estrobo - 1 then
            cont_e <= 0;
            pisca  <= not pisca;
        else
            cont_e <= cont_e + 1;
        end if;
        -- cerca: conta de 0 a 999 ms
        if ms = '1' then
            if cont_c >= 999 then
                cont_c <= 0;
            else
                cont_c <= cont_c + 1;
            end if;
        end if;
    end if;
end if;
end process;

sirene  <= disparo;
nevoa   <= disparo;
estrobo <= '1' when disparo = '1' and pisca = '0' else '0';
cerca   <= '1' when disparo = '1' and cont_c < largura_cerca else '0';

end Behavioral;
