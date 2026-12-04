-- teste_pinos.vhd
-- ETAPA 0: confere a fiacao antes de qualquer logica.
--   - cada sensor acende um LED da Basys;
--   - cada chave liga uma saida;
--   - o display acende todos os segmentos; apertar qualquer botao apaga o display.
-- Usa o mesmo pinos.xdc do alarme, entao o que passar aqui vale para o projeto.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity teste_pinos is
    Port ( clk  : in STD_LOGIC;
           sw   : in STD_LOGIC_VECTOR (15 downto 0);
           btnC : in STD_LOGIC;
           btnU : in STD_LOGIC;
           btnL : in STD_LOGIC;
           btnR : in STD_LOGIC;
           btnD : in STD_LOGIC;
           led  : out STD_LOGIC_VECTOR (15 downto 0);
           seg  : out STD_LOGIC_VECTOR (6 downto 0);
           an   : out STD_LOGIC_VECTOR (3 downto 0);
           dp   : out STD_LOGIC;
           -- zona 1 (Pmod JA, fileira de cima)
           pir      : in STD_LOGIC;
           barreira : in STD_LOGIC;
           pres1    : in STD_LOGIC;
           laser    : out STD_LOGIC;
           -- zona 2 (Pmod JA, fileira de baixo)
           reed     : in STD_LOGIC;
           echo     : in STD_LOGIC;
           pres2    : in STD_LOGIC;
           trigger  : out STD_LOGIC;
           -- zona 3 (Pmod JB, fileira de cima)
           vibra    : in STD_LOGIC;
           forca    : in STD_LOGIC;
           pres3    : in STD_LOGIC;
           -- zona 4 (Pmod JB, fileira de baixo)
           som      : in STD_LOGIC;
           toque    : in STD_LOGIC;
           pres4    : in STD_LOGIC;
           -- ESP32 (Pmod JC)
           dados_tx   : out STD_LOGIC;
           evt_req    : out STD_LOGIC;
           cmd_ack    : out STD_LOGIC;
           cmd_res    : out STD_LOGIC;
           evt_ack    : in STD_LOGIC;
           arm_req    : in STD_LOGIC;
           disarm_req : in STD_LOGIC;
           hb         : in STD_LOGIC;
           -- Pmod JXADC
           modo_deg : out STD_LOGIC;
           reinicia_esp  : out STD_LOGIC;
           sirene   : out STD_LOGIC;
           estrobo  : out STD_LOGIC;
           nevoa    : out STD_LOGIC;
           cerca    : out STD_LOGIC);
end teste_pinos;

architecture Behavioral of teste_pinos is

signal cont : integer := 0;            -- conta ate 10 milhoes = 0,1 s (igual ao disparo da aula)
-- "esticadores": eco, vibracao e som sao pulsos curtos demais para ver no LED.
-- Cada pulso recarrega um contador, e o LED fica aceso por 0,1 s.
signal t_eco, t_vib, t_som : integer range 0 to 10000000 := 0;

begin

-- entradas que ficam em nivel: direto no LED
led(0)  <= pir;
led(1)  <= barreira;
led(2)  <= pres1;       -- aceso = conector da zona 1 SOLTO
led(3)  <= reed;        -- aceso = porta aberta
led(5)  <= pres2;
led(7)  <= forca;
led(8)  <= pres3;
led(10) <= toque;
led(11) <= pres4;
led(12) <= evt_ack;
led(13) <= arm_req;
led(14) <= disarm_req;
led(15) <= hb;

-- entradas em pulso: LED esticado
led(4) <= '1' when t_eco > 0 else '0';
led(6) <= '1' when t_vib > 0 else '0';
led(9) <= '1' when t_som > 0 else '0';

-- saidas: uma chave para cada uma
sirene   <= sw(0);
estrobo  <= sw(1);
cerca    <= sw(2);
nevoa    <= sw(3);
laser    <= sw(4);
dados_tx <= sw(5);
evt_req  <= sw(6);
cmd_ack  <= sw(7);
cmd_res  <= sw(8);
modo_deg <= sw(9);
reinicia_esp  <= sw(10);     -- cuidado: em 1 reinicia a ESP32

-- display: tudo aceso; qualquer botao apaga
seg <= "0000000";
dp  <= '0';
an  <= "1111" when (btnC or btnU or btnL or btnR or btnD) = '1' else "0000";

process(clk)
begin
if rising_edge(clk) then
    -- disparo do ultrassom: pulso de 10 us a cada 0,1 s (mesmos numeros da aula)
    cont <= cont + 1;
    if cont = 10000000 then
        cont <= 0;
    end if;
    if cont > 500 and cont < 1500 then
        trigger <= '1';
    else
        trigger <= '0';
    end if;

    -- esticadores
    if echo = '1' then
        t_eco <= 10000000;
    elsif t_eco > 0 then
        t_eco <= t_eco - 1;
    end if;

    if vibra = '1' then            -- vibracao: pulso para cima
        t_vib <= 10000000;
    elsif t_vib > 0 then
        t_vib <= t_vib - 1;
    end if;

    if som = '0' then              -- som: pulso para baixo
        t_som <= 10000000;
    elsif t_som > 0 then
        t_som <= t_som - 1;
    end if;
end if;
end process;

end Behavioral;
