-- tb_comandos.vhd
-- Testa os pedidos da ESP32 (arme e desarme com resposta) e a vigilancia do
-- heartbeat com o reset. Aqui 1 ms = 10 ciclos de clk.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_comandos is
end tb_comandos;

architecture sim of tb_comandos is

signal clk, ms : std_logic := '0';
signal arm_req, disarm_req, hb : std_logic := '0';
signal feito, aceito : std_logic := '0';
signal resposta : std_logic := '1';              -- o que a "central" deste teste responde
signal cmd_ack, cmd_res, arma_esp, desarma_esp, esp_viva, reinicia_esp : std_logic;
signal hb_ligado : boolean := false;
signal n_arma, n_desarma, n_reset : integer := 0;
signal rst_ant : std_logic := '0';
signal fim : boolean := false;

begin

clk <= not clk after 5 ns when not fim else '0';

process(clk)
variable n : integer := 0;
begin
if rising_edge(clk) then
    if n = 9 then n := 0; ms <= '1'; else n := n + 1; ms <= '0'; end if;
    -- faz o papel da central: responde um ciclo depois do pedido
    feito <= arma_esp or desarma_esp;
    if arma_esp = '1' or desarma_esp = '1' then
        aceito <= resposta;
    end if;
    if arma_esp = '1' then n_arma <= n_arma + 1; end if;
    if desarma_esp = '1' then n_desarma <= n_desarma + 1; end if;
    rst_ant <= reinicia_esp;
    if reinicia_esp = '1' and rst_ant = '0' then n_reset <= n_reset + 1; end if;
end if;
end process;

-- heartbeat da ESP32: onda quadrada de 1 s de periodo, enquanto estiver "viva"
process
begin
    while not fim loop
        wait for 50 us;                          -- 500 ms nesta simulacao
        if hb_ligado then hb <= not hb; end if;
    end loop;
    wait;
end process;

dut : entity work.comandos port map (
    clk => clk, ms => ms, arm_req => arm_req, disarm_req => disarm_req, hb => hb, feito => feito, aceito => aceito,
    cmd_ack => cmd_ack, cmd_res => cmd_res, arma_esp => arma_esp, desarma_esp => desarma_esp,
    esp_viva => esp_viva, reinicia_esp => reinicia_esp);

process

    procedure espera_ms(n : integer) is
    begin
        for i in 1 to n loop
            wait until rising_edge(clk) and ms = '1';
        end loop;
        wait until rising_edge(clk);
    end procedure;

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

begin
    espera_ms(50);
    confere(esp_viva = '0', "sem heartbeat ao ligar: ESP32 dada como parada");

    -- pedido sem heartbeat e ignorado
    arm_req <= '1';
    espera_ms(100);
    confere(n_arma = 0 and cmd_ack = '0', "pedido de arme sem heartbeat: ignorado");
    arm_req <= '0';
    espera_ms(50);

    hb_ligado <= true;
    espera_ms(1200);
    confere(esp_viva = '1', "heartbeat chegando: ESP32 viva");

    -- arme aceito
    arm_req <= '1';
    espera_ms(60);
    confere(n_arma = 1 and cmd_ack = '1' and cmd_res = '1', "pedido de arme: um pulso para a central, CMD_ACK = 1 e CMD_RES = 1");
    espera_ms(500);
    confere(n_arma = 1, "linha segurada em 1 nao repete o pedido");
    arm_req <= '0';
    espera_ms(60);
    confere(cmd_ack = '0', "ESP32 soltou a linha: CMD_ACK volta a 0");

    -- arme recusado pela central
    resposta <= '0';
    arm_req <= '1';
    espera_ms(60);
    confere(n_arma = 2 and cmd_ack = '1' and cmd_res = '0', "arme recusado pela central: CMD_ACK = 1 e CMD_RES = 0");
    arm_req <= '0';
    espera_ms(60);
    resposta <= '1';

    -- desarme
    disarm_req <= '1';
    espera_ms(60);
    confere(n_desarma = 1 and cmd_ack = '1' and cmd_res = '1', "pedido de desarme atendido");
    disarm_req <= '0';
    espera_ms(60);

    -- as duas linhas em 1 ao mesmo tempo: pedido invalido
    arm_req <= '1'; disarm_req <= '1';
    espera_ms(100);
    confere(n_arma = 2 and n_desarma = 1 and cmd_ack = '0', "as duas linhas em 1: ignorado");
    arm_req <= '0'; disarm_req <= '0';
    espera_ms(60);

    -- pulso curto (ruido) nao vira pedido
    arm_req <= '1'; espera_ms(5); arm_req <= '0';
    espera_ms(60);
    confere(n_arma = 2, "pulso de 5 ms na linha: filtrado");

    -- ESP32 trava: heartbeat para
    hb_ligado <= false;
    espera_ms(2500);
    confere(esp_viva = '1', "2,5 s sem heartbeat: ainda tolerado");
    espera_ms(1500);
    confere(esp_viva = '0' and n_reset = 0, "mais de 3 s sem heartbeat: ESP32 travada");
    espera_ms(10300);
    confere(n_reset = 1 and reinicia_esp = '0', "10 s travada: um pulso de reset");
    espera_ms(31000);
    confere(n_reset = 3, "sem voltar: no maximo 3 resets");
    espera_ms(21000);
    confere(n_reset = 3, "depois dos 3 resets, para de tentar");

    -- ESP32 volta
    hb_ligado <= true;
    espera_ms(1200);
    confere(esp_viva = '1' and reinicia_esp = '0', "heartbeat de volta: ESP32 viva de novo");

    report "FIM: tb_comandos passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
