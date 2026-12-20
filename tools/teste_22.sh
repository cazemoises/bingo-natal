#!/bin/zsh
set -e
cd "$(dirname "$0")/.."

CHAVE="$HOME/.config/elevenlabs/chave"
if [ -z "$ELEVENLABS_API_KEY" ] && [ ! -s "$CHAVE" ]; then
  echo "Copie a chave do ElevenLabs e aperte Enter."
  read
  mkdir -p "$(dirname "$CHAVE")"
  pbpaste | tr -d '[:space:]' > "$CHAVE"
  chmod 600 "$CHAVE"
  echo "Chave salva em $CHAVE"
fi

python3 tools/gerar_audios_elevenlabs.py --voz Brian \
  --frase pt "Vinte e dois, dois patinhos na lagoa!" \
  --frase ja "22番、ニャンニャン！"

