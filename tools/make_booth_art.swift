// 夜市街上的攤位圖（整個攤位含遮雨棚、燈籠，透明背景），蓋在夜市街插畫上原本的攤位：
// 記憶翻牌攤、撈金魚攤、金幣攤，以及開幕後的射氣球、套圈圈、彈珠台。
// 原圖是 864×1152 透明背景的手繪攤位；這裡裁掉上下空白，在空白木招牌上寫攤名，
// 再畫開幕動畫捲上去的鐵門（射氣球、套圈圈、彈珠台共用一張；撈金魚攤柱子比較寬，另外一張）。
// 用法：swift tools/make_booth_art.swift <原圖資料夾（cards.png、goldfish.png⋯）> <粉圓字型 ttf> <輸出資料夾 assets/street>
// 改了裁切、招牌或鐵門範圍，street_screen.dart 的 _boothArts 要跟著改。
import AppKit
import CoreText

let args = CommandLine.arguments
let srcDir = args[1]
let descs = CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath: args[2]) as CFURL) as! [CTFontDescriptor]
let outDir = args[3]
let fontSize = 58.0

/// 每一攤：檔名、攤名、保留的上下範圍（原圖像素，y 往下）、空白木招牌的中心。
let booths: [(name: String, title: String, cropTop: Double, cropHeight: Double, sign: CGPoint)] = [
  ("cards", "記憶翻牌攤", 60, 1070, CGPoint(x: 432, y: 356)),
  ("goldfish", "撈金魚", 60, 1070, CGPoint(x: 432, y: 382)),
  ("coins", "金幣攤", 60, 1070, CGPoint(x: 431, y: 362)),
  ("balloons", "射氣球", 100, 980, CGPoint(x: 432, y: 401)),
  ("rings", "套圈圈", 100, 980, CGPoint(x: 432, y: 401)),
  ("pinball", "彈珠台", 100, 980, CGPoint(x: 432, y: 401)),
]

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ hex: UInt32) -> NSColor {
  NSColor(srgbRed: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
          blue: Double(hex & 255) / 255, alpha: 1)
}

for b in booths {
  let (name, title) = (b.name, b.title)
  let crop = CGRect(x: 0, y: b.cropTop, width: 864, height: b.cropHeight)
  let signCenter = b.sign
  let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: "\(srcDir)/\(name).png")))!.cgImage!
  let w = Int(crop.width), h = Int(crop.height)
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  // CGContext 的 y 往上：原圖整張畫上去，讓 crop 那塊剛好落在畫布裡
  c.draw(src, in: CGRect(x: -crop.minX, y: crop.maxY - Double(src.height), width: Double(src.width),
                         height: Double(src.height)))
  // 攤名：淺色木招牌上寫深咖啡色字（描邊會把「圈」字的空隙填滿，所以不描邊）
  let font = CTFontCreateWithFontDescriptor(descs[0], fontSize, nil)
  func draw(_ attrs: [NSAttributedString.Key: Any]) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: title, attributes: attrs))
    let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    c.textPosition = CGPoint(x: signCenter.x - crop.minX - b.midX, y: crop.maxY - signCenter.y - b.midY)
    CTLineDraw(line, c)
  }
  draw([.font: font, .foregroundColor: rgb(0x4A2A12)])
  let out = "\(outDir)/booth_\(name).png"
  try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: out))
  print("寫入 \(out)")
}

// ── 開幕動畫用的鐵門：蓋在攤位兩根柱子之間、招牌下緣到櫃台前緣 ──
/// [file]：輸出檔名；[size]：鐵門的大小（原圖像素）。
func drawShutter(_ file: String, _ size: CGSize) {
  let w = Int(size.width), h = Int(size.height)
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let W = Double(w), H = Double(h)
  func y(_ top: Double) -> Double { H - top } // 改成 y 往下
  func fill(_ r: CGRect, _ hex: UInt32) { c.setFillColor(rgb(hex).cgColor); c.fill(r) }
  let ink = rgb(0x3A2A20).cgColor
  // 底：暖灰色鐵捲門
  fill(CGRect(x: 0, y: 0, width: W, height: H), 0xA9A39A)
  // 一條條鐵片：上亮下暗＋深色縫
  let top = 30.0, bottom = H - 22, slat = 19.0
  var t = top
  while t < bottom {
    let hgt = min(slat, bottom - t)
    fill(CGRect(x: 0, y: y(t + hgt), width: W, height: hgt), 0xB3ADA4)
    fill(CGRect(x: 0, y: y(t + 5), width: W, height: 5), 0xC9C3B9)
    fill(CGRect(x: 0, y: y(t + hgt), width: W, height: 4), 0x8E887F)
    fill(CGRect(x: 0, y: y(t + hgt), width: W, height: 1.6), 0x5E5850)
    t += slat
  }
  // 上面的捲軸箱
  fill(CGRect(x: 0, y: y(top), width: W, height: top), 0x7D766D)
  fill(CGRect(x: 0, y: y(top), width: W, height: 4), 0x5A544C)
  fill(CGRect(x: 0, y: y(9), width: W, height: 4), 0x9A938A)
  // 下面的底條和把手
  fill(CGRect(x: 0, y: 0, width: W, height: 22), 0x7D766D)
  fill(CGRect(x: 0, y: 18, width: W, height: 4), 0x5A544C)
  c.setFillColor(rgb(0x4A443C).cgColor)
  c.addPath(CGPath(roundedRect: CGRect(x: W / 2 - 26, y: 6, width: 52, height: 9), cornerWidth: 4, cornerHeight: 4,
                   transform: nil))
  c.fillPath()
  // 左右兩側的陰影（柱子內側）
  for (x, flip) in [(0.0, false), (W - 18, true)] {
    let g = CGGradient(colorsSpace: cs, colors: [CGColor(gray: 0, alpha: 0.35), CGColor(gray: 0, alpha: 0)] as CFArray,
                       locations: [0, 1])!
    c.saveGState(); c.clip(to: CGRect(x: x, y: 0, width: 18, height: H))
    c.drawLinearGradient(g, start: CGPoint(x: flip ? W : 0, y: 0), end: CGPoint(x: flip ? W - 18 : 18, y: 0), options: [])
    c.restoreGState()
  }
  // 外框
  c.setStrokeColor(ink); c.setLineWidth(4); c.stroke(CGRect(x: 2, y: 2, width: W - 4, height: H - 4))
  // 掛著的「即將開張」木牌：釘子、兩條繩子、木牌
  let nail = CGPoint(x: W / 2, y: y(150))
  let plate = CGRect(x: W / 2 - 128, y: y(282), width: 256, height: 82)
  c.setStrokeColor(rgb(0x5A3A1E).cgColor); c.setLineWidth(4); c.setLineCap(.round)
  c.move(to: CGPoint(x: plate.minX + 40, y: plate.maxY)); c.addLine(to: nail)
  c.addLine(to: CGPoint(x: plate.maxX - 40, y: plate.maxY)); c.strokePath()
  c.setFillColor(rgb(0x4A443C).cgColor); c.fillEllipse(in: CGRect(x: nail.x - 7, y: nail.y - 7, width: 14, height: 14))
  c.setShadow(offset: CGSize(width: 0, height: -4), blur: 6, color: CGColor(gray: 0, alpha: 0.4))
  c.setFillColor(rgb(0xD9AE72).cgColor)
  c.addPath(CGPath(roundedRect: plate, cornerWidth: 10, cornerHeight: 10, transform: nil)); c.fillPath()
  c.setShadow(offset: .zero, blur: 0, color: nil)
  c.setStrokeColor(rgb(0x6B4422).cgColor); c.setLineWidth(4)
  c.addPath(CGPath(roundedRect: plate, cornerWidth: 10, cornerHeight: 10, transform: nil)); c.strokePath()
  // 木紋
  c.setStrokeColor(rgb(0xC3955A).cgColor); c.setLineWidth(2)
  for dy in [12.0, 70.0] { // 木紋只畫在字的上下，不穿過字
    c.move(to: CGPoint(x: plate.minX + 16, y: plate.maxY - dy)); c.addLine(to: CGPoint(x: plate.maxX - 16, y: plate.maxY - dy))
  }
  c.strokePath()
  let font = CTFontCreateWithFontDescriptor(descs[0], 46, nil)
  let line = CTLineCreateWithAttributedString(NSAttributedString(string: "即將開張",
    attributes: [.font: font, .foregroundColor: rgb(0x4A2A12)]))
  let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
  c.textPosition = CGPoint(x: plate.midX - b.midX, y: plate.midY - b.midY)
  CTLineDraw(line, c)
  let out = "\(outDir)/\(file)"
  try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: out))
  print("寫入 \(out)")
}

// 射氣球、套圈圈、彈珠台：原圖 (138, 452) 起；撈金魚攤：原圖 (105, 442) 起
drawShutter("booth_shutter.png", CGSize(width: 588, height: 456))
drawShutter("booth_shutter_goldfish.png", CGSize(width: 652, height: 463))
