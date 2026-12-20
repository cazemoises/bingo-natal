import SwiftUI
import AppKit

enum Column: Int, CaseIterable, Identifiable {
    case b, i, n, g, o

    var id: Int { rawValue }
    var letter: String { ["B", "I", "N", "G", "O"][rawValue] }
    /// Como a voz em português deve pronunciar a letra
    var spokenPT: String { ["Bê", "Í", "Ene", "Gê", "Ó"][rawValue] }
    /// Como a voz em japonês deve pronunciar a letra
    var spokenJA: String { ["ビー", "アイ", "エヌ", "ジー", "オー"][rawValue] }
    var numbers: ClosedRange<Int> { (rawValue * 15 + 1)...(rawValue * 15 + 15) }

    static func of(_ number: Int) -> Column { Column(rawValue: (number - 1) / 15) ?? .o }

    var color: Color { Theme.current.colors[rawValue] }
    /// Cor do texto em cima da cor da coluna
    var textOnColor: Color { Theme.current.darkText[rawValue] ? .black : .white }
    /// Cor da letra dentro do miolo claro da bola
    var ink: Color { Theme.current.ink[rawValue] }
}

/// Temas de cores (tecla T). O escolhido fica salvo.
enum Theme: String, CaseIterable {
    case natal, daltonico, classico, altoContraste

    /// Tema em uso; o ContentView é recriado quando ele muda.
    static var current: Theme = .natal

    var name: String {
        switch self {
        case .natal: "Natal · クリスマス"
        case .daltonico: "Daltônico · 色覚サポート"
        case .classico: "Clássico · クラシック"
        case .altoContraste: "Alto contraste · ハイコントラスト"
        }
    }

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r, green: g, blue: b)
    }

    /// B, I, N, G, O
    var colors: [Color] {
        switch self {
        // azul de inverno, vermelho Natal, creme (neve), verde-pinheiro, dourado
        case .natal: [Self.rgb(0.25, 0.43, 0.64), Self.rgb(0.70, 0.16, 0.18), Self.rgb(0.93, 0.89, 0.80),
                      Self.rgb(0.16, 0.45, 0.29), Self.rgb(0.85, 0.68, 0.32)]
        // Azul-escuro, vermelhão, lilás, verde-azulado, amarelo: escolhidas por
        // simulação (Machado 2009) para ficarem distintas na protanopia,
        // deuteranopia e tritanopia (menor ΔE entre colunas ≈ 31)
        case .daltonico: [Self.rgb(0.10, 0.25, 0.62), Self.rgb(0.84, 0.37, 0.00), Self.rgb(0.70, 0.60, 0.95),
                          Self.rgb(0.00, 0.62, 0.45), Self.rgb(0.94, 0.89, 0.26)]
        case .classico: [Self.rgb(0.13, 0.42, 0.85), Self.rgb(0.84, 0.18, 0.20), Self.rgb(0.84, 0.85, 0.88),
                         Self.rgb(0.10, 0.60, 0.30), Self.rgb(0.97, 0.77, 0.15)]
        case .altoContraste: [Self.rgb(0.40, 0.68, 1.00), Self.rgb(1.00, 0.45, 0.45), Self.rgb(1.00, 1.00, 1.00),
                              Self.rgb(0.40, 0.92, 0.50), Self.rgb(1.00, 0.86, 0.20)]
        }
    }

    /// true = texto preto em cima da cor
    var darkText: [Bool] {
        switch self {
        case .natal, .classico: [false, false, true, false, true]
        case .daltonico: [false, true, true, true, true]
        case .altoContraste: [true, true, true, true, true]
        }
    }

    var ink: [Color] {
        switch self {
        case .natal: [colors[0], colors[1], Self.rgb(0.45, 0.40, 0.32), colors[3], Self.rgb(0.62, 0.45, 0.12)]
        case .daltonico: [colors[0], Self.rgb(0.70, 0.28, 0.00), Self.rgb(0.45, 0.33, 0.70),
                          Self.rgb(0.00, 0.48, 0.35), Self.rgb(0.55, 0.50, 0.05)]
        case .classico: [colors[0], colors[1], Self.rgb(0.42, 0.43, 0.46), colors[3], Self.rgb(0.72, 0.50, 0.0)]
        case .altoContraste: [Self.rgb(0.05, 0.30, 0.70), Self.rgb(0.70, 0.08, 0.08), .black,
                              Self.rgb(0.05, 0.45, 0.15), Self.rgb(0.55, 0.40, 0.0)]
        }
    }

    var bgTop: Color {
        switch self {
        case .natal: Self.rgb(0.05, 0.07, 0.09)
        case .daltonico, .classico: Self.rgb(0.05, 0.06, 0.10)
        case .altoContraste: .black
        }
    }

    var bgBottom: Color {
        switch self {
        case .natal: Self.rgb(0.04, 0.10, 0.07)
        case .daltonico, .classico: Self.rgb(0.04, 0.07, 0.09)
        case .altoContraste: .black
        }
    }

    /// Opacidade dos números que ainda não saíram
    var undrawnOpacity: Double { self == .altoContraste ? 0.55 : 0.42 }
}

/// Tipo da rodada (tecla P): o que vale para ganhar.
enum RoundType: String, CaseIterable {
    case linha, coluna, diagonal, cantos, cheia

    var name: String {
        switch self {
        case .linha: "Linha"
        case .coluna: "Coluna"
        case .diagonal: "Diagonal"
        case .cantos: "Quatro cantos"
        case .cheia: "Cartela cheia"
        }
    }

    var nameJA: String {
        switch self {
        case .linha: "横一列"
        case .coluna: "縦一列"
        case .diagonal: "斜め一列"
        case .cantos: "四隅"
        case .cheia: "全部"
        }
    }

    /// Casas do desenho de exemplo (linha * 5 + coluna) numa cartela 5×5
    var cells: Set<Int> {
        switch self {
        case .linha: Set(10..<15)
        case .coluna: Set([2, 7, 12, 17, 22])
        case .diagonal: Set([0, 6, 12, 18, 24])
        case .cantos: Set([0, 4, 20, 24])
        case .cheia: Set(0..<25)
        }
    }
}

@MainActor
final class BingoGame: ObservableObject {
    static let total = 75

    @Published private(set) var drawn: [Int] = []
    @Published private(set) var rollingNumber: Int?
    @Published private(set) var isRolling = false
    /// Inclinação aleatória da bola durante o giro
    @Published private(set) var rollingTilt: Double = 0
    @Published private(set) var autoMode = false
    @Published private(set) var nextDrawAt: Date?
    @Published private(set) var currentWait: Double = 8
    @Published var autoInterval: Double = 8
    @Published var voiceOn = true
    @Published private(set) var rattleOn = true
    @Published var showHints = true
    @Published private(set) var snowOn = true
    @Published private(set) var roundType: RoundType = .linha
    @Published private(set) var roundNumber = 1
    /// true só ao gerar a imagem de conferência (--snapshot)
    static var snapshotMode = false
    @Published var showBingo = false
    @Published var confirmReset = false
    @Published private(set) var theme: Theme = .natal
    /// Aumenta a cada anúncio repetido (a bola dá um pulinho)
    @Published private(set) var announceTick = 0
    /// Aviso rápido no alto da tela (ex.: nome do tema)
    @Published private(set) var toast: String?
    private var toastTask: Task<Void, Never>?

    /// Tempo dos números passando; com o spring da revelação, fecha ~2,2s
    let rollDuration: Double = 1.9

    private let speaker = Speaker()
    private let sounds = SoundFX()
    private var autoTask: Task<Void, Never>?
    /// Identifica o giro em andamento; muda ao cancelar, e o giro antigo para sozinho
    private var rollID = 0
    private let storageKey = "bingo.drawn"
    private let themeKey = "bingo.theme"
    private let snowKey = "bingo.snow"
    private let rattleKey = "bingo.rattle"
    private let roundTypeKey = "bingo.roundType"
    private let roundNumberKey = "bingo.roundNumber"

    init() {
        if let raw = UserDefaults.standard.string(forKey: themeKey), let saved = Theme(rawValue: raw) {
            theme = saved
        }
        Theme.current = theme
        let d = UserDefaults.standard
        if d.object(forKey: snowKey) != nil { snowOn = d.bool(forKey: snowKey) }
        if d.object(forKey: rattleKey) != nil { rattleOn = d.bool(forKey: rattleKey) }
        if let raw = d.string(forKey: roundTypeKey), let saved = RoundType(rawValue: raw) { roundType = saved }
        roundNumber = max(1, d.integer(forKey: roundNumberKey))
        // Recupera o jogo se o app fechar no meio (alguém tropeçou no cabo…)
        if let saved = UserDefaults.standard.array(forKey: storageKey) as? [Int] {
            var seen = Set<Int>()
            drawn = saved.filter { (1...Self.total).contains($0) && seen.insert($0).inserted }
        }
    }

    var remaining: [Int] {
        let set = Set(drawn)
        return (1...Self.total).filter { !set.contains($0) }
    }
    var isFinished: Bool { drawn.count >= Self.total }
    /// Última bola revelada (nil enquanto está girando)
    var latest: Int? { isRolling ? nil : drawn.last }
    func isDrawn(_ n: Int) -> Bool { drawn.contains(n) }

    // MARK: - Sorteio

    func drawNext() {
        guard !isRolling, !showBingo, !isFinished else { return }
        Task { await performDraw() }
    }

    private func performDraw() async {
        guard !isRolling, !isFinished else { return }
        let pool = remaining
        // SystemRandomNumberGenerator: gerador seguro do sistema
        var rng = SystemRandomNumberGenerator()
        guard let chosen = pool.randomElement(using: &rng) else { return }

        speaker.stop()
        rollID += 1
        let myRoll = rollID
        rollingNumber = pool.randomElement(using: &rng)
        isRolling = true
        if voiceOn && rattleOn { sounds.playRattle() } // chacoalhar do globo, no ritmo do giro

        // "Globo girando": números passando rápido e desacelerando
        var elapsed = 0.0
        var step = 0.045
        var last: Int?
        while elapsed < rollDuration {
            guard rollID == myRoll else { return } // cancelado (⌘Z / Ctrl+Z)
            var candidate = pool.randomElement(using: &rng) ?? chosen
            if pool.count > 1, candidate == last { candidate = pool.randomElement(using: &rng) ?? chosen }
            rollingNumber = candidate
            last = candidate
            withAnimation(.easeOut(duration: step)) {
                rollingTilt = Double.random(in: -14...14, using: &rng)
            }
            try? await Task.sleep(for: .seconds(step))
            elapsed += step
            step = min(step * 1.14, 0.35)
        }
        guard rollID == myRoll else { return }

        withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
            rollingNumber = nil
            rollingTilt = 0
            drawn.append(chosen)
            isRolling = false
        }
        save()
        if voiceOn {
            sounds.playChime() // "plim-plim" da bola saindo, e logo depois a voz
            try? await Task.sleep(for: .milliseconds(380))
            if !isRolling, drawn.last == chosen { speaker.announce(chosen) }
        }
        if isFinished { stopAuto() }
    }

    // MARK: - Automático

    func toggleAuto() { autoMode ? stopAuto() : startAuto() }

    func startAuto() {
        guard !isFinished, !showBingo else { return }
        autoMode = true
        autoTask?.cancel()
        autoTask = Task {
            while self.autoMode && !Task.isCancelled && !self.isFinished {
                if !self.isRolling {
                    // Task separada: pausar no meio não corta a animação do giro
                    await Task { await self.performDraw() }.value
                }
                guard self.autoMode, !Task.isCancelled, !self.isFinished else { break }
                self.currentWait = self.autoInterval
                self.nextDrawAt = Date().addingTimeInterval(self.autoInterval)
                try? await Task.sleep(for: .seconds(self.autoInterval))
                self.nextDrawAt = nil
            }
        }
    }

    func stopAuto() {
        autoMode = false
        nextDrawAt = nil
        autoTask?.cancel()
        autoTask = nil
    }

    func adjustInterval(_ delta: Double) {
        autoInterval = min(30, max(3, autoInterval + delta))
    }

    // MARK: - Outras ações

    func toggleBingo() {
        if showBingo {
            withAnimation(.easeOut(duration: 0.3)) { showBingo = false }
            return
        }
        stopAuto()
        speaker.stop()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { showBingo = true }
        if voiceOn {
            sounds.playBingo()
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(900)) // voz entra no acorde final
                guard let self, self.showBingo, self.voiceOn else { return }
                self.speaker.sayBingo()
            }
        }
    }

    func repeatLast() {
        guard !isRolling, voiceOn, let n = drawn.last else { return }
        announceTick += 1
        speaker.announce(n)
    }

    /// Cancela o giro antes da bola sair: nada é sorteado.
    private func cancelRoll() {
        guard isRolling else { return }
        rollID += 1
        stopAuto()
        sounds.stop()
        withAnimation(.easeOut(duration: 0.25)) {
            rollingNumber = nil
            rollingTilt = 0
            isRolling = false
        }
        showToast("Sorteio cancelado · キャンセル")
    }

    func undoLast() {
        if isRolling { cancelRoll(); return } // ainda girando: cancela em vez de desfazer
        guard !drawn.isEmpty else { return }
        stopAuto()
        speaker.stop()   // para a voz que ainda anuncia a bola desfeita
        sounds.stop()
        withAnimation(.easeOut(duration: 0.3)) { _ = drawn.removeLast() }
        save()
    }

    func reset() {
        guard !isRolling else { return }
        stopAuto()
        speaker.stop()
        withAnimation(.easeOut(duration: 0.4)) {
            drawn.removeAll()
            showBingo = false
        }
        roundNumber += 1
        UserDefaults.standard.set(roundNumber, forKey: roundNumberKey)
        save()
    }

    func setTheme(_ new: Theme) {
        Theme.current = new
        theme = new
        UserDefaults.standard.set(new.rawValue, forKey: themeKey)
        showToast("Tema: \(new.name)")
    }

    func nextTheme() {
        let all = Theme.allCases
        setTheme(all[(all.firstIndex(of: theme)! + 1) % all.count])
    }

    func showToast(_ text: String) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = text }
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { self?.toast = nil }
        }
    }

    private func save() {
        UserDefaults.standard.set(drawn, forKey: storageKey)
    }

    // MARK: - Teclado

    // MARK: - Ações (teclado e Touch Bar)

    /// Espaço: sorteia; no automático, pausa
    func primaryAction() {
        if autoMode { stopAuto() } else { drawNext() }
    }

    func toggleRattle() {
        rattleOn.toggle()
        UserDefaults.standard.set(rattleOn, forKey: rattleKey)
        if !rattleOn { sounds.stop() }
        showToast(rattleOn ? "Som do globo ligado" : "Som do globo desligado")
    }

    func toggleSnow() {
        snowOn.toggle()
        UserDefaults.standard.set(snowOn, forKey: snowKey)
        showToast(snowOn ? "Neve ligada · 雪オン" : "Neve desligada · 雪オフ")
    }

    func nextRoundType() {
        let all = RoundType.allCases
        roundType = all[(all.firstIndex(of: roundType)! + 1) % all.count]
        UserDefaults.standard.set(roundType.rawValue, forKey: roundTypeKey)
        showToast("Rodada: \(roundType.name) · \(roundType.nameJA)")
    }

    func toggleVoice() {
        voiceOn.toggle()
        if !voiceOn {
            speaker.stop()
            sounds.stop()
        }
    }

    func requestReset() {
        if !isRolling { confirmReset = true }
    }

    func toggleFullScreen() {
        (NSApp.keyWindow ?? NSApp.mainWindow ?? NSApp.windows.first { $0.isVisible })?.toggleFullScreen(nil)
    }

    func handle(_ event: NSEvent) -> Bool {
        if confirmReset { return false } // deixa o alerta tratar as teclas

        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""

        // tecla Z física (keyCode 6) ou "z": com Ctrl o macOS pode mandar um caractere de controle
        let isZ = key == "z" || key == "\u{1A}" || event.keyCode == 6
        if isZ, flags.contains(.command) || flags.contains(.control) {
            undoLast() // ⌘Z ou Ctrl+Z
            return true
        }
        if flags.contains(.command) {
            return false // ⌘Q, ⌘W etc. continuam funcionando
        }

        if event.keyCode == 53 { // Esc
            if showBingo { toggleBingo() }
            return true
        }

        // Tecla segurada: só o intervalo (+/−) repete
        if event.isARepeat && !["+", "=", "-", "_"].contains(key) { return true }

        switch key {
        case " ": primaryAction()
        case "a": toggleAuto()
        case "b": toggleBingo()
        case "l": repeatLast()
        case "v": toggleVoice()
        case "r": requestReset()
        case "h": showHints.toggle()
        case "t": nextTheme()
        case "s": toggleSnow()
        case "g": toggleRattle()
        case "p": nextRoundType()
        case "f": toggleFullScreen()
        case "+", "=": adjustInterval(1)
        case "-", "_": adjustInterval(-1)
        default: break // engole a tecla para não fazer o "bip" do sistema
        }
        return true
    }
}
