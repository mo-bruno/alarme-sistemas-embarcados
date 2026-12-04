"""Alertas do disparo: e-mail (SMTP) e WhatsApp (CallMeBot), para quem estiver no .env.

O envio roda numa thread propria: o coletor nunca fica parado esperando um servidor de e-mail.
O CallMeBot gratuito e para uso pessoal: cada contato ativa a propria chave no WhatsApp.
"""
import smtplib
import threading
from email.message import EmailMessage


def envia_email(cfg, texto, smtp=smtplib):
    if not (cfg.email_smtp and cfg.email_para):
        return False
    host, _, porta = cfg.email_smtp.partition(":")
    porta = int(porta or 465)
    msg = EmailMessage()
    msg["Subject"] = texto.split(".")[0][:120]
    msg["From"] = cfg.email_usuario
    msg["To"] = ", ".join(cfg.email_para)
    msg.set_content(texto)
    if porta == 465:
        with smtp.SMTP_SSL(host, porta, timeout=15) as s:
            s.login(cfg.email_usuario, cfg.email_senha)
            s.send_message(msg)
    else:
        with smtp.SMTP(host, porta, timeout=15) as s:
            s.starttls()
            s.login(cfg.email_usuario, cfg.email_senha)
            s.send_message(msg)
    return True


def envia_whatsapp(cfg, texto, get=None):
    if not cfg.whatsapp:
        return 0
    if get is None:
        import requests
        get = requests.get
    enviados = 0
    for item in cfg.whatsapp:
        telefone, _, chave = item.partition(":")
        r = get("https://api.callmebot.com/whatsapp.php",
                params={"phone": telefone, "text": texto, "apikey": chave}, timeout=15)
        if r.status_code == 200:
            enviados += 1
    return enviados


class Alertas:
    """alertas.envia(texto) dispara e-mail e WhatsApp e volta na hora. registro guarda o resultado."""

    def __init__(self, cfg, em_thread=True, email=envia_email, whatsapp=envia_whatsapp):
        self.cfg = cfg
        self.em_thread = em_thread
        self._email, self._whatsapp = email, whatsapp
        self.registro = []                      # [(texto, resultado)], para a API e para os testes

    def _envia_agora(self, texto):
        resultado = {}
        try:
            resultado["email"] = self._email(self.cfg, texto)
        except Exception as e:
            resultado["email"] = f"erro: {e}"
        try:
            resultado["whatsapp"] = self._whatsapp(self.cfg, texto)
        except Exception as e:
            resultado["whatsapp"] = f"erro: {e}"
        self.registro.append((texto, resultado))
        del self.registro[:-50]
        print("ALERTA:", texto, resultado, flush=True)

    def envia(self, texto):
        if self.em_thread:
            threading.Thread(target=self._envia_agora, args=(texto,), daemon=True).start()
        else:
            self._envia_agora(texto)
