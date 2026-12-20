import AVFoundation

/// Efeitos sonoros gerados no próprio app (nenhum arquivo externo):
/// - chacoalhar do globo: "clacks" de bolinhas que espaçam junto com o giro na tela
/// - "plim-plim" de sino quando a bola é revelada
@MainActor
final class SoundFX {
    private let engine = AVAudioEngine()
    private let rattleNode = AVAudioPlayerNode()
    private let chimeNode = AVAudioPlayerNode()
    private static let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private lazy var rattle = Self.makeRattle()
    private lazy var chime = Self.makeChime()
    private lazy var fanfare = Self.makeFanfare()
    private var started = false

    /// Liga o motor de áudio na primeira vez. Se falhar, os efeitos só não tocam.
    private func start() -> Bool {
        if started { return true }
        engine.attach(rattleNode)
        engine.attach(chimeNode)
        engine.connect(rattleNode, to: engine.mainMixerNode, format: Self.format)
        engine.connect(chimeNode, to: engine.mainMixerNode, format: Self.format)
        rattleNode.volume = 0.55
        chimeNode.volume = 0.5
        do {
            try engine.start()
            started = true
        } catch {
            return false
        }
        return true
    }

    func playRattle() { play(rattle, on: rattleNode) }
    func playChime() { play(chime, on: chimeNode) }
    func playBingo() {
        if started { rattleNode.stop() }
        play(fanfare, on: chimeNode)
    }

    func stop() {
        guard started else { return }
        rattleNode.stop()
        chimeNode.stop()
    }

    private func play(_ buffer: AVAudioPCMBuffer?, on node: AVAudioPlayerNode) {
        guard let buffer, start() else { return }
        node.stop()
        node.scheduleBuffer(buffer, at: nil)
        node.play()
    }

    // MARK: - Síntese

    private static func emptyBuffer(seconds: Double) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(format.sampleRate * seconds)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        buf.frameLength = frames
        let out = buf.floatChannelData![0]
        for i in 0..<Int(frames) { out[i] = 0 }
        return buf
    }

    /// Globo girando: um rolar contínuo e grave de bolinhas por baixo, mais "clacks"
    /// ocos e abafados no ritmo do giro (45 ms, ×1,14 a cada passo, teto 350 ms).
    static func makeRattle() -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        guard let buf = emptyBuffer(seconds: 2.1) else { return nil }
        let out = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var rng = SystemRandomNumberGenerator()
        func onePole(_ hz: Double) -> Double { exp(-2 * .pi * hz / sr) }

        // 1) rolar contínuo: ruído filtrado entre ~120 e ~700 Hz, que perde força com o giro
        let aLow = onePole(120), aHigh = onePole(700)
        var low = 0.0, high = 0.0
        for i in 0..<n {
            let t = Double(i) / sr
            let white = Double.random(in: -1...1, using: &rng)
            high = aHigh * high + (1 - aHigh) * white
            low = aLow * low + (1 - aLow) * white
            let speed = max(0, 1 - t / 2.0)
            let tumble = 0.65 + 0.35 * sin(2 * .pi * (2.0 + 4.0 * speed) * t)
            let fade = min(1, t / 0.06) * min(1, (2.1 - t) / 0.25)
            out[i] += Float((high - low) * 2.6 * pow(speed, 0.7) * tumble * fade)
        }

        // 2) "clacks" ocos e mais graves
        func clack(at time: Double, amp: Float) {
            let start = Int(time * sr)
            let len = Int(0.03 * sr)
            let f1 = Double.random(in: 420...900, using: &rng)
            let f2 = f1 * Double.random(in: 2.3...2.7, using: &rng)
            for k in 0..<len where start + k < n {
                let t = Double(k) / sr
                let tone = sin(2 * .pi * f1 * t) * 0.8 + sin(2 * .pi * f2 * t) * 0.15
                let noise = Double.random(in: -1...1, using: &rng) * exp(-t * 900) * 0.35
                out[start + k] += amp * Float((tone * exp(-t * 180)) + noise)
            }
        }

        var time = 0.0
        var step = 0.045
        while time < 1.9 {
            clack(at: time, amp: 0.42)
            // bolinhas se esbarrando: muitas no começo, quase nenhuma no fim
            let extras = max(0, Int((0.35 - step) * 20))
            for _ in 0..<extras {
                clack(at: time + Double.random(in: 0..<step, using: &rng),
                      amp: Float.random(in: 0.08...0.22, using: &rng))
            }
            time += step
            step = min(step * 1.14, 0.35)
        }

        // 3) abafa tudo, como se o som viesse de dentro do globo, e limita picos
        let aMuffle = onePole(1_800)
        var y = 0.0
        for i in 0..<n {
            y = aMuffle * y + (1 - aMuffle) * Double(out[i])
            out[i] = Float(tanh(y * 1.6) * 0.45)
        }
        return buf
    }

    /// "Plim-plim": duas notas de sino (Si5 e depois Mi6) com harmônicos que somem rápido.
    static func makeChime() -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        guard let buf = emptyBuffer(seconds: 1.5) else { return nil }
        let out = buf.floatChannelData![0]
        let n = Int(buf.frameLength)

        func bell(at time: Double, freq: Double, amp: Double) {
            let start = Int(time * sr)
            let partials: [(ratio: Double, gain: Double, decay: Double)] = [
                (1.0, 1.0, 3.0), (2.0, 0.45, 5.0), (3.01, 0.2, 8.0), (4.2, 0.08, 12.0),
            ]
            for k in 0..<(n - start) {
                let t = Double(k) / sr
                let attack = min(1, t / 0.004)
                var s = 0.0
                for p in partials {
                    s += p.gain * exp(-t * p.decay) * sin(2 * .pi * freq * p.ratio * t)
                }
                out[start + k] += Float(amp * attack * s)
            }
        }

        bell(at: 0, freq: 987.77, amp: 0.28)
        bell(at: 0.11, freq: 1_318.51, amp: 0.32)
        for i in 0..<n { out[i] = tanh(out[i]) }
        return buf
    }

    /// BINGO!: arpejo de sinos subindo (Dó-Mi-Sol-Dó, depois o acorde junto)
    /// com guizos de trenó por cima. Uns 2,5 s.
    static func makeFanfare() -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        guard let buf = emptyBuffer(seconds: 2.8) else { return nil }
        let out = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var rng = SystemRandomNumberGenerator()

        func bell(at time: Double, freq: Double, amp: Double) {
            let start = Int(time * sr)
            let partials: [(ratio: Double, gain: Double, decay: Double)] = [
                (1.0, 1.0, 2.2), (2.0, 0.4, 3.5), (3.0, 0.18, 6.0), (4.16, 0.08, 9.0),
            ]
            for k in 0..<(n - start) {
                let t = Double(k) / sr
                let attack = min(1, t / 0.005)
                var v = 0.0
                for p in partials { v += p.gain * exp(-t * p.decay) * sin(2 * .pi * freq * p.ratio * t) }
                out[start + k] += Float(amp * attack * v)
            }
        }

        // Dó5 Mi5 Sol5 Dó6, e depois o acorde inteiro
        let notes = [523.25, 659.25, 783.99, 1046.5]
        for (i, f) in notes.enumerated() { bell(at: Double(i) * 0.12, freq: f, amp: 0.2) }
        for f in notes + [1318.51] { bell(at: 0.6, freq: f, amp: 0.13) }

        // guizos: chacoalhadas curtas e brilhantes, em ritmo de trote
        let aLow = exp(-2 * .pi * 5_000 / sr)
        var low = 0.0
        var shake = 0.0
        while shake < 2.2 {
            let start = Int(shake * sr)
            let len = Int(0.09 * sr)
            let amp = 0.22 * max(0.25, 1 - shake / 2.4)
            for k in 0..<len where start + k < n {
                let t = Double(k) / sr
                let white = Double.random(in: -1...1, using: &rng)
                low = aLow * low + (1 - aLow) * white
                let jingle = sin(2 * .pi * 6_200 * t) * 0.4 + sin(2 * .pi * 7_900 * t) * 0.3
                let env = min(1, t / 0.004) * exp(-t * 38)
                out[start + k] += Float(amp * env * ((white - low) + jingle * 0.5))
            }
            shake += Int(shake / 0.18) % 2 == 0 ? 0.18 : 0.14
        }
        for i in 0..<n { out[i] = tanh(out[i] * 1.2) * 0.85 }
        return buf
    }

    /// Grava os sons em WAV (para ouvir fora do app: --exportar-sons PASTA)
    static func export(to folder: String) {
        let dir = URL(fileURLWithPath: folder)
        for (name, buf) in [("globo", makeRattle()), ("plim", makeChime()), ("bingo", makeFanfare())] {
            guard let buf else { continue }
            let url = dir.appendingPathComponent("\(name).wav")
            if let file = try? AVAudioFile(forWriting: url, settings: format.settings) {
                try? file.write(from: buf)
            }
        }
    }
}
