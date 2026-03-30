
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
