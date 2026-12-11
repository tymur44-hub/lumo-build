import SwiftUI

struct IntelligenceCards: View {
    let presentation: IntelligencePresentation
    var palette: Palette = .app
    var compact = false
    var report: SalesReport? = nil
    @State private var selected: IntelligenceCard?

    init(presentation: IntelligencePresentation, palette: Palette = .app, compact: Bool = false, report: SalesReport? = nil) {
        self.presentation = presentation
        self.palette = palette
        self.compact = compact
        self.report = report
    }

    private var groups: [(String, String, [IntelligenceCard])] {
        let categories: [(String, String, [String])] = [
            ("Главное", "sparkles", ["summary", "metric"]),
            ("Находки и подробная аналитика", "lightbulb.fill", ["finding"]),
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
                        Text(palette.animated ? "Нажмите на карточку для подробностей" : "Результаты анализа").font(.caption).foregroundStyle(palette.secondary)
                    }
                    Spacer(minLength: 0)
                }.studioEntrance(0, style: .focus, enabled: palette.animated)
            }
            if compact {
                ForEach(Array(presentation.cards.prefix(3).enumerated()), id: \.element.id) { index, card in
                    IntelligenceResultCard(card: card, palette: palette)
                        .studioEntrance(index, style: .rise, enabled: palette.animated)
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
                        .studioEntrance(entry.offset, style: .calm, enabled: palette.animated)
                        ForEach(Array(entry.element.2.enumerated()), id: \.element.id) { index, card in
                            if palette.animated {
                                Button {
                                    Haptics.soft()
                                    selected = card
                                } label: {
                                    IntelligenceResultCard(card: card, palette: palette, interactive: true)
                                }.buttonStyle(PressableStyle(scale: 0.985))
                                .studioEntrance(index + entry.offset, style: card.kind == "risk" ? .focus : card.kind == "action" ? .slide : .rise, enabled: palette.animated)
                            } else {
                                IntelligenceResultCard(card: card, palette: palette)
                                if let explanation = card.explanation {
                                    Text(explanation).font(.caption).foregroundStyle(palette.secondary)
                                }
                            }
                        }
                    }
                }
                Text("Выводы основаны на данных отчёта. Рекомендации — гипотезы для проверки, а не гарантии. Расширенный режим использует аналитические правила.")
                    .font(.caption).foregroundStyle(palette.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(palette.text)
        .sheet(item: $selected) { card in
            IntelligenceDetailView(card: card, report: report)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }
}

struct IntelligenceResultCard: View {
    let card: IntelligenceCard
    let palette: Palette
    var interactive = false
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var iconTrigger = 0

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
                    .symbolEffect(.bounce, value: iconTrigger)
                VStack(alignment: .leading, spacing: 5) {
                    Text(card.title).font(.subheadline.weight(.semibold))
                    if let value = card.value, !value.isEmpty {
                        Text(value).font(.system(.title2, design: .rounded).weight(.bold))
                            .contentTransition(.numericText())
                            .foregroundStyle(tint)
                            .minimumScaleFactor(0.6)
                    }
                    Text(card.detail).font(.subheadline)
                        .foregroundStyle(palette.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if interactive {
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(palette.secondary)
                }
            }
            if interactive {
                Text("Подробнее").font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
            }
            if let fraction = card.fraction, fraction.isFinite, (0...1).contains(fraction) {
                StudioShareBar(fraction: fraction, tint: tint, enabled: palette.animated)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(palette, radius: 20, padding: 16)
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(tint.opacity(0.20), lineWidth: 0.8))
        .task {
            guard palette.animated, !reducedMotion, iconTrigger == 0 else { return }
            do { try await Task.sleep(nanoseconds: 160_000_000) } catch { return }
            iconTrigger += 1
        }
    }
}
