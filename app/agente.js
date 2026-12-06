// Tela Agente (#34): pergunta por texto a /api/agente. A resposta vem com as ferramentas do backend que
// produziram os numeros e, as vezes, com uma proposta de armar ou desarmar. A proposta nao executa nada:
// so o toque em CONFIRMAR chama envia() de comandos.js, o mesmo caminho do botao da tela Estado.
// Voz (#35): o microfone reconhece a fala (Web Speech API, pt-BR) e manda o texto pelo mesmo caminho,
// com origem "voz"; a proposta que nasce de uma pergunta falada confirma com origem "voz" tambem.
import { EXPLICA, PROBLEMA, SITUACAO, envia } from "./comandos.js";
import { frase, pede, registraTela } from "./api.js";

const FERRAMENTA = {
  estado_atual: "estado da central",
  consultar_eventos: "eventos",
  calcular_estatisticas: "estatísticas",
  consultar_comandos: "comandos",
};

const el = (id) => document.getElementById(id);
const conversa = el("ag-conversa");
const vazio = el("ag-vazio");
const formulario = el("ag-form");
const campo = el("ag-pergunta");
const enviar = el("ag-enviar");
const aviso = el("ag-aviso");
const ajuda = el("ag-ajuda");
const voz = el("ag-voz");
const Reconhecimento = window.SpeechRecognition || window.webkitSpeechRecognition;
const toque = window.matchMedia("(pointer: coarse)");

let perguntando = false;
let origemDaCaixa = "texto"; // "voz" enquanto a caixa guarda o que o microfone ouviu; editar volta para "texto"
let escuta = null; // o reconhecimento em andamento; null quando o microfone esta parado
let aberta = null; // a proposta que espera o toque: so uma por vez
let sessaoDaConversa = null; // o token de quem fez as perguntas: outro login nao ve a conversa do anterior
const acompanhadas = new Set(); // propostas confirmadas cujo comando ainda esta pendente

// Troca o texto so quando muda: o leitor de tela nao repete a situacao a cada consulta.
function poe(alvo, texto) {
  if (alvo.textContent !== texto) {
    alvo.textContent = texto;
  }
}

function token() {
  return window.sessionStorage.getItem("g6_token");
}

function nomeDaAcao(acao) {
  return acao === "armar" ? "armar" : "desarmar";
}

// "Consultou: estatísticas". propor_comando nao e consulta: a proposta aparece no cartao.
function fonte(ferramentas) {
  const nomes = [...new Set(ferramentas.filter((f) => f !== "propor_comando").map((f) => FERRAMENTA[f] ?? f))];
  if (!nomes.length) {
    return ferramentas.length ? "" : "Não consultou o backend.";
  }
  const lista = nomes.length > 1 ? `${nomes.slice(0, -1).join(", ")} e ${nomes.at(-1)}` : nomes[0];
  return `Consultou: ${lista}`;
}

// ---- a proposta de comando

function desenhaConfirmar(p) {
  const botao = p.bloco.querySelector(".ag-confirmar");
  if (p.enviando) {
    botao.setAttribute("aria-busy", "true");
    poe(botao, p.acao === "armar" ? "Armando…" : "Desarmando…");
  } else {
    botao.removeAttribute("aria-busy");
    poe(botao, "Confirmar");
  }
}

function avisaNaProposta(p, texto) {
  poe(p.bloco.querySelector(".ag-proposta-aviso"), texto);
}

// A proposta deixa de valer sem comando nenhum: fica no historico como uma linha apagada.
function encerra(p, motivo) {
  p.aberta = false;
  if (aberta === p) {
    aberta = null;
  }
  p.bloco.classList.add("encerrada");
  p.bloco.querySelector(".ag-proposta-form").hidden = true;
  poe(p.bloco.querySelector(".ag-proposta-frase"), `Proposta de ${nomeDaAcao(p.acao)} descartada${motivo}.`);
}

function mostraComando(p, cmd) {
  p.bloco.querySelector(".ag-proposta-form").hidden = true;
  p.bloco.querySelector(".ag-proposta-status").hidden = false;
  poe(p.bloco.querySelector(".ag-proposta-frase"), `Você confirmou: ${nomeDaAcao(p.acao)} a central.`);
  const situacao = p.bloco.querySelector(".ag-situacao");
  poe(situacao, SITUACAO[cmd.status] ?? cmd.status);
  situacao.classList.toggle("problema", PROBLEMA.includes(cmd.status));
  poe(p.bloco.querySelector(".ag-explica"), (EXPLICA[cmd.status] ?? (() => ""))(cmd));
  poe(p.bloco.querySelector(".ag-id"), cmd.cmd_id);
  p.cmd = cmd;
  if (cmd.status === "pendente") {
    acompanhadas.add(p);
  } else {
    acompanhadas.delete(p);
  }
}

async function confirma(evento, p) {
  evento.preventDefault();
  if (!p.aberta || p.enviando) {
    return; // o primeiro toque ainda nao voltou, ou a proposta ja foi decidida
  }
  const campoSenha = p.bloco.querySelector(".ag-senha input");
  const senha = p.acao === "desarmar" ? campoSenha.value : undefined;
  if (p.acao === "desarmar" && !senha) {
    avisaNaProposta(p, "Digite a sua senha para desarmar.");
    campoSenha.focus();
    return;
  }
  p.enviando = true;
  avisaNaProposta(p, "");
  desenhaConfirmar(p);
  try {
    const cmd = await envia(p.acao, { senha, origem: p.origem === "voz" ? "voz" : "painel", semAviso: true });
    if (!cmd) {
      // ja havia um pedido em andamento (da tela Estado, por exemplo): o envia() nao mandou nada
      avisaNaProposta(p, "Já há um pedido em andamento na central. Espere ele terminar e confirme de novo.");
      return;
    }
    p.aberta = false;
    if (aberta === p) {
      aberta = null;
    }
    campoSenha.value = "";
    mostraComando(p, cmd);
  } catch (erro) {
    if (erro.status === 403) {
      avisaNaProposta(p, "Senha errada. Digite de novo para desarmar.");
      campoSenha.select();
    } else if (erro.status !== 401) {
      avisaNaProposta(p, frase(erro.message));
    }
  } finally {
    p.enviando = false;
    desenhaConfirmar(p);
  }
}

function abreProposta(troca, acao, origem) {
  const bloco = troca.querySelector(".ag-proposta");
  const p = { bloco, acao, origem, aberta: true, enviando: false, cmd: null };
  bloco.hidden = false;
  poe(bloco.querySelector(".ag-proposta-frase"), `O agente propõe ${nomeDaAcao(acao)} a central.`);
  bloco.querySelector(".ag-senha").hidden = acao !== "desarmar";
  bloco.querySelector(".ag-proposta-form").addEventListener("submit", (e) => confirma(e, p));
  bloco.querySelector(".ag-descartar").addEventListener("click", () => {
    if (p.aberta && !p.enviando) {
      encerra(p, "");
    }
  });
  desenhaConfirmar(p);
  aberta = p;
}

// O comando da proposta confirmada muda (pendente, aceito...): o cartao acompanha ate sair de pendente.
document.addEventListener("g6:comando", (evento) => {
  for (const p of acompanhadas) {
    if (p.cmd.cmd_id === evento.detail.cmd_id) {
      mostraComando(p, evento.detail);
    }
  }
});

// ---- a conversa

function desenhaTroca(pergunta, r, origem) {
  const troca = el("modelo-troca").content.firstElementChild.cloneNode(true);
  troca.querySelector(".ag-pergunta").textContent = pergunta;
  troca.querySelector(".ag-via").hidden = origem !== "voz";
  troca.querySelector(".ag-texto").textContent = r.resposta || "O agente não escreveu resposta.";
  troca.querySelector(".ag-fonte").textContent = fonte(Array.isArray(r.ferramentas) ? r.ferramentas : []);
  conversa.append(troca);
  vazio.hidden = true;
  const acao = r.proposta?.acao;
  if (acao === "armar" || acao === "desarmar") {
    abreProposta(troca, acao, origem);
  }
  return troca;
}

function limpa() {
  paraDeOuvir();
  conversa.replaceChildren();
  acompanhadas.clear();
  aberta = null;
  sessaoDaConversa = null;
  campo.value = "";
  origemDaCaixa = "texto";
  poe(aviso, "");
  vazio.hidden = false;
}

// Sair e entrar de novo (com ou sem outro usuario) comeca uma conversa nova.
function confereSessao() {
  if (sessaoDaConversa !== null && sessaoDaConversa !== token()) {
    limpa();
  }
}

// Enquanto o modelo pensa ou o microfone escuta, a caixa fica so de leitura e o PERGUNTAR nao envia.
function desenhaEnvio() {
  campo.readOnly = perguntando || escuta !== null;
  enviar.disabled = escuta !== null;
  voz.disabled = perguntando;
  voz.setAttribute("aria-pressed", String(escuta !== null));
  if (perguntando) {
    enviar.setAttribute("aria-busy", "true");
    poe(enviar, "Pensando…");
    poe(ajuda, "O modelo pode levar alguns segundos.");
  } else {
    enviar.removeAttribute("aria-busy");
    poe(enviar, "Perguntar");
    poe(ajuda, escuta !== null ? "Ouvindo…" : "");
  }
}

// O backend escreve o motivo; o painel so completa com o que fazer. O 502 leva o texto do erro do modelo
// depois dos dois pontos (pode citar o endereco dele): fica so a primeira parte.
function mensagemDeErro(erro) {
  const texto = erro.status === 502 ? erro.message.split(":")[0] : erro.message;
  const saida = frase(texto);
  if (erro.status === 400) {
    return saida;
  }
  return erro.status === 502 ? `${saida} Tente de novo em instantes. A sua pergunta continua na caixa.`
    : `${saida} A sua pergunta continua na caixa.`;
}

async function pergunta(origem) {
  if (perguntando || escuta) {
    return; // um envio de cada vez
  }
  const texto = campo.value.trim();
  if (!texto) {
    poe(aviso, "Escreva a pergunta.");
    campo.focus();
    return;
  }
  const minha = token();
  perguntando = true;
  poe(aviso, "");
  desenhaEnvio();
  if (toque.matches) {
    campo.blur(); // fecha o teclado do celular para a resposta aparecer inteira
  }
  try {
    const r = await pede("/api/agente", { metodo: "POST", corpo: { pergunta: texto, origem } });
    if (token() !== minha) {
      return; // saiu da conta enquanto o modelo pensava
    }
    // uma resposta nova fecha a proposta que ficou sem decisao
    if (aberta && !aberta.enviando) {
      encerra(aberta, ": você fez outra pergunta");
    }
    confereSessao();
    sessaoDaConversa = minha;
    const troca = desenhaTroca(texto, r, origem);
    campo.value = "";
    origemDaCaixa = "texto";
    troca.scrollIntoView({ block: "nearest" }); // so rola se a troca nao couber a vista: no PC, o Estado nao sai da tela sem precisar
  } catch (erro) {
    if (erro.status !== 401 && token() === minha) {
      poe(aviso, mensagemDeErro(erro));
    }
  } finally {
    perguntando = false;
    desenhaEnvio();
  }
}

formulario.addEventListener("submit", (evento) => {
  evento.preventDefault();
  pergunta(origemDaCaixa);
});

campo.addEventListener("input", () => {
  origemDaCaixa = "texto";
});

// ---- o microfone

const ERRO_DE_VOZ = {
  "not-allowed": "O navegador bloqueou o microfone. No celular, abra pelo endereço https do túnel.",
  "service-not-allowed": "O navegador bloqueou o microfone. No celular, abra pelo endereço https do túnel.",
  "no-speech": "Não ouvi nada. Toque no microfone e fale de novo.",
};
const ERRO_DE_VOZ_GERAL = "Não consegui ouvir agora. Toque no microfone e tente de novo, ou escreva a pergunta.";

// Cancela a escuta: o que o navegador ainda mandar dela e ignorado (cada evento confere que e o da escuta atual).
function paraDeOuvir() {
  const atual = escuta;
  escuta = null;
  if (atual) {
    try {
      atual.abort();
    } catch {
      // ja tinha terminado
    }
  }
  desenhaEnvio();
}

function ouve() {
  const r = new Reconhecimento();
  r.lang = "pt-BR";
  r.interimResults = false;
  r.maxAlternatives = 1;
  const minha = () => escuta === r;
  r.onresult = (evento) => {
    if (!minha()) {
      return;
    }
    const fala = evento.results[0]?.[0]?.transcript.trim();
    escuta = null;
    desenhaEnvio();
    if (!fala) {
      poe(aviso, ERRO_DE_VOZ["no-speech"]);
      return;
    }
    campo.value = fala;
    origemDaCaixa = "voz";
    pergunta("voz");
  };
  r.onerror = (evento) => {
    if (!minha()) {
      return;
    }
    escuta = null;
    poe(aviso, evento.error === "aborted" ? "" : ERRO_DE_VOZ[evento.error] ?? ERRO_DE_VOZ_GERAL);
    desenhaEnvio();
  };
  r.onend = () => {
    if (minha()) {
      escuta = null; // terminou sem resultado e sem erro
      desenhaEnvio();
    }
  };
  escuta = r;
  poe(aviso, "");
  desenhaEnvio();
  try {
    r.start();
  } catch {
    escuta = null;
    poe(aviso, ERRO_DE_VOZ_GERAL);
    desenhaEnvio();
  }
}

// Sem a Web Speech API (Firefox, alguns iPhones) o botao nem aparece: o microfone do teclado do celular
// dita na caixa de texto.
if (Reconhecimento) {
  voz.hidden = false;
  voz.addEventListener("click", () => {
    if (escuta) {
      paraDeOuvir(); // o segundo toque cancela
    } else if (!perguntando) {
      ouve();
    }
  });
}

// Enter envia; Shift+Enter quebra a linha. Durante a composicao (acento, ditado) o Enter e do teclado.
campo.addEventListener("keydown", (evento) => {
  if (evento.key === "Enter" && !evento.shiftKey && !evento.isComposing) {
    evento.preventDefault();
    formulario.requestSubmit();
  }
});

for (const botao of document.querySelectorAll(".ag-exemplo")) {
  botao.addEventListener("click", () => {
    campo.value = botao.textContent;
    origemDaCaixa = "texto";
    campo.focus();
  });
}

registraTela("agente", {
  abre: confereSessao,
  fecha: () => {
    paraDeOuvir(); // o microfone nao fica aberto com a tela escondida
    confereSessao();
  },
});
