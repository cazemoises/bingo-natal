import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Mantém a tela (e o Mac) acordados enquanto o bingo estiver aberto
    private var awake: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        awake = ProcessInfo.processInfo.beginActivity(
            options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled, .userInitiated],
            reason: "Bingo de Natal no projetor")
        // Necessário quando roda via `swift run` (sem bundle .app)
        NSApp.setActivationPolicy(.regular)
        NSApp.appearance = NSAppearance(named: .darkAqua) // alerta também no escuro
        NSApp.activate()

        // `swift run -c release BingoNatal --snapshot arquivo.png`: desenha a tela
        // em 1920×1080 com o jogo salvo, grava o PNG e fecha (para conferir o visual)
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--exportar-sons"), i + 1 < args.count {
            MainActor.assumeIsolated { SoundFX.export(to: args[i + 1]) }
            NSApp.terminate(nil)
            return
        }
        if let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count {
            let path = args[i + 1]
            MainActor.assumeIsolated {
                BingoGame.snapshotMode = true
                let game = BingoGame()
                if let j = args.firstIndex(of: "--tema"), j + 1 < args.count,
                   let tema = Theme(rawValue: args[j + 1]) {
                    Theme.current = tema
                }
                let view = ContentView()
                    .environmentObject(game)
                    .frame(width: 1920, height: 1080)
                    .environment(\.colorScheme, .dark)
                let renderer = ImageRenderer(content: view)
                renderer.scale = 1
                if let image = renderer.nsImage,
                   let tiff = image.tiffRepresentation,
                   let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                    try? png.write(to: URL(fileURLWithPath: path))
                }
            }
            NSApp.terminate(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct BingoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var game = BingoGame()

    var body: some Scene {
        WindowGroup("Bingo de Natal") {
            ContentView()
                .environmentObject(game)
                .frame(minWidth: 1000, minHeight: 600)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

/// Captura o teclado da janela inteira (sem precisar de foco em botão).
@MainActor
enum KeyboardMonitor {
    private static var token: Any?

    static func install(_ handler: @escaping @MainActor (NSEvent) -> Bool) {
        guard token == nil else { return }
        token = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let handled = MainActor.assumeIsolated { handler(event) }
            return handled ? nil : event
        }
    }
}
