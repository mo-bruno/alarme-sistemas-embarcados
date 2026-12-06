// Base do painel: login, sessao, chamadas a /api e troca de abas.
// Cada tela (estado.js, comandos.js...) importa pede() e registraTela() daqui.

const ABAS = ["estado", "historico", "numeros", "agente"];
const SEM_RESPOSTA = "O backend não respondeu. Confira se ele está rodando e tente de novo.";

const sessao = window.sessionStorage;
const larga = window.matchMedia("(min-width: 800px)");
const login = document.getElementById("login");
const formulario = document.getElementById("form-login");
const aviso = document.getElementById("login-aviso");
const entrar = formulario.querySelector("button[type=submit]");
const topo = document.getElementById("topo");
const faixas = document.getElementById("faixas");
const painel = document.getElementById("painel");

const telas = {};
let abertas = new Set();

export class ErroApi extends Error {
  constructor(status, mensagem, dados = null) {
    super(mensagem);
    this.status = status;
    this.dados = dados; // o corpo da resposta (o comando com erro_envio vem com HTTP 502)
  }
}

// Chamada a /api com o token do login. Resposta 401 volta para o login.
export async function pede(caminho, { metodo = "GET", corpo } = {}) {
  if (!caminho.startsWith("/api/")) {
    throw new Error(`o painel só fala com /api: ${caminho}`);
  }
  const cabecalhos = { Authorization: `Bearer ${sessao.getItem("g6_token") ?? ""}` };
  if (corpo !== undefined) {
    cabecalhos["Content-Type"] = "application/json";
  }
  let resposta;
  try {
    resposta = await fetch(caminho, {
      method: metodo,
      headers: cabecalhos,
      body: corpo === undefined ? undefined : JSON.stringify(corpo),
    });
  } catch {
    throw new ErroApi(0, SEM_RESPOSTA);
  }
  const dados = await resposta.json().catch(() => null);
  const erro = dados?.erro ?? `O backend respondeu HTTP ${resposta.status}.`;
  if (resposta.status === 401) {
    sai(erro);
    throw new ErroApi(401, erro);
  }
  if (!resposta.ok) {
    throw new ErroApi(resposta.status, erro, dados);
  }
  return dados;
}

// Cada tela se registra aqui: abre() quando ela aparece, fecha() quando some.
// Uma tela pode ter mais de um arquivo (a tela Estado tem estado.js e comandos.js).
export function registraTela(nome, funcoes) {
  (telas[nome] ??= []).push(funcoes);
  if (abertas.has(nome)) {
    funcoes.abre?.();
  }
}

export function usuario() {
  return sessao.getItem("g6_usuario");
}

// Mensagem da API com cara de frase: maiuscula no comeco e ponto no fim.
export function frase(texto) {
  if (!texto) {
    return "";
  }
  texto = texto[0].toUpperCase() + texto.slice(1);
  return /[.!?…]$/.test(texto) ? texto : texto + ".";
}

function mostraAviso(texto) {
  aviso.textContent = frase(texto);
}

async function entra(evento) {
  evento.preventDefault();
  if (entrar.getAttribute("aria-busy") === "true") {
    return;
  }
  const campos = formulario.elements;
  const nome = campos.usuario.value.trim();
  if (!nome || !campos.senha.value) {
    mostraAviso("Preencha o usuário e a senha.");
    (nome ? campos.senha : campos.usuario).focus();
    return;
  }
  entrar.setAttribute("aria-busy", "true");
  entrar.textContent = "Entrando…";
  try {
    const resposta = await fetch("/api/login", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ usuario: nome, senha: campos.senha.value }),
    });
    const dados = await resposta.json().catch(() => null);
    if (!resposta.ok) {
      mostraAviso(dados?.erro ?? `O backend respondeu HTTP ${resposta.status}.`);
      campos.senha.focus();
      campos.senha.select();
      return;
    }
    sessao.setItem("g6_token", dados.token);
    sessao.setItem("g6_usuario", dados.usuario);
    sessao.setItem("g6_expira", String(Date.now() + dados.valido_por_s * 1000));
    formulario.reset();
    mostraAviso("");
    abrePainel();
    topo.querySelector(".marca").focus();
  } catch {
    mostraAviso(SEM_RESPOSTA);
  } finally {
    entrar.removeAttribute("aria-busy");
    entrar.textContent = "Entrar";
  }
}

function abrePainel() {
  document.getElementById("usuario-atual").textContent = usuario();
  login.hidden = true;
  topo.hidden = false;
  faixas.hidden = false;
  painel.hidden = false;
  mostraAba();
}

// Botao Sair, sessao vencida ou resposta 401: apaga o token e volta para o login.
function sai(motivo = "") {
  for (const chave of ["g6_token", "g6_usuario", "g6_expira"]) {
    sessao.removeItem(chave);
  }
  topo.hidden = true;
  faixas.hidden = true;
  painel.hidden = true;
  login.hidden = false;
  atualizaTelas();
  mostraAviso(motivo);
  // depois do Sair o foco vai para o titulo: no campo, abriria o teclado do celular sem ninguem pedir
  if (motivo) {
    formulario.elements.usuario.focus();
  } else {
    login.querySelector(".login-titulo").focus();
  }
}

// No PC o estado fica sempre na coluna da esquerda; a da direita mostra a aba escolhida.
function abaDaDireita() {
  const pedida = location.hash.slice(1);
  const aba = ABAS.includes(pedida) ? pedida : "estado";
  return larga.matches && aba === "estado" ? "historico" : aba;
}

function mostraAba() {
  const aba = abaDaDireita();
  painel.dataset.aba = aba;
  for (const link of painel.querySelectorAll(".abas a")) {
    if (link.dataset.aba === aba) {
      link.setAttribute("aria-current", "page");
    } else {
      link.removeAttribute("aria-current");
    }
  }
  atualizaTelas();
}

// Abre as telas que acabaram de aparecer e fecha as que sumiram (a lista para de se atualizar).
// O estado fica aberto em qualquer aba: e ele que avisa o disparo na faixa do topo.
function atualizaTelas() {
  const visiveis = new Set();
  if (!painel.hidden && document.visibilityState === "visible") {
    visiveis.add(painel.dataset.aba);
    visiveis.add("estado");
  }
  for (const nome of abertas) {
    if (!visiveis.has(nome)) {
      telas[nome]?.forEach((t) => t.fecha?.());
    }
  }
  for (const nome of visiveis) {
    if (!abertas.has(nome)) {
      telas[nome]?.forEach((t) => t.abre?.());
    }
  }
  abertas = visiveis;
}

formulario.addEventListener("submit", entra);
document.getElementById("sair").addEventListener("click", () => sai());
window.addEventListener("hashchange", () => {
  mostraAba();
  window.scrollTo(0, 0);
});
larga.addEventListener("change", mostraAba);
document.addEventListener("visibilitychange", atualizaTelas);

if (sessao.getItem("g6_token") && Date.now() < Number(sessao.getItem("g6_expira"))) {
  abrePainel();
} else if (sessao.getItem("g6_token")) {
  sai("Sua sessão venceu. Entre de novo.");
}
