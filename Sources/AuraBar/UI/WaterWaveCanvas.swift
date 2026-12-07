import SwiftUI

/// 光学水波物理画布（Metal 硬件加速的 SwiftUI Canvas）
/// - 滚轮调音量时模拟液态水平填充与横向/纵向波浪冲量、波峰高光折射
/// - 音乐播放但未调音量时提供极微弱的液态氛围光晕
public struct WaterWaveCanvas: View {
    public let level: Double
    public let isVolumeActive: Bool
    public let isPlaying: Bool
    public let accentColor: Color
    public let pulseToken: UInt64
    public let lastDelta: Double

    @State private var smoothLevel: Double
    @State private var waveEnergy: Double = 0
    @State private var waveTilt: Double = 0
    @State private var lastTick: Date = Date()

    public init(
        level: Double,
        isVolumeActive: Bool,
        isPlaying: Bool,
        accentColor: Color,
        pulseToken: UInt64,
        lastDelta: Double
    ) {
        self.level = min(1, max(0, level))
        self.isVolumeActive = isVolumeActive
        self.isPlaying = isPlaying
        self.accentColor = accentColor
        self.pulseToken = pulseToken
        self.lastDelta = lastDelta
        _smoothLevel = State(initialValue: min(1, max(0, level)))
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: isVolumeActive ? (1.0 / 60.0) : (1.0 / 24.0))) { timeline in
            let now = timeline.date
            let phase = now.timeIntervalSinceReferenceDate

            Canvas { context, size in
                if isVolumeActive {
                    drawVolumeFluid(in: &context, size: size, phase: phase)
                } else if isPlaying {
                    drawAmbientPlayingGlow(in: &context, size: size, phase: phase)
                }
            }
            .onChange(of: timeline.date) { _, newDate in
                stepPhysics(to: newDate)
            }
        }
        .onChange(of: pulseToken) { _, _ in
            // 每次滚轮或音量键变化注入液态动量
            let kick = min(1.0, max(0.28, abs(lastDelta) * 14.0))
            waveEnergy = min(1.25, waveEnergy + kick)
            let dir = lastDelta >= 0 ? 1.0 : -1.0
            waveTilt = max(-1.0, min(1.0, waveTilt + dir * 0.45))
        }
        .allowsHitTesting(false)
    }

    private func stepPhysics(to date: Date) {
        let dt = min(0.05, max(0.001, date.timeIntervalSince(lastTick)))
        lastTick = date

        // 水位一阶弹性追踪
        let followRate = isVolumeActive ? 14.0 : 6.0
        smoothLevel += (level - smoothLevel) * min(1.0, dt * followRate)

        // 波浪动能与倾斜角阻尼衰减
        let energyDecay = exp(-dt * 2.8)
        waveEnergy *= energyDecay
        waveTilt *= exp(-dt * 4.5)
    }

    private func drawVolumeFluid(in context: inout GraphicsContext, size: CGSize, phase: TimeInterval) {
        let w = size.width
        let h = size.height
        guard w > 1, h > 1 else { return }

        // 横向液面推进 + 纵向水波涌动，在扁长胶囊里辨识度极高且富有水体立体感
        let fillWidth = max(4.0, w * CGFloat(smoothLevel))
        let amplitude = CGFloat(1.6 + waveEnergy * 4.2)
        let tiltShift = CGFloat(waveTilt * 3.5)

        // 后层水波（较深、慢速相位差）
        var backPath = Path()
        backPath.move(to: CGPoint(x: 0, y: 0))
        backPath.addLine(to: CGPoint(x: fillWidth + 3, y: 0))
        let steps = 18
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let y = t * h
            let ripple = sin(Double(t) * .pi * 2.2 - phase * 5.2 + 1.1) * Double(amplitude * 0.85)
            let x = max(0, min(w, fillWidth + CGFloat(ripple) - tiltShift * (t - 0.5)))
            backPath.addLine(to: CGPoint(x: x, y: y))
        }
        backPath.addLine(to: CGPoint(x: 0, y: h))
        backPath.closeSubpath()

        context.fill(
            backPath,
            with: .linearGradient(
                Gradient(colors: [
                    accentColor.opacity(0.32),
                    accentColor.opacity(0.18)
                ]),
                startPoint: CGPoint(x: 0, y: 0),
                endPoint: CGPoint(x: fillWidth, y: h)
            )
        )

        // 前层水波（亮透光学水体）
        var frontPath = Path()
        var crestPoints: [CGPoint] = []
        frontPath.move(to: CGPoint(x: 0, y: 0))
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let y = t * h
            let primary = sin(Double(t) * .pi * 2.6 + phase * 6.8) * Double(amplitude)
            let secondary = cos(Double(t) * .pi * 4.5 - phase * 4.1) * Double(amplitude * 0.35)
            let x = max(0, min(w, fillWidth + CGFloat(primary + secondary) + tiltShift * (t - 0.5)))
            let pt = CGPoint(x: x, y: y)
            crestPoints.append(pt)
            frontPath.addLine(to: pt)
        }
        frontPath.addLine(to: CGPoint(x: 0, y: h))
        frontPath.closeSubpath()

        context.fill(
            frontPath,
            with: .linearGradient(
                Gradient(colors: [
                    accentColor.opacity(0.56),
                    accentColor.opacity(0.76),
                    Color.white.opacity(0.28)
                ]),
                startPoint: CGPoint(x: 0, y: h * 0.5),
                endPoint: CGPoint(x: max(12, fillWidth + amplitude), y: h * 0.5)
            )
        )

        // 顶部光学折射高光水线（沿着前层波峰绘制）
        if crestPoints.count >= 2 && smoothLevel > 0.01 && smoothLevel < 0.995 {
            var crestPath = Path()
            crestPath.move(to: crestPoints[0])
            for pt in crestPoints.dropFirst() {
                crestPath.addLine(to: pt)
            }
            context.stroke(
                crestPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.25),
                        Color.white.opacity(0.88),
                        Color.white.opacity(0.35)
                    ]),
                    startPoint: CGPoint(x: fillWidth, y: 0),
                    endPoint: CGPoint(x: fillWidth, y: h)
                ),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            )
        }
    }

    private func drawAmbientPlayingGlow(in context: inout GraphicsContext, size: CGSize, phase: TimeInterval) {
        let shift = CGFloat((sin(phase * 0.85) + 1.0) * 0.5)
        let centerX = size.width * (0.22 + shift * 0.56)
        let center = CGPoint(x: centerX, y: size.height * 0.5)
        let radius = max(size.width * 0.42, size.height * 1.6)
        let rect = CGRect(x: 0, y: 0, width: size.width, height: size.height)

        context.fill(
            Path(rect),
            with: .radialGradient(
                Gradient(colors: [
                    accentColor.opacity(0.24),
                    accentColor.opacity(0.06),
                    Color.clear
                ]),
                center: center,
                startRadius: 2,
                endRadius: radius
            )
        )
    }
}
