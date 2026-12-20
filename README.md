# Bingo de Natal 🎄 クリスマス・ビンゴ

App macOS (SwiftUI) que sorteia o bingo de 1 a 75 e mostra tudo no projetor,
com anúncio em voz em português e em japonês.

## Como rodar

Precisa de macOS 14 ou mais novo e das Command Line Tools (ou do Xcode).
Os comandos abaixo rodam **localmente, no Terminal do seu Mac**:

```bash
cd ~/projects/bingo-natal
```

```bash
swift run -c release
```

A primeira vez demora um pouco para compilar; depois abre na hora.

## No projetor

1. Conecte o projetor. Pode espelhar a tela ou usar como tela estendida.
2. Se for tela estendida, arraste a janela do bingo para o projetor.
3. Aperte **F** para tela cheia. Tudo se ajusta ao tamanho da tela (pensado para 16:9).
4. Aperte **H** para esconder a linha de teclas, se quiser a tela limpa.
5. Deixe o volume do Mac (ou da caixa de som) alto para a voz. Ao ligar o HDMI, o Mac
   pode mandar o som para o projetor: confira em Ajustes do Sistema → Som → Saída.

Este Mac só tem portas USB‑C (Thunderbolt 3): use um cabo ou adaptador USB‑C → HDMI
(ou USB‑C → VGA em projetor antigo). Enquanto o bingo estiver aberto, a tela não apaga
e o Mac não dorme sozinho; ao fechar o app, volta ao normal.

## Teclas

| Tecla | Ação |
|---|---|
| Espaço | Sorteia a próxima bola (no automático: pausa) |
| A | Liga/desliga o modo automático |
| + / − | Aumenta/diminui o intervalo do automático (3 a 30 s, padrão 8 s) |
| B | BINGO! (pausa, fala "Bingo!", mostra confete e o banner) |
| Esc | Fecha o banner do BINGO |
| L | Repete o anúncio da última bola |
| V | Liga/desliga a voz |
| ⌘Z ou Ctrl+Z | Durante o giro, cancela o sorteio (nenhuma bola sai). Depois, desfaz a última bola. Também para a fala e desliga o automático |
| R | Reinicia o jogo (pede confirmação) |
| H | Esconde/mostra a linha de teclas |
| T | Troca o tema de cores (Natal, Daltônico, Clássico, Alto contraste) |
| P | Troca o tipo da rodada (linha, coluna, diagonal, quatro cantos, cartela cheia) |
| S | Liga/desliga a neve caindo no fundo |
| G | Liga/desliga só o som do globo girando |
| F | Tela cheia |
| ⌘Q | Fecha o app |

Durante o giro, R é ignorado e ⌘Z/Ctrl+Z cancelam o sorteio. Com o banner de BINGO aberto, o Espaço
não sorteia: aperte Esc primeiro.

## Touch Bar

Nos MacBook Pro com Touch Bar, os controles aparecem lá, com um ícone para cada um:
Sortear/Pausar, Automático, − intervalo +, BINGO! e Repetir. Em
**Mais** (⋯) ficam Desfazer, Rodada, Globo (som do giro), Tema e Reiniciar. Voz, tela cheia e dicas ficam nas teclas V, F e H. Os botões mudam conforme o
jogo: Sortear vira Pausar no automático, e o ícone da voz mostra se ela está ligada.

## Rodadas

Acima do quadro aparece o número da rodada e o que vale para ganhar, com um
desenho da cartela mostrando as casas (o ★ do meio é livre). A tecla **P** troca
entre Linha, Coluna, Diagonal, Quatro cantos e Cartela cheia. Ao reiniciar (**R**)
o número da rodada sobe. Tudo fica salvo.

## Neve

Flocos caem atrás do quadro em três profundidades (pequenos e desfocados ao
longe, grandes e mais rápidos perto), girando e levados por um vento que muda devagar. A tecla **S** liga ou desliga, e a escolha fica salva.

## Temas de cores

A tecla **T** troca o tema, e o escolhido fica salvo:

- **Natal** (padrão): azul de inverno, vermelho, creme, verde-pinheiro e dourado.
- **Daltônico**: paleta Okabe-Ito (azul, laranja, branco, verde-azulado e amarelo),
  feita para ser distinguível nos tipos mais comuns de daltonismo. As cores também
  diferem em claro e escuro, e a letra de cada linha continua visível.
- **Clássico**: as cores tradicionais do bingo, sem brilho.
- **Alto contraste**: fundo preto e cores claras com texto preto, para quem enxerga pior.

## Voz

Cada bola é anunciada em português ("Bê, 12") e depois em japonês ("ビー、12番").

### Som do globo

Durante o giro toca um rolar grave e abafado de bolinhas, com batidas que desaceleram junto com os
números na tela, e quando a bola aparece toca um "plim-plim" de sino, logo antes
da voz. No **BINGO!** toca um arpejo de sinos com guizos de trenó e depois a voz.
Os sons são gerados pelo próprio app (não há arquivos de som). A tecla **G**
desliga só o som do globo girando; a tecla **V** desliga a voz e todos os sons.

### Vozes do Mac

Se a voz de um idioma não estiver instalada, o app só pula essa parte. Para
instalar a voz japonesa (Kyoko) ou deixar as vozes menos robóticas:

1. Ajustes do Sistema → **Acessibilidade** → **Conteúdo Falado**.
2. Em **Voz do Sistema**, clique em **Gerenciar Vozes…**.
3. Em **Japonês**, marque **Kyoko** (de preferência a versão **Aprimorada** ou **Premium**).
4. Em **Português (Brasil)**, marque **Luciana** Aprimorada/Premium.

O app escolhe sozinho a voz de melhor qualidade instalada para cada idioma.

### Áudios gravados (opcional, soa bem mais natural)

O app procura arquivos gravados na pasta `Audio/` do projeto
(`~/projects/bingo-natal/Audio`). Se o arquivo existir, ele toca o arquivo;
se não existir, usa a voz do Mac. Dá para misturar.

Nomes esperados (`.wav`, `.mp3`, `.m4a` ou `.aiff`):

- `pt-1.wav` … `pt-75.wav`: português, por exemplo "Bê, 12"
- `ja-1.wav` … `ja-75.wav`: japonês, por exemplo "ビー、12番"
- `pt-bingo.wav` e `ja-bingo.wav`: "Bingo!" e "ビンゴ！"

Letras em português: B = "Bê", I = "Í", N = "Ene", G = "Gê", O = "Ó".
Em japonês: ビー, アイ, エヌ, ジー, オー.

Os arquivos são procurados a cada fala, então dá para colocar novos com o app aberto.

### Gerar os áudios com a ElevenLabs (melhor qualidade)

O script `tools/gerar_audios_elevenlabs.py` gera os 152 áudios em `.mp3`. Eles
gastam uns 1.700 créditos, e o plano grátis tem 10 mil por mês. Se já existir
um `.wav` com o mesmo nome (do Gemini), ele vai para `Audio/antigos`.

1. Crie uma conta e uma chave em https://elevenlabs.io/app/settings/api-keys.
2. Rode localmente, no Terminal do seu Mac, trocando `sua_chave` pela chave:

```bash
cd ~/projects/bingo-natal
```

```bash
export ELEVENLABS_API_KEY=sua_chave
```

Veja as vozes disponíveis na sua conta:

```bash
python3 tools/gerar_audios_elevenlabs.py --listar-vozes
```

Compare vozes de uma vez: o script gera e toca, para cada voz, o português
escrito normal ("Bê, doze."), o português escrito como se fala no Brasil
("Bê, dôzi.") e o japonês, com as bolas 12 e 27. Gasta uns 50 créditos por voz.

```bash
python3 tools/gerar_audios_elevenlabs.py --amostras Jessica,Bella,Brian
```

Depois gere todos com a voz escolhida. Use `--fonetico` se a versão "como se fala" soou melhor:

```bash
python3 tools/gerar_audios_elevenlabs.py --voz Jessica --fonetico --refazer
```

Se algum número sair com pronúncia errada (por exemplo, sotaque de Portugal),
o modo `--variantes` gera 4 tentativas diferentes para cada um, toca todas e
pergunta qual salvar. A anterior vai para `Audio/antigos`:

```bash
python3 tools/gerar_audios_elevenlabs.py --voz Brian --variantes pt-11,pt-14,pt-15
```

Também dá para usar uma voz em cada idioma (`--voz-pt` e `--voz-ja`), gerar
só um idioma (`--idioma pt`) e ajustar `--velocidade` (1 = normal).

### Gerar os áudios com o Gemini (Google AI Studio)

O script `tools/gerar_audios.py` cria os 152 arquivos de uma vez, usando o
TTS do Gemini. Ele só precisa do Python que já vem no Mac.

1. Crie uma chave em https://aistudio.google.com/apikey (a API do Gemini tem
   cota própria, separada da assinatura Google AI Pro; o plano gratuito pode
   ter limite por minuto, e o script espera e tenta de novo sozinho).
2. Rode localmente, no Terminal do seu Mac, trocando `sua_chave` pela chave:

```bash
cd ~/projects/bingo-natal
```

```bash
export GEMINI_API_KEY=sua_chave
```

Primeiro teste a voz com uma bola só e escute os arquivos `Audio/pt-12.wav` e `Audio/ja-12.wav`:

```bash
python3 tools/gerar_audios.py --so pt-12,ja-12
```

Se gostar, gere todos (os que já existem são pulados):

```bash
python3 tools/gerar_audios.py
```

Para trocar a voz e refazer o teste (vozes: Sulafat, Puck, Kore, Achird, Aoede, Charon…):

```bash
python3 tools/gerar_audios.py --voz Puck --so pt-12,ja-12 --refazer
```

Se parar no meio, é só rodar de novo: ele continua de onde parou. Para ver a
lista do que seria gerado sem gastar nada, use `--simular`.

## O jogo não se perde

As bolas sorteadas são salvas a cada mudança. Se o app fechar no meio da festa,
é só abrir de novo que o jogo continua de onde parou. Por isso, aperte **R**
antes de começar uma rodada nova.

## Como funciona o sorteio

O número é escolhido com `randomElement(using:)` e o `SystemRandomNumberGenerator`
(o gerador seguro do sistema), só entre as bolas que ainda não saíram. Nunca repete.

## Versão para navegador (Windows)

A pasta `web/` tem o mesmo bingo numa página só (`index.html`), com as mesmas
vozes em `web/audio`, para rodar no Chrome ou no Edge em qualquer computador.
As instruções para quem for usar estão em `web/LEIA-ME.txt`. Se gerar vozes
novas, copie os `.mp3` de `Audio/` para `web/audio/` antes de zipar a pasta.
A Touch Bar não existe nessa versão; todo o resto funciona pelas mesmas teclas
(no Windows, Ctrl+Z desfaz).

No celular e no tablet a mesma página mostra botões de toque (Sortear, Auto,
BINGO, Desfazer e Mais). Com a tela em pé, a cartela fica em colunas B-I-N-G-O.
Publicada em https://cazemoises.github.io/bingo-natal/ (GitHub Pages, branch main).
