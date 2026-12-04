-- mef_central.vhd
-- Maquina de estados da central (slide 20 do enunciado).
--
--   "00" DESARMADA : display "d". Aceita ou recusa o pedido de arme.
--   "01" ARMADA    : display "A". Espera o primeiro alarme de zona.
--   "10" ATRASO    : o primeiro alarme iniciou o atraso de 0 a 120 s.
--   "11" DISPARO   : display "U". Som e contramedidas ligados ate o desarme.
--
-- O arme e RECUSADO se alguma zona habilitada estiver com evidencia (porta
-- aberta, por exemplo) ou sem diagnostico, ou se todas estiverem isoladas.
-- Com atraso zero o disparo e imediato. O desarme vale em qualquer estado.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity mef_central is
    Port ( clk         : in STD_LOGIC;
           um_seg      : in STD_LOGIC;                      -- pulso de 1 s
           arma        : in STD_LOGIC;                      -- pulso do BTNU
           desarma     : in STD_LOGIC;                      -- pulso do BTND
           arma_esp    : in STD_LOGIC;                      -- pulso: pedido vindo da ESP32
           desarma_esp : in STD_LOGIC;                      -- pulso: pedido vindo da ESP32
           en1, en2, en3, en4         : in STD_LOGIC;       -- zonas habilitadas
           ev1, ev2, ev3, ev4         : in STD_LOGIC;       -- zona com evidencia agora
           diag1, diag2, diag3, diag4 : in STD_LOGIC;       -- diagnostico concluido
           al1, al2, al3, al4         : in STD_LOGIC;       -- alarme de cada zona
           atraso      : in STD_LOGIC_VECTOR (6 downto 0);  -- chaves: segundos de atraso
           armada      : out STD_LOGIC;
           disparo     : out STD_LOGIC;
           estado      : out STD_LOGIC_VECTOR (1 downto 0);
           resta       : out STD_LOGIC_VECTOR (6 downto 0); -- segundos que faltam
           zona        : out STD_LOGIC_VECTOR (2 downto 0); -- primeira zona a disparar (1 a 4)
           feito       : out STD_LOGIC;                     -- pulso: pedido processado
           aceito      : out STD_LOGIC);                    -- resultado do ultimo pedido
end mef_central;

architecture Behavioral of mef_central is

signal ea     : std_logic_vector(1 downto 0) := "00";
signal cont   : integer range 0 to 127 := 0;       -- segundos que faltam do atraso
signal zona_i : integer range 0 to 4 := 0;
signal pode   : std_logic;                          -- '1' = pode armar
signal tempo  : integer range 0 to 127;

begin

tempo <= to_integer(unsigned(atraso));

-- pode armar: ha zona habilitada, e nenhuma habilitada esta com evidencia
-- ou sem diagnostico
pode <= '1' when (en1 = '1' or en2 = '1' or en3 = '1' or en4 = '1')
                 and (en1 = '0' or (ev1 = '0' and diag1 = '1'))
                 and (en2 = '0' or (ev2 = '0' and diag2 = '1'))
                 and (en3 = '0' or (ev3 = '0' and diag3 = '1'))
                 and (en4 = '0' or (ev4 = '0' and diag4 = '1'))
        else '0';

process(clk)
begin
if rising_edge(clk) then
    feito <= '0';

    if desarma = '1' or desarma_esp = '1' then
        ea     <= "00";                   -- desarme: vale em qualquer estado
        cont   <= 0;
        zona_i <= 0;
        feito  <= '1';
        aceito <= '1';

    else
        -- pedido de arme: sempre tem resposta (feito), aceito ou recusado
        if arma = '1' or arma_esp = '1' then
            feito <= '1';
            if ea = "00" then
                aceito <= pode;
                if pode = '1' then
                    ea <= "01";
                end if;
            else
                aceito <= '1';            -- ja estava armada
            end if;
        end if;

        if ea = "01" then                 -- ARMADA: espera o primeiro alarme
            if al1 = '1' or al2 = '1' or al3 = '1' or al4 = '1' then
                -- guarda a primeira zona (a de menor numero, se vierem juntas)
                if al1 = '1' then
                    zona_i <= 1;
                elsif al2 = '1' then
                    zona_i <= 2;
                elsif al3 = '1' then
                    zona_i <= 3;
                else
                    zona_i <= 4;
                end if;
                if tempo = 0 then
                    ea <= "11";           -- atraso zero: dispara ja
                else
                    ea <= "10";
                    if tempo > 120 then
                        cont <= 120;      -- teto de 120 s
                    else
                        cont <= tempo;
                    end if;
                end if;
            end if;

        elsif ea = "10" then              -- ATRASO
            if cont = 0 then
                ea <= "11";
            elsif um_seg = '1' then
                cont <= cont - 1;
            end if;

        end if;                           -- "11" DISPARO: fica ate o desarme
    end if;

end if;
end process;

armada  <= '0' when ea = "00" else '1';
disparo <= '1' when ea = "11" else '0';
estado  <= ea;
resta   <= std_logic_vector(to_unsigned(cont, 7));
zona    <= std_logic_vector(to_unsigned(zona_i, 3));

end Behavioral;
