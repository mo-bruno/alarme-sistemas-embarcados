-- cond_z2.vhd
-- Condicionamento da ZONA 2 (sala): reed da porta (sensor A) e ultrassom (sensor B).
-- O ultrassom usa os blocos da aula: "disparo" gera o TRIG e "Mede" entrega em
-- cont2 a largura do eco, contada em ciclos de 10 ns (5800 por centimetro).
-- Este bloco guarda uma distancia de referencia (d0) e acusa quando a leitura
-- se afasta de d0 mais que o limiar, em 3 leituras seguidas.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cond_z2 is
    Port ( clk     : in STD_LOGIC;
           ms      : in STD_LOGIC;
           reed    : in STD_LOGIC;                        -- nivel alto com a porta aberta
           pres    : in STD_LOGIC;                        -- laco do conector: '0' = zona ligada
           trigger : in STD_LOGIC;                        -- do bloco disparo (aula)
           cont2   : in STD_LOGIC_VECTOR (31 downto 0);   -- do bloco Mede (aula)
           capta   : in STD_LOGIC;                        -- pulso do BTNL: guarda d0
           a       : out STD_LOGIC;
           b       : out STD_LOGIC;
           f       : out STD_LOGIC;
           diag    : out STD_LOGIC;
           tcorr   : out STD_LOGIC_VECTOR (15 downto 0));
end cond_z2;

architecture Behavioral of cond_z2 is

-- limiar de distancia: 2 cm = 2 x 5800 ciclos de 10 ns (era 5 cm ate 3/12)
constant limiar : integer := 11600;

signal trig_ant : std_logic := '0';
signal nova     : std_logic := '0';                        -- '1' quando chega leitura nova
signal leitura  : integer range 0 to 16777215 := 0;
signal anterior : integer range 0 to 16777215 := 0;
signal d0       : integer range 0 to 16777215 := 0;        -- distancia de referencia
signal tem_d0   : std_logic := '0';
signal pede_d0  : std_logic := '1';                        -- ao ligar, a primeira leitura vira d0
signal fora     : integer range 0 to 3 := 0;               -- leituras seguidas longe de d0
signal iguais   : integer range 0 to 10 := 0;              -- leituras seguidas identicas
signal f_pres   : std_logic;

begin

-- Tcorr da zona 2, em ms (provisorio: medir em bancada)
tcorr <= std_logic_vector(to_unsigned(3000, 16));

fa : entity work.filtro port map (clk => clk, ms => ms, d => reed, inverte => '0', q => a);
fp : entity work.filtro port map (clk => clk, ms => ms, d => pres, inverte => '0', q => f_pres);

process(clk)
begin
if rising_edge(clk) then
    trig_ant <= trigger;
    nova     <= '0';

    if capta = '1' then
        pede_d0 <= '1';
    end if;

    -- quando comeca um disparo novo, a medida do disparo anterior ja esta pronta
    if trigger = '1' and trig_ant = '0' then
        leitura <= to_integer(unsigned(cont2(23 downto 0)));
        nova    <= '1';
    end if;

    if nova = '1' then
        anterior <= leitura;

        -- leitura travada: um sensor de verdade nunca repete o valor exato.
        -- 10 leituras identicas (1 s) = sem eco ou sensor desligado.
        if leitura = anterior then
            if iguais < 10 then
                iguais <= iguais + 1;
            end if;
        else
            iguais <= 0;
        end if;

        if pede_d0 = '1' and leitura /= 0 then
            d0      <= leitura;       -- guarda a referencia
            tem_d0  <= '1';
            pede_d0 <= '0';
            fora    <= 0;
        elsif tem_d0 = '1' then
            if leitura > d0 + limiar or leitura + limiar < d0 then
                if fora < 3 then
                    fora <= fora + 1;
                end if;
            else
                fora <= 0;
            end if;
        end if;
    end if;
end if;
end process;

b    <= '1' when fora = 3 else '0';
diag <= tem_d0;                                    -- so esta pronta depois de ter d0
f    <= '1' when f_pres = '1' or iguais = 10 else '0';

end Behavioral;
