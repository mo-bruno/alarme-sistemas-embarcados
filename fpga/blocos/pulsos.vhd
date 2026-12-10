-- pulsos.vhd
-- Limpa um sensor de PULSO (vibracao e som). Esses sensores so dao pulsos
-- curtos, entao o bloco:
--   1. conta os pulsos dentro de uma janela de 200 ms;
--   2. se chegar ao minimo, guarda a evidencia por 11 s (q = '1').
-- Os 11 s existem para o outro sensor da zona ter tempo de confirmar:
-- o Tcorr da zona (10 s nas zonas 3 e 4) tem de ser MENOR que esse tempo.
-- Com "inibe" em '1' os pulsos NOVOS sao ignorados (zona 4: a sirene tocando).
-- A evidencia que ja estava guardada continua valendo ate vencer os 11 s:
-- o som veio antes da sirene, entao e de verdade.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pulsos is
    Port ( clk     : in STD_LOGIC;
           ms      : in STD_LOGIC;                       -- pulso de 1 ms
           d       : in STD_LOGIC;                       -- pino do sensor
           inverte : in STD_LOGIC;                       -- '1' se o pulso e para BAIXO
           minimo  : in STD_LOGIC_VECTOR (3 downto 0);   -- pulsos em 200 ms para valer
           inibe   : in STD_LOGIC;                       -- '1' ignora os pulsos novos
           q       : out STD_LOGIC);                     -- evidencia guardada
end pulsos;

architecture Behavioral of pulsos is

-- ms que a evidencia fica guardada. Para mudar, mude este numero; ele tem de
-- ser MAIOR que o Tcorr das zonas 3 e 4 (cond_z3 e cond_z4).
constant guarda_ms : integer := 11000;

signal d1, d2 : std_logic := '0';
signal x      : std_logic := '1';     -- comecam em '1' para nao contar um pulso falso ao ligar
signal x_ant  : std_logic := '1';
signal n      : integer range 0 to 15 := 0;      -- pulsos contados na janela
signal janela : integer range 0 to 200 := 0;     -- ms que faltam da janela
signal guarda : integer range 0 to guarda_ms := 0;   -- ms que faltam da evidencia

begin

process(clk)
begin
if rising_edge(clk) then
    d1    <= d;
    d2    <= d1;
    x     <= d2 xor inverte;
    x_ant <= x;

    if ms = '1' then
        if janela > 0 then
            janela <= janela - 1;
        end if;
        if guarda > 0 then
            guarda <= guarda - 1;
        end if;
    end if;

    -- comeco de um pulso (com inibe = '1' o pulso nao e contado)
    if x = '1' and x_ant = '0' and inibe = '0' then
        if janela = 0 then
            janela <= 200;            -- primeiro pulso: abre a janela
            n      <= 1;
            if to_integer(unsigned(minimo)) <= 1 then
                guarda <= guarda_ms;
            end if;
        else
            if n < 15 then
                n <= n + 1;
            end if;
            if n + 1 >= to_integer(unsigned(minimo)) then
                guarda <= guarda_ms;  -- chegou ao minimo: guarda a evidencia
            end if;
        end if;
    end if;
end if;
end process;

q <= '1' when guarda > 0 else '0';

end Behavioral;
