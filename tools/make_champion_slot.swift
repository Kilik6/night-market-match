// 夜市街加「冠軍攤位」：在撈金魚攤和金幣攤中間插入一格（寬 221，跟其他攤的間距一樣），
// 後面的金幣攤、即將開張的攤位整排往右移，插畫變寬（1728 → 1949）。
// 新的一格用「我的攤位」那格（中心 285，還沒升級的小攤車、招牌留空）複製過去，接縫左右淡入淡出。
// 用法：swift tools/make_champion_slot.swift <原本的 street.jpg> <輸出 street.jpg>
// 座標以原本的圖寬 1728 計（跟 street_screen.dart 一樣），程式裡換算成實際像素。
import AppKit

let args = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let W = src.width, H = src.height
let k = Double(W) / 1728 // 1 單位 = k 像素
func u(_ v: Double) -> Int { Int((v * k).rounded()) }

let slot = u(221) // 新的一格的寬度
let cut = u(837.5) // 撈金魚攤和金幣攤中間
let copyFrom = u(174.5) // 我的攤位那格的左緣（中心 285 往左半格），程式裡冠軍攤位的東西才能整組平移 663
let W2 = W + slot
let feather = u(22)

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func ctx(_ w: Int, _ h: Int) -> CGContext {
  CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
let srcCtx = ctx(W, H)
srcCtx.draw(src, in: CGRect(x: 0, y: 0, width: W, height: H))
let orig = Array(UnsafeBufferPointer(start: srcCtx.data!.bindMemory(to: UInt8.self, capacity: W * H * 4), count: W * H * 4))
var out = [UInt8](repeating: 255, count: W2 * H * 4)

// 原圖第 x 欄搬到新圖第 dx 欄
func copyColumn(_ x: Int, to dx: Int) {
  for y in 0..<H {
    let s = (y * W + x) * 4, d = (y * W2 + dx) * 4
    out[d] = orig[s]; out[d + 1] = orig[s + 1]; out[d + 2] = orig[s + 2]; out[d + 3] = 255
  }
}
// 新圖第 dx 欄跟原圖第 x 欄混合（t = 原圖的比例）
func blendColumn(_ x: Int, into dx: Int, _ t: Double) {
  for y in 0..<H {
    let s = (y * W + x) * 4, d = (y * W2 + dx) * 4
    for c in 0..<3 { out[d + c] = UInt8(Double(out[d + c]) * (1 - t) + Double(orig[s + c]) * t) }
  }
}

// 1) 左半邊照搬、右半邊整個往右移一格
for x in 0..<cut { copyColumn(x, to: x) }
for x in cut..<W { copyColumn(x, to: x + slot) }
// 2) 中間放「我的攤位」那格（只拿人行道以上；地面用金幣攤前面那段，燈光才不會一塊亮一塊暗）
let ground = u(410)
for i in 0..<slot {
  for y in 0..<H {
    let x = y < ground ? copyFrom + i : cut + i
    let s = (y * W + x) * 4, d = (y * W2 + cut + i) * 4
    out[d] = orig[s]; out[d + 1] = orig[s + 1]; out[d + 2] = orig[s + 2]; out[d + 3] = 255
  }
}
// 3) 兩條接縫：新的一格的頭尾慢慢淡入原本兩邊的畫面
for i in 0..<feather {
  let t = 1 - Double(i) / Double(feather) // 越靠接縫越接近原本的畫面
  blendColumn(cut + i, into: cut + i, t) // 左接縫：原圖 cut+i 是撈金魚攤右邊的空隙
  blendColumn(cut - 1 - i, into: cut + slot - 1 - i, t) // 右接縫：原圖 cut-1-i 是金幣攤左邊的空隙
}

let outCtx = ctx(W2, H)
out.withUnsafeBytes { outCtx.data!.copyMemory(from: $0.baseAddress!, byteCount: out.count) }
let rep = NSBitmapImageRep(cgImage: outCtx.makeImage()!)
try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: URL(fileURLWithPath: args[2]))
print("ok \(W2)x\(H)")
