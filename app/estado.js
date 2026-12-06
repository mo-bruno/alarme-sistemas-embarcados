// Tela Estado (#30): a central, as 4 zonas e a conexao, lidas de /api/estado a cada 2 s.
import { frase, pede, registraTela } from "./api.js";

const LIMITE_S = 50; // sem noticia da ESP32 por mais que isso, a central esta fora do ar (online_s do backend)
export const NOME_ESTADO = {
  isolada: "Isolada",
  monitora: "Monitora",
  vigia: "Vigia",
  confirma: "Confirma",
  alarme: "Alarme",
  alarme_deg: "Alarme degradado",
};
const EM_ALARME = ["confirma", "alarme", "alarme_deg"];
const MODO_TESTE = ["", "só A", "só B", "B antes", "no limite", "B depois", "sensor travado", "falha de conexão"];

const tela = document.getElementById("tela-estado");
const el = (id) => document.getElementById(id);

let leitura = null; // { dados, em }: a ultima resposta da API e a hora do pedido
let falhou = false; // a ultima leitura nao chegou: o painel nao alcanca o backend
let lendo = false;
let relogio = null;
let passos = 0;
let emDisparo = false; // a leitura anterior ja mostrava a faixa de disparo
let audio = null; // so nasce depois de um toque ou tecla: sem isso o navegador nao deixa tocar

// Troca o texto so quando muda: o leitor de tela nao repete tudo a cada 2 s.
function poe(alvo, texto) {
  if (alvo.textContent !== texto) {
    alvo.textContent = texto;
  }
}

// O navegador so toca som depois de um gesto do usuario (o login conta). Cada navegador aceita um
// gesto diferente (no celular, pointerup e click; no iPhone, so click), entao ouvimos todos.
function preparaSom() {
  audio ??= new AudioContext();
  audio.resume();
}
for (const gesto of ["pointerdown", "pointerup", "click", "keydown"]) {
  document.addEventListener(gesto, preparaSom);
}

// Dois bipes de 0,2 s a 880 Hz, e vibracao no celular que vibra (no iPhone o navegador nao vibra).
function avisaDisparo() {
  if (audio?.state === "running") {
    for (const atraso of [0, 0.3]) {
      const tom = audio.createOscillator();
      const volume = audio.createGain();
      tom.frequency.value = 880;
      volume.gain.value = 0.2;
      tom.connect(volume);
      volume.connect(audio.destination);
      tom.start(audio.currentTime + atraso);
      tom.stop(audio.currentTime + atraso + 0.2);
    }
  }
  navigator.vibrate?.([300, 100, 300]);
}

export function duracao(s) {
  s = Math.max(0, Math.round(s));
  if (s < 60) return `${s} s`;
  if (s < 3600) return `${Math.floor(s / 60)} min`;
  return `${Math.floor(s / 3600)} h ${Math.floor((s % 3600) / 60)} min`;
}

function zonaPorNumero(dados, n) {
  return dados.zonas.find((z) => z.zona === n);
}

function nomeDaZona(dados, n) {
  const z = zonaPorNumero(dados, n);
  return z ? `${n} (${z.nome})` : `${n}`;
}

function desenha() {
  if (!leitura) {
    return;
  }
  const { dados, em } = leitura;
  const passou = (Date.now() - em) / 1000;
  const c = dados.conexao;
  const idade = c.ultima_mensagem_s === null ? null : c.ultima_mensagem_s + passou;
  const noAr = idade !== null && c.online && idade <= LIMITE_S;
  const velho = idade !== null && !noAr;
  tela.classList.toggle("velha", velho);

  // faixas: vermelho so para disparo e central fora do ar
  el("faixa-fora").hidden = !velho;
  el("estado-aviso").hidden = velho && falhou; // a faixa ja diz que o backend caiu: um alerta so
  if (velho) {
    poe(el("faixa-fora"), (falhou
      ? "Sem notícia há mais de 50 s: o painel não alcança o backend."
      : "Central fora do ar: nenhuma notícia da ESP32 há mais de 50 s.") +
      " A Basys decide o alarme sozinha, sem depender da rede.");
  }
  const disparo = noAr && dados.central === "disparo";
  el("faixa-disparo").hidden = !disparo;
  if (disparo && !emDisparo) {
    avisaDisparo(); // so na virada para disparo, nao a cada leitura
  }
  emDisparo = disparo;
  if (disparo) {
    poe(el("faixa-disparo"), dados.primeira_zona
      ? `Disparo na central. Primeira zona: ${nomeDaZona(dados, dados.primeira_zona)}.`
      : "Disparo na central.");
  }
  el("faixa-teste").hidden = !dados.teste;

  // a frase da central
  const central = dados.central;
  const chip = el("estado-central");
  chip.hidden = !central;
  if (!central) {
    poe(el("estado-prefixo"), "Nenhuma notícia da central");
  } else {
    const calma = central === "desarmada" || central === "armada";
    poe(el("estado-prefixo"), calma ? "Central" : "Central em");
    poe(chip, central);
    chip.classList.toggle("chip-lima", calma);
    chip.classList.toggle("chip-rosa", !calma);
  }

  // o atraso: a ESP32 nao republica o estado enquanto ele conta, entao o que falta sai da idade do estado
  el("estado-atraso").hidden = central !== "atraso";
  if (central === "atraso") {
    const resta = Math.round((dados.resta_s ?? 0) - (dados.idade_estado_s ?? 0) - passou);
    el("estado-em-cerca").hidden = resta <= 0;
    el("estado-instantes").hidden = resta > 0;
    if (resta > 0) {
      poe(el("estado-resta"), `${resta} s`);
    }
    poe(el("estado-primeira"), dados.primeira_zona
      ? ` Primeira zona: ${nomeDaZona(dados, dados.primeira_zona)}.`
      : "");
  }
  el("estado-disparo").hidden = central !== "disparo";
  el("estado-degradado").hidden = !dados.modo_degradado;

  if (idade === null) {
    poe(el("estado-idade"), "Sem notícia da central");
  } else {
    poe(el("estado-idade"), `${noAr ? "Atualizado" : "Última notícia"} há ${duracao(idade)}`);
  }

  for (const linha of tela.querySelectorAll(".zona")) {
    const z = zonaPorNumero(dados, Number(linha.dataset.zona));
    const isolada = Boolean(z) && (!z.habilitada || z.estado === "isolada");
    poe(linha.querySelector(".zona-estado"), !z ? "—" : isolada ? "Isolada" : NOME_ESTADO[z.estado] ?? z.estado);
    linha.classList.toggle("em-alarme", Boolean(z) && !isolada && EM_ALARME.includes(z.estado));
    linha.classList.toggle("isolada", isolada);
    for (const sensor of linha.querySelectorAll(".sensor")) {
      const acusou = Boolean(z) && z[`sensor_${sensor.dataset.sensor}`];
      sensor.classList.toggle("acusou", acusou);
      poe(sensor, acusou ? `${sensor.dataset.nome} acusou` : sensor.dataset.nome);
    }
    linha.querySelector("[data-etiqueta=deg]").hidden = !(z && z.deg);
    linha.querySelector("[data-etiqueta=falha]").hidden = !(z && z.falha);
    const teste = linha.querySelector("[data-etiqueta=teste]");
    teste.hidden = !(z && z.modo_teste);
    if (z && z.modo_teste) {
      poe(teste, `Teste · ${MODO_TESTE[z.modo_teste] ?? z.modo_teste}`);
    }
  }

  poe(el("con-esp32"), idade === null ? "sem notícia" : falhou ? "sem dados do backend" : noAr ? "no ar" : "fora do ar");
  poe(el("con-wifi"), c.wifi_dbm === null ? "—" : `${c.wifi_dbm} dBm`.replace("-", "−"));
  poe(el("con-fpga"), c.fpga_respondendo === null ? "—" : c.fpga_respondendo ? "respondendo" : "sem resposta");
  el("con-fpga").classList.toggle("alerta", c.fpga_respondendo === false);
  poe(el("con-fila"), c.fila === null ? "—" : `${c.fila} ${c.fila === 1 ? "evento" : "eventos"}`);
  poe(el("con-mudanca"), dados.idade_estado_s === null ? "—" : `há ${duracao(dados.idade_estado_s + passou)}`);
  poe(el("con-backend"), dados.backend_mqtt ? "MQTT conectado" : "sem MQTT");
  el("con-backend").classList.toggle("alerta", !dados.backend_mqtt);

  // avisa as outras telas (comandos.js): qual e a central e se um comando chegaria agora
  document.dispatchEvent(new CustomEvent("g6:estado", { detail: { central, noAr } }));
}

// A idade conta da hora do pedido: numa rede lenta, a resposta atrasada nao parece mais nova do que e.
async function le() {
  if (lendo) {
    return;
  }
  lendo = true;
  const pedidoEm = Date.now();
  try {
    leitura = { dados: await pede("/api/estado"), em: pedidoEm };
    falhou = false;
    poe(el("estado-aviso"), "");
  } catch (erro) {
    if (erro.status === 401) {
      return; // o api.js ja voltou para o login
    }
    falhou = true;
    poe(el("estado-aviso"), leitura ? `${frase(erro.message)} Os dados abaixo são da última leitura.` : frase(erro.message));
  } finally {
    lendo = false;
  }
  desenha();
}

// Um comando terminou (comandos.js): le de novo na hora, para a frase nao ficar 2 s atrasada.
document.addEventListener("g6:comando", (evento) => {
  if (evento.detail.status !== "pendente" && relogio) {
    le();
  }
});

// Le a cada 2 s e redesenha a cada 1 s, para a idade e o atraso nao pularem de 2 em 2.
registraTela("estado", {
  abre() {
    passos = 0;
    le();
    relogio = setInterval(() => (++passos % 2 === 0 ? le() : desenha()), 1000);
  },
  fecha() {
    clearInterval(relogio);
    if (document.getElementById("painel").hidden) {
      emDisparo = false; // saiu do painel: quem entrar de novo e avisado outra vez
    }
  },
});
