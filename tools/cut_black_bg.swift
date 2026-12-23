// swift tools/cut_black_bg.swift <輸入> <輸出.png> [黑色門檻=34] [雜點範圍=8] [外框保留=0 不修細] [最多削=8]：去掉黑色背景（從四邊往內，碰到角色外框就停），清掉外框旁的白點與青藍雜點，可選擇把外框修細，最後柔化邊緣。
import AppKit
let a = CommandLine.arguments
let th = a.count > 3 ? Int(a[3])! : 34
let src = NSImage(contentsOfFile: a[1])!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
let w = src.width, h = src.height
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(src, in: CGRect(x: 0, y: 0, width: w, height: h))
let p = ctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
func dark(_ i: Int) -> Bool { max(p[i*4], p[i*4+1], p[i*4+2]) < th }
var bg = [Bool](repeating: false, count: w * h)
var stack: [Int] = []
for x in 0..<w { stack.append(x); stack.append((h-1)*w + x) }
for y in 0..<h { stack.append(y*w); stack.append(y*w + w-1) }
while let i = stack.popLast() {
  if bg[i] || !dark(i) { continue }
  bg[i] = true
  let x = i % w, y = i / w
  if x > 0 { stack.append(i-1) }; if x < w-1 { stack.append(i+1) }
  if y > 0 { stack.append(i-w) }; if y < h-1 { stack.append(i+w) }
}
// 第二輪：背景旁邊 [reach] 像素內、比外框亮的雜點（生成圖在黑底和外框之間留下的白點、彩點）也算背景；
// 外框是夠粗的深咖啡色，碰到就停，不會吃進衣服和臉。
let reach = a.count > 4 ? Int(a[4])! : 8
let outline = 120
var dist = [Int](repeating: -1, count: w * h)
var queue: [Int] = []
for i in 0..<(w*h) where bg[i] { dist[i] = 0; queue.append(i) }
var qi = 0
while qi < queue.count {
  let i = queue[qi]; qi += 1
  if dist[i] >= reach { continue }
  let x = i % w, y = i / w
  for n in [x > 0 ? i-1 : -1, x < w-1 ? i+1 : -1, y > 0 ? i-w : -1, y < h-1 ? i+w : -1] where n >= 0 && dist[n] < 0 {
    let m = Int(max(p[n*4], p[n*4+1], p[n*4+2]))
    // 外框是暖色的深咖啡（紅多於藍）；偏藍、偏綠的暗點是雜點，不算外框
    let r = Int(p[n*4]), g = Int(p[n*4+1]), b = Int(p[n*4+2])
    if m < outline && r >= b - 8 && r >= g - 8 { continue }
    dist[n] = dist[i] + 1; bg[n] = true; queue.append(n)
  }
}
var cleared = 0
for i in 0..<(w*h) where bg[i] { p[i*4] = 0; p[i*4+1] = 0; p[i*4+2] = 0; p[i*4+3] = 0; cleared += 1 }
// 最後：緊貼透明背景 4 像素內的青藍色雜點（被外框包住、上面清不到的）直接清掉。
// 短褲的藍色外面有很粗的咖啡色外框，離背景超過 4 像素，不會被吃到。
var blueNoise: [Int] = []
for y in 4..<(h-4) { for x in 4..<(w-4) {
  let i = y*w + x
  if bg[i] { continue }
  let r = Int(p[i*4]), b = Int(p[i*4+2])
  guard b > r + 30 && b > 60 else { continue }
  var near = false
  for dy in -4...4 { for dx in -4...4 where bg[i + dy*w + dx] { near = true } }
  if near { blueNoise.append(i) }
}}
for i in blueNoise { bg[i] = true; p[i*4] = 0; p[i*4+1] = 0; p[i*4+2] = 0; p[i*4+3] = 0 }
// 外框變細（第 5 個參數 = 保留幾像素，0 不處理）：從背景往內連著的暗色外框，離角色內側（亮色）超過 keep 的部分去掉。
let keep = a.count > 5 ? Int(a[5])! : 0
if keep > 0 {
  func isDark(_ i: Int) -> Bool { Int(max(p[i*4], p[i*4+1], p[i*4+2])) < 100 }
  // 跟背景相連的暗色區（外框）
  var rim = [Bool](repeating: false, count: w * h)
  var st: [Int] = []
  for i in 0..<(w*h) where bg[i] {
    let x = i % w, y = i / w
    for n in [x > 0 ? i-1 : -1, x < w-1 ? i+1 : -1, y > 0 ? i-w : -1, y < h-1 ? i+w : -1] where n >= 0 && !bg[n] && isDark(n) { st.append(n) }
  }
  while let i = st.popLast() {
    if rim[i] || bg[i] || !isDark(i) { continue }
    rim[i] = true
    let x = i % w, y = i / w
    if x > 0 { st.append(i-1) }; if x < w-1 { st.append(i+1) }
    if y > 0 { st.append(i-w) }; if y < h-1 { st.append(i+w) }
  }
  // 外框上每一點離角色內側（不是背景、不是暗色）有多遠
  var dIn = [Int](repeating: -1, count: w * h)
  var q: [Int] = []
  for i in 0..<(w*h) where !bg[i] && !isDark(i) { dIn[i] = 0; q.append(i) }
  var k = 0
  while k < q.count {
    let i = q[k]; k += 1
    if dIn[i] > keep + 2 { continue }
    let x = i % w, y = i / w
    for n in [x > 0 ? i-1 : -1, x < w-1 ? i+1 : -1, y > 0 ? i-w : -1, y < h-1 ? i+w : -1] where n >= 0 && dIn[n] < 0 && !bg[n] {
      dIn[n] = dIn[i] + 1; q.append(n)
    }
  }
  // 外框上每一點離背景多遠：只削最外面 trim 像素，不往裡面深挖（頭髮也是深色、跟外框連著）
  let trim = a.count > 6 ? Int(a[6])! : 8
  var dOut = [Int](repeating: -1, count: w * h)
  var q2: [Int] = []
  for i in 0..<(w*h) where bg[i] { dOut[i] = 0; q2.append(i) }
  var k2 = 0
  while k2 < q2.count {
    let i = q2[k2]; k2 += 1
    if dOut[i] >= trim { continue }
    let x = i % w, y = i / w
    for n in [x > 0 ? i-1 : -1, x < w-1 ? i+1 : -1, y > 0 ? i-w : -1, y < h-1 ? i+w : -1] where n >= 0 && dOut[n] < 0 && rim[n] {
      dOut[n] = dOut[i] + 1; q2.append(n)
    }
  }
  var thinned = 0
  for i in 0..<(w*h) where rim[i] && dOut[i] > 0 {
    if dIn[i] < 0 || dIn[i] > keep { bg[i] = true; p[i*4] = 0; p[i*4+1] = 0; p[i*4+2] = 0; p[i*4+3] = 0; thinned += 1 }
  }
  print("外框變細：去掉 \(thinned) 像素")
}
// 羽化：緊貼背景、又偏暗的邊緣像素半透明，去掉黑邊
for y in 1..<(h-1) { for x in 1..<(w-1) {
  let i = y*w + x
  if bg[i] { continue }
  if bg[i-1] || bg[i+1] || bg[i-w] || bg[i+w] {
    let m = Int(max(p[i*4], p[i*4+1], p[i*4+2]))
    if m < 70 { let k = Double(m) / 70; for c in 0..<4 { p[i*4+c] = UInt8(Double(p[i*4+c]) * k) } }
  }
}}
// 邊緣柔化：貼著背景的像素，透明度改成周圍 5×5 有幾成是角色，去掉鋸齒
var edgeAlpha: [(Int, Double)] = []
for y in 2..<(h-2) { for x in 2..<(w-2) {
  let i = y*w + x
  if bg[i] { continue }
  if !(bg[i-1] || bg[i+1] || bg[i-w] || bg[i+w]) { continue }
  var n = 0
  for dy in -2...2 { for dx in -2...2 where !bg[i + dy*w + dx] { n += 1 } }
  edgeAlpha.append((i, min(1, Double(n) / 25 * 1.6)))
}}
for (i, k) in edgeAlpha { for c in 0..<4 { p[i*4+c] = UInt8(Double(p[i*4+c]) * k) } }
let out = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: out)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
print("\(w)x\(h) 去掉背景 \(cleared * 100 / (w*h))%")
