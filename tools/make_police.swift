// 夜市街警察圖：去掉背景（原圖透明的部分、或灰色紋理）和角色外圍的淺色光暈，裁掉留白、縮成跟路人一樣高 400，輸出 PNG。
// 用法：swift tools/make_police.swift <原圖> <輸出.png> [alpha]（alpha：原圖已去背，只看透明度）
// 背景從四邊往內填：灰色或淺色（飽和度低）就算背景，碰到角色的深色外框就停，框內的臉和衣服不會被吃掉。
import AppKit

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func context(_ w: Int, _ h: Int) -> CGContext {
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.interpolationQuality = .high
  return c
}

let args = CommandLine.arguments
let im = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let w = im.width, h = im.height, n = w * h
let c = context(w, h)
c.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
let d = c.data!.bindMemory(to: UInt8.self, capacity: n * 4)

func rgb(_ i: Int) -> (Double, Double, Double) {
  (Double(d[i * 4]), Double(d[i * 4 + 1]), Double(d[i * 4 + 2]))
}
/// 背景：灰色紋理（中等亮度、幾乎沒有顏色）或外圍的淺色光暈。
/// 第三個參數 alpha：原圖已經去好背景，只看透明度（淺色衣服跟灰背景太像時用，免得衣服被當背景挖掉）。
let alphaOnly = args.count > 3 && args[3] == "alpha"

func backgroundLike(_ i: Int) -> Bool {
  if d[i * 4 + 3] < 40 { return true }  // 原圖已經透明的地方
  if alphaOnly { return false }
  let (r, g, b) = rgb(i)
  let mx = max(r, g, b), mn = min(r, g, b)
  if mx < 70 { return false }  // 深色外框
  let sat = (mx - mn) / mx
  return sat < 0.2 || (mx > 215 && sat < 0.3)
}

// 從四邊往內填
var bg = [Bool](repeating: false, count: n)
var stack: [Int] = []
for x in 0..<w { stack.append(x); stack.append((h - 1) * w + x) }
for y in 0..<h { stack.append(y * w); stack.append(y * w + w - 1) }
while let i = stack.popLast() {
  if bg[i] || !backgroundLike(i) { continue }
  bg[i] = true
  let x = i % w, y = i / w
  if x > 0 { stack.append(i - 1) }
  if x < w - 1 { stack.append(i + 1) }
  if y > 0 { stack.append(i - w) }
  if y < h - 1 { stack.append(i + w) }
}

// 邊緣再吃掉兩圈貼著背景的淺色、沒顏色的殘邊（光暈和紋理的混色）
for _ in 0..<2 {
  var kill: [Int] = []
  for i in 0..<n where !bg[i] {
    let x = i % w, y = i / w
    let touches = (x > 0 && bg[i - 1]) || (x < w - 1 && bg[i + 1]) || (y > 0 && bg[i - w]) || (y < h - 1 && bg[i + w])
    if !touches { continue }
    let (r, g, b) = rgb(i)
    let mx = max(r, g, b), mn = min(r, g, b)
    if mx > 110 && (mx - mn) / mx < 0.28 { kill.append(i) }
  }
  for i in kill { bg[i] = true }
}

for i in 0..<n where bg[i] { for k in 0..<4 { d[i * 4 + k] = 0 } }

// 留下角色和夠大的獨立小塊（例如頭上飛出去的汗滴），去掉背景裡零星的雜點
var label = [Int32](repeating: 0, count: n), sizes = [0]
for s in 0..<n where label[s] == 0 && !bg[s] {
  let id = Int32(sizes.count)
  var st = [s], size = 0
  label[s] = id
  while let i = st.popLast() {
    size += 1
    let x = i % w, y = i / w
    for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
      let a = x + dx, b = y + dy
      if a < 0 || b < 0 || a >= w || b >= h { continue }
      let j = b * w + a
      if label[j] == 0 && !bg[j] { label[j] = id; st.append(j) }
    }
  }
  sizes.append(size)
}
let minKeep = 400
let keep = Set((1..<sizes.count).filter { sizes[$0] >= minKeep }.map { Int32($0) })
var x0 = w, x1 = 0, y0 = h, y1 = 0
for i in 0..<n {
  if !keep.contains(label[i]) {
    for k in 0..<4 { d[i * 4 + k] = 0 }
  } else {
    x0 = min(x0, i % w); x1 = max(x1, i % w); y0 = min(y0, i / w); y1 = max(y1, i / w)
  }
}

// 外框邊緣柔化一點：貼著透明的像素半透明
var soft: [Int] = []
for i in 0..<n where keep.contains(label[i]) {
  let x = i % w, y = i / w
  if (x > 0 && label[i - 1] != label[i]) || (x < w - 1 && label[i + 1] != label[i])
    || (y > 0 && label[i - w] != label[i]) || (y < h - 1 && label[i + w] != label[i]) {
    soft.append(i)
  }
}
for i in soft { for k in 0..<4 { d[i * 4 + k] = UInt8(Double(d[i * 4 + k]) * 0.55) } }

let box = CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)
let cut = c.makeImage()!.cropping(to: box)!
let oh = 400
let ow = Int((box.width * CGFloat(oh) / box.height).rounded())
let o = context(ow, oh)
o.draw(cut, in: CGRect(x: 0, y: 0, width: ow, height: oh))
try! NSBitmapImageRep(cgImage: o.makeImage()!).representation(using: .png, properties: [:])!
  .write(to: URL(fileURLWithPath: args[2]))
print(args[2], "\(ow)x\(oh)", "原圖範圍", box, "留下區塊", keep.count, "去掉雜點", sizes.count - 1 - keep.count)
