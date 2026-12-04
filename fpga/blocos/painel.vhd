-- painel.vhd
-- Monta o que aparece no display e nos LEDs da Basys.
--
-- Display (os codigos vao para o DISP da aula, que agora tambem mostra U):
--   desarmada : "d" e a distancia do ultrassom em cm   (ex.: d 23)
--   armada    : "A"
--   atraso    : "A" e os segundos que faltam           (ex.: A 30)
--   disparo   : "U" e a zona que disparou primeiro     (ex.: U  2)
--
-- LEDs:
--   LD0 a LD3  alarme das zonas 1 a 4      LD4 a LD7  DEG das zonas 1 a 4
--   LD8  armada     LD9  em atraso         LD10 disparo     LD11 em teste
--   LD14 modo degradado                    LD15 ESP32 viva
-- O ponto do display acende quando a central esta em TESTE.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity painel is
    Port ( central  : in STD_LOGIC_VECTOR (1 downto 0);   -- estado da central
           resta    : in STD_LOGIC_VECTOR (6 downto 0);   -- segundos do atraso
           zona     : in STD_LOGIC_VECTOR (2 downto 0);   -- primeira zona a disparar
           dist2    : in STD_LOGIC_VECTOR (3 downto 0);   -- distancia em cm: centena
           dist1    : in STD_LOGIC_VECTOR (3 downto 0);   --                  dezena
           dist0    : in STD_LOGIC_VECTOR (3 downto 0);   --                  unidade
           al1, al2, al3, al4     : in STD_LOGIC;
           deg1, deg2, deg3, deg4 : in STD_LOGIC;
           em_teste : in STD_LOGIC;
           esp_viva : in STD_LOGIC;
           q3       : out STD_LOGIC_VECTOR (3 downto 0);  -- digito da esquerda
           q2       : out STD_LOGIC_VECTOR (3 downto 0);
           q1       : out STD_LOGIC_VECTOR (3 downto 0);
           q0       : out STD_LOGIC_VECTOR (3 downto 0);  -- digito da direita
           led      : out STD_LOGIC_VECTOR (15 downto 0);
           dp       : out STD_LOGIC;
           modo_deg : out STD_LOGIC);
end painel;

architecture Behavioral of painel is

-- codigos do Demux alterado: "1010" = A, "1011" = U, "1101" = d, "1111" = apagado
constant letra_a : std_logic_vector(3 downto 0) := "1010";
constant letra_u : std_logic_vector(3 downto 0) := "1011";
constant letra_d : std_logic_vector(3 downto 0) := "1101";
constant apagado : std_logic_vector(3 downto 0) := "1111";

signal algum_deg  : std_logic;

begin

process(central, zona, dist2, dist1, dist0, resta)
variable s          : integer range 0 to 127;   -- segundos que faltam
variable s2, s1, s0 : integer range 0 to 127;   -- centena, dezena e unidade
begin
    -- separa os segundos em tres digitos, com a mesma conta do gerador_cte da aula
    s  := to_integer(unsigned(resta));
    s2 := s / 100;
    s1 := (s - s2 * 100) / 10;
    s0 := s - s2 * 100 - s1 * 10;

    q2 <= apagado;
    q1 <= apagado;
    q0 <= apagado;
    if central = "00" then                -- DESARMADA: d e a distancia
        q3 <= letra_d;
        if dist2 /= "0000" then
            q2 <= dist2;
        end if;
        if dist2 /= "0000" or dist1 /= "0000" then
            q1 <= dist1;
        end if;
        q0 <= dist0;
    elsif central = "01" then             -- ARMADA
        q3 <= letra_a;
    elsif central = "10" then             -- ATRASO: A e os segundos
        q3 <= letra_a;
        if s2 /= 0 then
            q2 <= std_logic_vector(to_unsigned(s2, 4));
        end if;
        if s2 /= 0 or s1 /= 0 then
            q1 <= std_logic_vector(to_unsigned(s1, 4));
        end if;
        q0 <= std_logic_vector(to_unsigned(s0, 4));
    else                                  -- DISPARO: U e a zona
        q3 <= letra_u;
        q0 <= '0' & zona;
    end if;
end process;

algum_deg <= deg1 or deg2 or deg3 or deg4;
modo_deg  <= algum_deg;

led(0)  <= al1;
led(1)  <= al2;
led(2)  <= al3;
led(3)  <= al4;
led(4)  <= deg1;
led(5)  <= deg2;
led(6)  <= deg3;
led(7)  <= deg4;
led(8)  <= '0' when central = "00" else '1';
led(9)  <= '1' when central = "10" else '0';
led(10) <= '1' when central = "11" else '0';
led(11) <= em_teste;
led(12) <= '0';
led(13) <= '0';
led(14) <= algum_deg;
led(15) <= esp_viva;

dp <= not em_teste;       -- o ponto acende em nivel baixo

end Behavioral;
