// Tela Numeros (#33): as estatisticas de /api/estatisticas, por zona e por periodo (dias ou De/Ate).
import { duracao } from "./estado.js";
import { nomeDaZona } from "./historico.js";
import { frase, pede, registraTela } from "./api.js";

const el = (id) => document.getElementById(id);
const botoes = document.querySelectorAll("#tela-numeros .botao-filtro");
const formulario = el("num-filtros");
const campoDesde = el("num-desde");
const campoAte = el("num-ate");

let dias = 7;
let intervalo = null; // { desde, ate } em AAAA-MM-DD; sem ele vale "dias"
let relogio = null;
let leituras = 0; // os numeros sao lidos a cada 30 s e a cada mudanca de periodo: so a resposta mais nova vale
let avisoLocal = false; // o aviso de "faltou uma data" e nosso: a leitura de 30 s nao o apaga
let desenhadas = ""; // as zonas das linhas na tela: sem mudanca, as linhas ficam e so os textos trocam

// Troca o texto so quando muda: o leitor de tela nao repete tudo a cada 30 s.
function poe(alvo, texto) {
  if (alvo.textContent !== texto) {
    alvo.textContent = texto;
  }
}

function percentual(proporcao) {
  return proporcao === null ? "—" : `${(proporcao * 100).toLocaleString("pt-BR", { maximumFractionDigits: 1 })}%`;
}

function caminho() {
  const periodo = intervalo ? { desde: intervalo.desde, ate: intervalo.ate } : { dias };
  return `/api/estatisticas?${new URLSearchParams(periodo)}`;
}

function linha(z) {
  const tr = el("modelo-zona").content.firstElementChild.cloneNode(true);
  tr.dataset.zona = z.zona;
  tr.querySelector(".num-zona").textContent = nomeDaZona(z.zona);
  return tr;
}

function desenha(dados) {
  const zonas = dados.zonas.map((z) => z.zona);
  if (JSON.stringify(zonas) !== desenhadas) {
    desenhadas = JSON.stringify(zonas);
    el("num-corpo").replaceChildren(...dados.zonas.map(linha));
  }
  const colunas = {
    alarmes: (z) => String(z.alarmes),
    confirmados: (z) => String(z.confirmados),
    degradados: (z) => String(z.degradados),
    proporcao: (z) => percentual(z.proporcao_degradados),
    falhas: (z) => String(z.falhas),
    tempo: (z) => duracao(z.tempo_em_falha_s),
    isolamentos: (z) => String(z.isolamentos),
  };
  for (const z of dados.zonas) {
    const tr = el("num-corpo").querySelector(`tr[data-zona="${z.zona}"]`);
    for (const [coluna, texto] of Object.entries(colunas)) {
      poe(tr.querySelector(`.num-${coluna}`), texto(z));
    }
  }

  const p = dados.periodo;
  poe(el("num-periodo"), `De ${p.desde_txt} a ${p.ate_txt}.`);
  poe(el("num-disparos"), `${dados.disparos} ${dados.disparos === 1 ? "vez" : "vezes"}`);
  const semDisparos = dados.proporcao_disparos_degradados === null;
  el("num-frase-proporcao").hidden = semDisparos;
  el("num-sem-disparos").hidden = !semDisparos;
  poe(el("num-proporcao"), percentual(dados.proporcao_disparos_degradados));
  poe(el("num-pior"), dados.zona_mais_degradada === null ? "nenhuma" : nomeDaZona(dados.zona_mais_degradada));
  const c = dados.conexao;
  poe(el("num-quedas"), String(c.quedas));
  poe(el("num-fora"), duracao(c.tempo_fora_s));
  poe(el("num-reinicios"), String(c.reinicios_esp32));
  el("num-conteudo").hidden = false;
}

async function le() {
  const minha = ++leituras;
  try {
    const dados = await pede(caminho());
    if (minha !== leituras) {
      return; // chegou atrasada: ja ha um pedido mais novo
    }
    if (!avisoLocal) {
      poe(el("num-aviso"), "");
    }
    poe(el("num-vazio"), "");
    desenha(dados);
  } catch (erro) {
    if (erro.status === 401 || minha !== leituras || avisoLocal) {
      return;
    }
    // com numeros na tela, eles ficam e o aviso diz que sao da ultima leitura
    const tem = !el("num-conteudo").hidden;
    poe(el("num-aviso"), tem ? `${frase(erro.message)} Os números abaixo são da última leitura.` : frase(erro.message));
    if (!tem) {
      poe(el("num-vazio"), "");
    }
  }
}

// Mudou o periodo: esconde os numeros e le de novo, para nao mostrar o resultado do periodo antigo.
function recarrega() {
  el("num-conteudo").hidden = true;
  avisoLocal = false;
  poe(el("num-aviso"), "");
  poe(el("num-vazio"), "Lendo os números…");
  le();
}

for (const botao of botoes) {
  botao.addEventListener("click", () => {
    dias = Number(botao.dataset.dias);
    intervalo = null;
    campoDesde.value = "";
    campoAte.value = "";
    for (const b of botoes) {
      b.setAttribute("aria-pressed", String(b === botao));
    }
    recarrega();
  });
}

formulario.addEventListener("submit", (evento) => {
  evento.preventDefault();
  if (!campoDesde.value || !campoAte.value) {
    avisoLocal = true;
    poe(el("num-aviso"), "Escolha as duas datas, De e Até, e toque em Aplicar.");
    (campoDesde.value ? campoAte : campoDesde).focus();
    return;
  }
  intervalo = { desde: campoDesde.value, ate: campoAte.value };
  for (const b of botoes) {
    b.setAttribute("aria-pressed", "false");
  }
  recarrega();
});

registraTela("numeros", {
  abre() {
    le();
    relogio = setInterval(le, 30000);
  },
  fecha() {
    clearInterval(relogio);
  },
});
