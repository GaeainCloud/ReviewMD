import AppKit

let arguments = CommandLine.arguments
let outputDirectory = arguments.count > 1 ? arguments[1] : "AppIcon.iconset"
let renderStyle = arguments.count > 2 ? arguments[2] : "mac"
let isIOSStyle = renderStyle == "ios"

let iconSizes: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

let fileManager = FileManager.default
try fileManager.createDirectory(atPath: outputDirectory, withIntermediateDirectories: true)

for (filename, size) in iconSizes {
    let drawingRep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size),
        pixelsHigh: Int(size),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    drawingRep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: drawingRep)

    let bounds = CGRect(x: 0, y: 0, width: size, height: size)
    drawAppIcon(in: bounds, isIOSStyle: false)

    NSGraphicsContext.restoreGraphicsState()

    let outputRep = isIOSStyle ? flattenedBitmap(from: drawingRep, size: size) : drawingRep
    let data = outputRep.representation(using: .png, properties: [:])!
    let outputURL = URL(fileURLWithPath: outputDirectory).appendingPathComponent(filename)
    try data.write(to: outputURL)
}

func drawAppIcon(in bounds: CGRect, isIOSStyle: Bool) {
    let canvasInset = isIOSStyle ? 0 : bounds.width * 0.065
    let canvasRect = bounds.insetBy(dx: canvasInset, dy: canvasInset)
    let canvasRadius = isIOSStyle ? 0 : bounds.width * 0.22

    let backgroundPath = NSBezierPath(
        roundedRect: canvasRect,
        xRadius: canvasRadius,
        yRadius: canvasRadius
    )

    NSColor(calibratedRed: 0.88, green: 0.79, blue: 0.63, alpha: 1).setFill()
    backgroundPath.fill()

    NSGradient(
        colors: [
            NSColor(calibratedRed: 0.90, green: 0.81, blue: 0.65, alpha: 1),
            NSColor(calibratedRed: 0.74, green: 0.54, blue: 0.30, alpha: 1)
        ]
    )?.draw(in: backgroundPath, angle: -90)

    backgroundPath.lineWidth = max(1, bounds.width * 0.008)
    NSColor(calibratedWhite: 1, alpha: 0.15).setStroke()
    backgroundPath.stroke()

    let topGlowRect = CGRect(
        x: canvasRect.minX,
        y: canvasRect.midY,
        width: canvasRect.width,
        height: canvasRect.height * 0.52
    )
    let glowPath = NSBezierPath(
        roundedRect: topGlowRect,
        xRadius: canvasRadius,
        yRadius: canvasRadius
    )
    NSColor(calibratedWhite: 1, alpha: 0.08).setFill()
    glowPath.fill()

    let cardWidth = bounds.width * 0.52
    let cardHeight = bounds.height * 0.64
    let cardRect = CGRect(
        x: bounds.midX - cardWidth / 2,
        y: bounds.midY - cardHeight / 2 + bounds.height * 0.005,
        width: cardWidth,
        height: cardHeight
    )
    let cardRadius = bounds.width * 0.07

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.16)
    shadow.shadowBlurRadius = bounds.width * 0.04
    shadow.shadowOffset = NSSize(width: 0, height: -bounds.width * 0.015)
    shadow.set()

    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: cardRadius, yRadius: cardRadius)
    NSColor(calibratedRed: 0.98, green: 0.97, blue: 0.94, alpha: 1).setFill()
    cardPath.fill()
    NSGraphicsContext.restoreGraphicsState()

    cardPath.lineWidth = max(1, bounds.width * 0.006)
    NSColor(calibratedWhite: 1, alpha: 0.28).setStroke()
    cardPath.stroke()

    let foldSize = bounds.width * 0.10
    let foldPath = NSBezierPath()
    foldPath.move(to: CGPoint(x: cardRect.maxX - foldSize, y: cardRect.maxY))
    foldPath.line(to: CGPoint(x: cardRect.maxX, y: cardRect.maxY))
    foldPath.line(to: CGPoint(x: cardRect.maxX, y: cardRect.maxY - foldSize))
    foldPath.close()
    NSColor(calibratedRed: 0.93, green: 0.89, blue: 0.80, alpha: 1).setFill()
    foldPath.fill()

    let contentInset = bounds.width * 0.046
    let contentRect = cardRect.insetBy(dx: contentInset, dy: contentInset)
    let gap = bounds.width * 0.028
    let sourceWidth = contentRect.width * 0.42
    let previewWidth = contentRect.width - sourceWidth - gap

    let sourceRect = CGRect(
        x: contentRect.minX,
        y: contentRect.minY,
        width: sourceWidth,
        height: contentRect.height
    )
    let previewRect = CGRect(
        x: sourceRect.maxX + gap,
        y: contentRect.minY,
        width: previewWidth,
        height: contentRect.height
    )
    let paneRadius = bounds.width * 0.032

    let sourcePane = NSBezierPath(roundedRect: sourceRect, xRadius: paneRadius, yRadius: paneRadius)
    NSColor(calibratedRed: 0.97, green: 0.94, blue: 0.88, alpha: 1).setFill()
    sourcePane.fill()

    let previewPane = NSBezierPath(roundedRect: previewRect, xRadius: paneRadius, yRadius: paneRadius)
    NSColor(calibratedRed: 0.90, green: 0.93, blue: 0.98, alpha: 1).setFill()
    previewPane.fill()

    let accentWidth = max(2, bounds.width * 0.015)
    let accentRect = CGRect(
        x: sourceRect.minX + bounds.width * 0.022,
        y: sourceRect.minY + bounds.height * 0.08,
        width: accentWidth,
        height: sourceRect.height - bounds.height * 0.16
    )
    let accentPath = NSBezierPath(
        roundedRect: accentRect,
        xRadius: accentWidth / 2,
        yRadius: accentWidth / 2
    )
    NSColor(calibratedRed: 0.60, green: 0.44, blue: 0.24, alpha: 1).setFill()
    accentPath.fill()

    let sourceLineColor = NSColor(calibratedRed: 0.48, green: 0.39, blue: 0.29, alpha: 0.95)
    let previewLineColor = NSColor(calibratedRed: 0.28, green: 0.39, blue: 0.54, alpha: 0.95)
    let lineHeight = max(2, bounds.width * 0.018)
    let shortLineWidth = sourceRect.width * 0.46
    let longLineWidth = sourceRect.width * 0.60
    let sourceStartX = sourceRect.minX + bounds.width * 0.055
    let sourceTopY = sourceRect.maxY - bounds.height * 0.12

    fillRoundedLine(
        x: sourceStartX,
        y: sourceTopY,
        width: shortLineWidth,
        height: lineHeight,
        color: sourceLineColor
    )
    fillRoundedLine(
        x: sourceStartX,
        y: sourceTopY - bounds.height * 0.08,
        width: longLineWidth,
        height: lineHeight,
        color: sourceLineColor.withAlphaComponent(0.75)
    )
    fillRoundedLine(
        x: sourceStartX,
        y: sourceTopY - bounds.height * 0.16,
        width: shortLineWidth * 0.85,
        height: lineHeight,
        color: sourceLineColor.withAlphaComponent(0.55)
    )

    let previewTitleWidth = previewRect.width * 0.62
    let previewStartX = previewRect.minX + bounds.width * 0.04
    let previewTopY = previewRect.maxY - bounds.height * 0.12
    fillRoundedLine(
        x: previewStartX,
        y: previewTopY,
        width: previewTitleWidth,
        height: lineHeight * 1.1,
        color: previewLineColor
    )
    fillRoundedLine(
        x: previewStartX,
        y: previewTopY - bounds.height * 0.085,
        width: previewRect.width * 0.72,
        height: lineHeight,
        color: previewLineColor.withAlphaComponent(0.55)
    )
    fillRoundedLine(
        x: previewStartX,
        y: previewTopY - bounds.height * 0.15,
        width: previewRect.width * 0.52,
        height: lineHeight,
        color: previewLineColor.withAlphaComponent(0.42)
    )
}

func fillRoundedLine(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, color: NSColor) {
    let rect = CGRect(x: x, y: y, width: width, height: height)
    let radius = height / 2
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    color.setFill()
    path.fill()
}

func flattenedBitmap(from source: NSBitmapImageRep, size: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size),
        pixelsHigh: Int(size),
        bitsPerSample: 8,
        samplesPerPixel: 3,
        hasAlpha: false,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: size, height: size)

    let bounds = CGRect(x: 0, y: 0, width: size, height: size)
    let image = NSImage(size: NSSize(width: size, height: size))
    image.addRepresentation(source)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(calibratedRed: 0.90, green: 0.81, blue: 0.65, alpha: 1).setFill()
    NSBezierPath(rect: bounds).fill()
    image.draw(in: bounds)
    NSGraphicsContext.restoreGraphicsState()

    return rep
}
