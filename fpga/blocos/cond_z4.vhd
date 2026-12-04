-- cond_z4.vhd
-- Condicionamento da ZONA 4 (escritorio): sensor de som (sensor A, em pulsos)
-- e sensor de toque TTP223 (sensor B, em nivel).
-- Com a sirene tocando o microfone e ignorado, senao a propria sirene
-- dispararia a zona 4. O som que chegou ANTES da sirene continua guardado
-- (3 s, no bloco pulsos), para o toque poder confirmar dentro do Tcorr.
-- Consequencia: com atraso zero a sirene comeca no primeiro sensor; se o
-- primeiro for o toque, o som ja nao confirma e o alarme sai degradado.
-- Depois que a sirene para, o microfone ainda fica meio segundo ignorado:
-- e o tempo de o som da sirene sumir da sala.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cond_z4 is
    Port ( clk    : in STD_LOGIC;
           ms     : in STD_LOGIC;
           som    : in STD_LOGIC;    -- pulsos para BAIXO a cada som forte
           toque  : in STD_LOGIC;    -- nivel alto ao tocar
           pres   : in STD_LOGIC;    -- laco do conector: '0' = zona ligada
           sirene : in STD_LOGIC;    -- '1' = sirene tocando
           a      : out STD_LOGIC;
           b      : out STD_LOGIC;
           f      : out STD_LOGIC;
           diag   : out STD_LOGIC;
           tcorr  : out STD_LOGIC_VECTOR (15 downto 0));
end cond_z4;

architecture Behavioral of cond_z4 is

-- ms que o microfone continua ignorado depois que a sirene para (provisorio:
-- acertar com a sirene de verdade)
constant eco_sirene : integer := 500;

signal cauda : integer range 0 to 1023 := 0;    -- ms que faltam desse tempo
signal surdo : std_logic;                       -- '1' = microfone ignorado

begin

process(clk)
begin
if rising_edge(clk) then
    if sirene = '1' then
        cauda <= eco_sirene;
    elsif ms = '1' and cauda > 0 then
        cauda <= cauda - 1;
    end if;
end if;
end process;

surdo <= '1' when sirene = '1' or cauda > 0 else '0';

-- Tcorr da zona 4, em ms (provisorio; tem de ser menor que os 3 s do bloco pulsos)
tcorr <= std_logic_vector(to_unsigned(2000, 16));

diag <= '1';

-- som: um pulso ja vale; pulso para baixo; pulsos novos ignorados com a sirene ligada
pa : entity work.pulsos port map (clk => clk, ms => ms, d => som, inverte => '1',
                                  minimo => "0001", inibe => surdo, q => a);

-- toque: nivel alto ao tocar (CONFERIR no teste de pinos, LD10)
fb : entity work.filtro port map (clk => clk, ms => ms, d => toque, inverte => '0', q => b);

fp : entity work.filtro port map (clk => clk, ms => ms, d => pres,  inverte => '0', q => f);

end Behavioral;
