-- tb_central.vhd
-- Testa a central (arme aceito e recusado, atraso, disparo, desarme) junto com
-- os atuadores (sirene, estrobo, cerca e nevoa).
-- Aqui 1 ms = 10 ciclos de clk e 1 s = 1000 ms, para a simulacao andar rapido.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_central is
end tb_central;

architecture sim of tb_central is

constant T_MS : time := 100 ns;     -- duracao de 1 ms nesta simulacao

signal clk, ms, um_seg : std_logic := '0';
signal arma, desarma, arma_esp, desarma_esp : std_logic := '0';
signal en, ev, diag, al : std_logic_vector(4 downto 1) := "0000";
signal atraso, resta : std_logic_vector(6 downto 0) := "0000000";
signal armada, disparo, feito, aceito : std_logic;
signal estado : std_logic_vector(1 downto 0);
signal zona : std_logic_vector(2 downto 0);
signal sirene, estrobo, cerca, nevoa : std_logic;
signal viu_feito : std_logic := '0';
signal fim : boolean := false;

begin

clk <= not clk after 5 ns when not fim else '0';

process(clk)
variable n, m : integer := 0;
begin
if rising_edge(clk) then
    ms <= '0'; um_seg <= '0';
    if n = 9 then
        n := 0; ms <= '1';
        if m = 999 then m := 0; um_seg <= '1'; else m := m + 1; end if;
    else
        n := n + 1;
    end if;
    if feito = '1' then viu_feito <= '1'; end if;
    if arma = '1' or desarma = '1' or arma_esp = '1' or desarma_esp = '1' then viu_feito <= '0'; end if;
end if;
end process;

central : entity work.mef_central port map (
    clk => clk, um_seg => um_seg, arma => arma, desarma => desarma, arma_esp => arma_esp, desarma_esp => desarma_esp,
    en1 => en(1), en2 => en(2), en3 => en(3), en4 => en(4), ev1 => ev(1), ev2 => ev(2), ev3 => ev(3), ev4 => ev(4),
    diag1 => diag(1), diag2 => diag(2), diag3 => diag(3), diag4 => diag(4), al1 => al(1), al2 => al(2), al3 => al(3), al4 => al(4),
    atraso => atraso, armada => armada, disparo => disparo, estado => estado, resta => resta, zona => zona,
    feito => feito, aceito => aceito);

atua : entity work.atuadores port map (
    clk => clk, ms => ms, disparo => disparo, sirene => sirene, estrobo => estrobo, cerca => cerca, nevoa => nevoa);

process

    procedure espera_ms(n : integer) is
    begin
        for i in 1 to n loop
            wait until rising_edge(clk) and ms = '1';
        end loop;
        wait until rising_edge(clk);
    end procedure;

    procedure pulso(signal s : out std_logic) is
    begin
        wait until rising_edge(clk);
        s <= '1';
        wait until rising_edge(clk);
        s <= '0';
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
    end procedure;

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

    variable t0, t1, t2 : time;

begin
    espera_ms(5);
    confere(estado = "00" and armada = '0' and sirene = '0' and estrobo = '0' and cerca = '0' and nevoa = '0',
            "liga DESARMADA, com todas as saidas em 0");

    -- arme recusado: nenhuma zona habilitada
    diag <= "1111";
    pulso(arma);
    confere(viu_feito = '1' and aceito = '0' and estado = "00", "arme recusado com todas as zonas isoladas");

    -- arme recusado: zona habilitada com evidencia (porta aberta)
    en <= "0011"; ev <= "0010";
    pulso(arma);
    confere(viu_feito = '1' and aceito = '0' and estado = "00", "arme recusado com evidencia numa zona habilitada");

    -- evidencia numa zona ISOLADA nao impede o arme; zona sem diagnostico impede
    en <= "0001"; diag <= "1110";
    pulso(arma);
    confere(aceito = '0' and estado = "00", "arme recusado com zona habilitada sem diagnostico");
    diag <= "1111";
    pulso(arma);
    confere(viu_feito = '1' and aceito = '1' and estado = "01" and armada = '1', "arme aceito: evidencia so em zona isolada nao conta");

    -- primeiro alarme: comeca o atraso de 3 s
    ev <= "0000"; en <= "1111";
    atraso <= std_logic_vector(to_unsigned(3, 7));
    al <= "0110";                              -- zonas 2 e 3 juntas: vale a de menor numero
    espera_ms(3);
    confere(estado = "10" and resta = "0000011" and zona = "010" and disparo = '0' and sirene = '0',
            "primeiro AL: ATRASO de 3 s, zona 2, saidas ainda em 0");
    espera_ms(2000);
    confere(estado = "10" and disparo = '0', "ainda em ATRASO depois de 2 s");
    espera_ms(1100);
    confere(estado = "11" and disparo = '1' and sirene = '1' and nevoa = '1', "fim do atraso: DISPARO com sirene e nevoa");

    -- estrobo: 30 Hz. Ele conta ciclos de clk, entao aqui NAO acelera: meio periodo de
    -- 1666667 ciclos de 10 ns = 16,67 ms de simulacao de verdade
    wait until rising_edge(estrobo); t0 := now;
    wait until falling_edge(estrobo); t1 := now;
    wait until rising_edge(estrobo); t2 := now;
    confere(t2 - t0 = 33333340 ns and t1 - t0 = 16666670 ns, "estrobo: 30 Hz (periodo de 33,33 ms, metade aceso)");

    -- cerca: um pulso de 150 ms por segundo
    wait until rising_edge(cerca); t0 := now;
    wait until falling_edge(cerca); t1 := now;
    wait until rising_edge(cerca); t2 := now;
    confere(t2 - t0 = 1000 * T_MS and t1 - t0 = 150 * T_MS, "cerca: um pulso de 150 ms por segundo");

    -- pedido de arme durante o disparo tem resposta (ja armada)
    pulso(arma_esp);
    confere(viu_feito = '1' and aceito = '1' and estado = "11", "arme pedido durante o disparo: respondido, sem mudar nada");

    -- desarme
    al <= "0000";
    pulso(desarma);
    espera_ms(2);
    confere(estado = "00" and armada = '0' and sirene = '0' and estrobo = '0' and cerca = '0' and nevoa = '0' and zona = "000",
            "desarme: DESARMADA, todas as saidas em 0");

    -- atraso zero: disparo imediato
    atraso <= "0000000";
    pulso(arma_esp);
    confere(estado = "01", "arme pela ESP32 aceito");
    al <= "1000";
    espera_ms(1);
    confere(estado = "11" and zona = "100" and sirene = '1', "atraso zero: DISPARO imediato, zona 4");
    al <= "0000";
    pulso(desarma_esp);
    confere(estado = "00", "desarme pela ESP32");

    -- duas zonas no mesmo ciclo (enunciado): a primeira registrada e a de menor numero
    pulso(arma);
    confere(estado = "01", "armada de novo, atraso zero");
    al <= "1010";                                   -- zonas 2 e 4 no mesmo ciclo
    espera_ms(1);
    confere(estado = "11" and zona = "010" and sirene = '1', "duas zonas no mesmo ciclo (2 e 4): DISPARO, primeira zona = 2");
    al <= "0000";
    pulso(desarma);
    confere(estado = "00" and zona = "000", "desarme depois das duas zonas");

    -- atraso acima de 120 fica em 120; desarme durante o atraso
    atraso <= "1111111";
    pulso(arma);
    al <= "0001";
    espera_ms(3);
    confere(estado = "10" and resta = std_logic_vector(to_unsigned(120, 7)), "atraso de 127 nas chaves: limitado a 120 s");
    pulso(desarma);
    confere(estado = "00" and sirene = '0', "desarme durante o atraso: nao dispara");
    al <= "0000";

    report "FIM: tb_central passou em todos os casos";
    fim <= true;
    wait;
end process;

end sim;
