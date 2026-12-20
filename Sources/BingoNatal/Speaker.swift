import AVFoundation

/// Anuncia as bolas em voz alta: primeiro em português, depois em japonês.
///
/// Se existir a pasta `Audio/` (dentro da pasta do projeto) com arquivos
/// gravados, como `pt-12.wav` e `ja-12.wav`, eles são tocados. Para o que
/// faltar, usa a voz do Mac (AVSpeechSynthesizer). Se nem a voz do idioma
/// estiver instalada, só pula.
@MainActor
final class Speaker {
    private struct Line {
        let file: String      // nome do arquivo sem extensão, ex.: "pt-12"
        let text: String      // texto para a voz do Mac
        let language: String  // "pt-BR" ou "ja-JP"
    }

    private let synth = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var queue: Task<Void, Never>?
    private var voices: [String: AVSpeechSynthesisVoice?] = [:]

    /// Ordem de preferência: mp3 (ElevenLabs) antes de wav (Gemini)
    private static let extensions = ["mp3", "m4a", "wav", "aiff"]

    func announce(_ number: Int) {
        let col = Column.of(number)
        play([
            Line(file: "pt-\(number)", text: "\(col.spokenPT), \(number)", language: "pt-BR"),
            Line(file: "ja-\(number)", text: "\(col.spokenJA)、\(number)番", language: "ja-JP"),
        ])
    }

    func sayBingo() {
        play([
            Line(file: "ja-bingo", text: "ビンゴ！", language: "ja-JP"),
        ])
    }

    func stop() {
        queue?.cancel()
        queue = nil
        player?.stop()
        player = nil
        synth.stopSpeaking(at: .immediate)
    }

    // MARK: - Fila (uma fala depois da outra, com pausa curta)

    private func play(_ lines: [Line]) {
        stop()
        queue = Task { [weak self] in
            for (index, line) in lines.enumerated() {
                guard let self, !Task.isCancelled else { return }
                if index > 0 { try? await Task.sleep(for: .milliseconds(300)) }
                guard !Task.isCancelled else { return }
                await self.playOne(line)
            }
        }
    }

    private func playOne(_ line: Line) async {
        if let url = recordedFile(line.file), let p = try? AVAudioPlayer(contentsOf: url) {
            player = p
            p.play()
            while p.isPlaying && !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
            }
            return
        }
        guard let voice = voice(for: line.language) else { return }
        let utterance = AVSpeechUtterance(string: line.text)
        utterance.voice = voice
        utterance.rate = 0.42
        synth.speak(utterance)
        try? await Task.sleep(for: .milliseconds(150))
        while synth.isSpeaking && !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    // MARK: - Arquivos gravados

    /// Procura em ./Audio (pasta onde rodou o `swift run`) e em
    /// ~/projects/bingo-natal/Audio. Checa a cada fala, então dá para
    /// adicionar arquivos com o app aberto.
    private func recordedFile(_ name: String) -> URL? {
        let fm = FileManager.default
        var dirs = [
            URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("Audio"),
            fm.homeDirectoryForCurrentUser.appendingPathComponent("projects/bingo-natal/Audio"),
        ]
        // App montado (BingoNatal.app): as vozes vão dentro de Contents/Resources/Audio
        if let res = Bundle.main.resourceURL { dirs.append(res.appendingPathComponent("Audio")) }
        for dir in dirs {
            for ext in Self.extensions {
                let url = dir.appendingPathComponent("\(name).\(ext)")
                if fm.fileExists(atPath: url.path) { return url }
            }
        }
        return nil
    }

    // MARK: - Voz do Mac

    /// Melhor voz instalada para o idioma (prefere a de qualidade maior e
    /// ignora vozes "engraçadinhas" do macOS). nil = não instalada.
    private func voice(for language: String) -> AVSpeechSynthesisVoice? {
        if let cached = voices[language] { return cached }
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == language && !$0.voiceTraits.contains(.isNoveltyVoice)
        }
        let best = candidates.max { $0.quality.rawValue < $1.quality.rawValue }
        voices[language] = .some(best)
        return best
    }
}
