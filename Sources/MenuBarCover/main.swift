import AppKit
import Carbon

private enum DefaultsKey {
    static let legacyFrame = "menuBarCover.frame"
    static let subtitleFrame = "menuBarCover.subtitleFrame"
    static let menuBarFrame = "menuBarCover.menuBarFrame"
    static let visible = "menuBarCover.visible"
    static let locked = "menuBarCover.locked"
    static let mode = "menuBarCover.mode"
    static let menuBarXOffset = "menuBarCover.menuBarXOffset"
    static let menuBarWidthDelta = "menuBarCover.menuBarWidthDelta"
    static let menuBarPreset = "menuBarCover.menuBarPreset"
}

private enum CoverMode: String {
    case subtitle
    case menuBar

    var title: String {
        switch self {
        case .subtitle:
            return "Subtitle Cover"
        case .menuBar:
            return "Menu Bar Cover"
        }
    }

    var frameDefaultsKey: String {
        switch self {
        case .subtitle:
            return DefaultsKey.subtitleFrame
        case .menuBar:
            return DefaultsKey.menuBarFrame
        }
    }
}

private enum MenuBarPreset: String {
    case normal
    case recordingWide

    var title: String {
        switch self {
        case .normal:
            return "Normal"
        case .recordingWide:
            return "Recording Wide"
        }
    }
}

private enum HotKey: UInt32 {
    case toggleVisible = 1
    case toggleLocked = 2
    case moveUp = 3
    case moveDown = 4
    case growHeight = 5
    case shrinkHeight = 6
    case growWidth = 7
    case shrinkWidth = 8
    case showGuide = 9
    case toggleMode = 10
    case moveLeft = 11
    case moveRight = 12
    case toggleRecordingWide = 13
}

private enum DragMode {
    case move
    case resize(left: Bool, right: Bool, bottom: Bool, top: Bool)
}

private func fourCharCode(_ string: String) -> OSType {
    var result: OSType = 0
    for scalar in string.unicodeScalars.prefix(4) {
        result = (result << 8) + OSType(scalar.value)
    }
    return result
}

private func menuBarCoverBackgroundColor() -> NSColor {
    NSColor(calibratedRed: 0.902, green: 0.839, blue: 0.918, alpha: 1)
}

private func menuBarBlendColor(_ color: NSColor) -> NSColor {
    let rgb = color.usingColorSpace(.deviceRGB) ?? color
    let brightness = (rgb.redComponent + rgb.greenComponent + rgb.blueComponent) / 3
    if brightness > 0.72 {
        return NSColor(
            calibratedRed: min(1, max(0, rgb.redComponent * 0.958)),
            green: min(1, max(0, rgb.greenComponent * 0.91)),
            blue: min(1, max(0, rgb.blueComponent * 0.967)),
            alpha: 1
        )
    }
    return NSColor(
        calibratedRed: min(1, max(0, rgb.redComponent)),
        green: min(1, max(0, rgb.greenComponent)),
        blue: min(1, max(0, rgb.blueComponent)),
        alpha: 1
    )
}

private struct MenuBarPlacement {
    let frame: NSRect
    let tint: NSColor
    let endTint: NSColor
    let detectedWiFi: Bool
    let diagnostic: String
}

private struct PixelColor {
    let red: UInt8
    let green: UInt8
    let blue: UInt8

    var brightness: CGFloat {
        (CGFloat(red) + CGFloat(green) + CGFloat(blue)) / 3
    }

    var isDarkIconPixel: Bool {
        brightness < 190
    }

    var isBackgroundCandidate: Bool {
        let high = max(red, green, blue)
        let low = min(red, green, blue)
        let saturation = Int(high) - Int(low)
        return brightness > 90 || saturation > 70
    }
}

private final class PixelBuffer {
    let width: Int
    let height: Int
    private let bytesPerPixel = 4
    private let data: [UInt8]

    init?(image: CGImage) {
        let imageWidth = image.width
        let imageHeight = image.height
        let pixelSize = bytesPerPixel
        width = imageWidth
        height = imageHeight
        var buffer = [UInt8](repeating: 0, count: imageWidth * imageHeight * pixelSize)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let ok = buffer.withUnsafeMutableBytes { pointer -> Bool in
            guard let context = CGContext(
                data: pointer.baseAddress,
                width: imageWidth,
                height: imageHeight,
                bitsPerComponent: 8,
                bytesPerRow: imageWidth * pixelSize,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                return false
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight))
            return true
        }
        guard ok else { return nil }
        data = buffer
    }

    func colorAt(x: Int, y: Int) -> PixelColor? {
        guard x >= 0, y >= 0, x < width, y < height else { return nil }
        let index = (y * width + x) * bytesPerPixel
        return PixelColor(red: data[index], green: data[index + 1], blue: data[index + 2])
    }

    func isDark(x: Int, y: Int) -> Bool {
        colorAt(x: x, y: y)?.isDarkIconPixel ?? false
    }
}

private struct DarkComponent {
    let minX: Int
    let minY: Int
    let maxX: Int
    let maxY: Int
    let count: Int

    var width: Int { maxX - minX + 1 }
    var height: Int { maxY - minY + 1 }
    var midX: CGFloat { (CGFloat(minX) + CGFloat(maxX)) / 2 }
    var midY: CGFloat { (CGFloat(minY) + CGFloat(maxY)) / 2 }
}

private enum MenuBarAutoPlacer {
    static func placement(on screen: NSScreen) -> MenuBarPlacement {
        let menuHeight = max(22, menuBarHeight(for: screen) - 1)
        let baseWidth = defaultWidth(for: screen)
        let widthDelta = UserDefaults.standard.double(forKey: DefaultsKey.menuBarWidthDelta)
        let fallbackWidth = normalizedWidth(baseWidth + widthDelta, on: screen)
        let xOffset = UserDefaults.standard.double(forKey: DefaultsKey.menuBarXOffset)
        let fallbackFrame = normalizedFrame(
            NSRect(
                x: baseX(for: screen, width: fallbackWidth) + xOffset,
                y: screen.frame.maxY - menuHeight,
                width: fallbackWidth,
                height: menuHeight
            ),
            on: screen
        )

        let tint = menuBarCoverBackgroundColor()

        return MenuBarPlacement(
            frame: fallbackFrame,
            tint: tint,
            endTint: tint,
            detectedWiFi: false,
            diagnostic: "macbook-steel-fixed-tint-no-screen-capture"
        )
    }

    static func menuBarHeight(for screen: NSScreen) -> CGFloat {
        let topInset = screen.frame.maxY - screen.visibleFrame.maxY
        if topInset >= 24 {
            return min(44, topInset)
        }
        return max(24, min(44, NSStatusBar.system.thickness))
    }

    static func defaultWidth(for screen: NSScreen) -> CGFloat {
        if currentPreset() == .recordingWide {
            return max(180, recordingRightEdge(for: screen) - recordingLeftEdge(for: screen))
        }
        return min(max(screen.frame.width * 0.11, 148), 168)
    }

    static func normalizedWidth(_ width: CGFloat, on screen: NSScreen) -> CGFloat {
        if currentPreset() == .recordingWide {
            let maxWidth = max(180, recordingRightEdge(for: screen) - recordingLeftEdge(for: screen))
            return min(max(width, 140), maxWidth)
        }
        let maxWidth = min(max(screen.frame.width * 0.22, defaultWidth(for: screen)), 360)
        return min(max(width, 54), maxWidth)
    }

    static func baseX(for screen: NSScreen, width: CGFloat) -> CGFloat {
        if currentPreset() == .recordingWide {
            return recordingLeftEdge(for: screen)
        }
        let fallbackRightOffset = min(max(screen.frame.width * 0.24, 500), 620)
        let fallbackRightEdge = screen.frame.maxX - fallbackRightOffset
        return max(notchSafeLeft(for: screen), fallbackRightEdge - width)
    }

    private static func currentPreset() -> MenuBarPreset {
        guard
            let raw = UserDefaults.standard.string(forKey: DefaultsKey.menuBarPreset),
            let preset = MenuBarPreset(rawValue: raw)
        else {
            return .recordingWide
        }
        return preset
    }

    private static func notchSafeLeft(for screen: NSScreen) -> CGFloat {
        screen.frame.midX + min(max(screen.frame.width * 0.05, 74), 90) + 8
    }

    private static func recordingRightEdge(for screen: NSScreen) -> CGFloat {
        let dateReserve = min(max(screen.frame.width * 0.096, 136), 154)
        return screen.frame.maxX - dateReserve
    }

    private static func recordingLeftEdge(for screen: NSScreen) -> CGFloat {
        notchSafeLeft(for: screen)
    }

    static func normalizedFrame(_ frame: NSRect, on screen: NSScreen) -> NSRect {
        let menuHeight = max(22, menuBarHeight(for: screen) - 1)
        let width = normalizedWidth(frame.width, on: screen)
        let x = min(max(screen.frame.minX, frame.minX), screen.frame.maxX - width)
        return NSRect(
            x: x,
            y: screen.frame.maxY - menuHeight,
            width: width,
            height: menuHeight
        )
    }

    private static func sampledTint(on screen: NSScreen, menuHeight: CGFloat) -> NSColor? {
        guard let pixels = captureTopStrip(on: screen, menuHeight: menuHeight) else {
            return nil
        }
        return sampledMenuBarTint(from: pixels)
    }

    private static func sampledMenuBarTint(from pixels: PixelBuffer, xStart: Int = 0, xEnd: Int? = nil) -> NSColor? {
        var colors: [PixelColor] = []
        let sampleStep = 4
        let boundedXStart = max(0, min(pixels.width - 1, xStart))
        let boundedXEnd = max(boundedXStart + 1, min(pixels.width, xEnd ?? pixels.width))
        let yStart = max(0, pixels.height / 5)
        let yEnd = max(yStart + 1, pixels.height * 4 / 5)

        for y in stride(from: yStart, to: yEnd, by: sampleStep) {
            for x in stride(from: boundedXStart, to: boundedXEnd, by: sampleStep) {
                guard let color = pixels.colorAt(x: x, y: y), color.isBackgroundCandidate else {
                    continue
                }
                colors.append(color)
            }
        }

        guard colors.count > 30 else { return nil }
        colors.sort { $0.brightness < $1.brightness }
        let middle = max(0, min(colors.count - 1, colors.count / 10))
        let color = colors[middle]

        return NSColor(
            calibratedRed: CGFloat(color.red) / 255,
            green: CGFloat(color.green) / 255,
            blue: CGFloat(color.blue) / 255,
            alpha: 1
        )
    }

    private static func captureTopStrip(on screen: NSScreen, menuHeight: CGFloat) -> PixelBuffer? {
        nil
    }

    private static func detectWiFiCenterX(in pixels: PixelBuffer, scale: CGFloat) -> Int? {
        if let componentCenter = detectWiFiCenterXByComponents(in: pixels, scale: scale) {
            return componentCenter
        }

        let template = wifiTemplate(scale: scale)
        guard !template.points.isEmpty else { return nil }

        let templateWidth = template.width
        let templateHeight = template.height
        let yOrigin = max(0, min(pixels.height - templateHeight, (pixels.height - templateHeight) / 2))
        let xStart = max(templateWidth / 2, Int(CGFloat(pixels.width) * 0.45))
        let xEnd = pixels.width - templateWidth / 2 - 1

        var bestScore: CGFloat = 0
        var bestCenter: Int?

        guard xEnd > xStart else { return nil }

        for centerX in stride(from: xEnd, through: xStart, by: -1) {
            let originX = centerX - templateWidth / 2
            var hits = 0
            for point in template.points {
                if pixels.isDark(x: originX + point.x, y: yOrigin + point.y) {
                    hits += 1
                }
            }
            let score = CGFloat(hits) / CGFloat(template.points.count)
            if score > bestScore {
                bestScore = score
                bestCenter = centerX
            }
        }

        guard bestScore > 0.38 else { return nil }
        return bestCenter
    }

    private static func detectWiFiCenterXByComponents(in pixels: PixelBuffer, scale: CGFloat) -> Int? {
        let components = darkComponents(in: pixels).filter { component in
            component.width >= Int((3 * scale).rounded())
                && component.width <= Int((48 * scale).rounded())
                && component.height >= Int((2 * scale).rounded())
                && component.height <= Int((24 * scale).rounded())
                && component.minY < pixels.height * 4 / 5
                && component.minX > pixels.width * 45 / 100
        }

        var bestScore: CGFloat = 0
        var bestCenter: Int?
        let centerTolerance = max(5, 5 * scale)

        for upper in components {
            guard
                upper.width >= Int((12 * scale).rounded()),
                upper.height <= Int((9 * scale).rounded())
            else {
                continue
            }

            for middle in components {
                guard
                    middle.minY > upper.minY,
                    middle.minY <= upper.maxY + Int((8 * scale).rounded()),
                    middle.width < upper.width,
                    middle.width >= Int((8 * scale).rounded()),
                    abs(middle.midX - upper.midX) <= centerTolerance
                else {
                    continue
                }

                for dot in components {
                    guard
                        dot.minY > middle.minY,
                        dot.minY <= middle.maxY + Int((10 * scale).rounded()),
                        dot.width < middle.width,
                        dot.width <= Int((10 * scale).rounded()),
                        dot.height <= Int((8 * scale).rounded()),
                        abs(dot.midX - upper.midX) <= centerTolerance
                    else {
                        continue
                    }

                    let widthScore = CGFloat(upper.width - middle.width + middle.width - dot.width)
                    let centerScore = max(0, 20 - abs(middle.midX - upper.midX) - abs(dot.midX - upper.midX))
                    let verticalScore = CGFloat(max(0, dot.minY - upper.minY))
                    let score = widthScore + centerScore + verticalScore

                    if score > bestScore {
                        bestScore = score
                        bestCenter = Int(round((upper.midX + middle.midX + dot.midX) / 3))
                    }
                }
            }
        }

        return bestCenter
    }

    private static func darkComponents(in pixels: PixelBuffer) -> [DarkComponent] {
        var visited = [Bool](repeating: false, count: pixels.width * pixels.height)
        var components: [DarkComponent] = []

        func index(_ x: Int, _ y: Int) -> Int {
            y * pixels.width + x
        }

        for y in 0..<pixels.height {
            for x in 0..<pixels.width {
                let startIndex = index(x, y)
                guard !visited[startIndex], pixels.isDark(x: x, y: y) else {
                    continue
                }

                var stack = [(x, y)]
                visited[startIndex] = true
                var minX = x
                var maxX = x
                var minY = y
                var maxY = y
                var count = 0

                while let (currentX, currentY) = stack.popLast() {
                    count += 1
                    minX = min(minX, currentX)
                    maxX = max(maxX, currentX)
                    minY = min(minY, currentY)
                    maxY = max(maxY, currentY)

                    for (nextX, nextY) in [
                        (currentX + 1, currentY),
                        (currentX - 1, currentY),
                        (currentX, currentY + 1),
                        (currentX, currentY - 1)
                    ] where nextX >= 0 && nextY >= 0 && nextX < pixels.width && nextY < pixels.height {
                        let nextIndex = index(nextX, nextY)
                        if !visited[nextIndex], pixels.isDark(x: nextX, y: nextY) {
                            visited[nextIndex] = true
                            stack.append((nextX, nextY))
                        }
                    }
                }

                if count >= Int((10 * max(1, CGFloat(pixels.width) / 3000)).rounded()) {
                    components.append(DarkComponent(minX: minX, minY: minY, maxX: maxX, maxY: maxY, count: count))
                }
            }
        }

        return components
    }

    private static func detectLeftMostIconX(in pixels: PixelBuffer, before rightX: Int, maxWidth: Int, scale: CGFloat) -> Int? {
        let startX = max(0, rightX - maxWidth)
        let endX = max(startX, rightX)
        let yStart = max(0, pixels.height / 6)
        let yEnd = min(pixels.height, pixels.height * 5 / 6)
        let darkThreshold = max(2, Int((2 * scale).rounded()))
        let maxGap = max(3, Int((5 * scale).rounded()))
        let minClusterWidth = max(2, Int((2 * scale).rounded()))
        let maxClusterWidth = max(16, Int((70 * scale).rounded()))

        var clusters: [(start: Int, end: Int, darkTotal: Int)] = []
        var currentStart: Int?
        var currentEnd = 0
        var currentDarkTotal = 0
        var gap = 0

        for x in startX..<endX {
            var darkCount = 0
            for y in yStart..<yEnd where pixels.isDark(x: x, y: y) {
                darkCount += 1
            }

            if darkCount >= darkThreshold {
                if currentStart == nil {
                    currentStart = x
                    currentDarkTotal = 0
                }
                currentEnd = x
                currentDarkTotal += darkCount
                gap = 0
            } else if currentStart != nil {
                gap += 1
                if gap > maxGap, let start = currentStart {
                    let end = currentEnd
                    clusters.append((start, end, currentDarkTotal))
                    currentStart = nil
                    currentDarkTotal = 0
                    gap = 0
                }
            }
        }

        if let start = currentStart {
            clusters.append((start, currentEnd, currentDarkTotal))
        }

        let usable = clusters.filter { cluster in
            let width = cluster.end - cluster.start + 1
            return width >= minClusterWidth && width <= maxClusterWidth && cluster.darkTotal >= Int((18 * scale).rounded())
        }

        guard let leftMost = usable.map(\.start).min() else { return nil }
        return max(0, leftMost - Int((10 * scale).rounded()))
    }

    private static func wifiTemplate(scale: CGFloat) -> (width: Int, height: Int, points: [(x: Int, y: Int)]) {
        let width = max(20, Int((26 * scale).rounded()))
        let height = max(16, Int((22 * scale).rounded()))
        let centerX = CGFloat(width) / 2
        let centerY = CGFloat(height) * 0.82
        let thickness = max(1.2, 1.7 * scale)
        let radii = [5.2 * scale, 8.7 * scale, 12.2 * scale]
        var points: [(x: Int, y: Int)] = []

        for y in 0..<height {
            for x in 0..<width {
                let dx = CGFloat(x) - centerX
                let dy = centerY - CGFloat(y)
                let distance = hypot(dx, dy)
                let angle = atan2(dy, dx) * 180 / .pi
                let onArc = angle >= 28 && angle <= 152 && radii.contains { abs(distance - $0) <= thickness }
                let onDot = hypot(dx, CGFloat(y) - centerY) <= max(1.4 * scale, 1.6)
                if onArc || onDot {
                    points.append((x, y))
                }
            }
        }

        return (width, height, points)
    }
}

private final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private final class OverlayView: NSView {
    var mode: CoverMode = .subtitle {
        didSet {
            updateMaterialVisibility()
            needsDisplay = true
            window?.backgroundColor = backgroundColor
            window?.isOpaque = true
        }
    }

    var menuBarTint = menuBarCoverBackgroundColor() {
        didSet {
            if mode == .menuBar {
                needsDisplay = true
                window?.backgroundColor = backgroundColor
            }
        }
    }

    var menuBarEndTint = menuBarCoverBackgroundColor() {
        didSet {
            if mode == .menuBar {
                needsDisplay = true
            }
        }
    }

    var isLocked = true {
        didSet {
            needsDisplay = true
            window?.ignoresMouseEvents = isLocked
        }
    }

    var onFrameChanged: (() -> Void)?

    private let materialView = NSVisualEffectView()
    private var dragMode: DragMode?
    private var dragStartMouse = NSPoint.zero
    private var dragStartFrame = NSRect.zero
    private var trackingAreaRef: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupMaterialView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupMaterialView()
    }

    override var acceptsFirstResponder: Bool { true }
    override var isOpaque: Bool { true }

    private var edgeSize: CGFloat {
        mode == .menuBar ? 6 : 14
    }

    private var minWidth: CGFloat {
        mode == .menuBar ? 54 : 180
    }

    private var minHeight: CGFloat {
        mode == .menuBar ? 18 : 44
    }

    private var backgroundColor: NSColor {
        switch mode {
        case .subtitle:
            return .black
        case .menuBar:
            return menuBarTint
        }
    }

    private func setupMaterialView() {
        materialView.autoresizingMask = [.width, .height]
        materialView.frame = bounds
        materialView.blendingMode = .behindWindow
        materialView.material = .menu
        materialView.state = .active
        materialView.isEmphasized = false
        addSubview(materialView, positioned: .below, relativeTo: nil)
        updateMaterialVisibility()
    }

    private func updateMaterialVisibility() {
        materialView.isHidden = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func draw(_ dirtyRect: NSRect) {
        switch mode {
        case .subtitle:
            drawSubtitleCover(dirtyRect)
        case .menuBar:
            drawMenuBarCover(dirtyRect)
        }
    }

    private func drawSubtitleCover(_ dirtyRect: NSRect) {
        backgroundColor.setFill()
        dirtyRect.fill()

        drawUnlockedHandlesIfNeeded()
    }

    private func drawMenuBarCover(_ dirtyRect: NSRect) {
        backgroundColor.setFill()
        dirtyRect.fill()
    }

    private func drawUnlockedHandlesIfNeeded() {

        guard !isLocked else { return }

        NSColor.white.withAlphaComponent(0.72).setStroke()
        let outline = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(rect: outline)
        path.lineWidth = 2
        path.stroke()

        NSColor.white.withAlphaComponent(0.85).setFill()
        let handleSize: CGFloat = 8
        let handles = [
            NSRect(x: bounds.minX + 8, y: bounds.minY + 8, width: handleSize, height: handleSize),
            NSRect(x: bounds.maxX - 16, y: bounds.minY + 8, width: handleSize, height: handleSize),
            NSRect(x: bounds.minX + 8, y: bounds.maxY - 16, width: handleSize, height: handleSize),
            NSRect(x: bounds.maxX - 16, y: bounds.maxY - 16, width: handleSize, height: handleSize)
        ]
        for handle in handles {
            NSBezierPath(rect: handle).fill()
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard !isLocked, let window else { return }
        dragStartMouse = NSEvent.mouseLocation
        dragStartFrame = window.frame
        dragMode = dragMode(for: convert(event.locationInWindow, from: nil))
    }

    override func mouseDragged(with event: NSEvent) {
        guard !isLocked, let window, let dragMode else { return }

        let current = NSEvent.mouseLocation
        let dx = current.x - dragStartMouse.x
        let dy = current.y - dragStartMouse.y
        var next = dragStartFrame

        switch dragMode {
        case .move:
            next.origin.x += dx
            if mode == .subtitle {
                next.origin.y += dy
            }
        case let .resize(left, right, bottom, top):
            if left {
                next.origin.x = dragStartFrame.origin.x + dx
                next.size.width = dragStartFrame.size.width - dx
                if next.size.width < minWidth {
                    next.origin.x = dragStartFrame.maxX - minWidth
                    next.size.width = minWidth
                }
            }
            if right {
                next.size.width = max(minWidth, dragStartFrame.size.width + dx)
            }
            if mode == .subtitle, bottom {
                next.origin.y = dragStartFrame.origin.y + dy
                next.size.height = dragStartFrame.size.height - dy
                if next.size.height < minHeight {
                    next.origin.y = dragStartFrame.maxY - minHeight
                    next.size.height = minHeight
                }
            }
            if mode == .subtitle, top {
                next.size.height = max(minHeight, dragStartFrame.size.height + dy)
            }
        }

        window.setFrame(next, display: true)
        onFrameChanged?()
    }

    override func mouseUp(with event: NSEvent) {
        dragMode = nil
        onFrameChanged?()
    }

    override func mouseMoved(with event: NSEvent) {
        guard !isLocked else {
            NSCursor.arrow.set()
            return
        }
        switch dragMode(for: convert(event.locationInWindow, from: nil)) {
        case .move:
            NSCursor.openHand.set()
        case let .resize(left, right, bottom, top):
            if mode == .menuBar {
                NSCursor.resizeLeftRight.set()
                return
            }
            if (left || right) && !(top || bottom) {
                NSCursor.resizeLeftRight.set()
            } else if (top || bottom) && !(left || right) {
                NSCursor.resizeUpDown.set()
            } else {
                NSCursor.crosshair.set()
            }
        }
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: isLocked ? .arrow : .openHand)
    }

    private func dragMode(for point: NSPoint) -> DragMode {
        let left = point.x <= edgeSize
        let right = point.x >= bounds.maxX - edgeSize
        if mode == .menuBar {
            if left || right {
                return .resize(left: left, right: right, bottom: false, top: false)
            }
            return .move
        }

        let bottom = point.y <= edgeSize
        let top = point.y >= bounds.maxY - edgeSize

        if left || right || bottom || top {
            return .resize(left: left, right: right, bottom: bottom, top: top)
        }
        return .move
    }
}

private final class HotKeyManager {
    private var hotKeyRefs: [EventHotKeyRef?] = []
    private var eventHandler: EventHandlerRef?
    private let handler: (HotKey) -> Void

    init(handler: @escaping (HotKey) -> Void) {
        self.handler = handler
        register()
    }

    deinit {
        for ref in hotKeyRefs {
            if let ref {
                UnregisterEventHotKey(ref)
            }
        }
        if let eventHandler {
            RemoveEventHandler(eventHandler)
        }
    }

    private func register() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, eventRef, userData in
                guard let eventRef, let userData else { return noErr }

                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    eventRef,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr, let hotKey = HotKey(rawValue: hotKeyID.id) else {
                    return noErr
                }

                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    manager.handler(hotKey)
                }
                return noErr
            },
            1,
            &eventType,
            userData,
            &eventHandler
        )

        registerHotKey(.toggleVisible, keyCode: UInt32(kVK_ANSI_B), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.toggleLocked, keyCode: UInt32(kVK_ANSI_L), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.moveUp, keyCode: UInt32(kVK_UpArrow), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.moveDown, keyCode: UInt32(kVK_DownArrow), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.growHeight, keyCode: UInt32(kVK_UpArrow), modifiers: UInt32(cmdKey | optionKey | shiftKey))
        registerHotKey(.shrinkHeight, keyCode: UInt32(kVK_DownArrow), modifiers: UInt32(cmdKey | optionKey | shiftKey))
        registerHotKey(.growWidth, keyCode: UInt32(kVK_RightArrow), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.shrinkWidth, keyCode: UInt32(kVK_LeftArrow), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.showGuide, keyCode: UInt32(kVK_ANSI_Slash), modifiers: UInt32(cmdKey | optionKey | shiftKey))
        registerHotKey(.toggleMode, keyCode: UInt32(kVK_ANSI_M), modifiers: UInt32(cmdKey | optionKey))
        registerHotKey(.moveLeft, keyCode: UInt32(kVK_LeftArrow), modifiers: UInt32(cmdKey | optionKey | shiftKey))
        registerHotKey(.moveRight, keyCode: UInt32(kVK_RightArrow), modifiers: UInt32(cmdKey | optionKey | shiftKey))
        registerHotKey(.toggleRecordingWide, keyCode: UInt32(kVK_ANSI_R), modifiers: UInt32(cmdKey | optionKey))
    }

    private func registerHotKey(_ hotKey: HotKey, keyCode: UInt32, modifiers: UInt32) {
        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: fourCharCode("MBCv"), id: hotKey.rawValue)
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if status == noErr {
            hotKeyRefs.append(ref)
        }
    }
}

private final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let defaults = UserDefaults.standard
    private var statusItem: NSStatusItem?
    private var overlayPanel: OverlayPanel?
    private var overlayView: OverlayView?
    private var hotKeyManager: HotKeyManager?
    private var isVisible = true
    private var isLocked = true
    private var currentMode: CoverMode = .subtitle
    private var currentMenuBarTint = menuBarCoverBackgroundColor()
    private var currentMenuBarEndTint = menuBarCoverBackgroundColor()
    private var currentMenuBarPreset: MenuBarPreset = .normal

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        loadState()
        createOverlay()
        createMenuBarItem()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        hotKeyManager = HotKeyManager { [weak self] hotKey in
            self?.handle(hotKey)
        }
        applyVisibility()
        scheduleMenuBarAutoPlacementIfNeeded()
    }

    func windowDidMove(_ notification: Notification) {
        saveFrame()
    }

    func windowDidResize(_ notification: Notification) {
        saveFrame()
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        makeControlMenu()
    }

    private func createOverlay() {
        let initialFrame: NSRect
        if currentMode == .menuBar {
            let placement = automaticMenuBarPlacement(hideExistingOverlay: false)
            initialFrame = placement.frame
            currentMenuBarTint = placement.tint
            currentMenuBarEndTint = placement.endTint
            defaults.set(NSStringFromRect(placement.frame), forKey: DefaultsKey.menuBarFrame)
        } else {
            initialFrame = savedFrame(for: currentMode) ?? defaultFrame(for: currentMode)
        }

        let panel = OverlayPanel(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.delegate = self
        panel.backgroundColor = backgroundColor(for: currentMode)
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.isOpaque = true
        panel.isReleasedWhenClosed = false
        panel.level = .screenSaver
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]

        let view = OverlayView(frame: panel.contentView?.bounds ?? .zero)
        view.autoresizingMask = [.width, .height]
        view.mode = currentMode
        view.menuBarTint = currentMenuBarTint
        view.menuBarEndTint = currentMenuBarEndTint
        view.isLocked = isLocked
        view.onFrameChanged = { [weak self] in
            self?.saveFrame()
        }
        panel.contentView = view
        panel.ignoresMouseEvents = isLocked

        overlayPanel = panel
        overlayView = view
    }

    private func createMenuBarItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "MB"
        item.button?.toolTip = "Menu Bar Cover"
        statusItem = item
        rebuildMenu()
    }

    private func rebuildMenu() {
        statusItem?.menu = makeControlMenu()
    }

    private func makeControlMenu() -> NSMenu {
        let menu = NSMenu()

        let visibilityTitle = isVisible ? "Hide Cover" : "Show Cover"
        let visibilityItem = NSMenuItem(title: visibilityTitle, action: #selector(toggleVisible), keyEquivalent: "b")
        visibilityItem.keyEquivalentModifierMask = [.command, .option]
        visibilityItem.target = self
        menu.addItem(visibilityItem)

        let unlockTitle = currentMode == .menuBar ? "Unlock for Horizontal Adjust" : "Unlock for Drag/Resize"
        let lockTitle = isLocked ? unlockTitle : "Lock Click-Through"
        let lockItem = NSMenuItem(title: lockTitle, action: #selector(toggleLocked), keyEquivalent: "l")
        lockItem.keyEquivalentModifierMask = [.command, .option]
        lockItem.target = self
        menu.addItem(lockItem)

        menu.addItem(NSMenuItem.separator())

        let modeItem = NSMenuItem(title: "Mode", action: nil, keyEquivalent: "")
        let modeMenu = NSMenu()

        let subtitleItem = NSMenuItem(title: "Subtitle Cover", action: #selector(setSubtitleMode), keyEquivalent: "")
        subtitleItem.target = self
        subtitleItem.state = currentMode == .subtitle ? .on : .off
        modeMenu.addItem(subtitleItem)

        let menuBarItem = NSMenuItem(title: "Menu Bar Cover", action: #selector(setMenuBarMode), keyEquivalent: "")
        menuBarItem.target = self
        menuBarItem.state = currentMode == .menuBar ? .on : .off
        modeMenu.addItem(menuBarItem)

        modeMenu.addItem(NSMenuItem.separator())

        let toggleModeItem = NSMenuItem(title: "Toggle Mode", action: #selector(toggleMode), keyEquivalent: "m")
        toggleModeItem.keyEquivalentModifierMask = [.command, .option]
        toggleModeItem.target = self
        modeMenu.addItem(toggleModeItem)

        let autoPositionItem = NSMenuItem(title: "Auto Position Menu Bar Cover", action: #selector(autoPositionMenuBarCover), keyEquivalent: "")
        autoPositionItem.target = self
        modeMenu.addItem(autoPositionItem)

        let moveLeftItem = NSMenuItem(title: "Move Menu Bar Cover Left", action: #selector(moveIconCoverLeft), keyEquivalent: "")
        moveLeftItem.target = self
        modeMenu.addItem(moveLeftItem)

        let moveRightItem = NSMenuItem(title: "Move Menu Bar Cover Right", action: #selector(moveIconCoverRight), keyEquivalent: "")
        moveRightItem.target = self
        modeMenu.addItem(moveRightItem)

        menu.setSubmenu(modeMenu, for: modeItem)
        menu.addItem(modeItem)

        menu.addItem(NSMenuItem.separator())

        let presetItem = NSMenuItem(title: "Preset", action: nil, keyEquivalent: "")
        let presetMenu = NSMenu()

        let normalPresetItem = NSMenuItem(title: "Normal", action: #selector(setNormalMenuBarPreset), keyEquivalent: "")
        normalPresetItem.target = self
        normalPresetItem.state = currentMenuBarPreset == .normal ? .on : .off
        presetMenu.addItem(normalPresetItem)

        let recordingPresetItem = NSMenuItem(title: "Recording Wide", action: #selector(setRecordingWideMenuBarPreset), keyEquivalent: "r")
        recordingPresetItem.keyEquivalentModifierMask = [.command, .option]
        recordingPresetItem.target = self
        recordingPresetItem.state = currentMenuBarPreset == .recordingWide ? .on : .off
        presetMenu.addItem(recordingPresetItem)

        let toggleRecordingPresetItem = NSMenuItem(title: "Toggle Recording Wide", action: #selector(toggleRecordingWideMenuBarPreset), keyEquivalent: "")
        toggleRecordingPresetItem.target = self
        presetMenu.addItem(toggleRecordingPresetItem)

        menu.setSubmenu(presetMenu, for: presetItem)
        menu.addItem(presetItem)

        menu.addItem(NSMenuItem.separator())

        let guideItem = NSMenuItem(title: "Quick Guide...", action: #selector(showQuickGuide), keyEquivalent: "?")
        guideItem.keyEquivalentModifierMask = [.command, .option]
        guideItem.target = self
        menu.addItem(guideItem)

        menu.addItem(NSMenuItem.separator())

        let resetItem = NSMenuItem(title: "Reset Position", action: #selector(resetPosition), keyEquivalent: "0")
        resetItem.keyEquivalentModifierMask = [.command, .option]
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit Menu Bar Cover", action: #selector(quit), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    private func handle(_ hotKey: HotKey) {
        switch hotKey {
        case .toggleVisible:
            toggleVisible()
        case .toggleLocked:
            toggleLocked()
        case .moveUp:
            nudge(dx: 0, dy: 12)
        case .moveDown:
            nudge(dx: 0, dy: -12)
        case .growHeight:
            resize(dw: 0, dh: 12)
        case .shrinkHeight:
            resize(dw: 0, dh: -12)
        case .growWidth:
            resize(dw: 24, dh: 0)
        case .shrinkWidth:
            resize(dw: -24, dh: 0)
        case .showGuide:
            showQuickGuide()
        case .toggleMode:
            toggleMode()
        case .moveLeft:
            moveIconCoverLeft()
        case .moveRight:
            moveIconCoverRight()
        case .toggleRecordingWide:
            toggleRecordingWideMenuBarPreset()
        }
    }

    @objc private func toggleVisible() {
        isVisible.toggle()
        defaults.set(isVisible, forKey: DefaultsKey.visible)
        applyVisibility()
        rebuildMenu()
    }

    @objc private func toggleLocked() {
        isLocked.toggle()
        applyLockedState()
        rebuildMenu()
    }

    @objc private func resetPosition() {
        if currentMode == .menuBar {
            defaults.set(0, forKey: DefaultsKey.menuBarXOffset)
            defaults.set(0, forKey: DefaultsKey.menuBarWidthDelta)
            applyMenuBarPlacement(hideExistingOverlay: false)
        } else {
            overlayPanel?.setFrame(defaultFrame(for: currentMode), display: true)
            saveFrame()
        }
        if !isVisible {
            isVisible = true
            defaults.set(isVisible, forKey: DefaultsKey.visible)
            applyVisibility()
        }
        rebuildMenu()
    }

    @objc private func setSubtitleMode() {
        setMode(.subtitle)
    }

    @objc private func setMenuBarMode() {
        setMode(.menuBar)
    }

    @objc private func toggleMode() {
        setMode(currentMode == .subtitle ? .menuBar : .subtitle)
    }

    @objc private func autoPositionMenuBarCover() {
        if currentMode != .menuBar {
            setMode(.menuBar)
            return
        }
        applyMenuBarPlacement(hideExistingOverlay: false)
        if !isVisible {
            isVisible = true
            defaults.set(isVisible, forKey: DefaultsKey.visible)
            applyVisibility()
        }
        rebuildMenu()
    }

    @objc private func moveIconCoverLeft() {
        adjustMenuBarXOffset(by: -8)
    }

    @objc private func moveIconCoverRight() {
        adjustMenuBarXOffset(by: 8)
    }

    @objc private func setNormalMenuBarPreset() {
        setMenuBarPreset(.normal)
    }

    @objc private func setRecordingWideMenuBarPreset() {
        setMenuBarPreset(.recordingWide)
    }

    @objc private func toggleRecordingWideMenuBarPreset() {
        setMenuBarPreset(currentMenuBarPreset == .recordingWide ? .normal : .recordingWide)
    }

    private func setMenuBarPreset(_ preset: MenuBarPreset) {
        currentMenuBarPreset = preset
        defaults.set(preset.rawValue, forKey: DefaultsKey.menuBarPreset)
        defaults.set(0, forKey: DefaultsKey.menuBarXOffset)
        defaults.set(0, forKey: DefaultsKey.menuBarWidthDelta)

        if currentMode != .menuBar {
            setMode(.menuBar)
            return
        }

        applyMenuBarPlacement(hideExistingOverlay: false)
        saveFrame()
        if !isVisible {
            isVisible = true
            defaults.set(isVisible, forKey: DefaultsKey.visible)
            applyVisibility()
        }
        if isVisible {
            overlayPanel?.orderFrontRegardless()
        }
        rebuildMenu()
    }

    @objc private func showQuickGuide() {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = "Menu Bar Cover Quick Guide"
        alert.informativeText = """
        1. Default mode: Menu Bar Cover for cleaning up top-right menu-bar distractions.
        2. Mode: Cmd + Option + M switches menu-bar cover and subtitle cover.
        3. Menu Bar Cover uses the MacBook screen and covers a selected top-bar area.
        4. It is a blank menu-bar patch, so it blends into the top bar.
        5. Lock Click-Through: clicks pass to video or menu bar underneath.
        6. Show/Hide: Cmd + Option + B.
        7. Lock/Unlock: Cmd + Option + L.
        8. Menu Bar Cover unlocks only for horizontal movement and horizontal length changes.
        9. Move menu-bar cover left/right: Cmd + Option + Shift + Left/Right.
        10. Make menu-bar cover wider/narrower: Cmd + Option + Right/Left.
        11. Recording Wide: Cmd + Option + R covers from the MacBook notch's right edge to just before the date/time area.
        12. Reset Position returns Menu Bar Cover to the current preset's automatic MacBook placement.
        13. If the top MB menu is covered, right-click the Dock icon for the same controls.
        14. Show this guide: Cmd + Option + ?.
        """
        alert.addButton(withTitle: "Got it")
        alert.window.level = .screenSaver
        alert.window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        alert.runModal()
        if isVisible {
            overlayPanel?.orderFrontRegardless()
        }
    }

    private func setMode(_ mode: CoverMode) {
        guard currentMode != mode else { return }
        saveFrame()
        currentMode = mode
        defaults.set(currentMode.rawValue, forKey: DefaultsKey.mode)

        let nextFrame: NSRect
        if currentMode == .menuBar {
            nextFrame = automaticMenuBarPlacement(hideExistingOverlay: false).frame
        } else {
            nextFrame = savedFrame(for: currentMode) ?? defaultFrame(for: currentMode)
        }

        if currentMode == .menuBar, !isLocked {
            isLocked = true
            applyLockedState()
        }

        overlayPanel?.setFrame(nextFrame, display: true)
        overlayPanel?.isOpaque = true
        overlayPanel?.backgroundColor = backgroundColor(for: currentMode)
        overlayView?.mode = currentMode
        overlayView?.menuBarTint = currentMenuBarTint
        overlayView?.menuBarEndTint = currentMenuBarEndTint
        saveFrame()

        if isVisible {
            overlayPanel?.orderFrontRegardless()
        }
        scheduleMenuBarAutoPlacementIfNeeded()
        rebuildMenu()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    @objc private func screenParametersChanged() {
        scheduleMenuBarAutoPlacementIfNeeded()
    }

    private func applyLockedState() {
        overlayView?.isLocked = isLocked
        overlayPanel?.ignoresMouseEvents = isLocked
        defaults.set(isLocked, forKey: DefaultsKey.locked)
    }

    private func applyVisibility() {
        guard let overlayPanel else { return }
        if isVisible {
            overlayPanel.orderFrontRegardless()
        } else {
            overlayPanel.orderOut(nil)
        }
    }

    private func nudge(dx: CGFloat, dy: CGFloat) {
        guard let overlayPanel else { return }
        if currentMode == .menuBar {
            guard dx != 0 else { return }
            adjustMenuBarXOffset(by: dx * stepScale)
            return
        }

        var frame = overlayPanel.frame
        frame.origin.x += dx * stepScale
        frame.origin.y += dy * stepScale
        overlayPanel.setFrame(frame, display: true)
        saveFrame()
        if isVisible {
            overlayPanel.orderFrontRegardless()
        }
    }

    private func resize(dw: CGFloat, dh: CGFloat) {
        guard let overlayPanel else { return }
        if currentMode == .menuBar {
            guard dw != 0 else { return }
            adjustMenuBarWidthDelta(by: dw * stepScale)
            return
        }

        var frame = overlayPanel.frame
        let oldMidX = frame.midX
        frame.size.width = max(minWidth(for: currentMode), frame.width + dw * stepScale)
        frame.size.height = max(minHeight(for: currentMode), frame.height + dh * stepScale)
        frame.origin.x = oldMidX - frame.width / 2
        overlayPanel.setFrame(frame, display: true)
        saveFrame()
        if isVisible {
            overlayPanel.orderFrontRegardless()
        }
    }

    private func adjustMenuBarXOffset(by delta: CGFloat) {
        let current = defaults.double(forKey: DefaultsKey.menuBarXOffset)
        defaults.set(current + delta, forKey: DefaultsKey.menuBarXOffset)

        if currentMode != .menuBar {
            setMode(.menuBar)
            return
        }

        applyMenuBarPlacement(hideExistingOverlay: false)
        saveFrame()
        if isVisible {
            overlayPanel?.orderFrontRegardless()
        }
        rebuildMenu()
    }

    private func adjustMenuBarWidthDelta(by delta: CGFloat) {
        let current = defaults.double(forKey: DefaultsKey.menuBarWidthDelta)
        defaults.set(current + delta, forKey: DefaultsKey.menuBarWidthDelta)

        if currentMode != .menuBar {
            setMode(.menuBar)
            return
        }

        applyMenuBarPlacement(hideExistingOverlay: false)
        saveFrame()
        if isVisible {
            overlayPanel?.orderFrontRegardless()
        }
        rebuildMenu()
    }

    private func loadState() {
        if defaults.object(forKey: DefaultsKey.visible) == nil {
            isVisible = true
        } else {
            isVisible = defaults.bool(forKey: DefaultsKey.visible)
        }

        if defaults.object(forKey: DefaultsKey.locked) == nil {
            isLocked = true
        } else {
            isLocked = defaults.bool(forKey: DefaultsKey.locked)
        }

        if
            let rawMode = defaults.string(forKey: DefaultsKey.mode),
            let savedMode = CoverMode(rawValue: rawMode)
        {
            currentMode = savedMode
        } else {
            currentMode = .menuBar
        }

        if
            let rawPreset = defaults.string(forKey: DefaultsKey.menuBarPreset),
            let savedPreset = MenuBarPreset(rawValue: rawPreset)
        {
            currentMenuBarPreset = savedPreset
        } else {
            currentMenuBarPreset = .recordingWide
            defaults.set(MenuBarPreset.recordingWide.rawValue, forKey: DefaultsKey.menuBarPreset)
        }
    }

    private func saveFrame() {
        guard let frame = overlayPanel?.frame else { return }
        if currentMode == .menuBar {
            let normalized = normalizedMenuBarFrame(frame)
            rememberMenuBarAdjustment(from: normalized)
            defaults.set(NSStringFromRect(normalized), forKey: currentMode.frameDefaultsKey)
            return
        }
        defaults.set(NSStringFromRect(frame), forKey: currentMode.frameDefaultsKey)
    }

    private func normalizedMenuBarFrame(_ frame: NSRect) -> NSRect {
        let screen = builtInScreen() ?? targetScreen()
        return MenuBarAutoPlacer.normalizedFrame(frame, on: screen)
    }

    private func rememberMenuBarAdjustment(from frame: NSRect) {
        let screen = builtInScreen() ?? targetScreen()
        let width = MenuBarAutoPlacer.normalizedWidth(frame.width, on: screen)
        let widthDelta = width - MenuBarAutoPlacer.defaultWidth(for: screen)
        let baseX = MenuBarAutoPlacer.baseX(for: screen, width: width)
        defaults.set(widthDelta, forKey: DefaultsKey.menuBarWidthDelta)
        defaults.set(frame.minX - baseX, forKey: DefaultsKey.menuBarXOffset)
    }

    private func savedFrame(for mode: CoverMode) -> NSRect? {
        let raw: String?
        if mode == .subtitle {
            raw = defaults.string(forKey: DefaultsKey.subtitleFrame) ?? defaults.string(forKey: DefaultsKey.legacyFrame)
        } else {
            raw = defaults.string(forKey: DefaultsKey.menuBarFrame)
        }

        guard let raw else {
            return nil
        }
        let frame = NSRectFromString(raw)
        guard frame.width >= minWidth(for: mode), frame.height >= minHeight(for: mode) else {
            return nil
        }
        return frame
    }

    private var stepScale: CGFloat {
        currentMode == .menuBar ? 0.35 : 1
    }

    private func defaultFrame(for mode: CoverMode) -> NSRect {
        let target = targetScreen()
        let screen = target.frame
        switch mode {
        case .subtitle:
            let width = min(screen.width - 160, max(520, screen.width * 0.68))
            let height: CGFloat = 128
            let x = screen.midX - width / 2
            let y = screen.minY + max(54, screen.height * 0.07)
            return NSRect(x: x, y: y, width: width, height: height)
        case .menuBar:
            let menuHeight = MenuBarAutoPlacer.menuBarHeight(for: target)
            let width: CGFloat = 178
            let x = screen.maxX - width - 96
            let y = screen.maxY - menuHeight
            return NSRect(x: x, y: y, width: width, height: menuHeight)
        }
    }

    private func backgroundColor(for mode: CoverMode) -> NSColor {
        switch mode {
        case .subtitle:
            return .black
        case .menuBar:
            return currentMenuBarTint
        }
    }

    private func minWidth(for mode: CoverMode) -> CGFloat {
        mode == .menuBar ? 54 : 180
    }

    private func minHeight(for mode: CoverMode) -> CGFloat {
        mode == .menuBar ? 18 : 44
    }

    private func automaticMenuBarPlacement(hideExistingOverlay: Bool) -> MenuBarPlacement {
        let wasVisible = overlayPanel?.isVisible == true
        if hideExistingOverlay {
            overlayPanel?.orderOut(nil)
            RunLoop.current.run(until: Date().addingTimeInterval(0.04))
        }

        let placement = automaticMenuBarPlacementAcrossScreens()
        currentMenuBarTint = placement.tint
        currentMenuBarEndTint = placement.endTint
        defaults.set(placement.detectedWiFi, forKey: "menuBarCover.lastAutoDetectedWiFi")
        defaults.set(placement.diagnostic, forKey: "menuBarCover.lastAutoDiagnostic")
        defaults.set(NSStringFromRect(placement.frame), forKey: "menuBarCover.lastAutoFrame")

        if hideExistingOverlay, wasVisible, isVisible {
            overlayPanel?.orderFrontRegardless()
        }

        return placement
    }

    private func automaticMenuBarPlacementAcrossScreens() -> MenuBarPlacement {
        MenuBarAutoPlacer.placement(on: builtInScreen() ?? targetScreen())
    }

    private func orderedScreensForAutoPlacement() -> [NSScreen] {
        let mouseScreen = targetScreen()
        var result = [mouseScreen]

        if let main = NSScreen.main, !result.contains(where: { $0 === main }) {
            result.append(main)
        }

        for screen in NSScreen.screens where !result.contains(where: { $0 === screen }) {
            result.append(screen)
        }

        return result
    }

    private func builtInScreen() -> NSScreen? {
        NSScreen.screens.first { screen in
            guard
                let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else {
                return false
            }
            return CGDisplayIsBuiltin(CGDirectDisplayID(screenNumber.uint32Value)) != 0
        }
    }

    private func applyMenuBarPlacement(hideExistingOverlay: Bool) {
        let placement = automaticMenuBarPlacement(hideExistingOverlay: hideExistingOverlay)
        overlayPanel?.setFrame(placement.frame, display: true)
        overlayPanel?.isOpaque = true
        overlayPanel?.backgroundColor = placement.tint
        overlayView?.menuBarTint = placement.tint
        overlayView?.menuBarEndTint = placement.endTint
        defaults.set(NSStringFromRect(placement.frame), forKey: DefaultsKey.menuBarFrame)
    }

    private func scheduleMenuBarAutoPlacementIfNeeded() {
        guard currentMode == .menuBar else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            guard let self, self.currentMode == .menuBar else { return }
            self.applyMenuBarPlacement(hideExistingOverlay: false)
            self.saveFrame()
            if self.isVisible {
                self.overlayPanel?.orderFrontRegardless()
            }
        }
    }

    private func targetScreen() -> NSScreen {
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { screen in
            NSMouseInRect(mouse, screen.frame, false)
        }) {
            return screen
        }
        if let main = NSScreen.main {
            return main
        }
        return NSScreen.screens[0]
    }
}

private let app = NSApplication.shared
private let delegate = AppDelegate()
app.delegate = delegate
app.run()
