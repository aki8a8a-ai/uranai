// アプリアイコン(1024x1024, 透過なし)を生成: swift ios/makeicon.swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, 1])! }
let grad = CGGradient(colorsSpace: cs, colors: [rgb(44, 68, 140), rgb(10, 18, 48)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(grad, startCenter: CGPoint(x: 512, y: 560), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 512), endRadius: 760, options: [.drawsAfterEndLocation])
let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: "assets/tarot/major/17-star.jpg") as CFURL, nil)!
let card = CGImageSourceCreateImageAtIndex(src, 0, nil)!
let h: CGFloat = 880, w = h * CGFloat(card.width) / CGFloat(card.height)
let rect = CGRect(x: (1024 - w) / 2, y: (1024 - h) / 2, width: w, height: h)
ctx.setShadow(offset: .zero, blur: 60, color: rgb(226, 184, 90))
ctx.draw(card, in: rect)
let out = URL(fileURLWithPath: "ios/LLAGTarot/Assets.xcassets/AppIcon.appiconset/icon.png")
let dst = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dst, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dst)
