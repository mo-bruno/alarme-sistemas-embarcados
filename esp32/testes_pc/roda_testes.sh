#!/bin/bash
# Compila o firmware com um Arduino de mentira (pasta imitacao) e roda os testes no PC.
# Precisa so de g++ e python3. Uso:  bash roda_testes.sh
cd "$(dirname "$0")"
mkdir -p sai
OP="-std=c++17 -Wall -Wextra -Wformat=2 -Wno-unused-function -Wno-unused-variable -Wno-format-nonliteral -I imitacao"
g++ $OP                                    -o sai/t_sem_rede teste_firmware.cpp || exit 1
g++ $OP -I imitacao/com_rede               -o sai/t_com_rede teste_firmware.cpp || exit 1
g++ $OP -DMODO_SIMULADO=1                  -o sai/t_simulado teste_firmware.cpp || exit 1
g++ $OP -I imitacao/com_rede -DESP_ARDUINO_VERSION_MAJOR=2 -o sai/t_nucleo2 teste_firmware.cpp || exit 1
falhas=0
roda() {
  echo "== $*"
  echo "" >> RESULTADO.txt; echo "== $*" >> RESULTADO.txt
  "$@" > sai/ultimo.txt 2>&1
  if grep -q "^FIM: .* passou" sai/ultimo.txt; then grep "^ok:\|^FIM:" sai/ultimo.txt; else cat sai/ultimo.txt; falhas=$((falhas+1)); fi
  grep "^== \|^ok:\|^FIM:\|^ERRO" sai/ultimo.txt >> RESULTADO.txt
}
rm -f sai/guardado.txt
echo "RESULTADO DOS TESTES DO FIRMWARE NO PC (g++ $(g++ -dumpversion), Arduino de mentira)" > RESULTADO.txt
echo "Cada linha ok e um caso conferido automaticamente. Gerado por roda_testes.sh." >> RESULTADO.txt
roda sai/t_sem_rede quadros quadros_do_vhdl.txt
roda sai/t_sem_rede vhdl quadros_do_vhdl.txt
roda sai/t_sem_rede ligacao
roda sai/t_com_rede rede
roda sai/t_com_rede vigia1
roda sai/t_com_rede vigia2
roda sai/t_nucleo2 vigia1
roda sai/t_simulado simulado
echo "== JSON publicado no cenario rede"
python3 - <<'PY' || falhas=$((falhas+1))
import json, collections
n = collections.Counter()
for linha in open("sai/publicados.txt"):
    topico, texto = linha.rstrip("\n").split("\t")
    d = json.loads(texto)                     # quebra aqui se algum JSON estiver malformado
    assert "value" not in d                   # o Adafruit IO trataria "value" de outro jeito
    assert len(texto) < 1000                  # folga para o limite de 1 kB por ponto
    n[topico.split("/")[-1]] += 1
print("ok: %d mensagens publicadas, todas JSON valido e com menos de 1 kB:" % sum(n.values()), dict(n))
PY
python3 - >> RESULTADO.txt <<'PY'
import json, collections
n = collections.Counter(l.split("\t")[0].split("/")[-1] for l in open("sai/publicados.txt"))
m = max(len(l.rstrip("\n").split("\t")[1]) for l in open("sai/publicados.txt"))
print("\n== JSON publicado no cenario rede")
print("ok: %d mensagens publicadas, todas JSON valido; a maior tem %d bytes (limite do Adafruit IO: 1024): %s" % (sum(n.values()), m, dict(n)))
PY
echo "falhas: $falhas | casos conferidos: $(grep -c "^ok:" RESULTADO.txt)"
exit $falhas
