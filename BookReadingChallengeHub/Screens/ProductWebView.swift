import SwiftUI

struct ProductWebView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> NativeProductScreen {
        NativeProductScreen(url: url)
    }

    func updateUIViewController(_ controller: NativeProductScreen, context: Context) {}
}
