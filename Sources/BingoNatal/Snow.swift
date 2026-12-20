import AppKit
import QuartzCore
import SwiftUI

/// Neve caindo no fundo (tecla S liga/desliga).
/// Três camadas de profundidade: ao longe (pequena, lenta, desfocada), no meio e
/// perto (poucos flocos grandes e rápidos). Os flocos giram e o vento muda devagar.
/// Usa partículas do Core Animation: o sistema desenha direto, sem pesar no SwiftUI.
struct SnowView: NSViewRepresentable {
    func makeNSView(context: Context) -> SnowHostView { SnowHostView() }
    func updateNSView(_ nsView: SnowHostView, context: Context) {}
}

final class SnowHostView: NSView {
    private struct Layer {
        let name: String
        let image: CGImage?
        let rate: Float      // flocos por segundo (em 1920 px de largura)
        let speed: CGFloat   // px/s
        let scale: CGFloat
        let alpha: CGFloat
        let wind: CGFloat    // quanto o vento empurra essa camada
    }

    private let layers: [Layer] = [
        Layer(name: "longe", image: SnowHostView.flake(blur: 0.75), rate: 26, speed: 28, scale: 0.16, alpha: 0.35, wind: 6),
        Layer(name: "meio", image: SnowHostView.flake(blur: 0.35), rate: 12, speed: 52, scale: 0.26, alpha: 0.7, wind: 12),
        Layer(name: "perto", image: SnowHostView.flake(blur: 0.3), rate: 2.2, speed: 95, scale: 0.42, alpha: 0.75, wind: 22),
    ]
    private var emitters: [CAEmitterLayer] = []
    private var prewarmed = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        for l in layers {
            let e = CAEmitterLayer()
            e.emitterShape = .line
            e.renderMode = .unordered
            e.emitterCells = [Self.cell(for: l)]
            layer?.addSublayer(e)
            emitters.append(e)
            addGusts(to: e, layer: l)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) não usado") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil } // não atrapalha cliques

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let k = Float(max(bounds.width, 1) / 1920)
        for e in emitters {
            e.frame = bounds
            // AppKit: y cresce para cima; os flocos nascem logo acima do topo
            e.emitterPosition = CGPoint(x: bounds.midX, y: bounds.maxY + 40)
            e.emitterSize = CGSize(width: bounds.width * 1.4, height: 1)
            e.birthRate = k
        }
        CATransaction.commit()
        if !prewarmed, window != nil, bounds.height > 100 {
            DispatchQueue.main.async { [weak self] in self?.prewarm() }
        }
    }

    /// Começa já nevando na tela toda: por 0,2 s os flocos nascem espalhados pela
    /// tela inteira, na quantidade que a camada teria normalmente, e depois só no topo.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil, !prewarmed else { return }
        DispatchQueue.main.async { [weak self] in self?.prewarm() }
    }

    private func prewarm() {
        guard !prewarmed, bounds.height > 100 else { return }
        prewarmed = true
        let k = Float(bounds.width / 1920)
        let burst = 0.2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (e, l) in zip(emitters, layers) {
            e.emitterShape = .rectangle
            e.emitterMode = .surface
            e.emitterPosition = CGPoint(x: bounds.midX, y: bounds.midY)
            e.emitterSize = CGSize(width: bounds.width * 1.2, height: bounds.height)
            e.birthRate = k * Float(bounds.height / (l.speed * burst))
        }
        CATransaction.commit()
        DispatchQueue.main.asyncAfter(deadline: .now() + burst) { [weak self] in
            guard let self else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for e in self.emitters {
                e.emitterShape = .line
                e.emitterMode = .outline
            }
            CATransaction.commit()
            self.needsLayout = true // volta a nascer do topo, na taxa normal
        }
    }

    private static func cell(for l: Layer) -> CAEmitterCell {
        let c = CAEmitterCell()
        c.name = l.name
        c.contents = l.image
        c.birthRate = l.rate
        c.lifetime = Float(1400 / l.speed) + 4
        c.velocity = l.speed
        c.velocityRange = l.speed * 0.3
        c.emissionLongitude = -.pi / 2      // para baixo
        c.emissionRange = .pi / 14
        c.xAcceleration = l.wind * 0.3
        c.scale = l.scale
        c.scaleRange = l.scale * 0.45
        c.alphaRange = 0.25
        c.color = NSColor(white: 1, alpha: l.alpha).cgColor
        c.spin = 0
        c.spinRange = 1.2                   // cada floco gira num sentido e ritmo
        return c
    }

    /// Vento que vai e volta devagar, com períodos diferentes por camada
    private func addGusts(to e: CAEmitterLayer, layer l: Layer) {
        let a = CAKeyframeAnimation(keyPath: "emitterCells.\(l.name).xAcceleration")
        a.values = [l.wind * 0.3, -l.wind * 0.5, l.wind, -l.wind * 0.2, l.wind * 0.3]
        a.keyTimes = [0, 0.22, 0.5, 0.78, 1]
        a.duration = Double(l.wind) * 1.3 + 11
        a.calculationMode = .cubic
        a.repeatCount = .infinity
        a.isRemovedOnCompletion = false
        e.add(a, forKey: "vento")
    }

    /// Floco irregular: alguns tufos de neve sobrepostos com borda macia
    /// (blur 0…1: quanto a borda se espalha, para dar profundidade).
    private static func flake(blur: CGFloat) -> CGImage? {
        let size = 48
        guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let colors = [CGColor(gray: 1, alpha: 1), CGColor(gray: 1, alpha: 0)] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                                        locations: [max(0.1, 0.7 - blur * 0.6), 1]) else { return nil }
        let center = CGFloat(size) / 2
        let blobs: [(dx: CGFloat, dy: CGFloat, r: CGFloat)] = [
            (0, 0, 0.42), (-0.16, 0.1, 0.26), (0.14, -0.12, 0.24), (0.1, 0.16, 0.2),
        ]
        for b in blobs {
            let c = CGPoint(x: center + b.dx * CGFloat(size), y: center + b.dy * CGFloat(size))
            ctx.drawRadialGradient(gradient, startCenter: c, startRadius: 0, endCenter: c,
                                   endRadius: b.r * CGFloat(size), options: [])
        }
        return ctx.makeImage()
    }
}
