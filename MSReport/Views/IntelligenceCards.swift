import SwiftUI

struct IntelligenceCards: View {
    let presentation: IntelligencePresentation
    var palette: Palette = .app
    var compact = false

    private var groups: [(String, String, [IntelligenceCard])] {
        let categories: [(String, String, [String])] = [
            ("Главное", "sparkles", ["summary", "metric"]),
            ("Находки", "lightbulb.fill", ["finding"]),
            ("Риски", "exclamationmark.triangle.fill", ["risk"]),
            ("Что сделать", "arrow.up.right.circle.fill", ["action"]),
            ("Что уточнить", "doc.badge.ellipsis", ["missing"])
        ]
        return categories.compactMap { title, icon, kinds in
            let cards = presentation.cards.filter { kinds.contains($0.kind) }
            return cards.isEmpty ? nil : (title, icon, cards)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if !compact {
                HStack(spacing: 12) {
                    Image(systemName: "sparkles").font(.system(size: 28, weight: .medium))
                        .foregroundStyle(Theme.gold)
                        .frame(width: 50, height: 50)
                        .background(Theme.gold.opacity(0.13), in: RoundedRectangle(cornerRadius: 16))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("M.S Intelligence").font(.title2.bold())
                        Text("Анализ завершён · аналитический режим").font(.caption).foregroundStyle(palette.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
            if compact {
                ForEach(Array(presentation.cards.prefix(3))) { card in
                    IntelligenceResultCard(card: card, palette: palette)
                }
            } else {
                ForEach(Array(groups.enumerated()), id: \.offset) { entry in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 7) {
                            Image(systemName: entry.element.1).foregroundStyle(Theme.gold)
                            Text(entry.element.0).font(.headline)
                            Spacer()
                            Text("\(entry.element.2.count)").font(.caption).foregroundStyle(palette.secondary)
                        }.padding(.horizontal, 4)
                        ForEach(entry.element.2) { card in
                            IntelligenceResultCard(card: card, palette: palette)
                        }
                    }
                }
                Text("Выводы основаны на данных отчёта. Рекомендации — гипотезы для проверки, а не гарантии. Расширенный режим использует аналитические правила.")
                    .font(.caption).foregroundStyle(palette.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(palette.text)
    }
}

struct IntelligenceResultCard: View {
    let card: IntelligenceCard
    let palette: Palette

    private var tint: Color {
        switch card.kind {
        case "risk": return Theme.danger
        case "action": return Theme.success
        case "missing": return palette.secondary
        default: return Theme.gold
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: card.icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 5) {
                    Text(card.title).font(.subheadline.weight(.semibold))
                    if let value = card.value, !value.isEmpty {
                        Text(value).font(.system(.title2, design: .rounded).weight(.bold))
                            .foregroundStyle(tint)
                            .minimumScaleFactor(0.6)
                    }
                    Text(card.detail).font(.subheadline)
                        .foregroundStyle(palette.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            if let fraction = card.fraction, fraction.isFinite, (0...1).contains(fraction) {
                ProgressView(value: fraction)
                    .tint(tint)
                    .accessibilityLabel("Доля")
                    .accessibilityValue(fraction.formatted(.percent.precision(.fractionLength(1))))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(palette, radius: 20, padding: 16)
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(tint.opacity(0.20), lineWidth: 0.8))
    }
}
