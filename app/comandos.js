// Armar e desarmar (#31). O backend cria o cmd_id e a validade e publica; a central aceita ou recusa.
// Ate a resposta o comando fica "pendente", e o painel consulta GET /api/comandos/{cmd_id} a cada 1 s.
import { frase, pede, registraTela } from "./api.js";

export const SITUACAO = {
  pendente: "Pendente",
  aceito: "Aceito",
  recusado: "Recusado",
  vencido: "Vencido",
  ocupado: "Ocupado",
  invalido: "Inválido",
  sem_relogio: "Sem relógio",
  sem_resposta: "Sem resposta",
  sem_confirmacao: "Sem confirmação",
  erro_envio: "Não saiu",
};
export const EXPLICA = {
  pendente: () => "Esperando a central responder.",
  aceito: (cmd) => (cmd.acao === "armar" ? "A central armou." : "A central desarmou."),
  recusado: (cmd) => (cmd.acao === "armar"
    ? "A central não armou: alguma zona habilitada está acusando (uma porta aberta, por exemplo), " +
      "ainda não terminou o diagnóstico, ou todas estão isoladas."
    : "A central recusou o pedido."),
  // o backend faz expira = segundos inteiros de agora + validade; criado_em guarda a fracao
  vencido: (cmd) => `O pedido chegou à ESP32 depois da validade de ${cmd.expira - Math.floor(cmd.criado_em)} s ` +
    "e não foi executado.",
  ocupado: () => "A central estava atendendo outro pedido. Tente de novo.",
  invalido: () => "A ESP32 não aceitou o pedido.",
  sem_relogio: () => "A ESP32 ainda não acertou o relógio e não confere a validade. Tente de novo em alguns segundos.",
  sem_resposta: () => "A Basys não respondeu à ESP32. Confira o estado da central.",
  sem_confirmacao: () => "A central não respondeu dentro do prazo. Confira o estado antes de tentar de novo.",
  erro_envio: () => "O backend não conseguiu publicar o pedido no Adafruit IO.",
};
export const PROBLEMA = ["recusado", "vencido", "ocupado", "invalido", "sem_relogio", "sem_resposta", "sem_confirmacao",
  "erro_envio"];
const JANELA_MS = 35000; // validade do comando (30 s) + folga do backend (5 s)
const LISTA = 10; // os ultimos comandos (#66), relidos a cada 5 s e quando um comando muda
const HORA = new Intl.DateTimeFormat("pt-BR", { timeZone: "America/Sao_Paulo", hour: "2-digit", minute: "2-digit",
  second: "2-digit" });
const DIA = new Intl.DateTimeFormat("pt-BR", { timeZone: "America/Sao_Paulo", day: "2-digit", month: "2-digit" });

const el = (id) => document.getElementById(id);
const botao = el("cmd-acao");
const formSenha = el("cmd-senha");
const campoSenha = el("cmd-senha-campo");
const confirmar = formSenha.querySelector("button[type=submit]");

let central = null; // o que a tela Estado leu por ultimo
let noAr = false;
let atual = null; // o ultimo comando, como a API devolveu
let enviando = false;
let relogio = null;
let relogioLista = null;
const pedidos = { armar: null, desarmar: null }; // { id, em }: o pedido_id vale ate o comando terminar

// Troca o texto so quando muda: o leitor de tela nao repete a situacao a cada consulta.
function poe(alvo, texto) {
  if (alvo.textContent !== texto) {
    alvo.textContent = texto;
  }
}

// Depois de uma falha de rede, o proximo toque reenvia o mesmo pedido_id, e o backend devolve o mesmo
// comando. Passada a janela do comando, um toque e um pedido novo.
function pedidoDe(acao) {
  const p = pedidos[acao];
  if (!p || Date.now() - p.em > JANELA_MS) {
    const bytes = crypto.getRandomValues(new Uint8Array(8)); // funciona tambem fora do HTTPS
    pedidos[acao] = { id: "p-" + Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join(""), em: Date.now() };
  }
  return pedidos[acao].id;
}

function pendente() {
  return enviando || atual?.status === "pendente";
}

function acaoDoBotao() {
  return central === "desarmada" ? "armar" : "desarmar";
}

function ocupa(alvo, texto) {
  alvo.setAttribute("aria-busy", "true");
  poe(alvo, texto);
}

function desenhaBotao() {
  const acao = acaoDoBotao();
  botao.hidden = !formSenha.hidden;
  if (pendente()) {
    ocupa(botao, (atual?.acao ?? acao) === "armar" ? "Armando…" : "Desarmando…");
    botao.disabled = false;
  } else {
    botao.removeAttribute("aria-busy");
    poe(botao, acao === "armar" ? "Armar" : "Desarmar");
    botao.disabled = !central || !noAr;
  }
  if (enviando) {
    ocupa(confirmar, "Desarmando…");
  } else {
    confirmar.removeAttribute("aria-busy");
    poe(confirmar, "Confirmar desarme");
  }
  poe(el("cmd-ajuda"), !central ? "Lendo a central…"
    : !noAr && !pendente() ? "Central fora do ar: o pedido não chegaria." : "");
}

function poeAviso(texto) {
  poe(el("cmd-aviso"), frase(texto));
}

function mostra(cmd) {
  const mudou = atual?.cmd_id !== cmd.cmd_id || atual?.status !== cmd.status;
  atual = cmd;
  el("cmd-status").hidden = false;
  poe(el("cmd-situacao"), SITUACAO[cmd.status] ?? cmd.status);
  el("cmd-situacao").classList.toggle("problema", PROBLEMA.includes(cmd.status));
  poe(el("cmd-explica"), (EXPLICA[cmd.status] ?? (() => ""))(cmd));
  poe(el("cmd-quem"), `${cmd.acao === "armar" ? "Armar" : "Desarmar"}, pedido por ${cmd.usuario} ` +
    (cmd.origem === "voz" ? "pela voz" : "pelo painel"));
  poe(el("cmd-id"), cmd.cmd_id);
  if (cmd.status === "pendente") {
    consultaACadaSegundo();
  } else {
    para();
    pedidos[cmd.acao] = null;
  }
  desenhaTempo();
  desenhaBotao();
  if (mudou) {
    document.dispatchEvent(new CustomEvent("g6:comando", { detail: cmd }));
    leLista();
  }
}

// ---- os ultimos comandos (#66): a evidencia de que o pedido repetido vira um comando so

function hora(segundos) {
  return HORA.format(new Date(segundos * 1000));
}

function dia(segundos) {
  return DIA.format(new Date(segundos * 1000));
}

function linha(cmd) {
  const li = el("modelo-ultimo").content.firstElementChild.cloneNode(true);
  li.querySelector(".ultimo-hora").textContent = hora(cmd.criado_em);
  li.querySelector(".ultimo-acao").textContent = cmd.acao === "armar" ? "Armar" : "Desarmar";
  const situacao = li.querySelector(".ultimo-situacao");
  situacao.textContent = SITUACAO[cmd.status] ?? cmd.status;
  situacao.classList.toggle("problema", PROBLEMA.includes(cmd.status));
  li.querySelector(".ultimo-quem").textContent = `${cmd.usuario} · ${cmd.origem === "voz" ? "voz" : "painel"} · ` +
    (cmd.via ? `via ${cmd.via.toUpperCase()}` : "sem envio");
  li.querySelector(".ultimo-id").textContent = cmd.cmd_id;
  return li;
}

// Uma linha com o dia antes do primeiro comando de cada dia, mas so quando a lista mistura dias.
function linhasComDia(cmds) {
  const hoje = dia(Date.now() / 1000);
  const mistura = cmds.some((c) => dia(c.criado_em) !== hoje);
  const itens = [];
  let anterior = "";
  for (const cmd of cmds) {
    const d = dia(cmd.criado_em);
    if (mistura && d !== anterior) {
      const titulo = document.createElement("li");
      titulo.className = "ultimo-dia";
      titulo.textContent = d === hoje ? "Hoje" : d;
      itens.push(titulo);
    }
    anterior = d;
    itens.push(linha(cmd));
  }
  return itens;
}

let leituras = 0; // a lista e lida a cada 5 s e a cada mudanca: so a resposta mais nova vale
let desenhada = "";

async function leLista() {
  const minha = ++leituras;
  try {
    const cmds = await pede(`/api/comandos?limite=${LISTA}`);
    const itens = linhasComDia(cmds);
    const assinatura = JSON.stringify([cmds.map((c) => [c.cmd_id, c.status, c.via, hora(c.criado_em)]),
      itens.map((i) => i.className === "ultimo-dia" ? i.textContent : "")]);
    if (minha !== leituras || assinatura === desenhada) {
      return; // chegou atrasada, ou nada mudou: nao refaz a lista
    }
    desenhada = assinatura;
    el("ultimos").replaceChildren(...itens);
    poe(el("ultimos-vazio"), cmds.length ? "" : "Nenhum comando ainda.");
  } catch (erro) {
    if (erro.status !== 401 && !el("ultimos").children.length) {
      poe(el("ultimos-vazio"), frase(erro.message));
    }
  }
}

function desenhaTempo() {
  const s = atual?.status === "pendente" ? Math.max(0, Math.round(Date.now() / 1000 - atual.criado_em)) : null;
  poe(el("cmd-tempo"), s === null ? "" : `· há ${s} s ·`);
}

async function consulta() {
  try {
    mostra(await pede(`/api/comandos/${encodeURIComponent(atual.cmd_id)}`));
    poeAviso("");
  } catch (erro) {
    if (erro.status === 401) {
      para();
    } else {
      poeAviso(`${frase(erro.message)} Consultando o comando de novo.`);
      desenhaTempo();
    }
  }
}

function consultaACadaSegundo() {
  relogio ??= setInterval(consulta, 1000);
}

function para() {
  clearInterval(relogio);
  relogio = null;
}

// Manda o pedido. Exportada para o agente (#34) usar o mesmo caminho; ele escreve os seus avisos,
// entao passa semAviso e o aviso da coluna Estado nao repete o erro.
// Devolve o comando criado, ou null quando ja ha um pedido em andamento e nada foi enviado.
export async function envia(acao, { senha, origem = "painel", semAviso = false } = {}) {
  if (pendente()) {
    return null;
  }
  enviando = true;
  poeAviso("");
  desenhaBotao();
  const corpo = { acao, pedido_id: pedidoDe(acao), origem };
  if (senha !== undefined) {
    corpo.senha = senha;
  }
  try {
    mostra(await pede("/api/comandos", { metodo: "POST", corpo }));
    return atual;
  } catch (erro) {
    if (erro.status === 502 && erro.dados?.cmd_id) {
      mostra(erro.dados); // o backend criou o comando, mas nao conseguiu publicar
      return atual;
    }
    if (erro.status !== 401 && !semAviso) {
      poeAviso(erro.message);
    }
    throw erro;
  } finally {
    enviando = false;
    desenhaBotao();
  }
}

function fechaSenha() {
  formSenha.hidden = true;
  campoSenha.value = "";
  desenhaBotao();
}

botao.addEventListener("click", () => {
  if (pendente() || botao.disabled) {
    return;
  }
  if (acaoDoBotao() === "armar") {
    envia("armar").catch(() => {});
    return;
  }
  formSenha.hidden = false;
  poeAviso("");
  desenhaBotao();
  campoSenha.focus();
});

formSenha.addEventListener("submit", async (evento) => {
  evento.preventDefault();
  if (pendente()) {
    return; // o primeiro envio ainda nao voltou
  }
  if (!campoSenha.value) {
    poeAviso("Digite a sua senha para desarmar.");
    campoSenha.focus();
    return;
  }
  try {
    await envia("desarmar", { senha: campoSenha.value });
    fechaSenha();
    botao.focus();
  } catch (erro) {
    if (erro.status === 403) {
      poeAviso("Senha errada. Digite de novo para desarmar.");
      campoSenha.select();
    }
  }
});

el("cmd-cancelar").addEventListener("click", () => {
  fechaSenha();
  poeAviso("");
  botao.focus();
});

document.addEventListener("g6:estado", (evento) => {
  ({ central, noAr } = evento.detail);
  desenhaBotao();
  desenhaTempo();
});

registraTela("estado", {
  abre() {
    if (atual?.status === "pendente") {
      consulta();
      consultaACadaSegundo();
    }
    leLista();
    relogioLista = setInterval(leLista, 5000);
  },
  fecha() {
    para();
    clearInterval(relogioLista);
  },
});
