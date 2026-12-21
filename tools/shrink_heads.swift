// 把大頭 Q 版人物的頭縮小（身體和手上的東西不動）。用法：swift tools/shrink_heads.swift tools/art/big_heads assets/street
import AppKit
struct P{let f:String;let s:Double;let cx:Double;let cy:Double;let drop:Double;let poly:[(Double,Double)];let ink:[[(Double,Double)]];let erase:[[(Double,Double)]]}
let ps=[
P(f:"fan_cap",s:0.8,cx:112,cy:204,drop:5,poly:[(0,0),(233,0),(233,174),(190,174),(180,181),(170,190),(157,198),(140,203),(112,206),(90,203),(76,198),(62,189),(50,176),(44,172),(0,172)],ink:[],erase:[[(166,168),(184,168),(184,182),(170,192),(160,199),(150,203),(150,196)]]),
P(f:"fan_girl",s:0.8,cx:110,cy:206,drop:5,poly:[(0,0),(249,0),(249,180),(200,180),(188,186),(182,202),(174,204),(166,199),(150,203),(130,207),(110,208),(90,207),(72,202),(60,197),(54,196),(50,184),(42,179),(0,179)],ink:[[(35,172),(42,181),(50,186),(54,197)]],erase:[[(43,176),(47,184),(50,195),(54,207),(62,210),(75,204),(75,176)],[(166,195),(186,180),(187,196),(184,206),(170,208)]]),
P(f:"fan_office",s:0.8,cx:114,cy:201,drop:5,poly:[(0,0),(234,0),(234,170),(192,171),(184,178),(172,189),(155,197),(135,201),(114,203),(92,201),(74,195),(60,186),(50,173),(42,170),(0,170)],ink:[],erase:[[(48,170),(54,180),(62,190),(74,198),(84,196),(60,166)]]),
P(f:"reporter",s:0.8,cx:138,cy:198,drop:5,poly:[(0,0),(256,0),(256,188),(236,196),(212,203),(195,203),(180,199),(160,199),(138,200),(116,198),(100,200),(84,204),(68,203),(52,199),(48,190),(43,180),(36,171),(0,165)],ink:[[(34,168),(42,180),(48,191),(52,200)]],erase:[[(31,160),(34,168),(37,175),(40,183),(45,191),(50,203),(70,206),(80,200),(80,160)]]),
]
let a=CommandLine.arguments
for p in ps{
 let im=NSImage(contentsOfFile:"\(a[1])/\(p.f).png")!;let cg=im.cgImage(forProposedRect:nil,context:nil,hints:nil)!
 let W=cg.width,H=cg.height,m=3.0;let cs=CGColorSpace(name:CGColorSpace.sRGB)!
 func ctx(_ w:Int,_ h:Int)->CGContext{let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!;c.interpolationQuality = .high;return c}
 func path(_ v:[(Double,Double)],_ close:Bool)->CGPath{let q=CGMutablePath();q.move(to:CGPoint(x:v[0].0,y:Double(H)-v[0].1));for z in v.dropFirst(){q.addLine(to:CGPoint(x:z.0,y:Double(H)-z.1))};if close{q.closeSubpath()};return q}
 let full=CGRect(x:0,y:0,width:W,height:H)
 let c=ctx(Int(Double(W)*m),Int(Double(H)*m));c.scaleBy(x:m,y:m)
 // 身體：挖掉頭
 c.saveGState();let o=CGMutablePath();o.addRect(full);o.addPath(path(p.poly,true));c.addPath(o);c.clip(using:.evenOdd);c.draw(cg,in:full);c.restoreGState()
 // 清掉留在手機、麥克風旁邊的頭髮
 c.setBlendMode(.clear);for e in p.erase{c.addPath(path(e,true));c.fillPath()};c.setBlendMode(.normal)
 // 頭：以下巴為中心縮小，往下一點蓋住接縫
 let by=Double(H)-p.cy
 c.saveGState();c.translateBy(x:p.cx,y:by-p.drop);c.scaleBy(x:p.s,y:p.s);c.translateBy(x:-p.cx,y:-by)
 c.addPath(path(p.poly,true));c.clip();c.draw(cg,in:full)
 c.setBlendMode(.sourceAtop);c.setStrokeColor(CGColor(red:0.13,green:0.08,blue:0.06,alpha:1));c.setLineWidth(6);c.setLineJoin(.round)
 for i in p.ink{c.addPath(path(i,false));c.strokePath()}
 c.restoreGState()
 // 裁掉四周透明，縮回高 400
 let big=c.makeImage()!,bw=big.width,bh=big.height,d=c.data!.assumingMemoryBound(to:UInt8.self),br=c.bytesPerRow
 var x0=bw,x1=0,y0=bh,y1=0
 for y in 0..<bh{for x in 0..<bw where d[y*br+x*4+3]>20{x0=min(x0,x);x1=max(x1,x);y0=min(y0,y);y1=max(y1,y)}}
 let cr=big.cropping(to:CGRect(x:x0,y:y0,width:x1-x0+1,height:y1-y0+1))!
 let ow=Int((400.0*Double(cr.width)/Double(cr.height)).rounded());let f=ctx(ow,400);f.draw(cr,in:CGRect(x:0,y:0,width:ow,height:400))
 try! NSBitmapImageRep(cgImage:f.makeImage()!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"\(a[2])/\(p.f).png"))
 print(p.f,ow,"body",Double(H)*m/Double(cr.height))
}
