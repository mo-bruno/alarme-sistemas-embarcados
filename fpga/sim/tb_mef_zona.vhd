-- tb_mef_zona.vhd
-- Testa a maquina de estados da zona contra as tabelas do enunciado (slides 11 a 15).
-- Aqui o "ms" vem a cada 10 ciclos de clk, so para a simulacao andar rapido.
-- Para ver o efeito de outro Tcorr, mude a constante TCORR abaixo e rode de novo.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_mef_zona is
end tb_mef_zona;

architecture sim of tb_mef_zona is

constant TCORR : integer := 100;    -- janela de confirmacao usada no teste, em ms

signal clk : std_logic := '0';
signal ms  : std_logic := '0';
signal en, armada, a, b, f, reconhece : std_logic := '0';
signal diag : std_logic := '1';
signal t : std_logic_vector(2 downto 0) := "000";
signal al, deg, ev : std_logic;
signal estado : std_logic_vector(2 downto 0);
signal tc  : std_logic_vector(15 downto 0);
signal fim : boolean := false;

begin

clk <= not clk after 5 ns when not fim else '0';
tc  <= std_logic_vector(to_unsigned(TCORR, 16));

process(clk)
variable n : integer := 0;
begin
if rising_edge(clk) then
    if n = 9 then n := 0; ms <= '1'; else n := n + 1; ms <= '0'; end if;
end if;
end process;

dut : entity work.mef_zona port map (
    clk => clk, ms => ms, en => en, armada => armada, diag => diag, a => a, b => b, f => f, t => t,
    tcorr => tc, reconhece => reconhece,
    al => al, deg => deg, ev => ev, estado => estado);

process

    procedure espera_ms(n : integer) is
    begin
        for i in 1 to n loop
            wait until rising_edge(clk) and ms = '1';
        end loop;
        wait until rising_edge(clk);
        wait until rising_edge(clk);
    end procedure;

    procedure confere(est : std_logic_vector(2 downto 0); v_al, v_deg : std_logic; txt : string) is
    begin
        assert estado = est and al = v_al and deg = v_deg
            report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

    procedure desarma_e_limpa is
    begin
        armada <= '0'; a <= '0'; b <= '0'; f <= '0';
        espera_ms(2);
        reconhece <= '1'; wait until rising_edge(clk); reconhece <= '0';
        espera_ms(2);
    end procedure;

    procedure arma_zona is
    begin
        armada <= '1';
        espera_ms(2);
    end procedure;

begin
    -- 1. zona isolada pela chave
    en <= '0';
    espera_ms(3);
    confere("000", '0', '1', "ISOLADA: AL = 0 e DEG = 1");

    -- 2. habilitada e desarmada
    en <= '1';
    espera_ms(3);
    confere("001", '0', '0', "MONITORA: AL = 0 e DEG = F = 0");

    -- 3. armada com os sensores em repouso
    arma_zona;
    confere("010", '0', '0', "VIGIA: AL = 0 e DEG = 0");

    -- 4. so o sensor A: AL na hora, DEG so depois do Tcorr
    a <= '1';
    espera_ms(3);
    confere("011", '1', '0', "so A: CONFIRMA, AL = 1 e DEG = 0 durante o Tcorr");
    espera_ms(TCORR - 10);
    confere("011", '1', '0', "so A: ainda em CONFIRMA antes do fim do Tcorr");
    espera_ms(15);
    confere("101", '1', '1', "so A: AL_DEG depois do Tcorr");

    -- 5. desarme solta o AL; o DEG fica guardado ate reconhecer
    armada <= '0'; a <= '0';
    espera_ms(3);
    confere("001", '0', '1', "desarme: AL = 0, DEG continua guardado");
    reconhece <= '1'; wait until rising_edge(clk); reconhece <= '0';
    espera_ms(2);
    confere("001", '0', '0', "reconhecimento com teste valido: DEG = 0");

    -- 6. so o sensor B
    arma_zona;
    b <= '1';
    espera_ms(3);
    confere("011", '1', '0', "so B: CONFIRMA");
    espera_ms(TCORR + 5);
    confere("101", '1', '1', "so B: AL_DEG depois do Tcorr");
    desarma_e_limpa;

    -- 7. A e depois B, dentro do prazo
    arma_zona;
    a <= '1';
    espera_ms(TCORR / 2);
    b <= '1';
    espera_ms(3);
    confere("100", '1', '0', "A e depois B no prazo: AL_NORMAL, DEG = 0");
    espera_ms(TCORR * 2);
    confere("100", '1', '0', "AL_NORMAL fica guardado, DEG = 0");
    desarma_e_limpa;

    -- 8. os dois ao mesmo tempo
    arma_zona;
    a <= '1'; b <= '1';
    espera_ms(3);
    confere("100", '1', '0', "A e B juntos: AL_NORMAL direto");
    desarma_e_limpa;

    -- 9. A some, B aparece: a contagem NAO reinicia (01 -> 00 -> 10)
    arma_zona;
    a <= '1';
    espera_ms(20);
    a <= '0';
    espera_ms(40);
    confere("011", '1', '0', "volta a 00: continua em CONFIRMA com AL guardado");
    b <= '1';
    espera_ms(30);
    confere("011", '1', '0', "10 depois de 01: ainda dentro do Tcorr contado desde o primeiro");
    espera_ms(20);
    confere("101", '1', '1', "sem 11 ate o Tcorr: AL_DEG (a contagem nao reiniciou)");
    desarma_e_limpa;

    -- 10. falha sem evidencia: so DEG
    arma_zona;
    f <= '1';
    espera_ms(3);
    confere("010", '0', '1', "F = 1 sem evidencia: AL = 0, DEG = 1");
    -- 11. falha com evidencia: AL_DEG sem esperar o Tcorr
    a <= '1';
    espera_ms(3);
    confere("101", '1', '1', "F = 1 com evidencia: AL_DEG sem espera");
    desarma_e_limpa;

    -- 12. falha depois de um alarme normal
    arma_zona;
    a <= '1'; b <= '1';
    espera_ms(3);
    f <= '1';
    espera_ms(3);
    confere("101", '1', '1', "F = 1 com AL guardado: AL_DEG");
    desarma_e_limpa;

    -- 13. reconhecer com a falha ainda presente nao limpa o DEG
    arma_zona;
    a <= '1';
    espera_ms(TCORR + 10);
    armada <= '0'; a <= '0'; f <= '1';
    espera_ms(3);
    reconhece <= '1'; wait until rising_edge(clk); reconhece <= '0';
    espera_ms(2);
    confere("001", '0', '1', "reconhecer com falha presente: DEG continua");
    f <= '0';
    desarma_e_limpa;

    -- 14. isolar a zona no meio de um alarme
    arma_zona;
    a <= '1'; b <= '1';
    espera_ms(3);
    en <= '0';
    espera_ms(3);
    confere("000", '0', '1', "chave em 0 durante o alarme: ISOLADA");
    -- 15. zona isolada so volta com a central desarmada
    en <= '1'; a <= '0'; b <= '0';
    espera_ms(3);
    confere("000", '0', '1', "EN = 1 com a central armada: continua ISOLADA");
    armada <= '0';
    espera_ms(3);
    confere("001", '0', '0', "EN = 1 e central desarmada: MONITORA");

    -- 16. sem diagnostico a zona nao entra em VIGIA
    diag <= '0';
    arma_zona;
    confere("001", '0', '0', "sem diagnostico: fica em MONITORA");
    diag <= '1';
    espera_ms(3);
    confere("010", '0', '0', "diagnostico concluido: VIGIA");

    -- 17. entrada de teste forca o sensor
    t <= "001";
    espera_ms(3);
    confere("011", '1', '0', "teste forca A: CONFIRMA");
    t <= "011";
    espera_ms(3);
    confere("100", '1', '0', "teste forca A e B: AL_NORMAL");
    t <= "000";

    report "FIM: tb_mef_zona passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
