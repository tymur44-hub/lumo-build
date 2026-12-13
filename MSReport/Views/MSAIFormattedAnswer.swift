import SwiftUI

/// Readable response blocks. All values are taken verbatim from the AI response;
/// this renderer never invents metrics, charts, or facts.
struct MSAIFormattedAnswer: View {
    let answer: String

    private enum Kind { case title, bullet, paragraph }
    private struct Block: Identifiable {
        let id: Int
        let kind: Kind
        let text: String
    }

    private var blocks: [Block] {
        let source = answer.replacingOccurrences(of: "\r\n", with: "\n")
        var items: [(Kind, String)] = []
        var paragraph: [String] = []
        func flush() {
            if !paragraph.isEmpty {
                items.append((.paragraph, paragraph.joined(separator: " ")))
                paragraph.removeAll()
            }
        }
        for raw in source.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { flush(); continue }
            if line.hasPrefix("#") {
                flush()
                items.append((.title, line.trimmingCharacters(in: CharacterSet(charactersIn: "# "))))
            } else if line.hasPrefix("• ") || line.hasPrefix("- ") || line.hasPrefix("* ") {
                flush()
                items.append((.bullet, String(line.dropFirst(2))))
            } else if let end = line.firstIndex(of: "."), line.distance(from: line.startIndex, to: end) <= 2,
                      !line[..<end].isEmpty,
                      line[..<end].allSatisfy({ $0.isNumber }),
                      line.index(after: end) < line.endIndex,
                      line[line.index(after: end)] == " " {
                flush()
                items.append((.bullet, String(line[line.index(after: line.index(after: end))...])))
            } else if line.hasSuffix(":") && line.count < 90 {
                flush()
                items.append((.title, line))
            } else {
                paragraph.append(line)
            }
        }
        flush()

        // Split a monolithic AI reply into shorter paragraphs at sentence boundaries.
        // Never split numbers or alter any content, only add presentation spacing.
        var readable: [(Kind, String)] = []
        for (kind, value) in items {
            guard kind == .paragraph, value.count > 330 else {
                readable.append((kind, value))
                continue
            }
            let sentences = value.components(separatedBy: ". ")
            var current = ""
            for (index, sentence) in sentences.enumerated() {
                let piece = sentence + (index < sentences.count - 1 ? ". " : "")
                if !current.isEmpty && current.count + piece.count > 240 {
                    readable.append((.paragraph, current.trimmingCharacters(in: .whitespaces)))
                    current = ""
                }
                current += piece
            }
            if !current.isEmpty { readable.append((.paragraph, current.trimmingCharacters(in: .whitespaces))) }
        }
        return readable.enumerated().map { Block(id: $0.offset, kind: $0.element.0, text: $0.element.1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            ForEach(blocks) { block in
                switch block.kind {
                case .title:
                    Text(.init(block.text))
                        .font(.headline)
                        .foregroundStyle(Theme.gold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .bullet:
                    HStack(alignment: .firstTextBaseline, spacing: 9) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 6))
                            .foregroundStyle(Theme.gold)
                        Text(.init(block.text))
                            .font(.subheadline)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                case .paragraph:
                    Text(.init(block.text))
                        .font(.subheadline)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}
