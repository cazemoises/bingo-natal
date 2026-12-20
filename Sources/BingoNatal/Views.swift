import SwiftUI

// MARK: - Tela principal

struct ContentView: View {
    @EnvironmentObject private var game: BingoGame

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = geo.size.width
            let pad = w * 0.022
            let leftW = w * 0.31
            ZStack {
                LinearGradient(
                    colors: [Palette.bgTop, Palette.bgBottom],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                if game.snowOn && !BingoGame.snapshotMode {
                    SnowView().ignoresSafeArea().allowsHitTesting(false)
                }

                HStack(spacing: pad) {
                    LeftPanel(h: h)
                        .frame(width: leftW)
                    BoardView(h: h)
                }
                .padding(.horizontal, pad)
                .padding(.vertical, h * 0.035)

                if game.showBingo {
                    Confetti()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                    // O banner fica por cima da bola, deixando o painel livre pra conferir
                    HStack {
                        BingoBanner(h: h)
                            .frame(width: leftW)
                            .padding(.leading, pad)
                        Spacer()
                    }
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }

                if let toast = game.toast {
                    VStack {
                        Text(toast)
                            .font(.system(size: h * 0.03, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, h * 0.03)
                            .padding(.vertical, h * 0.012)
                            .background(Capsule().fill(Palette.cream))
                            .padding(.top, h * 0.02)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .id(game.theme) // recria a tela inteira com as cores do tema novo
        }
        .onAppear {
            let g = game
            KeyboardMonitor.install { g.handle($0) }
            TouchBarController.shared.install(game: g)
        }
        .alert("Reiniciar o bingo?", isPresented: $game.confirmReset) {
            Button("Reiniciar", role: .destructive) { game.reset() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Todas as bolas sorteadas serão apagadas.")
        }
    }
}

// MARK: - Painel da esquerda (bola atual)

struct LeftPanel: View {
    @EnvironmentObject private var game: BingoGame
    let h: CGFloat

    var body: some View {
        VStack(spacing: h * 0.014) {
            VStack(spacing: h * 0.004) {
                Text("BINGO DE NATAL")
                    .font(.system(size: h * 0.052, weight: .black, design: .rounded))
                    .foregroundStyle(Palette.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("クリスマス・ビンゴ")
                    .font(.system(size: h * 0.03, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer(minLength: 0)
            BallStage(size: h * 0.38)
            Spacer(minLength: 0)
            RecentBalls(size: h * 0.085)
            StatusView(h: h)
        }
        .foregroundStyle(.white)
    }
}

struct BallStage: View {
    @EnvironmentObject private var game: BingoGame
    let size: CGFloat

    var body: some View {
        VStack(spacing: size * 0.06) {
            ZStack {
                if game.isRolling {
                    SpinningRing(size: size * 1.12,
                                 color: game.rollingNumber.map { Column.of($0).color } ?? .white)
                }
                if let n = game.rollingNumber {
                    BallView(number: n, size: size)
                        .rotationEffect(.degrees(game.rollingTilt))
                        .scaleEffect(0.92)
                } else if let n = game.drawn.last {
                    IdleBall(number: n, size: size, tick: game.announceTick)
                        .id(n)
                        // entra caindo de cima e quica (o spring vem do sorteio)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.4)
                                .combined(with: .offset(y: -size * 0.3))
                                .combined(with: .opacity),
                            removal: .opacity))
                } else {
                    PlaceholderBall(size: size)
                }
            }
            .frame(width: size * 1.15, height: size * 1.15)

            Group {
                if game.isRolling {
                    Text("Sorteando…   抽選中…")
                } else if game.drawn.isEmpty {
                    Text("Pronto pra começar · 準備OK")
                } else {
                    Text("\(game.drawn.count)ª bola · \(game.drawn.count)個目")
                }
            }
            .font(.system(size: size * 0.09, weight: .bold, design: .rounded))
            .foregroundStyle(Palette.cream)
        }
    }
}

/// Bola atual parada: balança e flutua devagar; dá um pulinho a cada anúncio repetido.
struct IdleBall: View {
    let number: Int
    let size: CGFloat
    let tick: Int

    private struct Hop {
        var y: CGFloat = 0
        var scale: CGFloat = 1
    }

    // Balanço contínuo com animações repetidas (o sistema desenha todo quadro).
    // Antes usava TimelineView, que o macOS podia desacelerar para 1 quadro/s.
    @State private var rocking = false
    @State private var floating = false

    var body: some View {
        BallView(number: number, size: size)
            .shadow(color: .black.opacity(0.45), radius: size * 0.05, y: size * 0.03)
            .rotationEffect(.degrees(rocking ? 2.5 : -2.5))
            .offset(y: floating ? -size * 0.012 : size * 0.012)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.9).repeatForever(autoreverses: true)) { rocking = true }
                withAnimation(.easeInOut(duration: 1.95).repeatForever(autoreverses: true)) { floating = true }
            }
        .keyframeAnimator(initialValue: Hop(), trigger: tick) { content, hop in
            content
                .scaleEffect(hop.scale)
                .offset(y: hop.y)
        } keyframes: { _ in
            KeyframeTrack(\.y) {
                CubicKeyframe(-size * 0.07, duration: 0.18)
                SpringKeyframe(0, duration: 0.5, spring: .bouncy)
            }
            KeyframeTrack(\.scale) {
                CubicKeyframe(1.06, duration: 0.18)
                SpringKeyframe(1, duration: 0.5, spring: .bouncy)
            }
        }
    }
}

struct BallView: View {
    let number: Int
    let size: CGFloat

    var body: some View {
        let col = Column.of(number)
        ZStack {
            Circle().fill(col.color)
            // brilho
            Circle().fill(RadialGradient(colors: [.white.opacity(0.32), .clear],
                                         center: UnitPoint(x: 0.3, y: 0.25),
                                         startRadius: 0, endRadius: size * 0.55))
            // sombra nas bordas (volume)
            Circle().fill(RadialGradient(colors: [.clear, .black.opacity(0.35)],
                                         center: .center,
                                         startRadius: size * 0.3, endRadius: size * 0.5))
            Circle()
                .fill(Palette.ballCore)
                .overlay(Circle().stroke(.black.opacity(0.15), lineWidth: max(1, size * 0.01)))
                .frame(width: size * 0.64, height: size * 0.64)
            VStack(spacing: -size * 0.03) {
                Text(col.letter)
                    .font(.system(size: size * 0.13, weight: .heavy, design: .rounded))
                    .foregroundStyle(col.ink)
                Text("\(number)")
                    .font(.system(size: size * 0.30, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.black)
            }
        }
        .frame(width: size, height: size)
    }
}

struct PlaceholderBall: View {
    let size: CGFloat
    var body: some View {
        Circle()
            .fill(Palette.cream.opacity(0.05))
            .overlay(Circle().stroke(Palette.cream.opacity(0.3), style: StrokeStyle(lineWidth: 3, dash: [10, 8])))
            .overlay(
                Text("?")
                    .font(.system(size: size * 0.4, weight: .black, design: .rounded))
                    .foregroundStyle(Palette.cream.opacity(0.35))
            )
            .frame(width: size, height: size)
    }
}

struct SpinningRing: View {
    let size: CGFloat
    let color: Color

    @State private var turning = false

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.65)
            .stroke(AngularGradient(colors: [color.opacity(0), color], center: .center),
                    style: StrokeStyle(lineWidth: size * 0.025, lineCap: .round))
            .rotationEffect(.degrees(turning ? 360 : 0))
            .frame(width: size, height: size)
            .onAppear {
                withAnimation(.linear(duration: 0.7).repeatForever(autoreverses: false)) { turning = true }
            }
    }
}

struct RecentBalls: View {
    @EnvironmentObject private var game: BingoGame
    let size: CGFloat

    var body: some View {
        // As 5 últimas, a mais nova primeiro (já entra assim que aparece).
        // Não muda durante o giro, então cancelar não mexe na fila.
        let recent = Array(game.drawn.suffix(5).reversed())
        VStack(spacing: size * 0.2) {
            Text("Últimas · 最近の番号")
                .font(.system(size: size * 0.3, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.cream.opacity(0.7))
            HStack(spacing: size * 0.2) {
                ForEach(recent, id: \.self) { n in
                    BallView(number: n, size: size)
                        .overlay {
                            // marca a mais nova
                            if n == recent.first {
                                Circle().stroke(Palette.cream, lineWidth: size * 0.05).padding(-size * 0.07)
                            }
                        }
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: size)
        }
    }
}

struct StatusView: View {
    @EnvironmentObject private var game: BingoGame
    let h: CGFloat

    var body: some View {
        VStack(spacing: h * 0.012) {
            HStack(alignment: .firstTextBaseline, spacing: h * 0.01) {
                Text("\(game.drawn.count)")
                    .font(.system(size: h * 0.045, weight: .black, design: .rounded))
                    .monospacedDigit()
                Text("de 75 · faltam \(BingoGame.total - game.drawn.count)")
                    .font(.system(size: h * 0.024, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.cream.opacity(0.8))
                Image(systemName: game.voiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.system(size: h * 0.022))
                    .foregroundStyle(.white.opacity(game.voiceOn ? 0.7 : 0.35))
            }

            if game.autoMode {
                AutoProgress(h: h)
            } else if game.isFinished {
                Text("Todas as bolas saíram! · 全部出ました")
                    .font(.system(size: h * 0.02, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.gold)
            } else {
                Text("MODO MANUAL")
                    .font(.system(size: h * 0.02, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.cream.opacity(0.55))
            }

            if game.showHints {
                Text("Espaço sortear · A auto (\(Int(game.autoInterval))s +/−) · B bingo · L repetir · V voz · ⌘Z/Ctrl+Z desfazer · R reiniciar · T tema · P rodada · S neve · G globo · H esconder")
                    .font(.system(size: h * 0.016, weight: .medium, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.25)
                    .foregroundStyle(Palette.cream.opacity(0.4))
            }
        }
    }
}

struct AutoProgress: View {
    @EnvironmentObject private var game: BingoGame
    let h: CGFloat

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { ctx in
            let left = game.nextDrawAt.map { max(0, $0.timeIntervalSince(ctx.date)) }
            let fraction = left.map { min(1, max(0, 1 - $0 / game.currentWait)) } ?? 1
            VStack(spacing: h * 0.008) {
                Text(left.map { "AUTOMÁTICO · próxima em \(Int(ceil($0)))s" } ?? "AUTOMÁTICO · sorteando…")
                    .font(.system(size: h * 0.018, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.pineLight)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.12))
                        Capsule().fill(Palette.pineLight).frame(width: g.size.width * fraction)
                    }
                }
                .frame(height: h * 0.01)
            }
        }
    }
}

// MARK: - Painel das 75 bolas

struct BoardView: View {
    @EnvironmentObject private var game: BingoGame
    let h: CGFloat

    var body: some View {
        GeometryReader { geo in
            let gap = geo.size.width * 0.005
            let header = h * 0.13
            let cellW = (geo.size.width - gap * 15) / 16
            let cellH = min((geo.size.height - header - gap * 4) / 5, cellW * 1.45)
            let latest = game.latest
            VStack(spacing: h * 0.03) {
            RoundHeader(h: h)
            VStack(spacing: gap) {
                ForEach(Column.allCases) { col in
                    HStack(spacing: gap) {
                        LetterCell(column: col, width: cellW, height: cellH)
                        ForEach(Array(col.numbers), id: \.self) { n in
                            NumberCell(number: n, column: col,
                                       drawn: game.isDrawn(n),
                                       isLatest: n == latest,
                                       width: cellW, height: cellH)
                        }
                    }
                    .zIndex(latest.map { Column.of($0) == col ? 1 : 0 } ?? 0)
                }
            }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// Acima do quadro: número da rodada, o que vale, e um desenho da cartela.
struct RoundHeader: View {
    @EnvironmentObject private var game: BingoGame
    let h: CGFloat

    var body: some View {
        HStack(spacing: h * 0.025) {
            PatternGrid(cells: game.roundType.cells, size: h * 0.1)
            VStack(alignment: .leading, spacing: h * 0.002) {
                Text("RODADA \(game.roundNumber) · 第\(game.roundNumber)ラウンド")
                    .font(.system(size: h * 0.024, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.cream.opacity(0.7))
                Text("\(game.roundType.name) · \(game.roundType.nameJA)")
                    .font(.system(size: h * 0.05, weight: .black, design: .rounded))
                    .foregroundStyle(Palette.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .animation(.easeOut(duration: 0.25), value: game.roundType)
    }
}

/// Cartela 5×5 em miniatura com as casas que valem pintadas (o centro é livre: ★)
struct PatternGrid: View {
    let cells: Set<Int>
    let size: CGFloat

    var body: some View {
        let gap = size * 0.05
        let cell = (size - gap * 4) / 5
        VStack(spacing: gap) {
            ForEach(0..<5, id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(0..<5, id: \.self) { c in
                        let i = r * 5 + c
                        RoundedRectangle(cornerRadius: cell * 0.2)
                            .fill(cells.contains(i) ? Palette.gold : Palette.cream.opacity(0.14))
                            .overlay {
                                if i == 12 {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: cell * 0.55))
                                        .foregroundStyle(cells.contains(i) ? .black.opacity(0.6) : Palette.cream.opacity(0.6))
                                }
                            }
                            .frame(width: cell, height: cell)
                    }
                }
            }
        }
        .frame(width: size, height: size)
    }
}

struct LetterCell: View {
    let column: Column
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let side = min(width, height)
        RoundedRectangle(cornerRadius: side * 0.18)
            .fill(column.color.gradient)
            .overlay(
                Text(column.letter)
                    .font(.system(size: side * 0.62, weight: .black, design: .rounded))
                    .foregroundStyle(column.textOnColor)
            )
            .frame(width: width, height: height)
    }
}

struct NumberCell: View {
    let number: Int
    let column: Column
    let drawn: Bool
    let isLatest: Bool
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let side = min(width, height)
        let corner = side * 0.18
        ZStack {
            RoundedRectangle(cornerRadius: corner)
                .fill(drawn ? column.color : Palette.cream.opacity(0.05))
            RoundedRectangle(cornerRadius: corner)
                .stroke(drawn ? Color.clear : Palette.cream.opacity(0.14), lineWidth: 1)
            Text("\(number)")
                .font(.system(size: side * 0.56, weight: drawn ? .black : .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .foregroundStyle(drawn ? column.textOnColor : Palette.cream.opacity(Theme.current.undrawnOpacity))
        }
        .frame(width: width, height: height)
        .overlay { if isLatest { PulseRing(cornerRadius: corner) } }
        .shadow(color: isLatest ? .black.opacity(0.5) : .clear, radius: isLatest ? side * 0.12 : 0, y: isLatest ? side * 0.05 : 0)
        .scaleEffect(isLatest ? 1.15 : 1)
        .zIndex(isLatest ? 1 : 0)
    }
}

struct PulseRing: View {
    let cornerRadius: CGFloat

    @State private var bright = false

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .stroke(Palette.cream.opacity(bright ? 1 : 0.6), lineWidth: bright ? 5 : 3)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) { bright = true }
            }
    }
}

// MARK: - BINGO!

struct BingoBanner: View {
    let h: CGFloat

    var body: some View {
        VStack(spacing: h * 0.012) {
            Text("BINGO!")
                .font(.system(size: h * 0.13, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.3)
            Text("ビンゴ！")
                .font(.system(size: h * 0.06, weight: .black))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            Text("Conferindo a cartela…\nカード確認中…")
                .font(.system(size: h * 0.028, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
                .opacity(0.9)
            Text("Esc para continuar o jogo")
                .font(.system(size: h * 0.016, weight: .medium, design: .rounded))
                .opacity(0.6)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, h * 0.05)
        .padding(.vertical, h * 0.04)
        .background(
            RoundedRectangle(cornerRadius: h * 0.03)
                .fill(LinearGradient(colors: [Palette.christmasRed, Palette.christmasRedDark],
                                     startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.6), radius: 30)
        )
        .overlay(
            RoundedRectangle(cornerRadius: h * 0.03)
                .stroke(Palette.gold, lineWidth: 4)
        )
    }
}

struct Confetti: View {
    private struct Piece {
        let x, speed, phase, size, spin: Double
        let color: Color
    }

    @State private var start = Date()
    @State private var pieces: [Piece] = (0..<150).map { _ in
        Piece(x: .random(in: 0...1),
              speed: .random(in: 0.12...0.3),
              phase: .random(in: 0...1.2),
              size: .random(in: 7...15),
              spin: .random(in: 1...4),
              color: Palette.confetti.randomElement()!)
    }

    var body: some View {
        TimelineView(.animation) { ctx in
            Canvas { gc, size in
                let t = ctx.date.timeIntervalSince(start)
                for p in pieces {
                    let y = ((p.phase + t * p.speed).truncatingRemainder(dividingBy: 1.2) - 0.1) * size.height
                    let x = p.x * size.width + sin(t * p.spin + p.phase * 6) * 20
                    var g = gc
                    g.translateBy(x: x, y: y)
                    g.rotate(by: .radians(t * p.spin))
                    g.fill(Path(CGRect(x: -p.size / 2, y: -p.size / 4, width: p.size, height: p.size / 2)),
                           with: .color(p.color))
                }
            }
        }
    }
}

// MARK: - Paleta de Natal (sóbria, com bom contraste no projetor)

enum Palette {
    static var bgTop: Color { Theme.current.bgTop }
    static var bgBottom: Color { Theme.current.bgBottom }
    static let cream = Color(red: 0.95, green: 0.91, blue: 0.82)
    static let ballCore = Color(red: 0.98, green: 0.96, blue: 0.91)
    static let gold = Color(red: 0.85, green: 0.68, blue: 0.32)
    static let pineLight = Color(red: 0.42, green: 0.68, blue: 0.48)
    static let christmasRed = Color(red: 0.62, green: 0.13, blue: 0.15)
    static let christmasRedDark = Color(red: 0.42, green: 0.06, blue: 0.09)
    static let confetti: [Color] = [
        christmasRed, Color(red: 0.16, green: 0.45, blue: 0.29), gold, cream,
        Color(red: 0.33, green: 0.50, blue: 0.68),
    ]
}
