import AppKit
import Combine

/// Botões do bingo na Touch Bar (MacBook Pro com Touch Bar).
/// Principais sempre visíveis; desfazer, tema e reiniciar ficam em "Mais".
@MainActor
final class TouchBarController: NSObject, NSTouchBarDelegate {
    static let shared = TouchBarController()

    private weak var game: BingoGame?
    private var watch: AnyCancellable?
    private var buttons: [String: NSButton] = [:]
    private var intervalLabel: NSTextField?

    private static func id(_ s: String) -> NSTouchBarItem.Identifier {
        NSTouchBarItem.Identifier("bingo.\(s)")
    }

    private let mainItems = ["draw", "auto", "slower", "interval", "faster", "bingo", "repeat", "more"]
    private let moreItems = ["undo", "round", "rattle", "theme", "reset"]

    func install(game: BingoGame) {
        self.game = game
        // objectWillChange avisa antes da mudança; atualiza no próximo ciclo
        watch = game.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.refresh() }
        }
        DispatchQueue.main.async { self.attach() }
        // A janela pode ganhar foco depois; reaplica quando ela vira a principal
        NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil,
                                               queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.attach() }
        }
    }

    private var bar: NSTouchBar?

    /// Coloca a barra na janela, na view de conteúdo e no primeiro respondedor:
    /// a view do SwiftUI pode ter uma barra própria (vazia) que esconderia a da janela.
    private func attach() {
        let bar = self.bar ?? makeBar(mainItems, customizationID: "bingo.main")
        self.bar = bar
        for window in NSApp.windows where window.canBecomeMain {
            window.touchBar = bar
            window.contentView?.touchBar = bar
            if let responder = window.firstResponder, responder !== window {
                responder.touchBar = bar
            }
        }
        refresh()
    }

    private func makeBar(_ items: [String], customizationID: String? = nil) -> NSTouchBar {
        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = items.map(Self.id)
        if let customizationID {
            bar.customizationIdentifier = NSTouchBar.CustomizationIdentifier(customizationID)
            bar.customizationAllowedItemIdentifiers = (mainItems + moreItems).map(Self.id)
        }
        return bar
    }

    // MARK: - Itens

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        let key = identifier.rawValue.replacingOccurrences(of: "bingo.", with: "")

        if key == "more" {
            let item = NSPopoverTouchBarItem(identifier: identifier)
            item.collapsedRepresentationImage = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: "Mais")
            item.collapsedRepresentationLabel = "Mais"
            item.customizationLabel = "Mais opções"
            item.visibilityPriority = .high
            item.popoverTouchBar = makeBar(moreItems)
            return item
        }

        if key == "interval" {
            let label = NSTextField(labelWithString: "8s")
            label.font = .monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
            label.alignment = .center
            intervalLabel = label
            let item = NSCustomTouchBarItem(identifier: identifier)
            item.view = label
            item.customizationLabel = "Intervalo do automático"
            refresh()
            return item
        }

        guard let spec = Self.specs[key] else { return nil }
        let button = NSButton(title: spec.title, image: Self.icon(spec.symbol, spec.title),
                              target: self, action: #selector(tapped(_:)))
        button.identifier = NSUserInterfaceItemIdentifier(key)
        button.imagePosition = spec.title.isEmpty ? .imageOnly : .imageLeading
        if let color = spec.color { button.bezelColor = color }
        if spec.title.isEmpty {
            button.widthAnchor.constraint(equalToConstant: 52).isActive = true
        }
        buttons[key] = button

        let item = NSCustomTouchBarItem(identifier: identifier)
        item.view = button
        item.customizationLabel = spec.help
        item.visibilityPriority = spec.priority
        refresh()
        return item
    }

    private struct Spec {
        let title: String
        let symbol: String
        let help: String
        var color: NSColor? = nil
        var priority: NSTouchBarItem.Priority = .normal
    }

    private static let specs: [String: Spec] = [
        "draw": Spec(title: "Sortear", symbol: "play.circle.fill", help: "Sortear / pausar",
                     color: NSColor(red: 0.16, green: 0.45, blue: 0.29, alpha: 1), priority: .high),
        "auto": Spec(title: "Auto", symbol: "repeat", help: "Liga/desliga o automático", priority: .high),
        "slower": Spec(title: "", symbol: "minus", help: "Diminui o intervalo", priority: .high),
        "faster": Spec(title: "", symbol: "plus", help: "Aumenta o intervalo", priority: .high),
        "bingo": Spec(title: "BINGO!", symbol: "star.fill", help: "BINGO!",
                      color: NSColor(red: 0.70, green: 0.16, blue: 0.18, alpha: 1), priority: .high),
        "repeat": Spec(title: "", symbol: "arrow.counterclockwise", help: "Repete o anúncio"),
        "voice": Spec(title: "Voz", symbol: "speaker.wave.2.fill", help: "Liga/desliga a voz"),
        "undo": Spec(title: "Desfazer", symbol: "arrow.uturn.backward", help: "Desfaz a última bola"),
        "rattle": Spec(title: "Globo", symbol: "speaker.wave.2.circle.fill", help: "Liga/desliga o som do globo girando"),
        "round": Spec(title: "Rodada", symbol: "square.grid.3x3.fill", help: "Troca o tipo da rodada"),
        "theme": Spec(title: "Tema", symbol: "paintpalette.fill", help: "Troca o tema de cores"),
        "fullscreen": Spec(title: "Tela cheia", symbol: "arrow.up.left.and.arrow.down.right", help: "Tela cheia"),
        "hints": Spec(title: "Dicas", symbol: "keyboard", help: "Mostra/esconde as teclas"),
        "reset": Spec(title: "Reiniciar", symbol: "arrow.clockwise", help: "Reinicia o jogo"),
    ]

    private static func icon(_ symbol: String, _ description: String) -> NSImage {
        NSImage(systemSymbolName: symbol, accessibilityDescription: description) ?? NSImage()
    }

    // MARK: - Toques

    @objc private func tapped(_ sender: NSButton) {
        guard let game, let key = sender.identifier?.rawValue else { return }
        switch key {
        case "draw": game.primaryAction()
        case "auto": game.toggleAuto()
        case "slower": game.adjustInterval(-1)
        case "faster": game.adjustInterval(1)
        case "bingo": game.toggleBingo()
        case "repeat": game.repeatLast()
        case "voice": game.toggleVoice()
        case "undo": game.undoLast()
        case "round": game.nextRoundType()
        case "rattle": game.toggleRattle()
        case "theme": game.nextTheme()
        case "fullscreen": game.toggleFullScreen()
        case "hints": game.showHints.toggle()
        case "reset": game.requestReset()
        default: break
        }
        refresh()
    }

    // MARK: - Estado (ícones e textos que mudam)

    private func refresh() {
        guard let game else { return }
        if let b = buttons["draw"] {
            b.title = game.autoMode ? "Pausar" : "Sortear"
            b.image = Self.icon(game.autoMode ? "pause.circle.fill" : "play.circle.fill", b.title)
            b.isEnabled = game.autoMode || (!game.isRolling && !game.isFinished && !game.showBingo)
        }
        if let b = buttons["auto"] {
            b.image = Self.icon(game.autoMode ? "repeat.circle.fill" : "repeat", "Automático")
            b.bezelColor = game.autoMode ? NSColor(red: 0.25, green: 0.43, blue: 0.64, alpha: 1) : nil
        }
        if let b = buttons["bingo"] { b.title = game.showBingo ? "Continuar" : "BINGO!" }
        if let b = buttons["voice"] {
            b.image = Self.icon(game.voiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill", "Voz")
        }
        if let b = buttons["rattle"] {
            b.image = Self.icon(game.rattleOn ? "speaker.wave.2.circle.fill" : "speaker.slash.circle", "Globo")
        }
        if let b = buttons["undo"] { b.isEnabled = game.isRolling || !game.drawn.isEmpty }
        if let b = buttons["repeat"] { b.isEnabled = !game.isRolling && !game.drawn.isEmpty && game.voiceOn }
        if let b = buttons["reset"] { b.isEnabled = !game.isRolling }
        buttons["slower"]?.isEnabled = game.autoInterval > 3
        buttons["faster"]?.isEnabled = game.autoInterval < 30
        intervalLabel?.stringValue = "\(Int(game.autoInterval))s"
    }
}
