// 攤位裝潢圖處理：去掉散落雜點、裁掉留白、縮到 App 需要的大小，輸出 assets/decor/*.png。
// 用法：swift tools/make_stall_decor.swift <輸出資料夾> <名稱>=<原圖> ...
// 名稱開頭決定大小：sign_ 寬 480、lights_ 寬 720、orn_ 高 300。
import AppKit

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func context(_ w: Int, _ h: Int) -> CGContext {
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.interpolationQuality = .high
  return c
}
for arg in CommandLine.arguments.dropFirst(2) {
  let parts = arg.split(separator: "=", maxSplits: 1).map(String.init)
  let name = parts[0]
  let im = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: parts[1])))!.cgImage!
  let w = im.width, h = im.height, n = w * h
  let c = context(w, h)
  c.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
  let d = c.data!.bindMemory(to: UInt8.self, capacity: n * 4)
  // 相連的區塊分組，只留夠大的（吊飾和繩子可能沒有完全相連）
  var label = [Int32](repeating: 0, count: n), sizes = [0]
  for s in 0..<n where label[s] == 0 && d[s * 4 + 3] > 24 {
    let id = Int32(sizes.count)
    var stack = [s], size = 0
    label[s] = id
    while let i = stack.popLast() {
      size += 1
      let x = i % w, y = i / w
      for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
        let a = x + dx, b = y + dy
        if a < 0 || b < 0 || a >= w || b >= h { continue }
        let j = b * w + a
        if label[j] == 0 && d[j * 4 + 3] > 24 { label[j] = id; stack.append(j) }
      }
    }
    sizes.append(size)
  }
  let keep = sizes.max()! / 60
  var x0 = w, x1 = 0, y0 = h, y1 = 0
  for i in 0..<n {
    if label[i] == 0 || sizes[Int(label[i])] < keep {
      for k in 0..<4 { d[i * 4 + k] = 0 }
    } else {
      x0 = min(x0, i % w); x1 = max(x1, i % w); y0 = min(y0, i / w); y1 = max(y1, i / w)
    }
  }
  let box = CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)
  let cut = c.makeImage()!.cropping(to: box)!
  let scale = name.hasPrefix("orn_") ? 300 / box.height : (name.hasPrefix("sign_") ? 480 : 720) / box.width
  let ow = Int((box.width * scale).rounded()), oh = Int((box.height * scale).rounded())
  let o = context(ow, oh)
  o.draw(cut, in: CGRect(x: 0, y: 0, width: ow, height: oh))
  try! NSBitmapImageRep(cgImage: o.makeImage()!).representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "\(CommandLine.arguments[1])/\(name).png"))
  print(name, "\(ow)x\(oh)", "原圖範圍", box, "區塊", sizes.filter { $0 >= keep }.count)
}
