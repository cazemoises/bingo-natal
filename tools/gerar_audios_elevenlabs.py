#!/usr/bin/env python3
"""Gera os áudios do bingo com a ElevenLabs.

Cria em ../Audio os arquivos pt-1.mp3 … pt-75.mp3, ja-1.mp3 … ja-75.mp3,
pt-bingo.mp3 e ja-bingo.mp3 (mesmos textos do gerar_audios.py).

Se já existir um áudio com o mesmo nome em outro formato (ex.: o pt-12.wav
do Gemini), ele é movido para Audio/antigos, para o app tocar o novo.

Precisa da variável de ambiente ELEVENLABS_API_KEY (crie em
https://elevenlabs.io/app/settings/api-keys). Só usa a biblioteca padrão.

Custo: ~1 crédito por caractere no eleven_v4; os 152 áudios dão ~1.700
créditos (o plano grátis tem 10 mil por mês).
"""

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import subprocess

from gerar_audios import AUDIO_DIR, falas, texto_pt

API = "https://api.elevenlabs.io"
IDIOMA = {"pt": "pt", "ja": "ja"}  # language_code (ISO 639-1) que força o idioma
OUTROS_FORMATOS = ["wav", "m4a", "aiff"]


def chamar(metodo, caminho, chave, corpo=None, query=None):
    url = API + caminho
    if query:
        url += "?" + urllib.parse.urlencode(query)
    dados = json.dumps(corpo).encode("utf-8") if corpo is not None else None
    pedido = urllib.request.Request(url, data=dados, method=metodo, headers={
        "xi-api-key": chave,
        "Content-Type": "application/json",
    })
    with urllib.request.urlopen(pedido, timeout=120) as r:
        return r.read()


def listar_vozes(chave):
    vozes = []
    token = None
    while True:
        q = {"page_size": 100}
        if token:
            q["next_page_token"] = token
        resp = json.loads(chamar("GET", "/v2/voices", chave, query=q))
        vozes += resp.get("voices", [])
        token = resp.get("next_page_token")
        if not resp.get("has_more") or not token:
            return vozes


def descrever(v):
    rotulos = v.get("labels") or {}
    extras = ", ".join(str(x) for x in rotulos.values() if x)
    return f"{v.get('name', '?'):<28} {v.get('voice_id')}  [{v.get('category', '')}] {extras}"


def achar_voz(vozes, nome_ou_id):
    for v in vozes:
        if v.get("voice_id") == nome_ou_id:
            return v
    alvo = nome_ou_id.lower()
    for v in vozes:
        if v.get("name", "").lower() == alvo or v.get("name", "").lower().startswith(alvo + " "):
            return v
    return None


def amostras(vozes, args, chave):
    """Gera e toca, para cada voz, o português normal, o fonético e o japonês."""
    pasta = AUDIO_DIR / "amostras"
    numeros = [int(x) for x in args.numeros.split(",")]
    tocar = []
    for pedida in [v.strip() for v in args.amostras.split(",") if v.strip()]:
        v = achar_voz(vozes, pedida)
        if not v:
            print(f"✗ Não achei a voz '{pedida}', pulando.")
            continue
        curto = v["name"].split(" - ")[0]
        for n in numeros:
            versoes = [
                (f"pt-{n}", texto_pt(n), f"{curto} · português escrito normal"),
                (f"pt-{n}", texto_pt(n, br=True), f"{curto} · português escrito como se fala"),
                (f"ja-{n}", next(t for nm, t in falas() if nm == f"ja-{n}"), f"{curto} · japonês"),
            ]
            for i, (nome, texto, rotulo) in enumerate(versoes):
                destino = pasta / f"{curto}-{n}-{i}.mp3"
                if args.refazer or not destino.exists():
                    print(f"gerando {rotulo}: {texto}")
                    if not gerar_um(nome, texto, v["voice_id"], args, chave, destino):
                        continue
                tocar.append((rotulo, texto, destino))

    print(f"\nTocando {len(tocar)} amostras (arquivos em {pasta}).\n")
    for rotulo, texto, arquivo in tocar:
        print(f"▶ {rotulo}: {texto}")
        subprocess.run(["afplay", str(arquivo)])
        time.sleep(0.8)

    print("\nPara gerar tudo com a voz e a grafia que você preferiu, por exemplo:")
    print("  python3 tools/gerar_audios_elevenlabs.py --voz NOME --fonetico --refazer")
    print("(sem --fonetico = português escrito normal)")


# Frase dita "antes" (não aparece no áudio) para puxar o sotaque brasileiro
CONTEXTO_BR = ("E aí, gente! Bora jogar bingo aqui no Natal, pessoal! "
               "Prestem atenção no próximo número, hein?")


def variantes(vozes, args, chave):
    """Para cada número pedido: gera tentativas diferentes, toca e pergunta qual salvar."""
    v = achar_voz(vozes, args.voz_pt or args.voz or "")
    if not v:
        sys.exit("Diga a voz com --voz NOME (a mesma que você usou para gerar tudo).")
    pasta = AUDIO_DIR / "variantes"
    for nome in [x.strip() for x in args.variantes.split(",") if x.strip()]:
        if not nome.startswith("pt-") or not nome[3:].isdigit():
            print(f"✗ '{nome}': use nomes como pt-14")
            continue
        n = int(nome[3:])
        normal = texto_pt(n).replace("quatorze", "catorze")
        fon = texto_pt(n, br=True)
        tentativas = [
            ("v4 com conversa brasileira antes", normal, "eleven_v4"),
            ("v4 fonético com conversa antes", fon, "eleven_v4"),
            ("multilingual v2", normal, "eleven_multilingual_v2"),
            ("multilingual v2 fonético", fon, "eleven_multilingual_v2"),
            ("v4 animado, com exclamação", normal.rstrip(".") + "!", "eleven_v4"),
        ]
        prontas = []
        for i, (rotulo, texto, modelo) in enumerate(tentativas, 1):
            destino = pasta / f"{nome}-{i}.mp3"
            print(f"gerando {nome} #{i} ({rotulo}): {texto}")
            try:
                ok = gerar_um(nome, texto, v["voice_id"], args, chave, destino,
                              modelo=modelo, extra={"previous_text": CONTEXTO_BR})
            except SystemExit as e:
                print(f"  (essa tentativa não funcionou: {e})")
                ok = False
            if ok:
                prontas.append((i, rotulo, texto, destino))
        if not prontas:
            continue

        while True:
            print()
            for i, rotulo, texto, arq in prontas:
                print(f"▶ {nome} #{i} · {rotulo}: {texto}")
                subprocess.run(["afplay", str(arq)])
                time.sleep(0.6)
            resp = input(f"\nQual salvar como {nome}? "
                         f"[{'/'.join(str(p[0]) for p in prontas)}], r = ouvir de novo, "
                         "Enter = manter o atual: ").strip().lower()
            if resp == "r":
                continue
            escolhida = next((p for p in prontas if str(p[0]) == resp), None)
            if escolhida:
                atual = AUDIO_DIR / f"{nome}.mp3"
                if atual.exists():
                    (AUDIO_DIR / "antigos").mkdir(exist_ok=True)
                    atual.replace(AUDIO_DIR / "antigos" / f"{nome}-anterior.mp3")
                atual.write_bytes(escolhida[3].read_bytes())
                print(f"✓ salvo: {nome}.mp3 = #{escolhida[0]} ({escolhida[1]})")
            else:
                print(f"mantive o {nome} atual")
            break


def frases(vozes, args, chave):
    """Gera frases livres (apelidos dos números etc.) em Audio/testes e toca cada uma."""
    pasta = AUDIO_DIR / "testes"
    prontas = []
    for i, (idioma, texto) in enumerate(args.frase, 1):
        if idioma not in IDIOMA:
            print(f"✗ idioma '{idioma}': use pt ou ja")
            continue
        v = achar_voz(vozes, (args.voz_pt if idioma == "pt" else args.voz_ja) or args.voz or "")
        if not v:
            sys.exit("Diga a voz com --voz NOME (ou --voz-pt / --voz-ja).")
        destino = pasta / f"{idioma}-teste-{i}.mp3"
        print(f"gerando ({v['name'].split(' - ')[0]}): {texto}")
        extra = {"previous_text": CONTEXTO_BR} if idioma == "pt" else None
        if gerar_um(f"{idioma}-teste", texto, v["voice_id"], args, chave, destino, extra=extra):
            prontas.append((texto, destino))
    for texto, arq in prontas:
        print(f"▶ {texto}  ({arq})")
        subprocess.run(["afplay", str(arq)])
        time.sleep(0.6)


def gerar_um(nome, texto, voz_id, args, chave, destino=None, modelo=None, extra=None):
    corpo = {
        "text": texto,
        "model_id": modelo or args.modelo,
        "voice_settings": {
            "stability": args.estabilidade,
            "similarity_boost": 0.75,
            "style": 0.3,
            "speed": args.velocidade,
            "use_speaker_boost": True,
        },
    }
    if "multilingual_v2" not in corpo["model_id"]:  # o v2 não aceita language_code
        corpo["language_code"] = IDIOMA[nome[:2]]
    if extra:
        corpo.update(extra)
    espera = 15
    for tentativa in range(1, 7):
        try:
            audio = chamar("POST", f"/v1/text-to-speech/{voz_id}", chave, corpo,
                           query={"output_format": "mp3_44100_128"})
            if len(audio) < 500:
                print(f"  ✗ {nome}: resposta curta demais ({len(audio)} bytes)")
                return False
            if destino is not None:
                destino.parent.mkdir(parents=True, exist_ok=True)
                destino.write_bytes(audio)
                return True
            antigos = AUDIO_DIR / "antigos"
            for ext in OUTROS_FORMATOS:
                velho = AUDIO_DIR / f"{nome}.{ext}"
                if velho.exists():
                    antigos.mkdir(exist_ok=True)
                    velho.replace(antigos / velho.name)
            (AUDIO_DIR / f"{nome}.mp3").write_bytes(audio)
            return True
        except urllib.error.HTTPError as e:
            detalhe = e.read().decode("utf-8", "replace")[:500]
            if e.code in (429, 500, 502, 503) and tentativa < 6:
                print(f"  … {nome}: HTTP {e.code}, esperando {espera}s")
                time.sleep(espera)
                espera = min(espera * 2, 120)
                continue
            print(f"  ✗ {nome}: HTTP {e.code}: {detalhe}")
            if e.code in (400, 401, 402, 403, 404, 422) or "quota" in detalhe:
                sys.exit("Parei: problema de chave, créditos, voz ou pedido. Veja a mensagem acima.")
            return False
        except urllib.error.URLError as e:
            print(f"  … {nome}: sem conexão ({e.reason}), esperando {espera}s")
            time.sleep(espera)
    return False


def main():
    p = argparse.ArgumentParser(description="Gera os áudios do bingo com a ElevenLabs.")
    p.add_argument("--listar-vozes", action="store_true", help="mostra as vozes da sua conta e sai")
    p.add_argument("--voz", help="nome ou ID da voz para os dois idiomas")
    p.add_argument("--voz-pt", help="voz só para o português (nome ou ID)")
    p.add_argument("--voz-ja", help="voz só para o japonês (nome ou ID)")
    p.add_argument("--modelo", default="eleven_v4",
                   help="modelo (padrão eleven_v4; mais barato: eleven_flash_v2_5)")
    p.add_argument("--velocidade", type=float, default=0.95, help="1 = normal (padrão 0.95)")
    p.add_argument("--estabilidade", type=float, default=0.5,
                   help="0 a 1; menor = mais expressivo, maior = mais constante (padrão 0.5)")
    p.add_argument("--so", default=None, help="só estes nomes, separados por vírgula (ex.: pt-12,ja-12)")
    p.add_argument("--idioma", choices=["pt", "ja"], help="gera só um idioma")
    p.add_argument("--refazer", action="store_true", help="gera de novo mesmo se o .mp3 já existir")
    p.add_argument("--simular", action="store_true", help="só mostra o que faria, sem chamar a API")
    p.add_argument("--fonetico", action="store_true",
                   help='português escrito como se fala no Brasil ("Bê, dôzi.")')
    p.add_argument("--amostras", metavar="VOZES",
                   help="compara vozes: gera e toca amostras (ex.: Jessica,Bella,Brian)")
    p.add_argument("--numeros", default="12,27", help="números usados nas amostras (padrão 12,27)")
    p.add_argument("--frase", nargs=2, action="append", metavar=("IDIOMA", "TEXTO"),
                   help='testa uma frase livre e toca (ex.: --frase pt "Vinte e dois, dois patinhos na lagoa!")')
    p.add_argument("--variantes", metavar="NOMES",
                   help="corrige números: gera tentativas, toca e pergunta qual salvar (ex.: pt-11,pt-14)")
    args = p.parse_args()

    itens = falas(br=args.fonetico)
    if args.so:
        quero = {s.strip() for s in args.so.split(",")}
        itens = [i for i in itens if i[0] in quero]
    if args.idioma:
        itens = [i for i in itens if i[0].startswith(args.idioma + "-")]
    if not args.refazer:
        itens = [i for i in itens if not (AUDIO_DIR / f"{i[0]}.mp3").exists()]

    caracteres = sum(len(t) for _, t in itens)
    print(f"Pasta: {AUDIO_DIR}")
    print(f"Modelo: {args.modelo} · {len(itens)} arquivo(s) · ~{caracteres} caracteres (≈ créditos)")
    if args.simular:
        for nome, texto in itens:
            print(f"  {nome}.mp3  ←  {texto}")
        return

    chave = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    arquivo_chave = Path.home() / ".config" / "elevenlabs" / "chave"
    if not chave and arquivo_chave.exists():
        chave = arquivo_chave.read_text().strip()
    if not chave:
        sys.exit("Falta a chave: rode antes  export ELEVENLABS_API_KEY=sua_chave "
                 f"(ou salve a chave no arquivo {arquivo_chave})")

    try:
        vozes = listar_vozes(chave)
    except urllib.error.HTTPError as e:
        sys.exit(f"Não consegui listar as vozes (HTTP {e.code}): {e.read().decode('utf-8', 'replace')[:400]}")

    if args.listar_vozes:
        for v in sorted(vozes, key=lambda v: v.get("name", "")):
            print(descrever(v))
        return

    if args.amostras:
        amostras(vozes, args, chave)
        return

    if args.variantes:
        variantes(vozes, args, chave)
        return

    if args.frase:
        frases(vozes, args, chave)
        return

    escolha = {}
    for idioma, pedida in (("pt", args.voz_pt or args.voz), ("ja", args.voz_ja or args.voz)):
        if not pedida:
            sys.exit("Escolha uma voz com --voz NOME (veja as opções com --listar-vozes).")
        v = achar_voz(vozes, pedida)
        if not v:
            sys.exit(f"Não achei a voz '{pedida}'. Veja as opções com --listar-vozes.")
        escolha[idioma] = v
        print(f"Voz {idioma}: {v.get('name')} ({v.get('voice_id')})")

    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    falhas = []
    for i, (nome, texto) in enumerate(itens, 1):
        print(f"[{i}/{len(itens)}] {nome}: {texto}")
        if not gerar_um(nome, texto, escolha[nome[:2]]["voice_id"], args, chave):
            falhas.append(nome)

    if falhas:
        print(f"\nFaltaram {len(falhas)}: {', '.join(falhas)}. Rode de novo para tentar só esses.")
    else:
        print("\nPronto! O app já usa os áudios novos na próxima bola.")


if __name__ == "__main__":
    main()
