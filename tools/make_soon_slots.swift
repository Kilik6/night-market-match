// 夜市街最右邊再加兩間「即將開張」：把射氣球、套圈圈那兩格（還拉著鐵門的插畫）整段複製到彈珠台右邊，
// 遮雨棚換顏色（紫→粉紅、綠→青），插畫變寬（1949 → 2391）。接縫左右淡入淡出。
// 用法：swift tools/make_soon_slots.swift <原本的 street.jpg> <輸出 street.jpg>
// 座標以原本的圖寬 1949 計（跟 street_screen.dart 一樣），程式裡換算成實際像素。
import AppKit

let args = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let W = src.width, H = src.height
let k = Double(W) / 1949
func u(_ v: Double) -> Int { Int((v * k).rounded()) }

let copyFrom = u(1279.5) // 射氣球那格的左緣（中心 1390 往左半格）
let slot = u(221)
let cut = u(1943.5) // 彈珠台那格的右緣
let W2 = W + 2 * slot
let feather = u(22)
/// 遮雨棚的上下範圍（要換顏色的列）。
let awningY0 = u(131), awningY1 = u(174)

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func ctx(_ w: Int, _ h: Int) -> CGContext {
  CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
let srcCtx = ctx(W, H)
srcCtx.draw(src, in: CGRect(x: 0, y: 0, width: W, height: H))
let orig = Array(UnsafeBufferPointer(start: srcCtx.data!.bindMemory(to: UInt8.self, capacity: W * H * 4), count: W * H * 4))
var out = [UInt8](repeating: 255, count: W2 * H * 4)

/// 色相轉 [deg] 度（只轉夠鮮豔的顏色，白條紋、木頭不動）。
func hueShift(_ r: Double, _ g: Double, _ b: Double, _ deg: Double) -> (Double, Double, Double) {
  let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
  // 天空也是紫色但很暗：只轉夠亮、夠鮮豔的（遮雨棚）
  if mx < 90 || d / mx < 0.28 { return (r, g, b) }
  var h: Double
  if mx == r { h = (g - b) / d } else if mx == g { h = 2 + (b - r) / d } else { h = 4 + (r - g) / d }
  h = (h * 60 + deg).truncatingRemainder(dividingBy: 360)
  if h < 0 { h += 360 }
  let s = d / mx, v = mx
  let c = v * s, x = c * (1 - abs((h / 60).truncatingRemainder(dividingBy: 2) - 1)), m = v - c
  let (r1, g1, b1): (Double, Double, Double) = switch h {
  case ..<60: (c, x, 0)
  case ..<120: (x, c, 0)
  case ..<180: (0, c, x)
  case ..<240: (0, x, c)
  case ..<300: (x, 0, c)
  default: (c, 0, x)
  }
  return (r1 + m, g1 + m, b1 + m)
}

/// 原圖第 x 欄的第 y 列（新的兩格在遮雨棚那幾列轉色相、調亮 [boost] 倍）。
func pixel(_ x: Int, _ y: Int, shift: Double, boost: Double = 1) -> (Double, Double, Double) {
  let s = (y * W + x) * 4
  let c = (Double(orig[s]), Double(orig[s + 1]), Double(orig[s + 2]))
  if shift == 0 || y < awningY0 || y >= awningY1 { return c }
  let h = hueShift(c.0, c.1, c.2, shift)
  if h == c { return c }
  return (h.0 * boost, h.1 * boost, h.2 * boost)
}

/// 接縫左右的亮度不一樣（原圖越往右越暗），每一列算左右的比例，新的那段從接縫慢慢調回原樣。
func rowMean(_ x0: Int, _ x1: Int, _ y: Int) -> (Double, Double, Double) {
  var r = 0.0, g = 0.0, b = 0.0
  for yy in max(0, y - 12)...min(H - 1, y + 12) {
    for x in x0..<x1 {
      let s = (yy * W + x) * 4
      r += Double(orig[s]); g += Double(orig[s + 1]); b += Double(orig[s + 2])
    }
  }
  let n = Double((x1 - x0) * (min(H - 1, y + 12) - max(0, y - 12) + 1))
  return (r / n + 1, g / n + 1, b / n + 1)
}
let strip = u(6)
let gains: [(Double, Double, Double)] = (0..<H).map { y in
  let l = rowMean(cut - strip, cut, y), r = rowMean(copyFrom, copyFrom + strip, y)
  func c(_ v: Double) -> Double { min(1.35, max(0.7, v)) }
  return (c(l.0 / r.0), c(l.1 / r.1), c(l.2 / r.2))
}
let fade = Double(2 * slot)

func put(_ dx: Int, _ y: Int, _ c: (Double, Double, Double)) {
  let d = (y * W2 + dx) * 4
  out[d] = UInt8(max(0, min(255, c.0.rounded())))
  out[d + 1] = UInt8(max(0, min(255, c.1.rounded())))
  out[d + 2] = UInt8(max(0, min(255, c.2.rounded())))
  out[d + 3] = 255
}

func mix(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ t: Double) -> (Double, Double, Double) {
  (a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t)
}

/// 新的第 j 欄（0..<2*slot）對應原圖哪一欄、轉多少色相。
func fresh(_ j: Int) -> (Int, Double) { (min(W - 1, copyFrom + j), j < slot ? 75 : 60) }

for y in 0..<H {
  for dx in 0..<W2 {
    if dx < cut - feather {
      put(dx, y, pixel(dx, y, shift: 0))
    } else if dx < cut {
      // 左邊接縫：新的那段往左多抓一點，跟原圖交叉淡入
      let back = cut - dx
      let g = gains[y]
      var n = pixel(copyFrom - back, y, shift: 0)
      n = (n.0 * g.0, n.1 * g.1, n.2 * g.2)
      put(dx, y, mix(pixel(dx, y, shift: 0), n, 1 - Double(back) / Double(feather)))
    } else if dx < cut + 2 * slot {
      let j = dx - cut
      let (sx, sh) = fresh(j)
      var c = pixel(sx, y, shift: sh, boost: j < slot ? 1.3 : 1)
      let f = max(0, 1 - Double(j) / fade)
      let g = gains[y]
      c = (c.0 * (1 + (g.0 - 1) * f), c.1 * (1 + (g.1 - 1) * f), c.2 * (1 + (g.2 - 1) * f))
      // 右邊接縫：新的往右延續 → 原圖最右邊那一小段
      let tail = cut + 2 * slot - dx
      if tail <= feather {
        let t = 1 - Double(tail) / Double(feather)
        c = mix(c, pixel(min(W - 1, dx - 2 * slot), y, shift: 0), t)
      }
      put(dx, y, c)
    } else {
      put(dx, y, pixel(dx - 2 * slot, y, shift: 0))
    }
  }
}

let outCtx = CGContext(data: &out, width: W2, height: H, bitsPerComponent: 8, bytesPerRow: W2 * 4, space: cs,
                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let rep = NSBitmapImageRep(cgImage: outCtx.makeImage()!)
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: URL(fileURLWithPath: args[2]))
print("\(W)×\(H) → \(W2)×\(H)")
