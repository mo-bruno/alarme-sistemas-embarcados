// Tela Histórico (#32): os eventos da central, lidos de /api/eventos, com filtro de periodo, zona, tipo e teste.
import { NOME_ESTADO } from "./estado.js";
import { frase, pede, registraTela } from "./api.js";

const LIMITE = 100; // eventos por consulta
const ZONAS = {
  1: { nome: "hall", sensores: ["PIR", "laser"] },
  2: { nome: "sala", sensores: ["reed", "ultrassom"] },
  3: { nome: "quarto", sensores: ["vibração", "força"] },
  4: { nome: "escritório", sensores: ["som", "toque"] },
};
const TIPO = {
  sincronizou: "Sincronizou com a Basys",
  armou: "Armou",
  desarmou: "Desarmou",
  atraso: "Atraso começou",
  disparo: "Disparo",
  zona_alarme: "Alarme na zona",
  zona_confirmou: "Confirmou (dois sensores)",
  zona_degradou: "Degradou (um sensor)",
  zona_falha: "Falha na zona",
  zona_recuperou: "Zona recuperou",
  zona_isolada: "Zona isolada",
  zona_habilitada: "Zona habilitada",
  deg_reconhecido: "DEG reconhecido",
  teste_ligado: "Teste ligado",
  teste_desligado: "Teste desligado",
  fpga_mudo: "FPGA parou de responder",
  fpga_voltou: "FPGA voltou",
};
const ESTADO = { ...NOME_ESTADO, desarmada: "Desarmada", armada: "Armada", atraso: "Atraso", disparo: "Disparo" };
const MOTIVO = {
  "-": "—",
  a_e_b: "os dois sensores",
  chave: "chave da zona",
  chaves: "chaves da placa",
  falha_na_zona: "falha na zona",
  falha_sumiu: "a falha sumiu",
  sem_confirmacao: "o segundo sensor não confirmou",
  botao: "botão BTNC",
  comando_remoto: "pelo painel",
  painel_local: "pelos botões da placa",
  primeira_zona: "primeira zona",
  primeiro_quadro: "primeiro quadro da Basys",
  quadro_valido: "quadro válido",
  sem_quadro: "sem quadro da Basys",
  teste: "teste",
  teste_so_a: "teste: só A",
  teste_so_b: "teste: só B",
  teste_b_antes: "teste: B antes",
  teste_no_limite: "teste: no limite",
  teste_b_depois: "teste: B depois",
  teste_sensor_travado: "teste: sensor travado",
  teste_falha_conexao: "teste: falha de conexão",
};

const el = (id) => document.getElementById(id);
const botoes = document.querySelectorAll("#tela-historico .botao-filtro");
const selZona = el("hist-zona");
const selTipo = el("hist-tipo");
const caixaTeste = el("hist-teste");

let dias = 7;
let relogio = null;
let leituras = 0; // a lista e lida a cada 10 s e a cada filtro: so a resposta mais nova vale
let desenhada = ""; // os event_id da lista na tela: sem mudanca, nao refaz as linhas

// Troca o texto so quando muda: o leitor de tela nao repete tudo a cada 10 s.
function poe(alvo, texto) {
  if (alvo.textContent !== texto) {
    alvo.textContent = texto;
  }
}

export function nomeDaZona(n) {
  return n === 0 ? "Central" : ZONAS[n] ? `${n} · ${ZONAS[n].nome}` : String(n);
}

// sensor_a e sensor_b valem o sensor A ou B daquela zona (PIR, reed, vibração, som...)
function motivo(e) {
  const sensor = e.motivo === "sensor_a" ? 0 : e.motivo === "sensor_b" ? 1 : -1;
  if (sensor >= 0 && ZONAS[e.zona]) {
    return `sensor ${ZONAS[e.zona].sensores[sensor]}`;
  }
  return MOTIVO[e.motivo] ?? e.motivo;
}

function linha(e) {
  const tr = el("modelo-evento").content.firstElementChild.cloneNode(true);
  const em = (classe) => tr.querySelector(classe);
  // hora_txt vem pronta da API ("06/12/2026 14:41:40"); sem o ano, a coluna cabe no celular
  em(".hist-hora").textContent = e.hora_txt.replace(/\/\d{4}/, "");
  em(".hist-zona").textContent = nomeDaZona(e.zona);
  em(".hist-evento").textContent = TIPO[e.tipo] ?? e.tipo;
  em(".hist-estado").textContent = ESTADO[e.estado] ?? e.estado;
  em(".hist-motivo").textContent = motivo(e);
  em("[data-etiqueta=deg]").hidden = !e.deg;
  em("[data-etiqueta=teste]").hidden = !e.teste;
  return tr;
}

function caminho() {
  const filtros = new URLSearchParams({ dias, limite: LIMITE, incluir_teste: caixaTeste.checked ? 1 : 0 });
  if (selZona.value) filtros.set("zona", selZona.value);
  if (selTipo.value) filtros.set("tipo", selTipo.value);
  return `/api/eventos?${filtros}`;
}

function desenha(eventos) {
  const assinatura = JSON.stringify(eventos.map((e) => e.event_id));
  if (assinatura !== desenhada) {
    desenhada = assinatura;
    el("hist-corpo").replaceChildren(...eventos.map(linha));
  }
  el("hist-lista").hidden = !eventos.length;
  const periodo = dias === 1 ? "no último dia" : `nos últimos ${dias} dias`;
  poe(el("hist-resumo"), !eventos.length ? ""
    : eventos.length === LIMITE ? `Os ${LIMITE} eventos mais recentes ${periodo}.`
    : `${eventos.length} ${eventos.length === 1 ? "evento" : "eventos"} ${periodo}.`);
  poe(el("hist-vazio"), eventos.length ? "" : "Nenhum evento nesse período. Mude o período ou tire um filtro.");
}

async function le() {
  const minha = ++leituras;
  try {
    const eventos = await pede(caminho());
    if (minha !== leituras) {
      return; // chegou atrasada: ja ha um pedido mais novo
    }
    poe(el("hist-aviso"), "");
    desenha(eventos);
  } catch (erro) {
    if (erro.status === 401 || minha !== leituras) {
      return;
    }
    // com linhas na tela, elas ficam e o aviso diz que sao da ultima leitura
    const tem = !el("hist-lista").hidden;
    poe(el("hist-aviso"), tem ? `${frase(erro.message)} Os eventos abaixo são da última leitura.` : frase(erro.message));
    if (!tem) {
      poe(el("hist-vazio"), "");
    }
  }
}

// Mudou um filtro: esvazia a lista e le de novo, para nao mostrar o resultado do filtro antigo.
function recarrega() {
  desenhada = "";
  el("hist-corpo").replaceChildren();
  el("hist-lista").hidden = true;
  poe(el("hist-resumo"), "");
  poe(el("hist-aviso"), "");
  poe(el("hist-vazio"), "Lendo os eventos…");
  le();
}

for (const botao of botoes) {
  botao.addEventListener("click", () => {
    dias = Number(botao.dataset.dias);
    for (const b of botoes) {
      b.setAttribute("aria-pressed", String(b === botao));
    }
    recarrega();
  });
}
for (const campo of [selZona, selTipo, caixaTeste]) {
  campo.addEventListener("change", recarrega);
}

selZona.add(new Option("Central", "0"));
for (const n of Object.keys(ZONAS)) {
  selZona.add(new Option(nomeDaZona(Number(n)), n));
}
for (const [valor, nome] of Object.entries(TIPO)) {
  selTipo.add(new Option(nome, valor));
}

registraTela("historico", {
  abre() {
    le();
    relogio = setInterval(le, 10000);
  },
  fecha() {
    clearInterval(relogio);
  },
});
