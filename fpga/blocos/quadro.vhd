-- quadro.vhd
-- Envia o estado do alarme para a ESP32 por uma linha serial (dados_tx):
-- 13 bytes, 115200 bps, 8 bits, sem paridade, 1 stop.
-- O quadro sai a cada mudanca de estado e, de qualquer jeito, uma vez por segundo.
-- Assim a ESP32 nunca perde nada: se ela reiniciar, o proximo quadro traz tudo.
--
--   byte 0    cabecalho A5
--   byte 1    numero de sequencia (soma 1 a cada quadro)
--   byte 2    central: bits 1-0 estado, bit 2 modo degradado, bit 3 teste,
--             bits 6-4 primeira zona a disparar
--   byte 3    zona 1: bits 2-0 estado, bit 3 DEG, bit 4 falha, bit 5 habilitada,
--             bit 6 sensor A ja acusou, bit 7 sensor B ja acusou (desde o arme)
--   byte 4    zona 1: bit 0 = esta zona esta em teste, bits 3-1 = modo de teste
--   bytes 5-6, 7-8 e 9-10: zonas 2, 3 e 4, no mesmo formato
--   byte 11   segundos que faltam do atraso
--   byte 12   XOR dos bytes 0 a 11 (conferencia)
--
-- EVT_REQ / EVT_ACK: evt_req sobe quando o estado muda e so desce quando a
-- ESP32 da um pulso em evt_ack, dizendo que recebeu um quadro valido.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity quadro is
    Port ( clk      : in STD_LOGIC;
           um_seg   : in STD_LOGIC;                       -- pulso de 1 s
           central  : in STD_LOGIC_VECTOR (1 downto 0);
           resta    : in STD_LOGIC_VECTOR (6 downto 0);
           zona     : in STD_LOGIC_VECTOR (2 downto 0);
           est1, est2, est3, est4 : in STD_LOGIC_VECTOR (2 downto 0);
           deg1, deg2, deg3, deg4 : in STD_LOGIC;
           f1, f2, f3, f4         : in STD_LOGIC;
           en1, en2, en3, en4     : in STD_LOGIC;
           a1, a2, a3, a4         : in STD_LOGIC;
           b1, b2, b3, b4         : in STD_LOGIC;
           em_teste : in STD_LOGIC;
           tz       : in STD_LOGIC_VECTOR (1 downto 0);
           tm       : in STD_LOGIC_VECTOR (2 downto 0);
           evt_ack  : in STD_LOGIC;                       -- da ESP32
           dados_tx : out STD_LOGIC;                      -- para a ESP32
           evt_req  : out STD_LOGIC);                     -- para a ESP32
end quadro;

architecture Behavioral of quadro is

constant ciclos_bit : integer := 868;    -- 100 MHz / 115200 bps

type bytes is array (0 to 12) of std_logic_vector(7 downto 0);
signal q : bytes := (others => (others => '0'));          -- quadro que esta saindo

signal bc                 : std_logic_vector(7 downto 0);  -- byte da central
signal z1, z2, z3, z4     : std_logic_vector(7 downto 0);  -- primeiro byte de cada zona
signal y1, y2, y3, y4     : std_logic_vector(7 downto 0);  -- segundo byte de cada zona
signal br                 : std_logic_vector(7 downto 0);  -- byte do atraso
signal agora, enviado     : std_logic_vector(71 downto 0) := (others => '0');
signal va, vb             : std_logic_vector(4 downto 1) := "0000";  -- sensor ja acusou

signal seq      : unsigned(7 downto 0) := (others => '0');
signal pede     : std_logic := '0';      -- quadro de 1 s pendente
signal enviando : std_logic := '0';
signal carrega  : std_logic := '0';
signal desl     : std_logic_vector(9 downto 0) := (others => '1');
signal cont     : integer range 0 to 1023 := 0;
signal nbit     : integer range 0 to 9 := 0;
signal nbyte    : integer range 0 to 12 := 0;
signal tx       : std_logic := '1';
signal evt      : std_logic := '0';
signal ack1, ack2, ack3 : std_logic := '0';
signal teste_z  : std_logic_vector(7 downto 0);

begin

-- montagem dos bytes --------------------------------------------------------
bc <= '0' & zona & em_teste & (deg1 or deg2 or deg3 or deg4) & central;
z1 <= vb(1) & va(1) & en1 & f1 & deg1 & est1;
z2 <= vb(2) & va(2) & en2 & f2 & deg2 & est2;
z3 <= vb(3) & va(3) & en3 & f3 & deg3 & est3;
z4 <= vb(4) & va(4) & en4 & f4 & deg4 & est4;
teste_z <= "0000" & tm & '1';
y1 <= teste_z when em_teste = '1' and tz = "00" else "00000000";
y2 <= teste_z when em_teste = '1' and tz = "01" else "00000000";
y3 <= teste_z when em_teste = '1' and tz = "10" else "00000000";
y4 <= teste_z when em_teste = '1' and tz = "11" else "00000000";
br <= '0' & resta;

agora <= bc & z1 & y1 & z2 & y2 & z3 & y3 & z4 & y4;    -- o que conta como mudanca

-- guarda qual sensor ja acusou em cada zona, desde o arme -------------------
process(clk)
begin
if rising_edge(clk) then
    if est1 = "000" or est1 = "001" then va(1) <= '0'; vb(1) <= '0';
    else
        if a1 = '1' then va(1) <= '1'; end if;
        if b1 = '1' then vb(1) <= '1'; end if;
    end if;
    if est2 = "000" or est2 = "001" then va(2) <= '0'; vb(2) <= '0';
    else
        if a2 = '1' then va(2) <= '1'; end if;
        if b2 = '1' then vb(2) <= '1'; end if;
    end if;
    if est3 = "000" or est3 = "001" then va(3) <= '0'; vb(3) <= '0';
    else
        if a3 = '1' then va(3) <= '1'; end if;
        if b3 = '1' then vb(3) <= '1'; end if;
    end if;
    if est4 = "000" or est4 = "001" then va(4) <= '0'; vb(4) <= '0';
    else
        if a4 = '1' then va(4) <= '1'; end if;
        if b4 = '1' then vb(4) <= '1'; end if;
    end if;
end if;
end process;

-- envio do quadro -----------------------------------------------------------
process(clk)
begin
if rising_edge(clk) then
    if um_seg = '1' then
        pede <= '1';
    end if;

    -- pulso da ESP32 confirmando o quadro
    ack1 <= evt_ack;
    ack2 <= ack1;
    ack3 <= ack2;
    if ack2 = '1' and ack3 = '0' then
        evt <= '0';
    end if;

    if enviando = '0' then
        tx <= '1';                                 -- linha em repouso
        if agora /= enviado or pede = '1' then
            q(0)  <= "10100101";                   -- A5
            q(1)  <= std_logic_vector(seq);
            q(2)  <= bc;
            q(3)  <= z1;
            q(4)  <= y1;
            q(5)  <= z2;
            q(6)  <= y2;
            q(7)  <= z3;
            q(8)  <= y3;
            q(9)  <= z4;
            q(10) <= y4;
            q(11) <= br;
            q(12) <= "10100101" xor std_logic_vector(seq) xor bc xor z1 xor y1
                     xor z2 xor y2 xor z3 xor y3 xor z4 xor y4 xor br;
            seq <= seq + 1;
            if agora /= enviado then
                evt <= '1';                        -- mudou: pede a confirmacao
            end if;
            enviado  <= agora;
            pede     <= '0';
            enviando <= '1';
            carrega  <= '1';
            nbyte    <= 0;
        end if;

    elsif carrega = '1' then
        desl    <= '1' & q(nbyte) & '0';           -- stop, 8 bits de dado, start
        carrega <= '0';
        cont    <= 0;
        nbit    <= 0;

    else
        tx <= desl(0);                             -- sai primeiro o bit de start
        if cont >= ciclos_bit - 1 then             -- terminou o tempo de um bit
            cont <= 0;
            desl <= '1' & desl(9 downto 1);
            if nbit = 9 then
                if nbyte = 12 then
                    enviando <= '0';               -- acabou o quadro
                else
                    nbyte   <= nbyte + 1;
                    carrega <= '1';
                end if;
            else
                nbit <= nbit + 1;
            end if;
        else
            cont <= cont + 1;
        end if;
    end if;
end if;
end process;

dados_tx <= tx;
evt_req  <= evt;

end Behavioral;
