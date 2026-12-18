// 夜市街加「金幣攤」：把三間「即將開張」整排往右移一格（蓋掉最右邊「之後往這裡加」的空位），
// 空出來的第 4 格放金幣攤插畫（灰底挖掉，招牌寫上「金幣攤」）。
// 用法：swift tools/make_coin_stall.swift <原本的 street.jpg> <輸出 street.jpg> <粉圓字型 ttf> <金幣攤插畫 tools/art/coin_stall_src.png>
// 座標以圖寬 1728 計（跟 street_screen.dart 一樣），程式裡換算成實際像素。
import AppKit
import CoreText

let args = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let W = src.width, H = src.height
let k = Double(W) / 1728 // 1 單位 = k 像素
func u(_ v: Double) -> Int { Int((v * k).rounded()) }

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func ctx(_ w: Int, _ h: Int) -> CGContext {
  CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
// 讀成陣列（左上角為原點）
let srcCtx = ctx(W, H)
srcCtx.draw(src, in: CGRect(x: 0, y: 0, width: W, height: H))
let n = W * H * 4
let orig = Array(UnsafeBufferPointer(start: srcCtx.data!.bindMemory(to: UInt8.self, capacity: n), count: n))
var out = orig
func at(_ x: Int, _ y: Int) -> Int { (y * W + x) * 4 }
func get(_ a: [UInt8], _ x: Int, _ y: Int) -> (Double, Double, Double) {
  let i = at(x, y); return (Double(a[i]), Double(a[i + 1]), Double(a[i + 2]))
}
func put(_ x: Int, _ y: Int, _ c: (Double, Double, Double), _ t: Double = 1) {
  let i = at(x, y)
  let o = (Double(out[i]), Double(out[i + 1]), Double(out[i + 2]))
  out[i] = UInt8(max(0, min(255, o.0 + (c.0 - o.0) * t)))
  out[i + 1] = UInt8(max(0, min(255, o.1 + (c.1 - o.1) * t)))
  out[i + 2] = UInt8(max(0, min(255, o.2 + (c.2 - o.2) * t)))
  out[i + 3] = 255
}

// 1) 三間即將開張（948、1170、1390）連同上面的燈串往右移 221，只移街道上方（人行道以下維持原樣）
let shift = u(221)
let bandX0 = u(838), bandX1 = u(1500), bandY1 = u(390)
let feather = u(10)
for y in 0..<bandY1 {
  // 靠近人行道的幾行慢慢淡出，接縫不會一條硬線
  let vy = y > bandY1 - feather ? Double(bandY1 - y) / Double(feather) : 1
  for x in bandX0..<bandX1 {
    let dx = x + shift
    if dx >= W { continue }
    // 左右接縫都在攤位之間的空隙，做一點淡入淡出
    let fx = min(1, Double(x - bandX0) / Double(feather), Double(bandX1 - x) / Double(feather))
    put(dx, y, get(orig, x, y), min(vy, max(fx, dx + feather >= W ? 1 : fx)))
  }
}

// 2) 第 4 格（中心 948）放金幣攤插畫：灰底挖掉，外面透出夜市街、攤子裡面補成深木色牆
let cx = 948.0 // 金幣攤中心
let art = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[4])))!.cgImage!
let aw = art.width, ah = art.height
let artCtx = ctx(aw, ah)
artCtx.draw(art, in: CGRect(x: 0, y: 0, width: aw, height: ah))
var ap = Array(UnsafeBufferPointer(start: artCtx.data!.bindMemory(to: UInt8.self, capacity: aw * ah * 4), count: aw * ah * 4))
// 灰底：飽和度低、亮度中間、偏暖（紅比藍多）；銀幣是不偏色的灰，不會被當成背景
var grey = [Bool](repeating: false, count: aw * ah)
for i in 0..<(aw * ah) {
  let r = Double(ap[i * 4]), g = Double(ap[i * 4 + 1]), b = Double(ap[i * 4 + 2])
  let mx = max(r, g, b), mn = min(r, g, b)
  grey[i] = mx > 70 && mx < 205 && (mx - mn) / mx < 0.16 && r - b >= 6
}
// 連在一起的灰色區塊：碰到圖邊的是外面，夠大的是攤子裡面
var comp = [Int](repeating: -1, count: aw * ah)
var kind: [Int] = [] // 0 不是背景、1 外面、2 裡面
for start in 0..<(aw * ah) where grey[start] && comp[start] < 0 {
  let id = kind.count
  var stackIdx = [start], members = 0, border = false
  comp[start] = id
  while let i = stackIdx.popLast() {
    members += 1
    let x = i % aw, y = i / aw
    if x == 0 || y == 0 || x == aw - 1 || y == ah - 1 { border = true }
    for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
      let nx = x + dx, ny = y + dy
      guard nx >= 0, ny >= 0, nx < aw, ny < ah else { continue }
      let j = ny * aw + nx
      if grey[j] && comp[j] < 0 { comp[j] = id; stackIdx.append(j) }
    }
  }
  kind.append(border || members > aw * ah / 400 ? 1 : 0)
}
// 牆的顏色：取翻牌攤後面的深木牆
var wall = (0.0, 0.0, 0.0), wn = 0.0
for y in u(212)..<u(222) { for x in u(470)..<u(540) {
  let c = get(orig, x, y); wall = (wall.0 + c.0, wall.1 + c.1, wall.2 + c.2); wn += 1 } }
wall = (wall.0 / wn, wall.1 / wn, wall.2 / wn)
// 攤子裡面（柱子之間、雨棚下到櫃台）的灰底補成牆，外面的挖空
let inside = CGRect(x: 128, y: 240, width: 610, height: 600)
for i in 0..<(aw * ah) {
  let c = comp[i]
  guard c >= 0, kind[c] == 1 else { continue }
  if !inside.contains(CGPoint(x: i % aw, y: i / aw)) {
    ap[i * 4] = 0; ap[i * 4 + 1] = 0; ap[i * 4 + 2] = 0; ap[i * 4 + 3] = 0
  } else {
    // 牆上方暗、下方稍亮一點
    let t = 0.85 + 0.25 * Double(i / aw) / Double(ah)
    ap[i * 4] = UInt8(min(255, wall.0 * t)); ap[i * 4 + 1] = UInt8(min(255, wall.1 * t)); ap[i * 4 + 2] = UInt8(min(255, wall.2 * t))
    ap[i * 4 + 3] = 255
  }
}
// 挖空的邊緣會留一圈灰：跟透明相鄰的灰色像素也去掉
for _ in 0..<2 {
  var kill: [Int] = []
  for y in 1..<(ah - 1) { for x in 1..<(aw - 1) {
    let i = y * aw + x
    guard ap[i * 4 + 3] > 0 else { continue }
    let r = Double(ap[i * 4]), g = Double(ap[i * 4 + 1]), b = Double(ap[i * 4 + 2])
    let mx = max(r, g, b), mn = min(r, g, b)
    guard mx > 60, (mx - mn) / mx < 0.22 else { continue }
    if ap[(i - 1) * 4 + 3] == 0 || ap[(i + 1) * 4 + 3] == 0 || ap[(i - aw) * 4 + 3] == 0 || ap[(i + aw) * 4 + 3] == 0 {
      kill.append(i)
    }
  } }
  for i in kill { ap[i * 4 + 3] = 0; ap[i * 4] = 0; ap[i * 4 + 1] = 0; ap[i * 4 + 2] = 0 }
}
let cut = ctx(aw, ah)
ap.withUnsafeBytes { cut.data!.copyMemory(from: $0.baseAddress!, byteCount: ap.count) }
let cutImage = cut.makeImage()!
// 攤子在插畫裡的範圍（雨棚左右端、雨棚頂到櫃台底），對到街上第 4 格
let artBox = CGRect(x: 58, y: 98, width: 748, height: 940)
// 雨棚頂對齊其他攤（約 126），剛好蓋住原本的紫色雨棚
let boxH = 392.0 - 126.0, boxW = boxH * Double(artBox.width / artBox.height)
let boxTop = 392.0 - boxH // 櫃台底跟其他攤一樣在 392
let scale = boxW * k / Double(artBox.width)

// 3) 先把第 4 格原本的紫色攤子擦成夜市街的背景（拿右邊移走前的空位 1500 附近的夜空和燈串會對不上，
//    所以直接用往右移以前、第 4 格左右兩邊的空隙顏色一行一行補）
for y in u(boxTop + 3)..<u(393) {
  let l = get(out, u(cx - boxW / 2 - 6), y), r = get(out, u(cx + boxW / 2 + 6), y)
  for x in u(cx - boxW / 2 - 4)...u(cx + boxW / 2 + 4) {
    let t = Double(x - u(cx - boxW / 2 - 4)) / Double(u(boxW + 8))
    put(x, y, (l.0 + (r.0 - l.0) * t, l.1 + (r.1 - l.1) * t, l.2 + (r.2 - l.2) * t))
  }
}

// 4) 貼上金幣攤、寫招牌
var outCtx = ctx(W, H)
out.withUnsafeBytes { outCtx.data!.copyMemory(from: $0.baseAddress!, byteCount: n) }
let g = outCtx
g.translateBy(x: 0, y: CGFloat(H))
g.scaleBy(x: 1, y: -1) // 改成左上角為原點
g.interpolationQuality = .high
func col(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
  CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
          blue: CGFloat(hex & 255) / 255, alpha: a)
}
let ink = col(0x4A2A1C)
let dest = CGRect(x: cx * k - Double(artBox.midX) * scale, y: boxTop * k - Double(artBox.minY) * scale,
                  width: Double(aw) * scale, height: Double(ah) * scale)
g.saveGState()
// 圖是上下顛倒畫的（context 已翻轉），畫圖時再翻回來
g.translateBy(x: dest.minX, y: dest.maxY)
g.scaleBy(x: 1, y: -1)
g.draw(cutImage, in: CGRect(x: 0, y: 0, width: dest.width, height: dest.height))
g.restoreGState()
// 招牌在插畫上的中心（像素），換算到街上
let signCenterY = boxTop + (340.0 - Double(artBox.minY)) * boxW / Double(artBox.width)

// 招牌字：奶油色字、深咖啡描邊，跟其他攤的招牌一樣
CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: args[3]) as CFURL, .process, nil)
let font = CTFontCreateWithName("jf-openhuninn-2.1" as CFString, CGFloat(19 * k), nil)
func text(_ s: String, stroke: Bool) -> CTLine {
  var attrs: [NSAttributedString.Key: Any] = [.font: font, .kern: 2.0 * k]
  if stroke {
    attrs[.strokeColor] = NSColor(cgColor: ink)!; attrs[.strokeWidth] = 9
  } else {
    attrs[.foregroundColor] = NSColor(cgColor: col(0xFFF1D6))!
  }
  return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
}
let label = "金幣攤"
let lineW = CTLineGetTypographicBounds(text(label, stroke: false), nil, nil, nil)
g.saveGState()
g.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
for s in [true, false] {
  g.textPosition = CGPoint(x: cx * k - lineW / 2, y: (signCenterY + 6) * k)
  CTLineDraw(text(label, stroke: s), g)
}
g.restoreGState()

let rep = NSBitmapImageRep(cgImage: g.makeImage()!)
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: URL(fileURLWithPath: args[2]))
print("ok \(W)x\(H)")
