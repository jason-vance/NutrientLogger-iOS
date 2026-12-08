#!/usr/bin/env swift
//
// Frames a raw simulator capture the way the live App Store screenshots look: a dark background,
// an amber caption (and optional smaller line under it), and the screen in a phone frame that sits
// under the text and runs off the bottom edge. Output is 1290 × 2796 (6.9" iPhone), no transparency.
//
//     swift scripts/frame_store_screenshot.swift <raw.png> <out.png> "Caption" ["Smaller line"]
//
// Every number here was measured from the live screenshots (Dec 2026), so new ones sit next to
// them without looking different:
// - Background #14161A, text #F5A623, SF Pro Regular with a little extra letter spacing.
// - Caption 174 px on a 163.5 px line pitch, first baseline at y = 250, wrapped at 1000 px.
// - Smaller line 77.5 px on an 88 px pitch, its first baseline 118 px below the caption's last.
// - Phone frame from x = 71, its top 127 px below the last baseline, so longer captions push it down.
//   36 px bezel, outer corner radius 200, buttons on both sides.

import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 4 else {
    FileHandle.standardError.write("usage: frame_store_screenshot.swift <raw.png> <out.png> \"Caption\" [\"Smaller line\"]\n".data(using: .utf8)!)
    exit(1)
}
let rawURL = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])
let caption = args[3]
let subtitle = args.count > 4 ? args[4] : nil

let width: CGFloat = 1290
let height: CGFloat = 2796
let background = CGColor(red: 20 / 255, green: 22 / 255, blue: 26 / 255, alpha: 1)
let amber = NSColor(red: 245 / 255, green: 166 / 255, blue: 35 / 255, alpha: 1)

// Text.
let wrapWidth: CGFloat = 1000
let captionSize: CGFloat = 174
let captionKern: CGFloat = 5.5
let captionPitch: CGFloat = 163.5
let firstBaseline: CGFloat = 250
let subtitleSize: CGFloat = 77.5
let subtitleKern: CGFloat = 1.25
let subtitlePitch: CGFloat = 88
let subtitleGap: CGFloat = 118   // caption's last baseline to the smaller line's first
let phoneGap: CGFloat = 127      // last baseline to the top of the phone

// Phone.
let frameX: CGFloat = 71
let bezel: CGFloat = 36
let frameRadius: CGFloat = 200
let screenRadius = frameRadius - bezel

guard let source = CGImageSourceCreateWithURL(rawURL as CFURL, nil),
      let raw = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
    FileHandle.standardError.write("can't read \(rawURL.path)\n".data(using: .utf8)!)
    exit(1)
}

guard let context = CGContext(
    data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else { exit(1) }

// Work top-down like the measurements: y grows downward.
context.translateBy(x: 0, y: height)
context.scaleBy(x: 1, y: -1)
context.setFillColor(background)
context.fill(CGRect(x: 0, y: 0, width: width, height: height))

// MARK: Text

/// Breaks `text` into centered lines no wider than `wrapWidth`.
func lines(_ text: String, size: CGFloat, kern: CGFloat) -> [CTLine] {
    let attributed = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: .regular),
        .foregroundColor: amber,
        .kern: kern,
    ])
    let typesetter = CTTypesetterCreateWithAttributedString(attributed)
    var result: [CTLine] = []
    var start = 0
    while start < attributed.length {
        let count = CTTypesetterSuggestLineBreak(typesetter, start, Double(wrapWidth))
        result.append(CTTypesetterCreateLine(typesetter, CFRange(location: start, length: count)))
        start += count
    }
    return result
}

func draw(_ line: CTLine, baseline: CGFloat) {
    let lineWidth = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil) - CTLineGetTrailingWhitespaceWidth(line))
    context.saveGState()
    context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)  // upright glyphs in the y-down context
    context.textPosition = CGPoint(x: (width - lineWidth) / 2, y: baseline)
    CTLineDraw(line, context)
    context.restoreGState()
}

var baseline = firstBaseline
for (index, line) in lines(caption, size: captionSize, kern: captionKern).enumerated() {
    if index > 0 { baseline += captionPitch }
    draw(line, baseline: baseline)
}
if let subtitle {
    for (index, line) in lines(subtitle, size: subtitleSize, kern: subtitleKern).enumerated() {
        baseline += index == 0 ? subtitleGap : subtitlePitch
        draw(line, baseline: baseline)
    }
}
let frameTop = (baseline + phoneGap).rounded()

// MARK: Phone

let frameRect = CGRect(x: frameX, y: frameTop, width: width - 2 * frameX, height: height - frameTop + frameRadius * 2)

func fillRounded(_ rect: CGRect, radius: CGFloat, gray: CGFloat) {
    context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.setFillColor(CGColor(gray: gray / 255, alpha: 1))
    context.fillPath()
}

// Buttons first, so the frame covers their inner ends. Offsets are from the top of the frame.
let leftButtons: [(CGFloat, CGFloat)] = [(454, 553), (631, 793), (840, 1002)]  // action, volume up, volume down
let rightButtons: [(CGFloat, CGFloat)] = [(687, 946)]                          // side button
for (top, bottom) in leftButtons {
    fillRounded(CGRect(x: frameX - 7, y: frameTop + top, width: 14, height: bottom - top), radius: 4, gray: 58)
}
for (top, bottom) in rightButtons {
    fillRounded(CGRect(x: width - frameX - 7, y: frameTop + top, width: 14, height: bottom - top), radius: 4, gray: 58)
}

// The rim: a thin bright titanium edge, then dark bezel fading to black before the screen.
let rim: [(inset: CGFloat, gray: CGFloat)] = [
    (0, 38), (3, 70), (6, 105), (9, 114), (11, 72), (13, 24), (15, 41), (17, 28), (19, 18), (22, 8), (26, 2), (29, 0),
]
for layer in rim {
    fillRounded(frameRect.insetBy(dx: layer.inset, dy: layer.inset), radius: frameRadius - layer.inset, gray: layer.gray)
}

// The screen, scaled to the frame's width and clipped to its rounded corners.
let screenRect = frameRect.insetBy(dx: bezel, dy: bezel)
let scale = screenRect.width / CGFloat(raw.width)
let imageRect = CGRect(x: screenRect.minX, y: screenRect.minY, width: screenRect.width, height: CGFloat(raw.height) * scale)
context.saveGState()
context.addPath(CGPath(roundedRect: screenRect, cornerWidth: screenRadius, cornerHeight: screenRadius, transform: nil))
context.clip()
context.interpolationQuality = .high
// CGContext.draw puts the image's top at the rect's maxY in a flipped context; flip it back.
context.translateBy(x: 0, y: imageRect.maxY + imageRect.minY)
context.scaleBy(x: 1, y: -1)
context.draw(raw, in: imageRect)
context.restoreGState()

// Dynamic Island. Simulator captures leave it out (except while it shows an activity), so draw it
// where the iPhone 17 Pro Max simulator puts it: 376 × 110 px, 42 px below the top of the screen.
let islandWidth = 376 * scale
let islandHeight = 110 * scale
let islandRect = CGRect(x: (width - islandWidth) / 2, y: screenRect.minY + 42 * scale, width: islandWidth, height: islandHeight)
fillRounded(islandRect, radius: islandHeight / 2, gray: 0)

// MARK: Write

guard let image = context.makeImage(),
      let destination = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { exit(1) }
print("\(outURL.path) (\(Int(width)) × \(Int(height)), phone top at \(Int(frameTop)))")
