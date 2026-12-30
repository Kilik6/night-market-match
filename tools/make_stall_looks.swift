// 攤位外觀圖處理：去雜點、補透空、裁切，並產生
//  1) assets/street/stall_lv*.png  攤位頁用（去背）
//  2) assets/street/mine_lv*.jpg   夜市街用（補掉插畫上原本的攤位，再放上新攤位，整塊蓋回去）
// 用法：swift tools/make_stall_looks.swift <lv4.png> <lv7.png> <lv10.png> <輸出資料夾>
//      swift tools/make_stall_looks.swift tall <放 lv13.png…lv30.png 的資料夾> <輸出資料夾>
//      （Lv.13 以後的多層樓外觀：街上的範圍往上加高，並印出招牌、燈串在攤位頁和街上的座標）
import AppKit
import CoreImage

struct Px { var w: Int, h: Int, d: [UInt8] } // premultiplied RGBA，左上角為原點
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func context(_ w: Int, _ h: Int) -> CGContext {
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.interpolationQuality = .high
  return c
}
func load(_ p: String) -> CGImage { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: p)))!.cgImage! }
func px(_ im: CGImage) -> Px {
  let c = context(im.width, im.height)
  c.draw(im, in: CGRect(x: 0, y: 0, width: im.width, height: im.height))
  let n = im.width * im.height * 4
  return Px(w: im.width, h: im.height, d: Array(UnsafeBufferPointer(start: c.data!.bindMemory(to: UInt8.self, capacity: n), count: n)))
}
func image(_ p: Px) -> CGImage {
  let c = context(p.w, p.h)
  p.d.withUnsafeBytes { c.data!.copyMemory(from: $0.baseAddress!, byteCount: p.d.count) }
  return c.makeImage()!
}
/// 夜市街插畫比較濃，放上去的攤位飽和度跟著提高一點。
func richer(_ im: CGImage) -> CGImage {
  let f = CIFilter(name: "CIColorControls", parameters: [
    kCIInputImageKey: CIImage(cgImage: im), kCIInputSaturationKey: 1.22, kCIInputContrastKey: 1.06, kCIInputBrightnessKey: -0.02])!
  return CIContext(options: [.workingColorSpace: cs]).createCGImage(f.outputImage!, from: CGRect(x: 0, y: 0, width: im.width, height: im.height), format: .RGBA8, colorSpace: cs)!
}
func save(_ im: CGImage, _ path: String, jpeg: Bool = false) {
  let rep = NSBitmapImageRep(cgImage: im)
  let data = jpeg ? rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) : rep.representation(using: .png, properties: [:])
  try! data!.write(to: URL(fileURLWithPath: path))
}

/// 只留下最大的一塊圖（去掉散落雜點）；被圖包住的透空補上深木色，後面的東西才不會透出來。
/// [maxHole] 有給的話，比這大的一片透空（例如屋頂欄杆圍起來的夜空）留著透明，不補。
func clean(_ src: Px, maxHole: Int? = nil) -> Px {
  var p = src
  let n = p.w * p.h
  func flood(_ start: [Int], _ label: UInt8, _ mark: inout [UInt8], _ ok: (Int) -> Bool) -> Int {
    var stack = start.filter { mark[$0] == 0 && ok($0) }, count = 0
    for i in stack { mark[i] = label }
    while let i = stack.popLast() {
      count += 1
      let x = i % p.w, y = i / p.w
      for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
        let a = x + dx, b = y + dy
        if a < 0 || b < 0 || a >= p.w || b >= p.h { continue }
        let j = b * p.w + a
        if mark[j] == 0 && ok(j) { mark[j] = label; stack.append(j) }
      }
    }
    return count
  }
  let alpha = (0..<n).map { p.d[$0 * 4 + 3] }
  var solid = [UInt8](repeating: 0, count: n)
  // 從畫面正中央開始長：攤位（燈籠用細線接著）
  let kept = flood((0..<p.h).map { $0 * p.w + p.w / 2 }, 1, &solid) { alpha[$0] > 24 }
  var outside = [UInt8](repeating: 0, count: n)
  var border: [Int] = []
  for x in 0..<p.w { border.append(x); border.append((p.h - 1) * p.w + x) }
  for y in 0..<p.h { border.append(y * p.w); border.append(y * p.w + p.w - 1) }
  _ = flood(border, 1, &outside) { solid[$0] == 0 }
  if let limit = maxHole {
    // 被圖包住的透空一塊一塊量：大塊的當成外面
    var hole = [UInt8](repeating: 0, count: n)
    for i in 0..<n where solid[i] == 0 && outside[i] == 0 && hole[i] == 0 {
      var members: [Int] = []
      var stack = [i]; hole[i] = 1
      while let j = stack.popLast() {
        members.append(j)
        let x = j % p.w, y = j / p.w
        for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
          let q = x + dx, r = y + dy
          if q < 0 || r < 0 || q >= p.w || r >= p.h { continue }
          let k = r * p.w + q
          if hole[k] == 0 && solid[k] == 0 && outside[k] == 0 { hole[k] = 1; stack.append(k) }
        }
      }
      if members.count > limit { for j in members { outside[j] = 1 } }
    }
  }
  var filled = 0
  let wood: [Double] = [58, 36, 26]
  for i in 0..<n {
    if outside[i] == 1 { for k in 0..<4 { p.d[i * 4 + k] = 0 }; continue }
    let a = Double(p.d[i * 4 + 3]) / 255
    // 輪廓邊緣的半透明要留著；裡面的半透明與透空補底色
    let x = i % p.w, y = i / p.w
    var edge = false
    for dy in -3...3 { for dx in -3...3 {
      let q = x + dx, r = y + dy
      if q >= 0, r >= 0, q < p.w, r < p.h, outside[r * p.w + q] == 1 { edge = true }
    } }
    if a < 1 && !edge {
      for k in 0..<3 { p.d[i * 4 + k] = UInt8(min(255, Double(p.d[i * 4 + k]) + wood[k] * (1 - a))) }
      p.d[i * 4 + 3] = 255
      if a < 0.1 { filled += 1 }
    }
  }
  print("  保留 \(kept) 點，補透空 \(filled) 點")
  return p
}
func bounds(_ p: Px) -> CGRect {
  var x0 = p.w, x1 = 0, y0 = p.h, y1 = 0
  for y in 0..<p.h { for x in 0..<p.w where p.d[(y * p.w + x) * 4 + 3] > 40 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
  return CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)
}

/// 插畫上我的攤位那一塊（street.jpg 的像素）。以下座標都相對於這一塊的左上角。
let slot = CGRect(x: 237, y: 95, width: 877, height: 948)
/// 實際輸出蓋回去的範圍。
let out = CGRect(x: 150, y: 195, width: 576, height: 670)

/// 多層樓的外觀比較高：連同 [slot] 上面的夜空一起拿（往上多 [tallShift]），輸出也從最上面開始。
let tallShift = 95.0
let tallSlot = CGRect(x: 237, y: 0, width: 877, height: 948 + 95)
let tallOut = CGRect(x: 100, y: 0, width: 680, height: 670 + 195 + 95) // 比一格寬：攤位放大，兩邊的燈籠才不會被切掉

/// [tall]：多層樓外觀上面的夜空會露出來，補色不混「天空色」（取樣點會碰到燈籠），直接用右邊夜空同一列的顏色，上緣只淡入一點點。
func cleanSlot(_ street: CGImage, tall: Bool = false) -> (Px, CGImage) {
  let base = street.cropping(to: slot)!
  let orig = px(base)
  var p = orig
  func avg(_ x0: Int, _ x1: Int, _ y: Int) -> [Double] {
    var s = [0.0, 0, 0]
    for yy in max(0, y - 2)...min(p.h - 1, y + 2) { for x in x0...x1 { for k in 0..<3 { s[k] += Double(orig.d[(yy * p.w + x) * 4 + k]) } } }
    let n = Double((x1 - x0 + 1) * (min(p.h - 1, y + 2) - max(0, y - 2) + 1))
    return s.map { $0 / n }
  }
  let sky = avg(250, 380, 204)
  let y0 = tall ? 204 : 198
  for y in y0...839 {
    let top = tall ? 0 : max(0, 1 - Double(y - 213) / 75) // 上緣接回原本的夜空
    let right = avg(690, 722, y)
    let left = y >= 600 ? avg(192, 203, y) : (y < 262 ? avg(180, 196, y) : right)
    let blend = y >= 600 ? min(1, Double(y - 600) / 40) : (y < 262 ? min(1, Double(262 - y) / 20) : 0)
    for x in 196...690 {
      let t = Double(x - 196) / 494
      let feather = min(1, Double(y - y0 + 1) / (tall ? 5 : 14), Double(x - 195) / 8, Double(691 - x) / 10)
      for k in 0..<3 {
        let l = left[k] * blend + right[k] * (1 - blend)
        let noise = Double((x * 31 + y * 17 + k * 7) % 5) - 2
        let side = l * (1 - t) + right[k] * t
        let v = side * (1 - top) + sky[k] * top + noise * 0.6
        let i = (y * p.w + x) * 4 + k
        p.d[i] = UInt8(max(0, min(255, v * feather + Double(orig.d[i]) * (1 - feather))))
      }
    }
  }
  return (p, base)
}

/// 牌樓小屋簷：在攤位前面，最後再畫一次。
let eave: [(Double, Double)] = [
  (138, 282), (159, 270), (171, 270), (174, 277), (169, 294), (176, 306), (194, 322), (210, 333), (218, 334), (238, 328), (241, 334),
  (238, 340), (228, 350), (224, 358), (215, 365), (213, 371), (185, 378), (182, 397), (122, 404), (122, 340),
]

/// [ground] 攤位底部切齊地面的 y（原圖），[width] 放到街上的寬，[stretch] 高度微調。
/// [sign] 空白木招牌（金框內）在原圖的範圍、[awningTop] 遮雨棚頂在原圖的 y：有給的話印出 StallLook 要填的座標。
func build(_ name: String, _ path: String, ground: Double, width: Double, stretch: Double, lanterns: [(Double, Double)], dir: String, street: CGImage,
           tall: Bool = false, sign: CGRect? = nil, awningTop: Double? = nil) {
  print(name)
  let art = clean(px(load(path)), maxHole: tall ? 1500 : nil)
  let b = bounds(art)
  let cropped = image(art).cropping(to: b)!
  // 攤位頁
  let hw = 480.0, hh = (hw * b.height / b.width).rounded()
  let hc = context(Int(hw), Int(hh)); hc.draw(cropped, in: CGRect(x: 0, y: 0, width: hw, height: hh))
  save(hc.makeImage()!, "\(dir)/stall_\(name).png")
  // 夜市街
  let (patch, base) = cleanSlot(street, tall: tall)
  let shift = tall ? tallShift : 0
  let canvas = tall ? tallSlot : slot
  let c = context(Int(canvas.width), Int(canvas.height))
  let H = canvas.height
  if tall { c.draw(street.cropping(to: tallSlot)!, in: CGRect(origin: .zero, size: tallSlot.size)) }
  c.draw(image(patch), in: CGRect(x: 0, y: 0, width: slot.width, height: slot.height))
  let s = width / b.width, sy = s * stretch
  let floorY = 834.0 + shift, cx = 450.0
  // 地上的影子
  c.saveGState()
  c.translateBy(x: cx, y: H - floorY); c.scaleBy(x: 1, y: 0.07)
  let g = CGGradient(colorsSpace: cs, colors: [CGColor(red: 0.08, green: 0.05, blue: 0.08, alpha: 0.55), CGColor(red: 0.08, green: 0.05, blue: 0.08, alpha: 0)] as CFArray, locations: [0.6, 1])!
  c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: width * 0.52, options: [])
  c.restoreGState()
  let top = floorY - (ground - b.minY) * sy
  // 燈籠的暖光
  for l in lanterns {
    let at = CGPoint(x: cx - width / 2 + (l.0 - b.minX) * s, y: H - top - (l.1 - b.minY) * sy)
    let glow = CGGradient(colorsSpace: cs, colors: [CGColor(red: 1, green: 0.5, blue: 0.2, alpha: 0.42), CGColor(red: 1, green: 0.45, blue: 0.2, alpha: 0)] as CFArray, locations: [0.25, 1])!
    c.drawRadialGradient(glow, startCenter: at, startRadius: 0, endCenter: at, endRadius: 62, options: [])
  }
  c.draw(richer(cropped), in: CGRect(x: cx - width / 2, y: H - top - b.height * sy, width: width, height: b.height * sy))
  // 牌樓屋簷蓋回最前面
  c.saveGState()
  c.beginPath()
  for (i, q) in eave.enumerated() { let pt = CGPoint(x: q.0, y: H - q.1 - shift); if i == 0 { c.move(to: pt) } else { c.addLine(to: pt) } }
  c.closePath(); c.clip()
  c.draw(base, in: CGRect(origin: .zero, size: slot.size))
  c.restoreGState()
  let full = c.makeImage()!
  let o = tall ? tallOut : out
  save(full.cropping(to: o)!, "\(dir)/mine_\(name).jpg", jpeg: true)
  print("  主體 \(b)，攤位頁 \(Int(hw))x\(Int(hh))，街上頂端 y=\(Int(top)) 縮放 \(s) \(sy)")
  // 座標：攤位頁用比例；街上以圖寬 1728 計（street.jpg 是 4096 寬）
  let world = 1728.0 / 4096
  func streetX(_ x: Double) -> Double { (canvas.minX + cx - width / 2 + (x - b.minX) * s) * world }
  func streetY(_ y: Double) -> Double { (canvas.minY + top + (y - b.minY) * sy) * world }
  func f(_ v: Double) -> String { String(format: "%.3f", v) }
  func w(_ v: Double) -> String { String(format: "%.0f", v) }
  print("  街上範圍 Rect.fromLTWH(\((canvas.minX + o.minX)) / 4096 * 1728, \((canvas.minY + o.minY)) / 4096 * 1728, \(o.width) / 4096 * 1728, \(o.height) / 4096 * 1728)")
  if let g = sign {
    print("  signOnArt Rect.fromLTRB(\(f((g.minX - b.minX) / b.width)), \(f((g.minY - b.minY) / b.height)), \(f((g.maxX - b.minX) / b.width)), \(f((g.maxY - b.minY) / b.height)))")
    print("  signOnStreet Rect.fromLTRB(\(w(streetX(g.minX))), \(w(streetY(g.minY))), \(w(streetX(g.maxX))), \(w(streetY(g.maxY))))")
    print("  decorSignOnStreet Offset(\(w(streetX(g.midX))), \(w(streetY(g.midY))))")
  }
  if let a = awningTop { print("  lightsTopOnStreet \(w(streetY(a)))") }
}

let a = CommandLine.arguments
let street = load("assets/street/street.jpg")
if a[1] == "tall" {
  // 原圖 864×1152；招牌（金框內）都在 x 272～591，[底部 y] 是台階底
  let looks: [(String, Double, Double, Double, Double, [(Double, Double)])] = [
    ("lv13", 525, 591, 446, 925, [(60, 565), (803, 565), (60, 650), (803, 650)]),
    ("lv16", 694, 756, 610, 1090, [(60, 730), (803, 730), (60, 815), (803, 815)]),
    ("lv19", 686, 759, 612, 1092, [(60, 730), (803, 730), (60, 815), (803, 815)]),
    ("lv22", 755, 818, 684, 1115, [(60, 795), (803, 795)]),
    ("lv25", 756, 818, 684, 1115, [(60, 795), (803, 795)]),
    ("lv28", 755, 818, 684, 1115, [(60, 845), (803, 845)]),
    ("lv30", 756, 818, 681, 1115, [(60, 820), (803, 820)]),
  ]
  for (name, signTop, signBottom, awning, ground, lanterns) in looks {
    build(name, "\(a[2])/\(name).png", ground: ground, width: 620, stretch: 1, lanterns: lanterns, dir: a[3], street: street,
          tall: true, sign: CGRect(x: 272, y: signTop, width: 591 - 272, height: signBottom - signTop), awningTop: awning)
  }
  exit(0)
}
build("lv4", a[1], ground: 969, width: 520, stretch: 1.1, lanterns: [(81, 515), (782, 515)], dir: a[4], street: street)
build("lv7", a[2], ground: 985, width: 520, stretch: 1.03, lanterns: [(89, 523), (775, 523)], dir: a[4], street: street)
build("lv10", a[3], ground: 1048, width: 524, stretch: 1, lanterns: [(72, 523), (792, 523), (72, 668), (792, 668)], dir: a[4], street: street)
