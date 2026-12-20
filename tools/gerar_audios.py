#!/usr/bin/env python3
"""Gera os áudios do bingo com o TTS do Gemini (Google AI Studio).

Cria em ../Audio os arquivos pt-1.wav … pt-75.wav, ja-1.wav … ja-75.wav,
pt-bingo.wav e ja-bingo.wav. Arquivos que já existem são pulados, então dá
para rodar de novo se parar no meio (limite de uso, internet caiu etc.).

Precisa da variável de ambiente GEMINI_API_KEY (chave criada em
https://aistudio.google.com/apikey). Só usa a biblioteca padrão do Python.
"""

import argparse
import base64
import json
import os
import struct
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/interactions"
AUDIO_DIR = Path(__file__).resolve().parent.parent / "Audio"

LETRAS_PT = ["Bê", "Í", "Ene", "Gê", "Ó"]
LETRAS_JA = ["ビー", "アイ", "エヌ", "ジー", "オー"]

ESTILO_PADRAO = (
    "Cheerful, warm bingo caller at a family Christmas party. "
    "Speak clearly and a little slowly so everyone in the room understands."
)
# O modelo detecta o idioma sozinho; com texto curto ele pode errar
# (ex.: "Bê, 12" saiu em inglês). Por isso o idioma vai no estilo também.
IDIOMA = {
    "pt": "Speak in Brazilian Portuguese (português do Brasil), with a natural Brazilian accent.",
    "ja": "Speak in Japanese, with natural standard Japanese pronunciation.",
}

UNIDADES = ["", "um", "dois", "três", "quatro", "cinco", "seis", "sete", "oito", "nove"]
DEZ_A_DEZENOVE = ["dez", "onze", "doze", "treze", "quatorze", "quinze",
                  "dezesseis", "dezessete", "dezoito", "dezenove"]
DEZENAS = ["", "", "vinte", "trinta", "quarenta", "cinquenta", "sessenta", "setenta"]


# Grafia "do jeito que se fala" no Brasil: o "e" átono do fim vira "i" e o
# acento marca a sílaba forte, para a voz não ler "doze" como em Portugal.
FONETICO_BR = {
    "sete": "séti", "nove": "nóvi", "onze": "ônzi", "doze": "dôzi",
    "treze": "trêzi", "quatorze": "quatórzi", "quinze": "quínzi",
    "dezessete": "dezesséti", "dezenove": "dezenóvi", "vinte": "vínti",
    "e": "i", "Ene": "Êni",
}


def fonetico(texto):
    return " ".join(FONETICO_BR.get(p, p) for p in texto.split(" "))


def por_extenso(n, br=False):
    """1 a 75 em português: 12 → "doze" (br: "dôzi"), 47 → "quarenta e sete"."""
    if n < 10:
        texto = UNIDADES[n]
    elif n < 20:
        texto = DEZ_A_DEZENOVE[n - 10]
    else:
        dezena, unidade = divmod(n, 10)
        texto = DEZENAS[dezena] + (f" e {UNIDADES[unidade]}" if unidade else "")
    return fonetico(texto) if br else texto


def texto_pt(n, br=False):
    letra = LETRAS_PT[(n - 1) // 15]
    if br:
        letra = FONETICO_BR.get(letra, letra)
    return f"{letra}, {por_extenso(n, br)}."


def falas(br=False):
    """Lista (nome_do_arquivo, texto) na ordem em que serão geradas."""
    itens = []
    for n in range(1, 76):
        col = (n - 1) // 15
        itens.append((f"pt-{n}", texto_pt(n, br)))
        itens.append((f"ja-{n}", f"{LETRAS_JA[col]}、{n}番"))
    itens.append(("pt-bingo", "Bingo!"))
    itens.append(("ja-bingo", "ビンゴ！"))
    return itens


def pcm_para_wav(pcm, taxa=24000):
    """Embrulha PCM 16-bit mono num WAV (caso a API devolva sem cabeçalho)."""
    cabecalho = b"RIFF" + struct.pack("<I", 36 + len(pcm)) + b"WAVE"
    cabecalho += b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, taxa, taxa * 2, 2, 16)
    cabecalho += b"data" + struct.pack("<I", len(pcm))
    return cabecalho + pcm


def extrair_audio(resposta):
    """Acha o áudio em base64 na resposta da Interactions API."""
    audio = None
    for passo in resposta.get("steps", []):
        if passo.get("type") != "model_output":
            continue
        for item in passo.get("content", []):
            if item.get("type") == "audio" and item.get("data"):
                audio = item["data"]  # fica com o último, como na documentação
    if audio is None:
        return None
    dados = base64.b64decode(audio)
    if not dados.startswith(b"RIFF"):
        dados = pcm_para_wav(dados)
    return dados


def gerar(texto, modelo, voz, estilo, chave):
    corpo = {
        "model": modelo,
        "input": [{
            "type": "user_input",
            "content": [{
                "type": "text",
                "text": texto,
                "annotations": [{"type": "speech_metadata", "style": estilo}],
            }],
        }],
        "response_format": {"type": "audio"},
        "generation_config": {"speech_config": [{"voice": voz}]},
    }
    pedido = urllib.request.Request(
        ENDPOINT,
        data=json.dumps(corpo).encode("utf-8"),
        headers={"x-goog-api-key": chave, "Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(pedido, timeout=120) as r:
        return json.loads(r.read().decode("utf-8"))


def gerar_com_retentativas(nome, texto, args, chave):
    espera = 20
    for tentativa in range(1, 7):
        try:
            estilo = f"{IDIOMA[nome[:2]]} {args.estilo}"
            resposta = gerar(texto, args.modelo, args.voz, estilo, chave)
            audio = extrair_audio(resposta)
            if audio is None:
                print(f"  ✗ {nome}: resposta sem áudio: {json.dumps(resposta)[:300]}")
                return False
            (AUDIO_DIR / f"{nome}.wav").write_bytes(audio)
            return True
        except urllib.error.HTTPError as e:
            detalhe = e.read().decode("utf-8", "replace")[:400]
            if e.code == 429 and tentativa == 6:
                sys.exit(
                    f"\nParei em {nome}: o limite de uso não liberou depois de vários minutos.\n"
                    "Deve ser o limite diário do plano gratuito. Rode de novo mais tarde\n"
                    "(ele continua de onde parou)."
                )
            if e.code in (429, 500, 503) and tentativa < 6:
                print(f"  … {nome}: HTTP {e.code} (limite ou servidor ocupado), esperando {espera}s")
                time.sleep(espera)
                espera = min(espera * 2, 300)
                continue
            print(f"  ✗ {nome}: HTTP {e.code}: {detalhe}")
            if e.code in (400, 401, 403, 404):
                sys.exit("Parei: erro de chave, modelo ou pedido. Veja a mensagem acima.")
            return False
        except urllib.error.URLError as e:
            print(f"  … {nome}: sem conexão ({e.reason}), esperando {espera}s")
            time.sleep(espera)
    return False


def main():
    p = argparse.ArgumentParser(description="Gera os áudios do bingo com o Gemini TTS.")
    p.add_argument("--voz", default="Sulafat",
                   help="voz do Gemini (padrão: Sulafat, 'quente'; outras: Puck, Kore, Achird, Aoede…)")
    p.add_argument("--modelo", default="gemini-3.8-flash-tts",
                   help="modelo (padrão: gemini-3.8-flash-tts; mais barato: gemini-3.8-flash-lite-tts)")
    p.add_argument("--estilo", default=ESTILO_PADRAO, help="como falar, em inglês")
    p.add_argument("--so", default=None,
                   help="só estes nomes, separados por vírgula (ex.: pt-12,ja-12) para testar a voz")
    p.add_argument("--refazer", action="store_true", help="gera de novo mesmo se o arquivo já existir")
    p.add_argument("--pausa", type=float, default=7.0,
                   help="segundos entre pedidos (padrão 7, para caber no limite por minuto do plano gratuito)")
    p.add_argument("--simular", action="store_true", help="só mostra o que faria, sem chamar a API")
    args = p.parse_args()

    itens = falas()
    if args.so:
        quero = {s.strip() for s in args.so.split(",")}
        itens = [i for i in itens if i[0] in quero]
    if not args.refazer:
        itens = [i for i in itens if not (AUDIO_DIR / f"{i[0]}.wav").exists()]

    print(f"Pasta: {AUDIO_DIR}")
    print(f"Modelo: {args.modelo} · voz: {args.voz} · {len(itens)} arquivo(s) para gerar")
    if args.simular:
        for nome, texto in itens:
            print(f"  {nome}.wav  ←  {texto}")
        return

    chave = os.environ.get("GEMINI_API_KEY", "").strip()
    if not chave:
        sys.exit("Falta a chave: rode antes  export GEMINI_API_KEY=sua_chave")

    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    falhas = []
    for i, (nome, texto) in enumerate(itens, 1):
        print(f"[{i}/{len(itens)}] {nome}: {texto}")
        if not gerar_com_retentativas(nome, texto, args, chave):
            falhas.append(nome)
        time.sleep(args.pausa)

    if falhas:
        print(f"\nFaltaram {len(falhas)}: {', '.join(falhas)}. Rode de novo para tentar só esses.")
    else:
        print("\nPronto! O app já usa os áudios novos na próxima bola.")


if __name__ == "__main__":
    main()
