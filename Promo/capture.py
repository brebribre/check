#!/usr/bin/env python3
"""Capture HTML promotional screenshots at exact App Store dimensions using PyObjC + WebKit."""
import subprocess
import sys
import os

def capture_with_safari_webdriver(html_path, output_path, width, height):
    """Use webkit2png or similar to capture."""
    pass

def capture_with_pageres():
    """Check if pageres-cli is available."""
    try:
        subprocess.run(["pageres", "--version"], capture_output=True, check=True)
        return True
    except (FileNotFoundError, subprocess.CalledProcessError):
        return False

def capture_with_webkit2png():
    """Check if webkit2png is available."""
    try:
        subprocess.run(["webkit2png", "--version"], capture_output=True, check=True)
        return True
    except (FileNotFoundError, subprocess.CalledProcessError):
        return False

def capture_with_swift():
    """Generate a Swift script to capture using WebKit."""
    swift_code = r'''
import Foundation
import WebKit
import AppKit

class WebCapture: NSObject, WKNavigationDelegate {
    let webView: WKWebView
    let outputPath: String
    let targetWidth: CGFloat
    let targetHeight: CGFloat
    let semaphore = DispatchSemaphore(value: 0)

    init(url: URL, outputPath: String, width: CGFloat, height: CGFloat) {
        self.outputPath = outputPath
        self.targetWidth = width
        self.targetHeight = height

        let config = WKWebViewConfiguration()
        self.webView = WKWebView(frame: NSRect(x: 0, y: 0, width: width, height: height), configuration: config)
        super.init()
        self.webView.navigationDelegate = self

        let request = URLRequest(url: url)
        self.webView.load(request)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [self] in
            let config = WKSnapshotConfiguration()
            config.rect = CGRect(x: 0, y: 0, width: self.targetWidth, height: self.targetHeight)
            config.snapshotWidth = NSNumber(value: Double(self.targetWidth))

            webView.takeSnapshot(with: config) { image, error in
                guard let image = image else {
                    print("Error: \(error?.localizedDescription ?? "Unknown")")
                    self.semaphore.signal()
                    return
                }
                let rep = NSBitmapImageRep(cgImage: image.cgImage(forProposedRect: nil, context: nil, hints: nil)!)
                let png = rep.representation(using: .png, properties: [:])!
                try! png.write(to: URL(fileURLWithPath: self.outputPath))
                print("Saved: \(self.outputPath)")
                self.semaphore.signal()
            }
        }
    }

    func wait() {
        semaphore.wait()
    }
}

let args = CommandLine.arguments
guard args.count == 5 else {
    print("Usage: capture <html_path> <output_path> <width> <height>")
    exit(1)
}

let htmlPath = args[1]
let outputPath = args[2]
let width = CGFloat(Double(args[3])!)
let height = CGFloat(Double(args[4])!)

let url = URL(fileURLWithPath: htmlPath)
let capture = WebCapture(url: url, outputPath: outputPath, width: width, height: height)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 5))
'''

    return swift_code

if __name__ == "__main__":
    promo_dir = os.path.dirname(os.path.abspath(__file__))

    # Write Swift capture script
    swift_path = os.path.join(promo_dir, "capture.swift")
    with open(swift_path, "w") as f:
        f.write(capture_with_swift())

    screenshots = [
        ("screenshot1.html", "promo_checkin_1284x2778.png", 1284, 2778),
        ("screenshot2.html", "promo_calendar_1284x2778.png", 1284, 2778),
        ("screenshot3.html", "promo_insights_1284x2778.png", 1284, 2778),
    ]

    for html_file, output_file, w, h in screenshots:
        html_path = os.path.join(promo_dir, html_file)
        output_path = os.path.join(promo_dir, output_file)
        print(f"Capturing {html_file} -> {output_file} ({w}x{h})...")
        result = subprocess.run(
            ["swift", swift_path, html_path, output_path, str(w), str(h)],
            capture_output=True, text=True, timeout=30
        )
        if result.returncode != 0:
            print(f"  stderr: {result.stderr}")
        else:
            print(f"  {result.stdout.strip()}")

    print("\nDone! Files saved in:", promo_dir)
