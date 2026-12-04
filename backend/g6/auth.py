"""Login do app: senha guardada como hash PBKDF2 e acesso por token JWT.

Para criar o hash de uma senha (vai no G6_USUARIOS do .env):
    python -m g6.auth
"""
import getpass
import hashlib
import hmac
import secrets
import time

import jwt

ITERACOES = 200_000


def cria_hash(senha, sal=None):
    sal = sal or secrets.token_hex(16)
    h = hashlib.pbkdf2_hmac("sha256", senha.encode(), bytes.fromhex(sal), ITERACOES).hex()
    return f"pbkdf2_sha256${ITERACOES}${sal}${h}"


def confere(senha, guardado):
    try:
        alg, it, sal, h = guardado.split("$")
        if alg != "pbkdf2_sha256":
            return False
        novo = hashlib.pbkdf2_hmac("sha256", senha.encode(), bytes.fromhex(sal), int(it)).hex()
    except (ValueError, AttributeError):
        return False
    return hmac.compare_digest(novo, h)


def emite_token(usuario, segredo, horas=12, agora=None):
    agora = int(time.time() if agora is None else agora)
    return jwt.encode({"sub": usuario, "iat": agora, "exp": agora + horas * 3600}, segredo, algorithm="HS256")


def usuario_do_token(token, segredo):
    try:
        return jwt.decode(token, segredo, algorithms=["HS256"])["sub"]
    except jwt.PyJWTError:
        return None


if __name__ == "__main__":
    s1 = getpass.getpass("Senha: ")
    s2 = getpass.getpass("De novo: ")
    if s1 != s2 or len(s1) < 8:
        raise SystemExit("As senhas nao batem ou tem menos de 8 caracteres.")
    print(cria_hash(s1))
