// 把線條細、顏色偏亮的人物圖改成和其他路人一樣：深咖啡色粗外框、內部線條加深、顏色濃一點。
// 用法：swift tools/match_walker_style.swift <輸入.png> <輸出.png>
// 請拿原圖來跑（git 裡的舊版），重複套用外框會越來越粗。
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let data = try? Data(contentsOf: URL(fileURLWithPath: args[1])),
      let src = NSBitmapImageRep(data: data)?.cgImage else { print("用法：<輸入.png> <輸出.png>"); exit(1) }

let outer = 3.2            // 外框往外長幾個像素（原圖 400 高）
let inner = 1.6            // 外框往內吃幾個像素
let ink = (0.17, 0.09, 0.06)
let pad = 5
let w = src.width + pad * 2, h = src.height + pad * 2
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func context(_ w: Int, _ h: Int) -> CGContext {
  CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
let c = context(w, h)
c.draw(src, in: CGRect(x: pad, y: pad, width: src.width, height: src.height))
let p = c.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
var alpha = [Double](repeating: 0, count: w * h)
for i in 0..<w * h { alpha[i] = Double(p[i * 4 + 3]) / 255 }

// 跟人物分開的小圖案（例如慌張時的汗滴）太小，加粗框會糊成一團：保留原樣
var small = [Bool](repeating: false, count: w * h)
do {
  var seen = [Bool](repeating: false, count: w * h)
  var groups: [[Int]] = []
  for start in 0..<w * h where !seen[start] && alpha[start] > 0.05 {
    var group = [start], at = 0
    seen[start] = true
    while at < group.count {
      let i = group[at]; at += 1
      for dy in -1...1 { for dx in -1...1 {
        let nx = i % w + dx, ny = i / w + dy
        guard nx >= 0, ny >= 0, nx < w, ny < h, !seen[ny * w + nx], alpha[ny * w + nx] > 0.05 else { continue }
        seen[ny * w + nx] = true
        group.append(ny * w + nx)
      } }
    }
    groups.append(group)
  }
  let biggest = groups.map(\.count).max() ?? 0
  for g in groups where g.count * 50 < biggest { for i in g { small[i] = true } }
}
let original = (0..<w * h * 4).map { p[$0] }
for i in 0..<w * h where small[i] { alpha[i] = 0 }

// 到「另一邊」最近的距離（半徑很小，直接找）
func distance(_ x: Int, _ y: Int, toInside: Bool, max r: Int) -> Double {
  var best = 99.0
  for dy in -r...r { for dx in -r...r {
    let nx = x + dx, ny = y + dy
    let a = nx < 0 || ny < 0 || nx >= w || ny >= h ? 0 : alpha[ny * w + nx]
    if (a >= 0.5) == toInside { best = min(best, (Double(dx * dx + dy * dy)).squareRoot()) }
  } }
  return best
}
func smooth(_ a: Double, _ b: Double, _ v: Double) -> Double { let t = min(1, max(0, (v - a) / (b - a))); return t * t * (3 - 2 * t) }

var out = [UInt8](repeating: 0, count: w * h * 4)
for y in 0..<h { for x in 0..<w {
  let i = y * w + x, a = alpha[i]
  if small[i] { for j in 0..<4 { out[i*4+j] = original[i*4+j] }; continue }
  if a >= 0.5 {
    var r = min(1, Double(p[i*4]) / 255 / a), g = min(1, Double(p[i*4+1]) / 255 / a), b = min(1, Double(p[i*4+2]) / 255 / a)
    // 顏色濃一點、暗一點
    let l = 0.299 * r + 0.587 * g + 0.114 * b
    let sat = 1.22, dim = 0.93
    r = min(1, max(0, (l + (r - l) * sat) * dim)); g = min(1, max(0, (l + (g - l) * sat) * dim)); b = min(1, max(0, (l + (b - l) * sat) * dim))
    // 原本就偏暗的線條再加深
    let line = (1 - smooth(0.22, 0.5, l)) * 0.6
    let d = distance(x, y, toInside: false, max: 4)
    let k = max(line, 1 - smooth(inner - 0.3, inner + 1.0, d))
    r += (ink.0 - r) * k; g += (ink.1 - g) * k; b += (ink.2 - b) * k
    out[i*4] = UInt8(r * 255); out[i*4+1] = UInt8(g * 255); out[i*4+2] = UInt8(b * 255); out[i*4+3] = 255
  } else {
    let cover = 1 - smooth(outer - 0.6, outer + 0.6, distance(x, y, toInside: true, max: 5))
    out[i*4] = UInt8(ink.0 * cover * 255); out[i*4+1] = UInt8(ink.1 * cover * 255); out[i*4+2] = UInt8(ink.2 * cover * 255); out[i*4+3] = UInt8(cover * 255)
  }
} }
let done = out.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()! }
// 縮回原本的高度
let scale = Double(src.height) / Double(h), fw = Int((Double(w) * scale).rounded())
let f = context(fw, src.height)
f.interpolationQuality = .high
f.draw(done, in: CGRect(x: 0, y: 0, width: fw, height: src.height))
try! NSBitmapImageRep(cgImage: f.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
