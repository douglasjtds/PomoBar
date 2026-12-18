// Desenha o ícone do PomoBar com CoreGraphics e gera Resources/AppIcon.icns.
//
// Uso: swift scripts/make-icon.swift
//
// Roda como script (fora do target do SwiftPM), então nada disto entra no binário
// do app. O .icns gerado é commitado: o build não precisa rodar este script.
//
// Tudo é desenhado num canvas de 1024 x 1024 pontos e escalado para cada tamanho.
// A origem do CoreGraphics fica no canto INFERIOR esquerdo (y cresce para cima).
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvas: CGFloat = 1024
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func gradient(_ colors: [CGColor], _ locations: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: rgb, colors: colors as CFArray, locations: locations)!
}

func point(_ center: CGPoint, _ radius: CGFloat, _ degrees: CGFloat) -> CGPoint {
    let radians = degrees * .pi / 180
    return CGPoint(x: center.x + radius * cos(radians), y: center.y + radius * sin(radians))
}

// Fundo: o "squircle" branco. No grid de ícones do macOS (Big Sur em diante) o corpo
// ocupa 824 de 1024, centrado, com cantos de raio ~185. O resto fica transparente.
func drawBackground(_ ctx: CGContext) {
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x000000, 0.28))
    ctx.addPath(shape)
    ctx.setFillColor(color(0xFFFFFF))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    ctx.drawLinearGradient(
        gradient([color(0xFFFFFF), color(0xE9E9EC)], [0, 1]),
        start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: []
    )
    ctx.restoreGState()
}

let tomatoCenter = CGPoint(x: 512, y: 480)
let tomatoRect = CGRect(x: 512 - 255, y: 480 - 232, width: 510, height: 464)

func drawTomato(_ ctx: CGContext) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 36, color: color(0x7A0E0E, 0.40))
    ctx.setFillColor(color(0xD92B25))
    ctx.fillEllipse(in: tomatoRect)
    ctx.restoreGState()

    // Gradiente radial: luz vindo de cima à esquerda, sombra embaixo.
    ctx.saveGState()
    ctx.addEllipse(in: tomatoRect)
    ctx.clip()
    ctx.drawRadialGradient(
        gradient([color(0xFF7A66), color(0xEC3B2F), color(0xC21F1C), color(0x9C1416)], [0, 0.35, 0.75, 1]),
        startCenter: CGPoint(x: 410, y: 620), startRadius: 0,
        endCenter: tomatoCenter, endRadius: 330, options: [.drawsAfterEndLocation]
    )
    ctx.restoreGState()
}

// O mostrador no meio do tomate: um anel rebaixado com marcações e o arco de
// progresso (cerca de 2/3 da volta), e um disco central levemente saltado.
func drawDial(_ ctx: CGContext, detailed: Bool) {
    let center = CGPoint(x: 512, y: 470)

    // Anel rebaixado.
    ctx.saveGState()
    ctx.addEllipse(in: CGRect(x: center.x - 165, y: center.y - 165, width: 330, height: 330))
    ctx.clip()
    ctx.drawLinearGradient(
        gradient([color(0x9E1517), color(0xC9271F)], [0, 1]),
        start: CGPoint(x: center.x, y: center.y + 165), end: CGPoint(x: center.x, y: center.y - 165), options: []
    )
    ctx.restoreGState()

    // Arco de progresso: começa em 12 horas e anda no sentido horário até ~8 horas.
    let arcStart: CGFloat = 90, arcEnd: CGFloat = 90 - 240
    let arcRadius: CGFloat = 135
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 18, color: color(0xFFE3C2, 0.6))
    ctx.setStrokeColor(color(0xFCEBD8))
    ctx.setLineWidth(detailed ? 34 : 46)
    ctx.setLineCap(.round)
    ctx.addArc(center: center, radius: arcRadius, startAngle: arcStart * .pi / 180,
               endAngle: arcEnd * .pi / 180, clockwise: true)
    ctx.strokePath()
    ctx.restoreGState()

    // Marcações: 60, com uma maior a cada 5. Somem nos tamanhos pequenos (viram ruído).
    if detailed {
        ctx.setLineCap(.round)
        for tick in 0..<60 {
            let degrees = 90 - CGFloat(tick) * 6
            let onArc = degrees >= arcEnd && degrees <= arcStart
            let major = tick % 5 == 0
            let inner: CGFloat = major ? 120 : 126
            ctx.setStrokeColor(onArc ? color(0xC9271F, 0.35) : color(0xFCEBD8, 0.55))
            ctx.setLineWidth(major ? 6 : 4)
            ctx.move(to: point(center, inner, degrees))
            ctx.addLine(to: point(center, 150, degrees))
            ctx.strokePath()
        }
    }

    // Disco central, "saltado" com sombra e gradiente.
    let disc = CGRect(x: center.x - 100, y: center.y - 100, width: 200, height: 200)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: color(0x5E0A0C, 0.5))
    ctx.setFillColor(color(0xDF3429))
    ctx.fillEllipse(in: disc)
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addEllipse(in: disc)
    ctx.clip()
    ctx.drawLinearGradient(
        gradient([color(0xF2574A), color(0xD32A23)], [0, 1]),
        start: CGPoint(x: center.x, y: center.y + 100), end: CGPoint(x: center.x, y: center.y - 100), options: []
    )
    ctx.restoreGState()
}

// Uma folha: sai da base em direção à ponta, com largura máxima no meio.
func leafPath(from base: CGPoint, degrees: CGFloat, length: CGFloat) -> CGPath {
    let tip = point(base, length, degrees)
    let middle = point(base, length * 0.5, degrees)
    let width = length * 0.30
    let path = CGMutablePath()
    path.move(to: base)
    path.addQuadCurve(to: tip, control: point(middle, width, degrees + 90))
    path.addQuadCurve(to: base, control: point(middle, width, degrees - 90))
    path.closeSubpath()
    return path
}

func drawLeaves(_ ctx: CGContext) {
    let base = CGPoint(x: 512, y: 696)
    let leaves: [(degrees: CGFloat, length: CGFloat)] = [
        (172, 150), (138, 112), (205, 100), (8, 150), (42, 112), (-25, 100),
    ]

    let shape = CGMutablePath()
    for leaf in leaves {
        shape.addPath(leafPath(from: base, degrees: leaf.degrees, length: leaf.length))
    }

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 10, color: color(0x1B4D1B, 0.45))
    ctx.addPath(shape)
    ctx.setFillColor(color(0x3E9B3E))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    ctx.drawLinearGradient(
        gradient([color(0x6CC24A), color(0x2F7D32)], [0, 1]),
        start: CGPoint(x: 512, y: 790), end: CGPoint(x: 512, y: 610), options: []
    )
    ctx.restoreGState()

    // Cabinho, levemente curvado para a direita.
    let stem = CGMutablePath()
    stem.move(to: CGPoint(x: 512, y: 690))
    stem.addQuadCurve(to: CGPoint(x: 540, y: 800), control: CGPoint(x: 512, y: 770))
    ctx.saveGState()
    ctx.addPath(stem)
    ctx.setLineWidth(30)
    ctx.setLineCap(.round)
    ctx.setStrokeColor(color(0x3F8F38))
    ctx.strokePath()
    ctx.restoreGState()
}

func renderIcon(pixels: Int) -> CGImage {
    let ctx = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.scaleBy(x: CGFloat(pixels) / canvas, y: CGFloat(pixels) / canvas)
    drawBackground(ctx)
    drawTomato(ctx)
    drawDial(ctx, detailed: pixels >= 64)
    drawLeaves(ctx)
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("Falha ao gravar \(url.path)") }
}

// Os 10 arquivos que o iconutil espera dentro de um .iconset.
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

for points in [16, 32, 128, 256, 512] {
    writePNG(renderIcon(pixels: points), to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    writePNG(renderIcon(pixels: points * 2), to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
writePNG(renderIcon(pixels: 256), to: root.appendingPathComponent("docs/icon.png"))

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil falhou") }

print("Gerados Resources/AppIcon.icns e docs/icon.png (iconset em \(iconset.path))")
