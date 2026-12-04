-- mef_zona.vhd
-- Maquina de estados de UMA zona, com os seis estados do enunciado (slides 12 a 14).
-- O mesmo bloco e usado quatro vezes, um para cada zona.
-- O estado atual fica em "ea", como no defasador da aula.
--
--   "000" ISOLADA   : chave da zona em 0.                    AL = 0, DEG = 1
--   "001" MONITORA  : central desarmada.                     AL = 0, DEG = F
--   "010" VIGIA     : armada, sensores em repouso.           AL = 0, DEG = F
--   "011" CONFIRMA  : um sensor acusou; conta ate o Tcorr.   AL = 1, DEG = 0
--   "100" AL_NORMAL : os dois sensores acusaram no prazo.    AL = 1, DEG = 0
--   "101" AL_DEG    : so um acusou ate o Tcorr, ou ha falha. AL = 1, DEG = 1
--
-- Regras do enunciado:
--   - AL sobe na primeira evidencia e fica guardado ate o desarme.
--   - Trocar de sensor (01 -> 10) ou voltar a 00 NAO reinicia a contagem.
--   - No limite (cont = Tcorr), os dois sensores juntos tem prioridade: alarme normal.
--   - Falha (F = 1) com evidencia leva direto a AL_DEG, sem esperar o Tcorr.
--   - O DEG de um alarme degradado fica guardado ate o reconhecimento (BTNC)
--     com teste valido: central desarmada, sem falha e sensores em repouso.

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity mef_zona is
    Port ( clk       : in STD_LOGIC;
           ms        : in STD_LOGIC;                       -- pulso de 1 ms
           en        : in STD_LOGIC;                       -- chave da zona: '0' = isolada
           armada    : in STD_LOGIC;                       -- central armada
           diag      : in STD_LOGIC;                       -- diagnostico da zona concluido
           a         : in STD_LOGIC;                       -- sensor A, ja limpo
           b         : in STD_LOGIC;                       -- sensor B, ja limpo
           f         : in STD_LOGIC;                       -- falha da zona
           t         : in STD_LOGIC_VECTOR (2 downto 0);   -- teste: t(0) forca A, t(1) forca B, t(2) forca F
           tcorr     : in STD_LOGIC_VECTOR (15 downto 0);  -- janela de confirmacao, em ms
           reconhece : in STD_LOGIC;                       -- pulso do BTNC
           al        : out STD_LOGIC;                      -- alarme da zona
           deg       : out STD_LOGIC;                      -- zona degradada
           ev        : out STD_LOGIC;                      -- ha evidencia agora (A ou B)
           estado    : out STD_LOGIC_VECTOR (2 downto 0));
end mef_zona;

architecture Behavioral of mef_zona is

signal ea      : std_logic_vector(2 downto 0) := "000";
signal cont    : integer range 0 to 65535 := 0;    -- tempo em CONFIRMA, em ms
signal deg_ret : std_logic := '0';                 -- DEG guardado depois de um AL_DEG
signal ra, rb, rf : std_logic;                     -- sensores reais OU teste
signal limite  : integer range 0 to 65535;

begin

ra <= a or t(0);
rb <= b or t(1);
rf <= f or t(2);
limite <= to_integer(unsigned(tcorr));

process(clk)
begin
if rising_edge(clk) then

    -- reconhecimento do DEG guardado: so com teste valido
    if reconhece = '1' and armada = '0' and rf = '0' and ra = '0' and rb = '0' then
        deg_ret <= '0';
    end if;

    if en = '0' then
        ea   <= "000";                    -- qualquer estado: zona isolada pela chave
        cont <= 0;

    elsif ea = "000" then                 -- ISOLADA
        if armada = '0' then
            ea <= "001";
        end if;

    elsif ea = "001" then                 -- MONITORA
        if armada = '1' and diag = '1' and ra = '0' and rb = '0' then
            ea <= "010";
        end if;

    elsif armada = '0' then               -- desarme: solta o AL e volta a monitorar
        ea   <= "001";
        cont <= 0;

    elsif ea = "010" then                 -- VIGIA
        if rf = '1' and (ra = '1' or rb = '1') then
            ea      <= "101";             -- falha com evidencia: AL_DEG sem espera
            deg_ret <= '1';
        elsif ra = '1' and rb = '1' then
            ea <= "100";                  -- os dois juntos: AL_NORMAL
        elsif ra = '1' or rb = '1' then
            ea   <= "011";                -- o primeiro acusou: CONFIRMA, comeca a contar
            cont <= 0;
        end if;

    elsif ea = "011" then                 -- CONFIRMA
        if rf = '1' then
            ea      <= "101";             -- falha com o AL ja guardado
            deg_ret <= '1';
        elsif ra = '1' and rb = '1' and cont <= limite then
            ea <= "100";                  -- o segundo confirmou no prazo (limite incluso)
        elsif cont >= limite then
            ea      <= "101";             -- prazo vencido: AL_DEG
            deg_ret <= '1';
        elsif ms = '1' then
            cont <= cont + 1;             -- 01, 10 ou 00: a contagem continua
        end if;

    elsif ea = "100" then                 -- AL_NORMAL
        if rf = '1' then
            ea      <= "101";
            deg_ret <= '1';
        end if;

    end if;                               -- "101" AL_DEG: fica ate o desarme

end if;
end process;

al <= '1' when ea = "011" or ea = "100" or ea = "101" else '0';

deg <= '1' when ea = "000" or ea = "101" or deg_ret = '1'
                or (rf = '1' and (ea = "001" or ea = "010"))
       else '0';

ev     <= ra or rb;
estado <= ea;

end Behavioral;
