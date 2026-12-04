-- comandos.vhd
-- Recebe os pedidos da ESP32 e vigia se ela esta viva.
--
-- COMANDOS: a ESP32 pede arme ou desarme segurando arm_req ou disarm_req em 1.
--   O pedido so vale com o heartbeat vivo e com UMA das duas linhas em 1.
--   O bloco passa o pedido para a central (um pulso) e responde a ESP32:
--   cmd_ack = 1 e cmd_res = 1 (aceito) ou 0 (recusado), ate ela soltar a linha.
--   A ESP32 nunca aciona nada: quem decide e a central.
--
-- HEARTBEAT: hb e uma onda quadrada que a ESP32 gera enquanto esta rodando.
--   Sem borda por 3 s, ela e dada como travada (esp_viva = 0).
--   Depois de 10 s assim, o FPGA aperta o reset dela (reinicia_esp = 1 por 200 ms),
--   no maximo 3 vezes. O reinicia_esp acende o LED de um PC817 que puxa o EN
--   da ESP32 para o GND.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity comandos is
    Port ( clk         : in STD_LOGIC;
           ms          : in STD_LOGIC;
           arm_req     : in STD_LOGIC;     -- da ESP32
           disarm_req  : in STD_LOGIC;     -- da ESP32
           hb          : in STD_LOGIC;     -- da ESP32
           feito       : in STD_LOGIC;     -- da central: pedido processado
           aceito      : in STD_LOGIC;     -- da central: resultado
           cmd_ack     : out STD_LOGIC;    -- para a ESP32
           cmd_res     : out STD_LOGIC;    -- para a ESP32
           arma_esp    : out STD_LOGIC;    -- para a central (pulso)
           desarma_esp : out STD_LOGIC;    -- para a central (pulso)
           esp_viva    : out STD_LOGIC;
           reinicia_esp     : out STD_LOGIC);
end comandos;

architecture Behavioral of comandos is

signal ar, dr : std_logic;                          -- pedidos ja filtrados
signal espera : std_logic := '0';                   -- pedido passado, esperando a central
signal ack    : std_logic := '0';
signal res    : std_logic := '0';

signal hb1, hb2, hb3 : std_logic := '0';
signal viva   : std_logic := '0';
signal sem_hb : integer range 0 to 3000 := 0;       -- ms sem borda no heartbeat
signal cont   : integer range 0 to 10199 := 0;      -- ms com a ESP32 travada
signal vezes  : integer range 0 to 3 := 0;          -- resets ja tentados
signal rst    : std_logic := '0';

begin

fa : entity work.filtro port map (clk => clk, ms => ms, d => arm_req,    inverte => '0', q => ar);
fd : entity work.filtro port map (clk => clk, ms => ms, d => disarm_req, inverte => '0', q => dr);

-- comandos ------------------------------------------------------------------
process(clk)
begin
if rising_edge(clk) then
    arma_esp    <= '0';
    desarma_esp <= '0';

    if ack = '1' then
        if ar = '0' and dr = '0' then
            ack <= '0';                   -- a ESP32 soltou a linha: fim do pedido
        end if;
    elsif espera = '1' then
        if feito = '1' then
            res    <= aceito;             -- a central respondeu
            ack    <= '1';
            espera <= '0';
        end if;
    elsif viva = '1' then
        if ar = '1' and dr = '0' then
            arma_esp <= '1';
            espera   <= '1';
        elsif dr = '1' and ar = '0' then
            desarma_esp <= '1';
            espera      <= '1';
        end if;
    end if;
end if;
end process;

-- heartbeat e reset ---------------------------------------------------------
process(clk)
begin
if rising_edge(clk) then
    hb1 <= hb;
    hb2 <= hb1;
    hb3 <= hb2;

    if hb2 /= hb3 then                    -- borda: a ESP32 esta rodando
        sem_hb <= 0;
        viva   <= '1';
        vezes  <= 0;
        cont   <= 0;
        rst    <= '0';
    elsif ms = '1' then
        if sem_hb >= 3000 then
            viva <= '0';                  -- 3 s sem borda: travada
        else
            sem_hb <= sem_hb + 1;
        end if;

        if viva = '0' then
            if cont >= 10199 then
                cont <= 0;
                rst  <= '0';              -- solta o reset depois de 200 ms
            else
                cont <= cont + 1;
                if cont = 9999 and vezes < 3 then
                    rst   <= '1';         -- 10 s travada: aperta o reset
                    vezes <= vezes + 1;
                end if;
            end if;
        end if;
    end if;
end if;
end process;

cmd_ack  <= ack;
cmd_res  <= res;
esp_viva <= viva;
reinicia_esp  <= rst;

end Behavioral;
