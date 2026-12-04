-- tb_painel.vhd
-- Confere o que o painel manda para o display e para os LEDs em cada estado.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_painel is
end tb_painel;

architecture sim of tb_painel is

signal central : std_logic_vector(1 downto 0) := "00";
signal resta : std_logic_vector(6 downto 0) := "0000000";
signal zona : std_logic_vector(2 downto 0) := "000";
signal dist2, dist1, dist0 : std_logic_vector(3 downto 0) := "0000";
signal al, deg : std_logic_vector(4 downto 1) := "0000";
signal em_teste, esp_viva : std_logic := '0';
signal q3, q2, q1, q0 : std_logic_vector(3 downto 0);
signal led : std_logic_vector(15 downto 0);
signal dp, modo_deg : std_logic;

begin

dut : entity work.painel port map (
    central => central, resta => resta, zona => zona, dist2 => dist2, dist1 => dist1, dist0 => dist0,
    al1 => al(1), al2 => al(2), al3 => al(3), al4 => al(4), deg1 => deg(1), deg2 => deg(2), deg3 => deg(3), deg4 => deg(4),
    em_teste => em_teste, esp_viva => esp_viva, q3 => q3, q2 => q2, q1 => q1, q0 => q0, led => led, dp => dp, modo_deg => modo_deg);

process

    procedure confere(c : boolean; txt : string) is
    begin
        assert c report "ERRO em: " & txt severity failure;
        report "ok: " & txt;
    end procedure;

begin
    dist2 <= "0000"; dist1 <= "0010"; dist0 <= "0011";
    wait for 10 ns;
    confere(q3 = "1101" and q2 = "1111" and q1 = "0010" and q0 = "0011", "desarmada a 23 cm: d 23");
    dist2 <= "0001"; dist1 <= "0000"; dist0 <= "0101";
    wait for 10 ns;
    confere(q3 = "1101" and q2 = "0001" and q1 = "0000" and q0 = "0101", "desarmada a 105 cm: d105");

    central <= "01";
    wait for 10 ns;
    confere(q3 = "1010" and q2 = "1111" and q1 = "1111" and q0 = "1111" and led(8) = '1', "armada: A e LD8");

    central <= "10"; resta <= std_logic_vector(to_unsigned(120, 7));
    wait for 10 ns;
    confere(q3 = "1010" and q2 = "0001" and q1 = "0010" and q0 = "0000" and led(9) = '1', "atraso de 120 s: A120 e LD9");
    resta <= std_logic_vector(to_unsigned(47, 7));
    wait for 10 ns;
    confere(q3 = "1010" and q2 = "1111" and q1 = "0100" and q0 = "0111", "atraso de 47 s: A 47");
    resta <= std_logic_vector(to_unsigned(7, 7));
    wait for 10 ns;
    confere(q3 = "1010" and q2 = "1111" and q1 = "1111" and q0 = "0111", "atraso de 7 s: A  7");

    central <= "11"; zona <= "011"; al <= "0100"; deg <= "0100";
    wait for 10 ns;
    confere(q3 = "1011" and q2 = "1111" and q1 = "1111" and q0 = "0011" and led(10) = '1', "disparo pela zona 3: U  3 e LD10");
    confere(led(2) = '1' and led(6) = '1' and led(14) = '1' and modo_deg = '1' and led(3) = '0', "LEDs de alarme, DEG e modo degradado");

    em_teste <= '1'; esp_viva <= '1';
    wait for 10 ns;
    confere(dp = '0' and led(11) = '1' and led(15) = '1', "teste: ponto e LD11; ESP32 viva: LD15");

    report "FIM: tb_painel passou em todos os casos";
    wait;
end process;

end sim;
