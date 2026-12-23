import SwiftUI

/// Альбом: несколько фото/видео в одном пузыре, сеткой (как в Telegram)
struct AlbumGrid: View {
    let items: [Message]
    var onImage: (URL) -> Void
    var onVideo: (URL) -> Void

    /// Сколько ячеек в каждом ряду
    static func rows(_ n: Int) -> [Int] {
        switch n {
        case 1: return [1]
        case 2: return [2]
        case 3: return [1, 2]
        case 4: return [2, 2]
        case 5: return [2, 3]
        case 6: return [3, 3]
        case 7: return [1, 3, 3]
        case 8: return [2, 3, 3]
        case 9: return [3, 3, 3]
        default: return [2, 2, 3, 3]
        }
    }

    var body: some View {
        let width: CGFloat = 250
        let gap: CGFloat = 2
        let shown = Array(items.prefix(10))
        let rs = Self.rows(shown.count)
        VStack(spacing: gap) {
            ForEach(0..<rs.count, id: \.self) { r in
                let start = rs[0..<r].reduce(0, +)
                let n = rs[r]
                let h: CGFloat = n == 1 ? 190 : (n == 2 ? 124 : 82)
                HStack(spacing: gap) {
                    ForEach(0..<n, id: \.self) { c in
                        if start + c < shown.count {
                            AlbumCell(m: shown[start + c], onImage: onImage, onVideo: onVideo)
                                .frame(width: (width - gap * CGFloat(n - 1)) / CGFloat(n), height: h)
                        }
                    }
                }
            }
        }
        .frame(width: width)
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }
}

struct AlbumCell: View {
    let m: Message
    var onImage: (URL) -> Void
    var onVideo: (URL) -> Void

    var body: some View {
        Color.clear.overlay {
            if let u = m.mediaURL.flatMap(URL.init(string:)) {
                if m.kind == "video" {
                    VideoThumb(url: u, dur: m.duration, autoplay: true, bytes: m.fileSize, tile: true, open: { onVideo(u) }).id(u)
                } else {
                    AutoPhoto(url: u, size: m.fileSize) { onImage(u) }.id(u)
                }
            } else { ProgressView() }
        }
        .clipped().contentShape(Rectangle()).mediaOrigin(m.id)
    }
}
