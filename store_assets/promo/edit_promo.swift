// 用 AVFoundation 剪宣傳影片：直式 1080x1920，背景＋縮小的遊玩畫面＋字幕，最後接功能卡、片尾卡，配背景音樂。
// swift edit_promo.swift <spec.json> <out.mp4> [916|45]
// 版面照 IG 的安全範圍排：字幕和遊玩畫面都在中間 1080x1350 內（Reels 上下有介面蓋住；一般貼文會裁成 4:5）。
// 45 = 輸出 1080x1350（一般貼文），直接切 9:16 版面的中間。
import AVFoundation
import AppKit
import QuartzCore

struct Seg: Decodable { let src: Double?; let dur: Double; let cap: String?; let card: String? }
struct Spec: Decodable { let raw: String; let bgm: String; let dir: String; let segs: [Seg] }

let args = CommandLine.arguments
let spec = try JSONDecoder().decode(Spec.self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
let outURL = URL(fileURLWithPath: args[2])
try? FileManager.default.removeItem(at: outURL)

let W: CGFloat = 1080, H: CGFloat = 1920
let feed = args.count > 3 && args[3] == "45"
let outH: CGFloat = feed ? 1350 : H
let cutTop: CGFloat = feed ? 285 : 0
let ts: CMTimeScale = 600
func t(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: ts) }
func img(_ name: String) -> CGImage {
  let i = NSImage(contentsOfFile: "\(spec.dir)/\(name).png")!
  return i.cgImage(forProposedRect: nil, context: nil, hints: nil)!
}

let raw = AVURLAsset(url: URL(fileURLWithPath: spec.raw))
let srcTrack = raw.tracks(withMediaType: .video)[0]
let nat = srcTrack.naturalSize.applying(srcTrack.preferredTransform)
let srcW = abs(nat.width)

let comp = AVMutableComposition()
let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
var cursor = 0.0
var cards: [(Double, Double, String)] = []
var caps: [(Double, Double, String)] = []
for s in spec.segs {
  if let src = s.src {
    try vTrack.insertTimeRange(CMTimeRange(start: t(src), duration: t(s.dur)), of: srcTrack, at: t(cursor))
  } else {
    vTrack.insertEmptyTimeRange(CMTimeRange(start: t(cursor), duration: t(s.dur)))
  }
  if let c = s.card { cards.append((cursor, s.dur, c)) }
  if let c = s.cap { caps.append((cursor, s.dur, c)) }
  cursor += s.dur
}
let total = cursor

// 背景音樂：循環到影片長度，最後 1.2 秒淡出
let bgm = AVURLAsset(url: URL(fileURLWithPath: spec.bgm))
let bTrack = bgm.tracks(withMediaType: .audio)[0]
let aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
var a = 0.0
let bDur = CMTimeGetSeconds(bgm.duration)
while a < total {
  let d = min(bDur, total - a)
  try aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: t(d)), of: bTrack, at: t(a))
  a += d
}
let mixParams = AVMutableAudioMixInputParameters(track: aTrack)
mixParams.setVolume(0.9, at: .zero)
mixParams.setVolumeRamp(fromStartVolume: 0.9, toEndVolume: 0, timeRange: CMTimeRange(start: t(total - 1.2), duration: t(1.2)))
let mix = AVMutableAudioMix(); mix.inputParameters = [mixParams]

// 遊玩畫面：切掉狀態列，只留遊戲（來源 y0 起、高 ch 的區域，比例和畫面框相同）
let y0: CGFloat = 200
let ch: CGFloat = srcW * 16 / 9
let boxH: CGFloat = 1110, boxW = boxH * 9 / 16, boxY: CGFloat = 515
let instr = AVMutableVideoCompositionInstruction()
instr.timeRange = CMTimeRange(start: .zero, duration: t(total))
instr.backgroundColor = CGColor(red: 0.086, green: 0.07, blue: 0.12, alpha: 1)
let li = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
// 輸出的每一格會被整張縮放進畫面框，所以這裡先非等比縮放，最後在框裡就是等比例
li.setTransform(srcTrack.preferredTransform
  .concatenating(CGAffineTransform(translationX: 0, y: -y0))
  .concatenating(CGAffineTransform(scaleX: W / srcW, y: outH / ch)), at: .zero)
instr.layerInstructions = [li]

let vc = AVMutableVideoComposition()
vc.renderSize = CGSize(width: W, height: outH)
vc.frameDuration = CMTime(value: 1, timescale: 30)
vc.instructions = [instr]

let parent = CALayer(); parent.frame = CGRect(x: 0, y: 0, width: W, height: outH); parent.isGeometryFlipped = true
// 所有東西照 1080x1920 排，4:5 時整個往上移 cutTop
let stage = CALayer(); stage.frame = CGRect(x: 0, y: -cutTop, width: W, height: H); parent.addSublayer(stage)
let bg = CALayer(); bg.frame = CGRect(x: 0, y: 0, width: W, height: H); bg.contents = img("bg"); stage.addSublayer(bg)
let videoLayer = CALayer()
videoLayer.frame = CGRect(x: (W - boxW) / 2, y: boxY, width: boxW, height: boxH)
videoLayer.cornerRadius = 36; videoLayer.masksToBounds = true
videoLayer.borderColor = CGColor(red: 1, green: 0.71, blue: 0.28, alpha: 0.55); videoLayer.borderWidth = 4
stage.addSublayer(videoLayer)

func timed(_ layer: CALayer, _ start: Double, _ dur: Double, pop: Bool) {
  layer.opacity = 0
  let show = CAKeyframeAnimation(keyPath: "opacity")
  show.values = [0, 1, 1, 0]
  let f = min(0.12, dur / 4)
  show.keyTimes = [0, NSNumber(value: f / dur), NSNumber(value: 1 - f / dur), 1]
  show.beginTime = AVCoreAnimationBeginTimeAtZero + start
  show.duration = dur
  show.isRemovedOnCompletion = false
  layer.add(show, forKey: "show")
  if pop {
    let sc = CAKeyframeAnimation(keyPath: "transform.scale")
    sc.values = [0.7, 1.08, 1.0]
    sc.keyTimes = [0, 0.6, 1]
    sc.beginTime = AVCoreAnimationBeginTimeAtZero + start
    sc.duration = 0.35
    sc.isRemovedOnCompletion = false
    layer.add(sc, forKey: "pop")
  }
}
for (st, d, name) in caps {
  let l = CALayer(); l.frame = bg.frame; l.contents = img(name)
  timed(l, st, d, pop: true); stage.addSublayer(l)
}
for (st, d, name) in cards {
  let l = CALayer(); l.frame = bg.frame; l.contents = img(name)
  timed(l, st, d, pop: false)
  // 片尾卡：開頭的淡入不要讓畫面閃到遊玩畫面
  stage.addSublayer(l)
}
vc.animationTool = AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer: videoLayer, in: parent)

let ex = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
ex.outputURL = outURL; ex.outputFileType = .mp4
ex.videoComposition = vc; ex.audioMix = mix
ex.shouldOptimizeForNetworkUse = true
let sem = DispatchSemaphore(value: 0)
ex.exportAsynchronously { sem.signal() }
sem.wait()
print(ex.status == .completed ? "OK \(total)s" : "FAIL \(String(describing: ex.error))")
