-- teste.vhd
-- Injecao de falhas por zona (slide 15 do enunciado).
-- As chaves escolhem a zona (tz) e o modo (tm). O teste vale enquanto o
-- BTNR estiver apertado (aplica = '1'). Com tm diferente de "000" o painel
-- mostra que a central esta em TESTE.
--
--   tm "000"  sem teste
--      "001"  so o sensor A
--      "010"  so o sensor B
--      "011"  A, e depois B ANTES do fim do Tcorr (na metade)   -> alarme normal
--      "100"  A, e depois B exatamente NO LIMITE do Tcorr       -> alarme normal
--      "101"  A, e depois B 1 ms DEPOIS do Tcorr                -> alarme degradado
--      "110"  sensor travado: falha (F = 1)
--      "111"  falha de conexao: falha (F = 1)
--
-- As saidas t1 a t4 vao para as quatro mef_zona:
--   bit 0 forca o sensor A, bit 1 forca o sensor B, bit 2 forca a falha.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity teste is
    Port ( clk      : in STD_LOGIC;
           ms       : in STD_LOGIC;
           tz       : in STD_LOGIC_VECTOR (1 downto 0);    -- zona em teste: 00 = zona 1
           tm       : in STD_LOGIC_VECTOR (2 downto 0);    -- modo de teste
           aplica   : in STD_LOGIC;                        -- BTNR apertado
           tcorr1   : in STD_LOGIC_VECTOR (15 downto 0);
           tcorr2   : in STD_LOGIC_VECTOR (15 downto 0);
           tcorr3   : in STD_LOGIC_VECTOR (15 downto 0);
           tcorr4   : in STD_LOGIC_VECTOR (15 downto 0);
           t1       : out STD_LOGIC_VECTOR (2 downto 0);
           t2       : out STD_LOGIC_VECTOR (2 downto 0);
           t3       : out STD_LOGIC_VECTOR (2 downto 0);
           t4       : out STD_LOGIC_VECTOR (2 downto 0);
           em_teste : out STD_LOGIC);
end teste;

architecture Behavioral of teste is

signal ta, tb, tf : std_logic := '0';              -- o que esta sendo forcado
signal ativo  : std_logic := '0';
signal espera : std_logic := '0';                  -- um ciclo de espera, para contar junto com a mef_zona
signal cont   : integer range 0 to 131071 := 0;    -- ms desde que o A foi forcado
signal tc     : std_logic_vector(15 downto 0);     -- Tcorr da zona escolhida
signal limite : integer range 0 to 65535;
signal alvo   : integer range 0 to 131071;         -- instante em que o B entra
signal t      : std_logic_vector(2 downto 0);

begin

with tz select
    tc <= tcorr1 when "00",
          tcorr2 when "01",
          tcorr3 when "10",
          tcorr4 when others;

limite <= to_integer(unsigned(tc));

alvo <= limite / 2 when tm = "011" else     -- antes
        limite     when tm = "100" else     -- no limite
        limite + 1;                         -- depois

process(clk)
begin
if rising_edge(clk) then
    if aplica = '0' or tm = "000" then
        ta     <= '0';
        tb     <= '0';
        tf     <= '0';
        ativo  <= '0';
        espera <= '0';
        cont   <= 0;

    elsif ativo = '0' then                 -- comeco do teste
        ativo  <= '1';
        espera <= '1';
        cont   <= 0;
        if tm = "001" or tm = "011" or tm = "100" or tm = "101" then
            ta <= '1';
        elsif tm = "010" then
            tb <= '1';
        else
            tf <= '1';                     -- "110" e "111"
        end if;

    elsif espera = '1' then
        espera <= '0';                     -- a mef_zona leva um ciclo para ver o A

    elsif (tm = "011" or tm = "100" or tm = "101") and tb = '0' then
        if ms = '1' then
            cont <= cont + 1;
            if cont + 1 >= alvo then
                tb <= '1';                 -- hora de o segundo sensor entrar
            end if;
        end if;
    end if;
end if;
end process;

t <= tf & tb & ta;

t1 <= t when tz = "00" else "000";
t2 <= t when tz = "01" else "000";
t3 <= t when tz = "10" else "000";
t4 <= t when tz = "11" else "000";

em_teste <= '0' when tm = "000" else '1';

end Behavioral;
