// 射氣球、套圈圈、彈珠台開幕後的攤位圖（蓋在夜市街插畫上「即將開張」的鐵門那一格）。
// 從插畫上剪下那一格，鐵門換成深色木牆、招牌和這攤的東西，櫃台借撈金魚攤的木頭櫃台。
// 也順便剪出鐵門（開幕動畫捲上去用）。
// 用法：swift tools/make_game_booths.swift <street.jpg> <粉圓字型 ttf> <輸出資料夾 assets/street>
// 座標以插畫寬 1949 計（跟 street_screen.dart 一樣），程式裡換算成實際像素。
import AppKit
import CoreText

let args = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let fontURL = URL(fileURLWithPath: args[2]) as CFURL
let outDir = args[3]
let W = src.width, H = src.height
let k = Double(H) / 576 // 1 單位 = k 像素（圖高 576 單位）

let descs = CTFontManagerCreateFontDescriptorsFromURL(fontURL) as! [CTFontDescriptor]
func font(_ size: Double) -> CTFont { CTFontCreateWithFontDescriptor(descs[0], size * k, nil) }

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func ctx(_ w: Int, _ h: Int) -> CGContext {
  CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func rgb(_ hex: UInt32, _ a: Double = 1) -> CGColor {
  CGColor(srgbRed: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
          blue: Double(hex & 255) / 255, alpha: a)
}
func save(_ c: CGContext, _ name: String) {
  let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
  print("寫入 \(outDir)/\(name)")
}

/// 開幕後的圖（含兩根柱子、櫃台）和鐵門的範圍：中心 [c] 往左右、上下的單位。
let openL = -102.0, openT = 166.0, openW = 204.0, openH = 220.0
let shutL = -84.0, shutT = 170.0, shutW = 168.0, shutH = 208.0
/// 撈金魚攤中心（借它的櫃台）。
let fishCenter = 727.0

/// 一張圖：左上角在插畫的 (x0, y0) 單位，寬高 w×h 單位；畫的時候用「插畫單位、y 往下」。
final class Canvas {
  let c: CGContext
  let x0: Double, y0: Double, pw: Int, ph: Int
  init(x0: Double, y0: Double, w: Double, h: Double) {
    self.x0 = x0; self.y0 = y0
    pw = Int((w * k).rounded()); ph = Int((h * k).rounded())
    c = ctx(pw, ph)
  }
  func px(_ x: Double) -> Double { (x - x0) * k }
  func py(_ y: Double) -> Double { Double(ph) - (y - y0) * k }
  func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: px(x), y: py(y)) }
  func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect {
    CGRect(x: px(x), y: py(y + h), width: w * k, height: h * k)
  }
  /// 把插畫上 (sx, sy) 開始 w×h 單位的一塊貼到這張圖的 (dx, dy)。
  func blit(_ sx: Double, _ sy: Double, _ w: Double, _ h: Double, to dx: Double, _ dy: Double) {
    let r = CGRect(x: (sx * k).rounded(), y: (sy * k).rounded(), width: (w * k).rounded(), height: (h * k).rounded())
    c.draw(src.cropping(to: r)!, in: rect(dx, dy, w, h))
  }
  func fill(_ r: CGRect, _ color: CGColor) { c.setFillColor(color); c.fill(r) }
  func roundRect(_ r: CGRect, _ radius: Double, fill: CGColor, stroke: CGColor? = nil, width: Double = 1.2) {
    let path = CGPath(roundedRect: r, cornerWidth: radius * k, cornerHeight: radius * k, transform: nil)
    c.addPath(path); c.setFillColor(fill); c.fillPath()
    if let stroke {
      c.addPath(path); c.setStrokeColor(stroke); c.setLineWidth(width * k); c.strokePath()
    }
  }
  func circle(_ x: Double, _ y: Double, _ r: Double, fill: CGColor, stroke: CGColor? = nil, width: Double = 1) {
    let rr = CGRect(x: px(x) - r * k, y: py(y) - r * k, width: 2 * r * k, height: 2 * r * k)
    c.setFillColor(fill); c.fillEllipse(in: rr)
    if let stroke { c.setStrokeColor(stroke); c.setLineWidth(width * k); c.strokeEllipse(in: rr) }
  }
  func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, fill: CGColor? = nil, stroke: CGColor? = nil,
               width: Double = 1) {
    let rr = CGRect(x: px(x) - rx * k, y: py(y) - ry * k, width: 2 * rx * k, height: 2 * ry * k)
    if let fill { c.setFillColor(fill); c.fillEllipse(in: rr) }
    if let stroke { c.setStrokeColor(stroke); c.setLineWidth(width * k); c.strokeEllipse(in: rr) }
  }
  func line(_ a: (Double, Double), _ b: (Double, Double), _ color: CGColor, _ width: Double) {
    c.setStrokeColor(color); c.setLineWidth(width * k); c.setLineCap(.round)
    c.move(to: p(a.0, a.1)); c.addLine(to: p(b.0, b.1)); c.strokePath()
  }
  func poly(_ pts: [(Double, Double)], fill: CGColor, stroke: CGColor? = nil, width: Double = 1) {
    c.move(to: p(pts[0].0, pts[0].1))
    for q in pts.dropFirst() { c.addLine(to: p(q.0, q.1)) }
    c.closePath()
    let path = c.path!
    c.setFillColor(fill); c.fillPath()
    if let stroke { c.addPath(path); c.setStrokeColor(stroke); c.setLineWidth(width * k); c.setLineJoin(.round); c.strokePath() }
  }
  /// 字的中心在 (x, y)；先描深色邊再填字。
  func text(_ s: String, _ x: Double, _ y: Double, size: Double, color: CGColor, outline: CGColor? = nil,
            outlineWidth: Double = 2.2) {
    func draw(_ attrs: [NSAttributedString.Key: Any]) {
      let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
      let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
      c.textPosition = CGPoint(x: px(x) - b.midX, y: py(y) - b.midY)
      CTLineDraw(line, c)
    }
    if let outline {
      draw([.font: font(size), .strokeColor: NSColor(cgColor: outline)!, .strokeWidth: outlineWidth * 100 / size / 3])
    }
    draw([.font: font(size), .foregroundColor: NSColor(cgColor: color)!])
  }
}

let ink = rgb(0x3A2414)

/// 深色木牆（直條木板）。
func backWall(_ v: Canvas, _ cx: Double) {
  let r = v.rect(cx + shutL, shutT, shutW, 150)
  v.c.saveGState()
  v.c.clip(to: r)
  let g = CGGradient(colorsSpace: cs, colors: [rgb(0x5C3A26), rgb(0x3E2619)] as CFArray, locations: [0, 1])!
  v.c.drawLinearGradient(g, start: CGPoint(x: r.midX, y: r.maxY), end: CGPoint(x: r.midX, y: r.minY), options: [])
  var x = cx + shutL
  while x < cx + shutL + shutW {
    v.line((x, shutT), (x, shutT + 150), rgb(0x2A170D, 0.55), 0.9)
    x += 16
  }
  v.c.restoreGState()
}

/// 招牌：淺色木板、兩條掛繩，寫攤名。
func sign(_ v: Canvas, _ cx: Double, _ name: String) {
  v.line((cx - 30, 172), (cx - 30, 183), rgb(0x2A170D), 1.2)
  v.line((cx + 30, 172), (cx + 30, 183), rgb(0x2A170D), 1.2)
  v.roundRect(v.rect(cx - 44, 181, 88, 29), 4, fill: rgb(0x9A6534), stroke: rgb(0x3A2414), width: 1.6)
  v.roundRect(v.rect(cx - 41, 183.5, 82, 24), 3, fill: rgb(0xB47A42))
  v.text(name, cx, 195.5, size: 15.5, color: rgb(0xFFF6E2), outline: rgb(0x3A2414), outlineWidth: 4)
}

/// 櫃台：檯面自己畫，前面的木板借撈金魚攤的。
func counter(_ v: Canvas, _ cx: Double) {
  // 撈金魚攤前面的木板（檯面下緣到地面）
  v.blit(fishCenter - 102 + 0.5, 331, 204, 55, to: cx - 102 + 0.5, 331)
  // 檯面
  v.roundRect(v.rect(cx - 98, 309, 196, 23), 3, fill: rgb(0xA8703D), stroke: ink, width: 1.4)
  v.fill(v.rect(cx - 96, 311, 192, 5), rgb(0xC48C52))
  v.line((cx - 96, 330), (cx + 96, 330), rgb(0x6B4220), 1.2)
}

func balloon(_ v: Canvas, _ x: Double, _ y: Double, _ r: Double, _ color: UInt32) {
  v.line((x, y + r), (x + 1.5, y + r + 6), rgb(0x6B4A2A), 0.6)
  v.poly([(x - 1.4, y + r + 1.2), (x + 1.4, y + r + 1.2), (x, y + r - 0.4)], fill: rgb(color))
  v.ellipse(x, y, r, r * 1.12, fill: rgb(color), stroke: ink, width: 0.9)
  v.ellipse(x - r * 0.38, y - r * 0.45, r * 0.2, r * 0.32, fill: rgb(0xFFFFFF, 0.7))
}

func dart(_ v: Canvas, _ x: Double, _ y: Double, _ len: Double, _ angle: Double) {
  let dx = cos(angle) * len, dy = sin(angle) * len
  v.line((x, y), (x + dx * 0.25, y + dy * 0.25), rgb(0x9AA4AE), 0.8)
  v.line((x + dx * 0.25, y + dy * 0.25), (x + dx * 0.75, y + dy * 0.75), rgb(0xC0392B), 1.6)
  let nx = -sin(angle) * 2.2, ny = cos(angle) * 2.2
  v.poly([(x + dx * 0.7, y + dy * 0.7), (x + dx + nx, y + dy + ny), (x + dx * 0.92, y + dy * 0.92), (x + dx - nx, y + dy - ny)],
         fill: rgb(0xF2C230))
}

func ring(_ v: Canvas, _ x: Double, _ y: Double, _ rx: Double, _ color: UInt32, flat: Double = 0.42) {
  v.ellipse(x, y + 0.6, rx, rx * flat, stroke: ink, width: 3)
  v.ellipse(x, y, rx, rx * flat, stroke: rgb(color), width: 2)
}

func bottle(_ v: Canvas, _ x: Double, _ base: Double, _ s: Double, _ color: UInt32) {
  v.poly([(x - s * 0.3, base), (x - s * 0.3, base - s * 0.9), (x - s * 0.12, base - s * 1.25), (x - s * 0.12, base - s * 1.5),
          (x + s * 0.12, base - s * 1.5), (x + s * 0.12, base - s * 1.25), (x + s * 0.3, base - s * 0.9), (x + s * 0.3, base)],
         fill: rgb(color), stroke: ink, width: 0.9)
  v.fill(v.rect(x - s * 0.3, base - s * 0.72, s * 0.6, s * 0.26), rgb(0xFFFFFF))
  v.fill(v.rect(x - s * 0.13, base - s * 1.62, s * 0.26, s * 0.12), rgb(0xE5473B))
}

func giftBox(_ v: Canvas, _ x: Double, _ base: Double, _ s: Double, _ color: UInt32) {
  v.fill(v.rect(x - s / 2, base - s * 0.8, s, s * 0.8), rgb(color))
  v.fill(v.rect(x - s * 0.09, base - s * 0.8, s * 0.18, s * 0.8), rgb(0xF2C230))
  v.c.setStrokeColor(ink); v.c.setLineWidth(0.9 * k); v.c.stroke(v.rect(x - s / 2, base - s * 0.8, s, s * 0.8))
  v.ellipse(x - s * 0.17, base - s * 0.88, s * 0.17, s * 0.1, fill: rgb(0xF2C230), stroke: ink, width: 0.7)
  v.ellipse(x + s * 0.17, base - s * 0.88, s * 0.17, s * 0.1, fill: rgb(0xF2C230), stroke: ink, width: 0.7)
}

func bear(_ v: Canvas, _ x: Double, _ base: Double, _ s: Double) {
  let fur: UInt32 = 0xB9824E
  v.ellipse(x, base - s * 0.35, s * 0.42, s * 0.38, fill: rgb(fur), stroke: ink, width: 0.9)
  for dx in [-0.33, 0.33] { v.circle(x + s * dx, base - s * 1.12, s * 0.15, fill: rgb(fur), stroke: ink, width: 0.8) }
  v.circle(x, base - s * 0.9, s * 0.38, fill: rgb(fur), stroke: ink, width: 0.9)
  v.ellipse(x, base - s * 0.8, s * 0.17, s * 0.12, fill: rgb(0xF1D7B0))
  for dx in [-0.14, 0.14] { v.circle(x + s * dx, base - s * 0.98, s * 0.045, fill: rgb(0x2A1A14)) }
  v.circle(x, base - s * 0.84, s * 0.05, fill: rgb(0x2A1A14))
}

func duck(_ v: Canvas, _ x: Double, _ base: Double, _ s: Double) {
  v.ellipse(x, base - s * 0.28, s * 0.5, s * 0.28, fill: rgb(0xF7D23E), stroke: ink, width: 0.9)
  v.circle(x + s * 0.18, base - s * 0.75, s * 0.26, fill: rgb(0xF7D23E), stroke: ink, width: 0.9)
  v.ellipse(x + s * 0.46, base - s * 0.7, s * 0.13, s * 0.07, fill: rgb(0xF08A3C))
  v.circle(x + s * 0.24, base - s * 0.8, s * 0.045, fill: rgb(0x2A1A14))
}

func marble(_ v: Canvas, _ x: Double, _ y: Double, _ r: Double) {
  v.circle(x, y, r, fill: rgb(0xBFC9D4), stroke: rgb(0x5B6670), width: 0.5)
  v.circle(x - r * 0.35, y - r * 0.35, r * 0.35, fill: rgb(0xFFFFFF, 0.9))
}

// ── 三攤的內容 ──

func balloonsBooth(_ v: Canvas, _ cx: Double) {
  // 洞洞板
  v.roundRect(v.rect(cx - 74, 214, 148, 92), 3, fill: rgb(0xEFD9AD), stroke: rgb(0x6B4220), width: 2)
  var y = 218.0
  while y < 304 {
    var x = cx - 71.0
    while x < cx + 72 { v.circle(x, y, 0.55, fill: rgb(0x603A16, 0.25)); x += 5 }
    y += 5
  }
  let colors: [UInt32] = [0xE5473B, 0x3F8FD6, 0xF2C230, 0x3FAE5A, 0x8B6BD6, 0xFF8FB8]
  for row in 0..<3 {
    let by = 228.0 + Double(row) * 27
    for col in 0..<7 {
      let bx = cx - 60 + Double(col) * 20 + (row == 1 ? 10 : 0)
      if bx > cx + 66 { continue }
      // 射破的空位
      if (row == 0 && col == 4) || (row == 2 && col == 1) { continue }
      balloon(v, bx, by, 7.2, colors[(row * 7 + col * 3) % colors.count])
    }
  }
  // 插在板子上的飛鏢
  dart(v, cx + 22, 230, 13, -2.6)
  dart(v, cx - 38, 282, 13, -0.5)
  counter(v, cx)
  // 櫃台上：一杯飛鏢、兩支散放的飛鏢
  v.poly([(cx + 52, 318), (cx + 68, 318), (cx + 66, 306), (cx + 54, 306)], fill: rgb(0x3F8FD6), stroke: ink, width: 1)
  for (i, a) in [-1.9, -1.6, -1.3].enumerated() { dart(v, cx + 56 + Double(i) * 4, 306, 14, a) }
  dart(v, cx - 60, 318, 16, -0.15)
  dart(v, cx - 34, 321, 16, 0.12)
}

func ringsBooth(_ v: Canvas, _ cx: Double) {
  // 三層階梯架子
  for (i, y) in [250.0, 274, 298].enumerated() {
    let w = 120.0 + Double(i) * 18
    v.fill(v.rect(cx - w / 2, y, w, 10), rgb(0xC0392B))
    v.fill(v.rect(cx - w / 2, y, w, 2.5), rgb(0xE5655A))
    v.c.setStrokeColor(ink); v.c.setLineWidth(1 * k); v.c.stroke(v.rect(cx - w / 2, y, w, 10))
  }
  // 獎品：後排比較少、比較大
  bear(v, cx, 250, 26)
  bottle(v, cx - 40, 250, 16, 0x59B36B)
  giftBox(v, cx + 40, 250, 18, 0xE5473B)
  duck(v, cx - 54, 274, 18)
  bottle(v, cx - 18, 274, 14, 0x4FA3E0)
  giftBox(v, cx + 18, 274, 16, 0x6C7BD9)
  bottle(v, cx + 52, 274, 14, 0xF08A3C)
  for (i, x) in [-64.0, -32, 0, 32, 64].enumerated() {
    let colors: [UInt32] = [0xF08A3C, 0x59B36B, 0xF4A3B8, 0x4FA3E0, 0xF7D23E]
    if i == 2 { giftBox(v, cx + x, 298, 13, 0x3FAE5A) } else { bottle(v, cx + x, 298, 12, colors[i]) }
  }
  // 套中的一個
  ring(v, cx + 18, 272, 10, 0xF2C230, flat: 0.38)
  // 左邊柱子上掛一串圈圈
  v.line((cx - 80, 222), (cx - 72, 222), rgb(0x9AA4AE), 1.4)
  for (i, c) in [0xE5473B, 0x3F8FD6, 0xF2C230, 0x3FAE5A].enumerated() {
    v.ellipse(cx - 74 + Double(i) * 1.2, 232 + Double(i) * 1.5, 7, 11, stroke: rgb(0x2A1A14), width: 3)
    v.ellipse(cx - 74 + Double(i) * 1.2, 232 + Double(i) * 1.5, 7, 11, stroke: rgb(UInt32(c)), width: 2)
  }
  counter(v, cx)
  // 櫃台上一疊圈圈
  for (i, c) in [0x3FAE5A, 0xF2C230, 0x3F8FD6, 0xE5473B, 0xFF8FB8].enumerated() {
    ring(v, cx + 62, 318 - Double(i) * 2.6, 13, UInt32(c), flat: 0.32)
  }
  ring(v, cx - 60, 320, 12, 0xE5473B, flat: 0.32)
}

func pinballBooth(_ v: Canvas, _ cx: Double) {
  // 牆上的得分表
  v.roundRect(v.rect(cx - 80, 214, 28, 54), 2, fill: rgb(0xFFF3D6), stroke: rgb(0x6B4220), width: 1.4)
  for (i, s) in ["20", "10", "6", "3"].enumerated() {
    v.text(s, cx - 66, 223 + Double(i) * 12.5, size: 8, color: rgb(0xC0392B))
  }
  // 兩台彈珠台（斜放的木箱、圓頂、奶油色台面）
  for (dx, scale) in [(10.0, 1.0), (62.0, 0.72)] {
    let x = cx + dx, w = 66 * scale, top = 309 - 96 * scale
    let r = v.rect(x - w / 2, top + w / 2 * 0.6, w, 96 * scale - w / 2 * 0.6)
    // 外框
    let frame = CGMutablePath()
    frame.addRect(r.insetBy(dx: -3 * k, dy: 0))
    frame.addEllipse(in: CGRect(x: r.minX - 3 * k, y: r.maxY - w / 2 * 0.6 * k - 3 * k, width: r.width + 6 * k,
                                height: w * 0.6 * k + 6 * k))
    v.c.addPath(frame); v.c.setFillColor(rgb(0x8C3B22)); v.c.fillPath()
    // 台面
    let face = CGMutablePath()
    face.addRect(r.insetBy(dx: 0, dy: 3 * k))
    face.addEllipse(in: CGRect(x: r.minX, y: r.maxY - w / 2 * 0.6 * k, width: r.width, height: w * 0.6 * k))
    v.c.addPath(face); v.c.setFillColor(rgb(0xFFF1D2)); v.c.fillPath()
    // 釘子
    var row = 0
    var py = top + w * 0.35
    while py < 300 - 14 * scale {
      var px = x - w / 2 + 6 * scale + (row.isMultiple(of: 2) ? 0 : 4 * scale)
      while px < x + w / 2 - 8 * scale { v.circle(px, py, 0.9 * scale, fill: rgb(0xB8860B)); px += 8 * scale }
      py += 7 * scale
      row += 1
    }
    // 洞
    v.circle(x - w * 0.22, top + w * 0.62, 3.2 * scale, fill: rgb(0xF2C230), stroke: rgb(0x9A6A00), width: 0.6)
    v.circle(x - w * 0.22, top + w * 0.62, 1.6 * scale, fill: rgb(0x2A1A14))
    v.circle(x + w * 0.12, top + w * 0.95, 3.2 * scale, fill: rgb(0xF2C230), stroke: rgb(0x9A6A00), width: 0.6)
    v.circle(x + w * 0.12, top + w * 0.95, 1.6 * scale, fill: rgb(0x2A1A14))
    // 底下的格子
    let slots: [UInt32] = [0x3F8FD6, 0x8B6BD6, 0x3FAE5A, 0xE5473B, 0x3FAE5A, 0x8B6BD6]
    let sw = (w - 8 * scale) / Double(slots.count)
    for (i, c) in slots.enumerated() {
      v.fill(v.rect(x - w / 2 + Double(i) * sw, 300 - 13 * scale, sw, 10 * scale), rgb(c))
    }
    // 右邊的發射軌道和把手
    v.line((x + w / 2 - 6 * scale, top + w * 0.3), (x + w / 2 - 6 * scale, 300 - 3 * scale), rgb(0x9AA4AE), 0.8)
    v.circle(x + w / 2 - 3 * scale, 302 - 2 * scale, 2.6 * scale, fill: rgb(0xE5473B), stroke: ink, width: 0.6)
    // 玻璃反光
    v.line((x - w * 0.3, top + w * 0.5), (x - w * 0.1, top + w * 0.3), rgb(0xFFFFFF, 0.6), 1.6 * scale)
    marble(v, x + w * 0.05, top + w * 0.5, 2 * scale)
  }
  counter(v, cx)
  // 櫃台上一碗彈珠
  v.poly([(cx - 72, 312), (cx - 44, 312), (cx - 48, 320), (cx - 68, 320)], fill: rgb(0xF4A3B8), stroke: ink, width: 1)
  for (i, dx) in [-66.0, -61, -56, -51, -63.5, -58.5, -53.5].enumerated() {
    marble(v, cx + dx, i < 4 ? 310.5 : 307.5, 2.6)
  }
  marble(v, cx - 30, 318, 2.6)
}

// ── 輸出 ──

let booths: [(String, Double, String, (Canvas, Double) -> Void)] = [
  ("balloons", 1390, "射氣球", balloonsBooth),
  ("rings", 1612, "套圈圈", ringsBooth),
  ("pinball", 1832, "彈珠台", pinballBooth),
]
for (name, cx, title, draw) in booths {
  let v = Canvas(x0: cx + openL, y0: openT, w: openW, h: openH)
  // 底：插畫原本這一格（柱子、遮雨棚下緣、人行道）
  v.blit(cx + openL, openT, openW, openH, to: cx + openL, openT)
  // 鐵門那塊先換成木牆，再畫招牌、內容、櫃台
  backWall(v, cx)
  sign(v, cx, title)
  draw(v, cx)
  // 兩根柱子要在櫃台前面嗎？撈金魚攤的柱子在櫃台後面，這裡也一樣：不重畫
  save(v.c, "booth_\(name).png")

  let s = Canvas(x0: cx + shutL, y0: shutT, w: shutW, h: shutH)
  s.blit(cx + shutL, shutT, shutW, shutH, to: cx + shutL, shutT)
  save(s.c, "booth_\(name)_closed.png")
}
