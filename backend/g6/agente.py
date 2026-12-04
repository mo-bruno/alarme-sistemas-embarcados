"""Agente: conversa com o usuario por texto ou voz e responde com numeros do backend.

O modelo de linguagem so escolhe qual ferramenta chamar e escreve a resposta. Quem calcula
e o backend (estatisticas.py) e quem executa um comando e o usuario, confirmando no app:
a ferramenta propor_comando so devolve uma proposta. Assim um erro do modelo nao arma nem
desarma nada sozinho, e todo numero da resposta veio de uma consulta.

Fala com qualquer API no formato chat/completions da OpenAI: Claude pela API da Anthropic
(https://api.anthropic.com/v1/chat/completions), Ollama no PC do grupo
(http://localhost:11434/v1/chat/completions), Azure OpenAI ou outra.
"""
import json
import time

from .config import hora_local

SISTEMA = (
    "Você é o assistente da central de alarme G6, uma casa com 4 zonas: 1 hall (PIR e barreira de laser), "
    "2 sala (reed da porta e ultrassom), 3 quarto (vibração na janela e sensor de força no piso), "
    "4 escritório (som e toque no objeto protegido). Responda em português do Brasil, em até 4 frases. "
    "Todo número da resposta tem que vir de uma ferramenta: nunca invente nem estime. Diga o período "
    "que a ferramenta usou. Degradado quer dizer que só um dos dois sensores da zona acusou: recomende "
    "conferir o cabo, o alinhamento ou o sensor que não acusou. Para armar ou desarmar, use propor_comando: "
    "quem executa é o usuário, confirmando no app. Para saber quem armou ou desarmou pelo app, use "
    "consultar_comandos. Se não souber, diga que não sabe."
)

FERRAMENTAS = [
    {"type": "function", "function": {
        "name": "estado_atual",
        "description": "Estado agora: central (desarmada, armada, atraso, disparo), cada zona e se a central "
                       "está conectada.",
        "parameters": {"type": "object", "properties": {}}}},
    {"type": "function", "function": {
        "name": "consultar_eventos",
        "description": "Lista os eventos mais recentes, do mais novo para o mais velho.",
        "parameters": {"type": "object", "properties": {
            "zona": {"type": "integer", "description": "1 a 4; sem ela, todas"},
            "dias": {"type": "number", "description": "quantos dias para trás; padrão 7"},
            "desde": {"type": "string", "description": "início, AAAA-MM-DD; no lugar de dias"},
            "ate": {"type": "string", "description": "fim, AAAA-MM-DD (o dia inteiro entra); padrão agora"},
            "tipo": {"type": "string", "description": "por exemplo zona_degradou, disparo, zona_falha"},
            "limite": {"type": "integer", "description": "máximo de eventos; padrão 20"}}}}},
    {"type": "function", "function": {
        "name": "calcular_estatisticas",
        "description": "Contagens por zona (alarmes, confirmados, degradados, proporção de degradados, tempo em falha), "
                       "disparos por incidente e quedas de conexão, num período.",
        "parameters": {"type": "object", "properties": {
            "zona": {"type": "integer", "description": "1 a 4; sem ela, todas"},
            "dias": {"type": "number", "description": "quantos dias para trás; padrão 7"},
            "desde": {"type": "string", "description": "início, AAAA-MM-DD; no lugar de dias"},
            "ate": {"type": "string", "description": "fim, AAAA-MM-DD (o dia inteiro entra); padrão agora"},
            "incluir_teste": {"type": "boolean", "description": "contar os eventos de teste; padrão não"}}}}},
    {"type": "function", "function": {
        "name": "consultar_comandos",
        "description": "Últimos pedidos de armar e desarmar feitos pelo app: quem pediu, quando e o que a central "
                       "respondeu (aceito, recusado, sem_confirmacao...).",
        "parameters": {"type": "object", "properties": {
            "limite": {"type": "integer", "description": "quantos; padrão 10"}}}}},
    {"type": "function", "function": {
        "name": "propor_comando",
        "description": "Propõe armar ou desarmar. Não executa: o usuário confirma no app.",
        "parameters": {"type": "object", "properties": {
            "acao": {"type": "string", "enum": ["armar", "desarmar"]}}, "required": ["acao"]}}},
]


class Agente:
    def __init__(self, cfg, ferramentas, post=None, agora=time.time, rodadas=4):
        """ferramentas = {'estado_atual': f, 'consultar_eventos': f, 'calcular_estatisticas': f,
        'consultar_comandos': f}. propor_comando mora aqui: so devolve a proposta."""
        self.cfg = cfg
        self.ferramentas = ferramentas
        self.agora = agora
        self.rodadas = rodadas
        if post is None:
            import requests
            post = requests.post
        self.post = post

    def ligado(self):
        return bool(self.cfg.llm_url and self.cfg.llm_modelo)

    def _chama_modelo(self, mensagens):
        cab = {"Content-Type": "application/json"}
        if self.cfg.llm_chave:
            cab["Authorization"] = f"Bearer {self.cfg.llm_chave}"     # OpenAI e Ollama
            cab["api-key"] = self.cfg.llm_chave                       # Azure OpenAI
        # Sem "temperature": os modelos Claude 5 recusam valor abaixo de 1, e cada modelo tem o seu padrao.
        r = self.post(self.cfg.llm_url, headers=cab, timeout=120, json={
            "model": self.cfg.llm_modelo, "messages": mensagens, "tools": FERRAMENTAS})
        if r.status_code >= 300:
            raise RuntimeError(f"o modelo respondeu HTTP {r.status_code}")
        return r.json()["choices"][0]["message"]

    def _executa(self, nome, args, proposta):
        if nome == "propor_comando":
            acao = args.get("acao")
            if acao not in ("armar", "desarmar"):
                return {"erro": "acao tem que ser armar ou desarmar"}
            proposta["acao"] = acao
            return {"proposta": acao, "executado": False, "aviso": "o usuário precisa confirmar no app"}
        f = self.ferramentas.get(nome)
        if not f:
            return {"erro": f"ferramenta desconhecida: {nome}"}
        try:
            return f(**args)
        except (TypeError, ValueError) as e:         # argumento que a ferramenta nao conhece ou valor torto
            return {"erro": f"argumentos invalidos: {e}"}

    def pergunta(self, texto, origem="texto"):
        if not self.ligado():
            raise RuntimeError("agente desligado: falta G6_LLM_URL ou G6_LLM_MODELO no .env")
        mensagens = [{"role": "system", "content": SISTEMA},
                     {"role": "system", "content": "Agora: " + hora_local(self.agora(), "%d/%m/%Y %H:%M")},
                     {"role": "user", "content": texto}]
        proposta, usadas = {}, []
        for _ in range(self.rodadas):
            msg = self._chama_modelo(mensagens)
            chamadas = msg.get("tool_calls") or []
            if not chamadas:
                return {"resposta": (msg.get("content") or "").strip(), "proposta": proposta or None,
                        "ferramentas": usadas, "origem": origem}
            mensagens.append({"role": "assistant", "content": msg.get("content") or "", "tool_calls": chamadas})
            for ch in chamadas:
                nome = ch["function"]["name"]
                try:
                    args = ch["function"].get("arguments") or "{}"
                    args = json.loads(args) if isinstance(args, str) else dict(args)
                except (ValueError, TypeError):
                    args = {}
                usadas.append(nome)
                resultado = self._executa(nome, args, proposta)
                mensagens.append({"role": "tool", "tool_call_id": ch.get("id", nome),
                                  "content": json.dumps(resultado, ensure_ascii=False, default=str)})
        return {"resposta": "Não consegui terminar a consulta. Tente perguntar de outro jeito.",
                "proposta": proposta or None, "ferramentas": usadas, "origem": origem}
