// 修夜市街插畫的接縫：加寬街景時一格一格複製攤位，接縫處的燈串變成半透明的兩顆燈籠重疊、繩子斷掉。
// 只動接縫附近：
//   1. 燈串那幾列：擦掉重疊的燈籠（用左右的夜空補），再把繩子畫成一條接好。
//   2. 撈金魚和冠軍攤位中間：把冠軍攤右半邊鏡射到左半邊，蓋掉舊的牌樓殘影，並立一根電線桿讓兩邊的燈串掛上去。
//   3. 最右邊的直條殘影。
// 用法：swift tools/fix_street_seams.swift <street.jpg> <輸出 street.jpg>
// 座標是 5668×1365 的像素。
import AppKit

let args = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let W = src.width, H = src.height
precondition(W == 5668 && H == 1365, "座標是照 5668×1365 量的")
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(src, in: CGRect(x: 0, y: 0, width: W, height: H))
let p = ctx.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
// CGContext 的記憶體第 0 列是圖的最上面那列，直接用量好的左上座標
let orig = Array(UnsafeBufferPointer(start: p, count: W * H * 4))

typealias C = (Double, Double, Double)
func get(_ x: Int, _ y: Int) -> C { let i = (y * W + x) * 4; return (Double(p[i]), Double(p[i + 1]), Double(p[i + 2])) }
func getOrig(_ x: Int, _ y: Int) -> C { let i = (y * W + x) * 4; return (Double(orig[i]), Double(orig[i + 1]), Double(orig[i + 2])) }
func set(_ x: Int, _ y: Int, _ c: C, _ a: Double = 1) {
  guard x >= 0, x < W, y >= 0, y < H, a > 0 else { return }
  let i = (y * W + x) * 4, o = get(x, y)
  func m(_ n: Double, _ o: Double) -> UInt8 { UInt8(max(0, min(255, (o + (n - o) * min(1, a)).rounded()))) }
  p[i] = m(c.0, o.0); p[i + 1] = m(c.1, o.1); p[i + 2] = m(c.2, o.2); p[i + 3] = 255
}
func mix(_ a: C, _ b: C, _ t: Double) -> C { (a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t) }

/// 夜空的顏色（偏藍紫、不亮）：用來判斷哪些像素是乾淨的天空，不是繩子、燈籠或光暈。
func isSky(_ c: C) -> Bool { c.2 >= c.0 + 6 && c.2 >= c.1 + 10 && max(c.0, c.1, c.2) < 125 }

/// 每一列取 [x0, x1] 左右兩側乾淨的夜空平均色，中間照比例內插（星星、繩子、燈籠都會被抹掉）。
func fillSky(_ x0: Int, _ x1: Int, _ y0: Int, _ y1: Int, reach: Int = 60, rightLimit: Int? = nil) {
  var lastA: C? = nil, lastB: C? = nil
  for y in y0...y1 {
    func avg(_ xs: StrideThrough<Int>) -> C? {
      var s = (0.0, 0.0, 0.0), n = 0.0
      for x in xs where x >= 0 && x < W {
        // 這一列和上下兩列都算，比較穩
        for yy in max(0, y - 2)...min(H - 1, y + 2) {
          let c = getOrig(x, yy)
          if isSky(c) { s.0 += c.0; s.1 += c.1; s.2 += c.2; n += 1 }
        }
      }
      return n >= 6 ? (s.0 / n, s.1 / n, s.2 / n) : nil
    }
    // 旁邊被燈籠的光暈蓋住、找不到乾淨天空的列：沿用上一列
    let l = avg(stride(from: x0 - reach, through: x0 - 1, by: 1)) ?? lastA
    let r = (rightLimit == nil ? avg(stride(from: x1 + 1, through: x1 + reach, by: 1)) : nil) ?? lastB ?? l
    guard let a = l ?? r, let b = r ?? l else { continue }
    lastA = a; lastB = b
    for x in x0...x1 {
      let t = x1 == x0 ? 0 : Double(x - x0) / Double(x1 - x0)
      // 夜空有一點雜訊，加一點點不然會太平
      let n = Double((x &* 73 &+ y &* 151) % 7) - 3
      let c = mix(a, b, t)
      set(x, y, (c.0 + n * 0.6, c.1 + n * 0.6, c.2 + n * 0.6))
    }
  }
}

/// 照插畫的繩子畫：深色外框、淺褐色的芯，沿著二次曲線（左端、右端、中間下垂 sag 像素）。
func drawString(from a: (Double, Double), to b: (Double, Double), sag: Double = 0) {
  let dark: C = (62, 44, 48), core: C = (176, 140, 110)
  let steps = Int(abs(b.0 - a.0) * 3) + 2
  var pts: [(Double, Double)] = []
  for i in 0...steps {
    let t = Double(i) / Double(steps)
    pts.append((a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t + sag * 4 * t * (1 - t)))
  }
  let minX = Int(min(a.0, b.0)) - 4, maxX = Int(max(a.0, b.0)) + 4
  let minY = Int(pts.map { $0.1 }.min()!) - 4, maxY = Int(pts.map { $0.1 }.max()!) + 4
  for y in minY...maxY {
    for x in minX...maxX {
      var d = 1e9
      for q in pts { d = min(d, hypot(Double(x) - q.0, Double(y) - q.1)) }
      if d < 3.2 { set(x, y, dark, min(1, 3.2 - d) * 0.85) }
      if d < 1.7 { set(x, y, core, min(1, 1.7 - d)) }
    }
  }
}

// ── 1. 撈金魚｜冠軍攤位（x ≈ 1985）──────────────────────────────
// 1a. 下半部（遮雨棚到地面）：冠軍攤右半邊鏡射過來，蓋掉牌樓的殘影和黃色遮雨棚的殘影。
//     攤位中心 ≈ 2248.5（左柱 2032–2057、右柱 2440–2465）。
do {
  // x0 再往左會鏡射到金幣攤的黃色遮雨棚
  let axis = 4497, x0 = 1980, x1 = 2048, y0 = 296, y1 = 796, f = 6.0
  for y in y0...y1 {
    for x in x0...x1 {
      let e = min(Double(x - x0), Double(x1 - x), Double(y - y0), Double(y1 - y)) / f
      set(x, y, getOrig(axis - x, y), min(1, e))
    }
  }
}
// 1b. 燈串：擦掉重疊的燈籠和交叉的繩子，在兩攤中間立電線桿，兩邊的繩子掛上去。
fillSky(1946, 2062, 120, 304)
// 電線桿：照 x = 3086–3102 那根的橫切面，從桿頂一路畫到地面。
let poleX = 2004, poleTop = 118, poleBottom = 792
do {
  // 3090–3108 是桿身（含兩邊深色外框），兩側各留 1 像素淡淡疊上去
  let srcX = 3089, w = 20
  for y in poleTop..<poleBottom {
    let sy = y < 150 ? y : 250 // 桿頂（圓頭、綁帶）照抄，下面都用同一列
    for dx in 0..<w {
      let c = getOrig(srcX + dx, sy)
      if y < 126 && isSky(c) { continue } // 桿頂上方的天空不要搬
      set(poleX + dx - 1, y, c, (dx == 0 || dx == w - 1) ? 0.5 : 1)
    }
  }
  // 桿腳的影子（橢圓、邊緣淡掉）
  let cx = Double(poleX + 9), cy = Double(poleBottom)
  for y in (poleBottom - 8)...(poleBottom + 8) {
    for x in (poleX - 12)...(poleX + 30) {
      let d = hypot((Double(x) - cx) / 20, (Double(y) - cy) / 6)
      if d < 1 { set(x, y, (40, 28, 36), 0.4 * (1 - d)) }
    }
  }
}
// 左邊撈金魚攤的繩子（往右上）接到桿頂，右邊冠軍攤的繩子從桿子中段接出去
drawString(from: (1945, 170.8), to: (Double(poleX), 158), sag: 1.5)
drawString(from: (Double(poleX + 18), 197), to: (2064, 201.5), sag: 1.5)
// 冠軍攤那條繩子原本在 x ≈ 2000 斷掉，右邊 2062 之後是原本的
// ── 2. 金幣攤｜射氣球（x ≈ 3033）：電線桿左邊重疊的燈籠 ─────────────
fillSky(3014, 3089, 126, 302)
drawString(from: (3012, 208.5), to: (3091, 205), sag: 3)
// ── 3. 彈珠台｜即將開張（x ≈ 4607）：同樣的位置再複製了一次 ──────────
fillSky(4586, 4663, 126, 302)
drawString(from: (4584, 208.3), to: (4665, 205), sag: 3)
// ── 4. 最右邊：被切掉一半的燈籠、和一條直的殘影 ───────────────────
fillSky(5566, W - 1, 172, 304, rightLimit: W)
// 上面那條往右上的繩子在 x ≈ 5600 之後也被直條殘影弄花了：補天空、照原本的斜率畫到圖的邊緣
fillSky(5600, W - 1, 126, 171, rightLimit: W)
drawString(from: (5599, 156.8), to: (Double(W - 1), 135.6))
do {
  // 直條殘影 x ≈ 5636–5660：每列用兩側內插蓋掉（遮雨棚下面到地面）
  for y in 0..<H {
    let a = getOrig(5632, y), b = getOrig(5664, y)
    for x in 5634...5662 {
      let t = Double(x - 5633) / 31
      // 300 列以上另外補（再用原圖內插會把燈籠搬回來）
      let e = y < 300 ? 0.0 : min(1, Double(y - 300) / 10)
      set(x, y, mix(a, b, t), e)
    }
  }
}

let out = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: out)
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!.write(to: URL(fileURLWithPath: args[2]))
print("ok \(W)x\(H)")
