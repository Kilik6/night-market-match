// 撈金魚攤還沒開幕時蓋上去的鐵門：從夜市街插畫上「即將開張」的第 5 攤（中心 1169）剪下鐵門那一塊，
// 存成 PNG，畫面上蓋在撈金魚攤（中心 727）同樣的高度。遮雨棚不剪，保留撈金魚攤自己的藍色遮雨棚。
// 用法：swift tools/make_fish_closed.swift assets/street/street.jpg assets/street/fish_closed.png
// 座標以圖寬 1728 計（跟 street_screen.dart 的 _fishClosedRect 一樣，y 從 176 起避開紫色遮雨棚的波浪邊），程式裡換算成實際像素。
import AppKit

let args = CommandLine.arguments
let src = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: args[1])))!.cgImage!
let k = Double(src.width) / 1728
let rect = CGRect(x: 1068 * k, y: 176 * k, width: 202 * k, height: 206 * k).integral
let crop = src.cropping(to: rect)!
let rep = NSBitmapImageRep(cgImage: crop)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
print("\(crop.width)x\(crop.height)")
