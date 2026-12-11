import SwiftUI

struct Tip: Identifiable {
    let id: Int
    let category: String
    let icon: String
    let title: String
    let summary: String
    let steps: [String]

    static let all: [Tip] = [
        Tip(id: 1, category: "Чек", icon: "cart.badge.plus",
            title: "Допродажа к каждому напитку",
            summary: "Самый быстрый способ поднять средний чек на 10–15%.",
            steps: ["Выберите 2–3 позиции для допродажи: десерт, сироп, выпечка.",
                    "Дайте бариста одну фразу: «К капучино отлично идёт наш чизкейк».",
                    "Поставьте выпечку у кассы на уровне глаз.",
                    "Через две недели сравните долю чеков из одной позиции в новом отчёте."]),
        Tip(id: 2, category: "Часы", icon: "clock.badge.exclamationmark",
            title: "Что делать с пустыми часами",
            summary: "Тихие часы можно заполнить акцией или сократить смену.",
            steps: ["Найдите в отчёте часы, где выручка вдвое ниже обычной.",
                    "Запустите «счастливые часы»: второй напиток со скидкой или комбо с десертом.",
                    "Расскажите об акции в соцсетях и на табличке у входа.",
                    "Если через месяц не сработало — сократите в эти часы смену на одного человека."]),
        Tip(id: 3, category: "Дни", icon: "calendar.badge.exclamationmark",
            title: "Поднять слабые дни недели",
            summary: "Понедельник и вторник обычно проседают на 20–40%.",
            steps: ["Сделайте акцию дня только на слабые дни: «Понедельник — латте за полцены до 11:00».",
                    "Предложите офисам рядом предзаказ к началу рабочего дня.",
                    "Начисляйте двойные бонусы по карте лояльности в эти дни."]),
        Tip(id: 4, category: "Скидки", icon: "tag",
            title: "Держите скидки до 3% выручки",
            summary: "Ручные скидки на кассе — частая утечка денег.",
            steps: ["Посмотрите в отчёте долю скидок.",
                    "Запретите ручные скидки без согласования или ограничьте их правами в кассе.",
                    "Замените скидки бонусами: гость получает выгоду, а вы — повторный визит."]),
        Tip(id: 5, category: "Меню", icon: "square.stack.3d.down.right",
            title: "Чистка меню по ABC-анализу",
            summary: "Позиции группы C занимают место и увеличивают списания.",
            steps: ["Откройте топ позиций в отчёте и найдите группу C.",
                    "Оставьте из неё только то, что нужно для ассортимента: чай, безлактозное молоко.",
                    "Остальное уберите или замените сезонной позицией.",
                    "Меньше выбор — быстрее решение гостя и короче очередь."]),
        Tip(id: 6, category: "Маржа", icon: "percent",
            title: "Проверьте маржу напитков",
            summary: "Для кофейни ориентир — от 60% маржи.",
            steps: ["Добавьте себестоимость в выгрузку из кассы — отчёт посчитает маржу.",
                    "У позиций с низкой маржой пересмотрите техкарту: объём, молоко, сиропы.",
                    "Поднимите цену на 10–20 ₽ — гости редко замечают такую разницу."]),
        Tip(id: 7, category: "Точки", icon: "building.2",
            title: "Сравнивайте точки сети",
            summary: "Отстающую точку проще подтянуть до уровня лидера.",
            steps: ["Сравните выручку в день и средний чек точек в отчёте.",
                    "Выпишите, что делает лидер иначе: витрина, ассортимент, часы работы, команда.",
                    "Перенесите одну практику за раз и проверьте эффект в следующем отчёте."]),
    ]

    static var categories: [String] {
        var seen: [String] = []
        for t in all where !seen.contains(t.category) { seen.append(t.category) }
        return seen
    }

    static var ofTheDay: Tip {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return all[day % all.count]
    }
}

struct LegacyTipsView: View {
    @State private var category: String = "Все"
    @State private var expanded: Int?

    private var filtered: [Tip] {
        category == "Все" ? Tip.all : Tip.all.filter { $0.category == category }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Советы")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                        Text("Что делать с находками из отчёта")
                            .foregroundStyle(.secondary)
                    }
                    .appear(0)

                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(["Все"] + Tip.categories, id: \.self) { c in
                                let active = c == category
                                Button {
                                    Haptics.soft()
                                    withAnimation(Theme.spring) { category = c; expanded = nil }
                                } label: {
                                    Text(c)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(active ? .black : .white.opacity(0.8))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background {
                                            if active {
                                                Capsule().fill(Theme.goldGradient)
                                            } else {
                                                Capsule().fill(Theme.card).overlay(Capsule().stroke(Theme.stroke))
                                            }
                                        }
                                }
                                .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .appear(1)

                    VStack(spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { i, tip in
                            TipCard(tip: tip, expanded: expanded == tip.id) {
                                Haptics.soft()
                                withAnimation(Theme.spring) { expanded = expanded == tip.id ? nil : tip.id }
                            }
                            .appear(i + 2)
                            .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct TipCard: View {
    let tip: Tip
    let expanded: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: tip.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.gold)
                        .frame(width: 42, height: 42)
                        .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tip.category.uppercased())
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.gold)
                        Text(tip.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        Text(tip.summary)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                }
                if expanded {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(tip.steps.enumerated()), id: \.offset) { i, step in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(i + 1)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.black)
                                    .frame(width: 22, height: 22)
                                    .background(Theme.goldGradient, in: Circle())
                                Text(step)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.9))
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.top, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .card(radius: 20, padding: 16)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.gold.opacity(expanded ? 0.35 : 0)))
        }
        .buttonStyle(PressableStyle(scale: 0.985))
    }
}


import SceneKit
#if canImport(FoundationModels)
import FoundationModels
#endif
import Speech
import AVFoundation
import UIKit

private enum BusinessTool: String, Identifiable {
    case health = "Индекс здоровья", simulator = "Симулятор", model = "3D-модель", voice = "Голосовой аналитик", plans = "Тарифы", tips = "Советы"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .health: return "heart.text.square.fill"
        case .simulator: return "slider.horizontal.3"
        case .model: return "cube.transparent"
        case .voice: return "waveform"
        case .plans: return "creditcard.fill"
        case .tips: return "lightbulb.fill"
        }
    }
    var detail: String {
        switch self {
        case .health: return "Финансовая диагностика 0–100"
        case .simulator: return "Проверьте бизнес-идеи без риска"
        case .model: return "Интерактивное пространство кофейни"
        case .voice: return "Задайте вопрос о своих продажах"
        case .plans: return "Выберите подходящий план"
        case .tips: return "Практические рекомендации"
        }
    }
}

struct TipsView: View {
    @Environment(ReportStore.self) private var store
    @State private var selected: BusinessTool?
    @Environment(ImportFlow.self) private var flow
    private var report: SalesReport? { store.reports.first { !$0.isDemo } }
    private var previous: SalesReport? {
        guard let r = report, !r.isDemo else { return nil }
        return store.reports.filter { !$0.isDemo && $0.id != r.id && $0.periodEnd < r.periodStart && Set($0.stores.map(\.name)) == Set(r.stores.map(\.name)) }.max { $0.periodEnd < $1.periodEnd }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("M.S • BUSINESS STUDIO").font(.caption2.weight(.bold)).tracking(2).foregroundStyle(Theme.gold)
                    Text("Ваш бизнес").font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("Управляйте цифрами, проверяйте идеи и находите точки роста.").foregroundStyle(.secondary)
                    if let r = report {
                        let h = HealthSnapshot(r, previous: previous)
                        Button { selected = .health } label: {
                            HStack(spacing: 18) {
                                HealthRing(score: h.score)
                                    .frame(width: 92, height: 92)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Здоровье продаж").font(.headline)
                                    Text(h.title).foregroundStyle(Theme.gold).font(.subheadline.weight(.semibold))
                                    Text(r.isDemo ? "Демонстрационные данные" : r.periodTitle).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Theme.gold)
                            }.card()
                        }.buttonStyle(PressableStyle())
                    }
                    if report == nil {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Нет загруженных данных", systemImage: "doc.badge.plus")
                                .font(.headline)
                            Text("Загрузите файл продаж. Индекс здоровья и аналитик используют только ваши отчёты.")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Button("Загрузить файл") { flow.startImport() }.buttonStyle(GoldButtonStyle())
                        }.card()
                    }
                    ForEach([BusinessTool.simulator, .model, .voice, .plans, .tips]) { tool in
                        Button { Haptics.soft(); selected = tool } label: {
                            HStack(spacing: 14) {
                                Image(systemName: tool.icon).font(.system(size: 24, weight: .semibold))
                                    .foregroundStyle(Theme.gold).frame(width: 54, height: 54)
                                    .background(Theme.gold.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(tool.rawValue).font(.headline)
                                    Text(tool.detail).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Theme.gold)
                            }.card(radius: 20)
                        }.buttonStyle(PressableStyle(scale: 0.98))
                    }
                }.padding(18)
            }.scrollIndicators(.hidden).toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $selected) { tool in
            BusinessSheet(title: tool.rawValue) {
                switch tool {
                case .health: if let r = report { BusinessHealthView(report: r, previous: previous) }
                case .simulator: CafeSimulator(report: report)
                case .model: CafeModelView(report: report)
                case .voice: VoiceAnalystView(report: report, previous: previous)
                case .plans: BusinessPlansView()
                case .tips: LegacyTipsView()
                }
            }
        }
    }
}

private struct BusinessSheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let content: Content
    init(title: String, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                content
            }
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Готово") { dismiss() }.foregroundStyle(Theme.gold) } }
        }.preferredColorScheme(.dark)
    }
}

private struct HealthFactor: Identifiable {
    let title: String
    let detail: String
    let score: Double
    let weight: Double
    var id: String { title }
}
private struct HealthSnapshot {
    let factors: [HealthFactor]
    let score: Int?
    var title: String {
        guard let score else { return "Недостаточно данных" }
        return score >= 80 ? "Устойчивые продажи" : score >= 60 ? "Есть точки роста" : "Требуется внимание"
    }
    init(_ r: SalesReport, previous: SalesReport?) {
        func clamp(_ x: Double) -> Double { min(100, max(0, x)) }
        var rows: [HealthFactor] = []
        if r.revenue > 0 {
            let discount = max(0, r.discountTotal) / r.revenue
            let refund = abs(r.refundTotal) / r.revenue
            if r.isDemo || r.discountDataComplete == true {
                rows.append(.init(title: "Скидки", detail: Fmt.pct(discount) + " выручки • условный ориентир до 3%", score: clamp(100 - max(0, discount - 0.03) * 1000), weight: 20))
            }
            if r.isDemo || r.refundTotal > 0 {
                rows.append(.init(title: "Возвраты", detail: Fmt.pct(refund) + " выручки • условный ориентир до 1%", score: clamp(100 - max(0, refund - 0.01) * 1500), weight: 20))
            }
            if let profit = r.grossProfit {
                let margin = profit / r.revenue
                rows.append(.init(title: "Валовая маржа", detail: Fmt.pct(margin) + " • ориентир 60%", score: clamp(margin / 0.6 * 100), weight: 35))
            }
            if let p = previous, p.revenue > 0 {
                let growth = (r.revenue / Double(max(1, r.dayCount))) / (p.revenue / Double(max(1, p.dayCount))) - 1
                rows.append(.init(title: "Динамика выручки в день", detail: Fmt.pct(growth) + " к предыдущему периоду", score: clamp(80 + growth * 200), weight: 25))
            }
        }
        factors = rows
        let weight = rows.reduce(0) { $0 + $1.weight }
        score = weight >= 40 ? Int((rows.reduce(0) { $0 + $1.score * $1.weight } / weight).rounded()) : nil
    }
}
private struct HealthRing: View {
    let score: Int?
    var tint: Color { (score ?? 0) >= 80 ? Theme.success : (score ?? 0) >= 60 ? Theme.gold : Theme.danger }
    var body: some View {
        ZStack {
            Circle().stroke(Theme.stroke, lineWidth: 10)
            Circle().trim(from: 0, to: CGFloat(score ?? 0) / 100)
                .stroke(tint, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: score)
            VStack(spacing: 0) {
                Text(score.map { String($0) } ?? "—").font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                Text("из 100").font(.caption2).foregroundStyle(.secondary)
            }
        }.padding(6).accessibilityLabel("Индекс здоровья: " + (score.map { String($0) } ?? "нет данных"))
    }
}
private struct BusinessHealthView: View {
    let report: SalesReport
    let previous: SalesReport?
    var body: some View {
        let h = HealthSnapshot(report, previous: previous)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 12) {
                    HealthRing(score: h.score).frame(width: 160, height: 160)
                    Text(h.title).font(.title2.bold())
                    Text(report.isDemo ? "ДЕМО • не ваш бизнес" : report.periodTitle).font(.caption).foregroundStyle(Theme.gold)
                    Text("Доступно факторов: \(h.factors.count) из 4").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).card()
                Text("Из чего складывается индекс").font(.headline)
                ForEach(h.factors) { factor in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Text(factor.title).font(.headline); Spacer(); Text("\(Int(factor.score))/100").foregroundStyle(Theme.gold) }
                        Text(factor.detail).font(.caption).foregroundStyle(.secondary)
                        ProgressView(value: factor.score, total: 100).tint(factor.score >= 80 ? Theme.success : Theme.gold)
                    }.card()
                }
                if report.grossProfit == nil { Text("Нет себестоимости — маржа не оценена.").font(.footnote).foregroundStyle(.secondary) }
                if previous == nil { Text("Нет сопоставимого предыдущего отчёта — динамика не оценена.").font(.footnote).foregroundStyle(.secondary) }
                Text("Методика: взвешенная оценка доступных факторов (скидки 20%, возвраты 20%, маржа 35%, динамика 25%). Пороги условные для кофейни. Это индекс продаж, а не кредитный рейтинг или оценка чистой прибыли: баланс, долги, аренда и зарплаты в отчёте отсутствуют.").font(.footnote).foregroundStyle(.secondary).card()
                if let insight = report.insights.first {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Рекомендация", systemImage: "lightbulb.fill").foregroundStyle(Theme.gold)
                        Text(insight.title).font(.headline)
                        Text(insight.detail).font(.subheadline).foregroundStyle(.secondary)
                    }.card()
                }
            }.padding(18)
        }
    }
}

private struct CafeSimulator: View {
    let report: SalesReport?
    @State private var guests = 100.0
    @State private var check = 350.0
    @State private var cost = 32.0
    @State private var fixed = 350000.0
    @State private var days = 30.0
    private var revenue: Double { guests * check * days }
    private var profit: Double { revenue * (1 - cost / 100) - fixed }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("СЦЕНАРИЙ • \(Int(days)) ДНЕЙ", systemImage: "flask").font(.caption.bold()).foregroundStyle(Theme.gold)
                Text("Что, если…").font(.largeTitle.bold())
                Text("Меняйте показатели и сразу смотрите финансовый результат. Все цифры — предположения, не прогноз.").font(.subheadline).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Результат за месяц").font(.caption).foregroundStyle(.secondary)
                    Text(Fmt.rub(profit)).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(profit >= 0 ? Theme.success : Theme.danger).contentTransition(.numericText())
                    Text("Расчётная операционная прибыль до налогов").font(.caption).foregroundStyle(.secondary)
                    Divider()
                    HStack { metric("Выручка", Fmt.rub(revenue)); Spacer(); metric("Расходы", Fmt.rub(revenue - profit)) }
                    HStack { metric("Маржа", Fmt.pct(revenue > 0 ? profit / revenue : 0)); Spacer(); metric("Безубыточность / день", Fmt.num(fixed / max(1, days * check * (1-cost/100)))) }
                }.card()
                VStack(spacing: 18) {
                    control("Чеков в день", value: $guests, range: 0...400, step: 5, label: Fmt.num(guests))
                    control("Средний чек", value: $check, range: 50...1500, step: 10, label: Fmt.rub(check))
                    control("Переменные расходы", value: $cost, range: 0...95, step: 1, label: "\(Int(cost))%")
                    control("Постоянные расходы / мес.", value: $fixed, range: 0...2000000, step: 10000, label: Fmt.rub(fixed))
                    control("Рабочих дней", value: $days, range: 1...31, step: 1, label: Fmt.num(days))
                }.card()
                if let r = report {
                    Button {
                        guests = min(400, Double(r.checks) / Double(max(1, r.dayCount)))
                        check = min(1500, max(50, r.avgCheck))
                        if let p = r.grossProfit, r.revenue > 0 { cost = min(95, max(0, (1-p/r.revenue)*100)) }
                    } label: { Label(r.isDemo ? "Подставить демоданные" : "Подставить данные отчёта", systemImage: "arrow.down.doc") }.buttonStyle(GoldButtonStyle())
                    Text("Постоянные расходы остаются вашим предположением. Значения ограничены диапазоном симулятора; число чеков не равно числу посетителей.").font(.caption).foregroundStyle(.secondary)
                }
                Button("Сбросить сценарий") { guests = 100; check = 350; cost = 32; fixed = 350000; days = 30 }.buttonStyle(GhostButtonStyle())
            }.padding(18)
        }.animation(.easeOut(duration: 0.18), value: profit)
    }
    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
    }
    private func control(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack { Text(title).font(.subheadline); Spacer(); Text(label).font(.subheadline.bold()).foregroundStyle(Theme.gold).monospacedDigit() }
            Slider(value: value, in: range, step: step).tint(Theme.gold).accessibilityLabel(title)
        }
    }
}

private enum CafeZone: String, CaseIterable, Identifiable {
    case bar = "Бар", hall = "Зал", takeaway = "Выдача"
    var id: String { rawValue }
    var demoRevenue: Double { switch self { case .bar: return 420000; case .hall: return 300000; case .takeaway: return 180000 } }
    var demoLoad: Double { switch self { case .bar: return 78; case .hall: return 62; case .takeaway: return 45 } }
    var demoEfficiency: Double { switch self { case .bar: return 85; case .hall: return 70; case .takeaway: return 58 } }
    var color: UIColor { switch self { case .bar: return .systemOrange; case .hall: return .systemGreen; case .takeaway: return .systemTeal } }
}
private struct ZoneInput {
    var revenue = ""
    var occupancy = ""
    var efficiency = ""
}
private struct CafeModelView: View {
    let report: SalesReport?
    @State private var zone: CafeZone = .bar
    @State private var isDemo = false
    @State private var inputs: [CafeZone: ZoneInput] = [:]
    @State private var scene = CafeScene.make()
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Виртуальная кофейня").font(.title.bold())
                Picker("Источник", selection: $isDemo) {
                    Text("Демо").tag(true); Text("Мои зоны").tag(false)
                }.pickerStyle(.segmented)
                SceneView(scene: scene, pointOfView: scene.rootNode.childNode(withName: "camera", recursively: true), options: [.allowsCameraControl, .autoenablesDefaultLighting])
                    .frame(height: 310).clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(alignment: .topLeading) {
                        Text("3D • \(zone.rawValue)").font(.caption.bold()).padding(10).background(.ultraThinMaterial, in: Capsule()).padding(12)
                    }
                    .accessibilityLabel("Трёхмерная модель кофейни. Выберите зону ниже.")
                Text("Поворачивайте модель пальцем и масштабируйте двумя пальцами.").font(.caption).foregroundStyle(.secondary)
                HStack {
                    ForEach(CafeZone.allCases) { z in
                        Button {
                            withAnimation(Theme.snappy) { zone = z }
                            CafeScene.highlight(scene, zone: z)
                        } label: {
                            Text(z.rawValue).font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 11)
                                .foregroundStyle(zone == z ? .black : .white)
                                .background(zone == z ? Theme.gold : Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain)
                    }
                }
                if isDemo {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Пример • условный месяц").font(.caption.bold()).foregroundStyle(Theme.gold)
                        Text(Fmt.rub(zone.demoRevenue)).font(.largeTitle.bold())
                        Text("Выручка зоны").font(.caption).foregroundStyle(.secondary)
                        Text("Загрузка \(Int(zone.demoLoad))%")
                        ProgressView(value: zone.demoLoad, total: 100).tint(Theme.gold)
                        Text("Эффективность \(Int(zone.demoEfficiency))%")
                        ProgressView(value: zone.demoEfficiency, total: 100).tint(Theme.success)
                    }.card()
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Данные зоны: \(zone.rawValue)").font(.headline)
                        if let r = report, !r.isDemo {
                            Text("Общая выручка отчёта: \(Fmt.rub(r.revenue)) • \(r.periodTitle)").font(.caption).foregroundStyle(.secondary)
                        }
                        Text("В выгрузке нет разбивки по физическим зонам. Введите измеренные показатели вручную для текущего сеанса.").font(.caption).foregroundStyle(.secondary)
                        zoneField("Выручка, ₽", key: \.revenue, percent: false)
                        zoneField("Загрузка, %", key: \.occupancy, percent: true)
                        zoneField("Эффективность, %", key: \.efficiency, percent: true)
                    }.card()
                }
                Text("Планировка иллюстративная. Демо-показатели не связаны с реальными продажами; эффективность зоны требует собственной методики измерения.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }.onAppear { CafeScene.highlight(scene, zone: zone) }
    }
    private func zoneField(_ title: String, key: WritableKeyPath<ZoneInput, String>, percent: Bool) -> some View {
        let binding = Binding<String>(get: { inputs[zone, default: ZoneInput()][keyPath: key] }, set: { value in
            var item = inputs[zone, default: ZoneInput()]
            item[keyPath: key] = value
            inputs[zone] = item
        })
        let n = Double(binding.wrappedValue.replacingOccurrences(of: ",", with: "."))
        return VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption)
            TextField("Нет данных", text: binding).keyboardType(.decimalPad).padding(10).background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 10))
            if let n, n.isFinite, n >= 0, !percent || n <= 100 {
                Text(percent ? Fmt.num(n) + "%" : Fmt.rub(n)).font(.subheadline.bold()).foregroundStyle(Theme.gold)
                if percent { ProgressView(value: n, total: 100).tint(Theme.gold) }
            } else if !binding.wrappedValue.isEmpty { Text("Проверьте значение").font(.caption).foregroundStyle(Theme.danger) }
        }
    }
}
private enum CafeScene {
    static func make() -> SCNScene {
        let s = SCNScene()
        s.background.contents = UIColor(red: 0.08, green: 0.075, blue: 0.065, alpha: 1)
        let wood = UIColor(red: 0.48, green: 0.29, blue: 0.17, alpha: 1)
        let cream = UIColor(red: 0.85, green: 0.76, blue: 0.60, alpha: 1)
        let dark = UIColor(red: 0.15, green: 0.18, blue: 0.17, alpha: 1)
        @discardableResult func box(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ x: Float, _ y: Float, _ z: Float, _ color: UIColor, name: String? = nil) -> SCNNode {
            let g = SCNBox(width: w, height: h, length: d, chamferRadius: 0.035)
            g.firstMaterial?.diffuse.contents = color
            let n = SCNNode(geometry: g); n.position = SCNVector3(x,y,z); n.name = name
            s.rootNode.addChildNode(n); return n
        }
        box(10,0.22,8,0,-0.15,0,wood)
        box(10,2.4,0.18,0,1.08,-3.9,cream)
        box(0.18,2.4,8,-4.9,1.08,0,cream)
        box(3.2,0.08,3.0,-2.5,0.02,-1.7,CafeZone.bar.color,name:CafeZone.bar.rawValue)
        box(4.5,0.08,4.0,1.9,0.02,0.8,CafeZone.hall.color,name:CafeZone.hall.rawValue)
        box(2.5,0.08,1.6,-2.6,0.02,2.6,CafeZone.takeaway.color,name:CafeZone.takeaway.rawValue)
        box(3.6,1,1,-2.5,0.55,-1.2,dark)
        box(3.7,0.12,1.1,-2.5,1.1,-1.2,wood)
        box(1.0,0.6,0.65,-3.4,1.46,-1.2,UIColor.lightGray)
        box(0.55,0.36,0.45,-1.7,1.35,-1.2,UIColor.black)
        box(2.3,1,0.75,-2.6,0.55,2.8,wood)
        for x: Float in [0.8, 3.0] {
            for z: Float in [-0.3, 1.8] {
                box(0.23,0.7,0.23,x,0.39,z,dark)
                box(1.05,0.12,1.05,x,0.8,z,wood)
                for dx: Float in [-0.8,0.8] {
                    box(0.52,0.45,0.52,x+dx,0.28,z,cream)
                    box(0.15,0.55,0.52,x+dx+(dx > 0 ? 0.22 : -0.22),0.67,z,cream)
                }
            }
        }
        for x: Float in [0.0, 3.8] {
            box(0.5,0.6,0.5,x,0.34,-3.2,wood)
            let plant = SCNNode(geometry: SCNSphere(radius: 0.36))
            plant.geometry?.firstMaterial?.diffuse.contents = UIColor.systemGreen
            plant.position = SCNVector3(x,0.95,-3.2); s.rootNode.addChildNode(plant)
        }
        let camera = SCNNode(); camera.name = "camera"; camera.camera = SCNCamera()
        camera.camera?.usesOrthographicProjection = true; camera.camera?.orthographicScale = 12.5
        camera.position = SCNVector3(10,11,12); camera.look(at: SCNVector3(0,0.4,0)); s.rootNode.addChildNode(camera)
        let light = SCNNode(); light.light = SCNLight(); light.light?.type = .omni; light.light?.intensity = 950
        light.position = SCNVector3(3,10,5); s.rootNode.addChildNode(light)
        let ambient = SCNNode(); ambient.light = SCNLight(); ambient.light?.type = .ambient; ambient.light?.intensity = 480; s.rootNode.addChildNode(ambient)
        return s
    }
    static func highlight(_ scene: SCNScene, zone: CafeZone) {
        SCNTransaction.begin(); SCNTransaction.animationDuration = 0.25
        for z in CafeZone.allCases {
            let mat = scene.rootNode.childNode(withName: z.rawValue, recursively: true)?.geometry?.firstMaterial
            mat?.diffuse.contents = z.color.withAlphaComponent(1)
            mat?.emission.contents = z == zone ? z.color.withAlphaComponent(0.35) : UIColor.black
        }
        SCNTransaction.commit()
    }
}

private struct BusinessPlan: Identifiable {
    let id: String
    let price: String
    let features: [String]
    static let all: [BusinessPlan] = [
        .init(id: "Пробный", price: "14 недель бесплатно", features: ["Демонстрация возможностей", "Знакомство с отчётами и аналитикой"]),
        .init(id: "Start", price: "1 500 ₽ / мес.", features: ["Базовый анализ таблиц", "Стандартные отчёты"]),
        .init(id: "Business", price: "2 500 ₽ / мес.", features: ["Больше анализов", "Расширенные отчёты", "Рекомендации"]),
        .init(id: "Pro", price: "3 500 ₽ / мес.", features: ["Командная работа", "Увеличенные лимиты", "Приоритетная поддержка"])
    ]
}
private struct BusinessPlansView: View {
    @AppStorage("business.plan.preview") private var selection = ""
    @AppStorage("business.trial.started") private var trialStart = 0.0
    private var remaining: Int {
        guard trialStart > 0 else { return 98 }
        return max(0, Int(ceil((trialStart + 98 * 86400 - Date().timeIntervalSince1970) / 86400)))
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Тарифы для роста").font(.largeTitle.bold())
                Text("Выберите план. Сейчас это предварительный выбор: оплата и ограничения не подключены.").font(.subheadline).foregroundStyle(.secondary)
                ForEach(BusinessPlan.all) { plan in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(plan.id).font(.title2.bold())
                            Spacer()
                            if selection == plan.id { Label("Выбран", systemImage: "checkmark.circle.fill").font(.caption.bold()).foregroundStyle(Theme.success) }
                        }
                        Text(plan.price).font(.title3.weight(.semibold)).foregroundStyle(Theme.gold)
                        ForEach(plan.features, id: \.self) { feature in
                            Label(feature, systemImage: "checkmark").font(.subheadline).foregroundStyle(.secondary)
                        }
                        if plan.id == "Пробный", trialStart > 0 {
                            Text("Осталось \(remaining) дн.").font(.caption).foregroundStyle(Theme.gold)
                        }
                        Button {
                            selection = plan.id
                            if plan.id == "Пробный", trialStart == 0 { trialStart = Date().timeIntervalSince1970 }
                            Haptics.success()
                        } label: {
                            Text(selection == plan.id ? "Выбранный план" : "Выбрать \(plan.id)")
                                .font(.subheadline.bold()).frame(maxWidth: .infinity).padding(12)
                                .foregroundStyle(selection == plan.id ? Theme.gold : .black)
                                .background(selection == plan.id ? Theme.cardRaised : Theme.gold, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain).disabled(selection == plan.id || (plan.id == "Пробный" && remaining == 0))
                    }.card().overlay(RoundedRectangle(cornerRadius: 22).stroke(selection == plan.id ? Theme.gold : Theme.stroke, lineWidth: 1))
                }
                Text("Никаких списаний. Командная работа, серверные лимиты, подписки и поддержка потребуют отдельного подключения.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
    }
}

private enum BusinessAnswers {
    static func answer(_ question: String, report: SalesReport?, previous: SalesReport?) -> String {
        guard let r = report else { return "Загрузите отчёт, чтобы я мог проанализировать показатели." }
        let q = question.lowercased()
        let prefix = r.isDemo ? "По демонстрационным данным. " : "По отчёту за \(r.periodTitle). "
        let tip = r.insights.first.map { " Рекомендация: \($0.title). \($0.detail)" } ?? ""
        if q.contains("прибыл") || q.contains("марж") || q.contains("расход") {
            guard let profit = r.grossProfit else { return prefix + "Недостаточно данных для достоверного расчёта валовой прибыли. Нужна полная себестоимость и корректный учёт возвратов; для чистой прибыли также нужны операционные расходы и налоги." }
            var result = prefix + "Валовая прибыль \(Fmt.rub(profit)), валовая маржа \(Fmt.pct(profit/max(1,r.revenue))). Чистая прибыль неизвестна: нет аренды, зарплат и налогов."
            if let p = previous, let pp = p.grossProfit {
                let delta = profit / Double(max(1,r.dayCount)) - pp / Double(max(1,p.dayCount))
                let revenueChange = r.revenue / Double(max(1,r.dayCount)) - p.revenue / Double(max(1,p.dayCount))
                let costChange = (r.revenue-profit) / Double(max(1,r.dayCount)) - (p.revenue-pp) / Double(max(1,p.dayCount))
                result += " Изменение валовой прибыли в день: \(Fmt.rub(delta)). Изменение выручки в день: \(Fmt.rub(revenueChange)), себестоимости: \(Fmt.rub(costChange)). Это арифметические факторы, не доказанные причины."
            } else { result += " Для проверки падения прибыли нужен сопоставимый предыдущий отчёт с себестоимостью." }
            return result + tip
        }
        if q.contains("час") || q.contains("загруз") || q.contains("пик") {
            if let peak = r.hourly.max(by: { $0.avgRevenue < $1.avgRevenue }) {
                return prefix + "Максимальная средняя выручка в \(peak.hour) часов: \(Fmt.rub(peak.avgRevenue)). Фактическая загрузка зала неизвестна." + tip
            }
            return prefix + "Почасовых данных нет."
        }
        if q.contains("здоров") || q.contains("индекс") {
            let h = HealthSnapshot(r, previous: previous)
            return prefix + "Индекс продаж: \(h.score.map { String($0) } ?? "нет оценки") из 100. \(h.title). " + h.factors.map { "\($0.title): \($0.detail)." }.joined(separator: " ")
        }
        if q.contains("менеджер") || q.contains("продавец") {
            guard let leader = r.managers?.first else { return prefix + "В отчёте нет данных о менеджерах." }
            return prefix + "Лидер по положительным продажам — \(leader.name), \(Fmt.rub(leader.revenue)). Без учёта возвратов."
        }
        if q.contains("регион") || q.contains("город") {
            guard let leader = r.regions?.first else { return prefix + "В отчёте нет данных о регионах." }
            return prefix + "Лидер по положительным продажам — \(leader.name), \(Fmt.rub(leader.revenue)). Без учёта возвратов."
        }
        if q.contains("товар") || q.contains("позици") || q.contains("меню") {
            if let item = r.items.max(by: { $0.revenue < $1.revenue }) { return prefix + "Лидер по выручке — \(item.name), \(Fmt.rub(item.revenue)). Доля \(Fmt.pct(item.share))." + tip }
        }
        if q.contains("чек") || q.contains("выруч") || q.contains("продаж") || q.contains("скид") || q.contains("возврат") || q.contains("паден") || q.contains("совет") || q.contains("рекомендац") {
            let countLabel = r.checksEstimated ? "строк положительных продаж" : "чеков"
            let averageLabel = r.checksEstimated ? "средняя сумма строки" : "средний чек"
            let discounts = (r.isDemo || r.discountDataComplete == true) ? Fmt.rub(r.discountTotal) : "данных недостаточно"
            var result = prefix + "Выручка \(Fmt.rub(r.revenue)), \(averageLabel) \(Fmt.rub(r.avgCheck)), \(countLabel) \(r.checks). Скидки: \(discounts). Возвраты, отражённые в файле: \(Fmt.rub(abs(r.refundTotal)))."
            if let p = previous, p.revenue > 0 {
                let change = (r.revenue / Double(max(1,r.dayCount))) / (p.revenue / Double(max(1,p.dayCount))) - 1
                result += " Изменение выручки в день к предыдущему периоду: \(Fmt.pct(change))."
            } else { result += " Нет сопоставимого предыдущего периода для сравнения." }
            return result + tip
        }
        return "Я локальный аналитик отчётов. Пока понимаю вопросы о прибыли, выручке, среднем чеке, скидках, пиковых часах, товарах и индексе здоровья. Попробуйте один из этих вопросов."
    }
}

private final class BusinessSpeech: NSObject, ObservableObject {
    @Published var text = ""
    @Published var recording = false
    @Published var error = ""
    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ru-RU"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false
    private var generation = UUID()
    private let synthesizer = AVSpeechSynthesizer()

    func start() {
        guard !recording else { return }
        error = ""
        let token = UUID(); generation = token
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self, self.generation == token else { return }
                guard status == .authorized else { self.error = "Разрешите распознавание речи в настройках iPhone."; return }
                AVAudioSession.sharedInstance().requestRecordPermission { allowed in
                    DispatchQueue.main.async {
                        guard self.generation == token else { return }
                        guard allowed else { self.error = "Разрешите доступ к микрофону."; return }
                        self.begin(token)
                    }
                }
            }
        }
    }
    private func begin(_ token: UUID) {
        guard let recognizer, recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            error = "Локальное распознавание русского языка недоступно. Введите вопрос или используйте диктовку клавиатуры."
            return
        }
        synthesizer.stopSpeaking(at: .immediate)
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.requiresOnDeviceRecognition = true; req.shouldReportPartialResults = true
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try audio.setActive(true)
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw NSError(domain: "BusinessSpeech", code: 1) }
            request = req
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in req.append(buffer) }
            tapInstalled = true; engine.prepare(); try engine.start()
            recording = true; text = ""
            task = recognizer.recognitionTask(with: req) { [weak self] result, err in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    if let result { self.text = result.bestTranscription.formattedString }
                    if err != nil || result?.isFinal == true {
                        if err != nil && self.text.isEmpty { self.error = "Не удалось распознать речь. Попробуйте ещё раз." }
                        self.stop()
                    }
                }
            }
        } catch { stop(); self.error = "Микрофон недоступен. Попробуйте ещё раз." }
    }
    func stop() {
        generation = UUID()
        if engine.isRunning { engine.stop() }
        if tapInstalled { engine.inputNode.removeTap(onBus: 0); tapInstalled = false }
        request?.endAudio(); task?.cancel(); request = nil; task = nil; recording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    func speak(_ value: String) {
        stop(); synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        let u = AVSpeechUtterance(string: value); u.voice = AVSpeechSynthesisVoice(language: "ru-RU")
        synthesizer.speak(u)
    }
    func close() { stop(); synthesizer.stopSpeaking(at: .immediate) }
}

struct VoiceAnalystView: View {
    let report: SalesReport?
    let previous: SalesReport?
    var onOpenReport: (() -> Void)?
    var onUpload: (() -> Void)?
    @State private var autoSubmitVoice = false
    @AppStorage(IntelligenceClient.endpointKey) private var serverEndpoint = ""
    @State private var showServerSettings = false
    @State private var serverNotice = ""
    @State private var usedOwnModel = false
    @State private var history: [IntelligenceClient.Turn] = []

    init(report: SalesReport?, previous: SalesReport?, onOpenReport: (() -> Void)? = nil, onUpload: (() -> Void)? = nil) {
        self.report = report
        self.previous = previous
        self.onOpenReport = onOpenReport
        self.onUpload = onUpload
    }
    @StateObject private var speech = BusinessSpeech()
    @State private var answer = ""
    @State private var aloud = true
    @State private var responseTask: Task<Void, Never>?
    @State private var thinking = false
    @State private var usedAI = false
    private var aiAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable && SystemLanguageModel.default.supportsLocale(Locale(identifier: "ru_RU"))
        }
        #endif
        return false
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 12) {
                    Image(systemName: speech.recording ? "waveform.circle.fill" : "waveform.circle")
                        .font(.system(size: 62, weight: .light)).foregroundStyle(Theme.gold)
                        .symbolEffect(.pulse, options: .repeating, isActive: speech.recording)
                    Text(speech.recording ? "Слушаю…" : thinking ? "Анализирую…" : "Чем помочь?").font(.title2.bold())
                    Text(report == nil ? "Сначала загрузите отчёт" : "Локальный анализ ваших данных").font(.caption).foregroundStyle(.secondary)
                    Label(IntelligenceClient.isLite(serverEndpoint) ? "M.S Lite • Supabase" : !serverEndpoint.isEmpty ? "M.S Core • собственный сервер" : aiAvailable ? "Apple Intelligence • на устройстве" : "Локальный аналитический режим", systemImage: !serverEndpoint.isEmpty || aiAvailable ? "sparkles" : "cpu").font(.caption2).foregroundStyle(Theme.gold)
                    Button {
                        if speech.recording { speech.stop() } else {
                            responseTask?.cancel()
                            thinking = false
                            autoSubmitVoice = true
                            speech.start()
                        }
                    } label: { Label(speech.recording ? "Завершить и отправить" : "Спросить голосом", systemImage: speech.recording ? "stop.fill" : "mic.fill") }.buttonStyle(GoldButtonStyle())
                }.card()
                if !speech.error.isEmpty { Text(speech.error).font(.footnote).foregroundStyle(Theme.danger) }
                HStack(spacing: 8) {
                    TextField("Задайте вопрос", text: $speech.text, axis: .vertical)
                        .lineLimit(1...4).padding(.vertical, 8)
                    Button { ask(speech.text) } label: {
                        Image(systemName: "arrow.up.circle.fill").font(.system(size: 30))
                            .foregroundStyle(Theme.gold).frame(width: 44, height: 44)
                    }
                    .disabled(speech.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Отправить вопрос")
                }.padding(.horizontal, 12).background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 22))
                if !answer.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(usedOwnModel ? (IntelligenceClient.isLite(serverEndpoint) ? "M.S Lite • аналитический режим" : "M.S Core") : usedAI ? "Ответ ИИ" : "Анализ отчёта", systemImage: "sparkle").foregroundStyle(Theme.gold).font(.headline)
                        if thinking { ProgressView("Уточняю ответ…").tint(Theme.gold) }
                        Text(answer).font(.subheadline).textSelection(.enabled)
                        Button { speech.speak(answer) } label: { Label("Озвучить ещё раз", systemImage: "speaker.wave.2") }.font(.subheadline)
                    }.card()
                }
                if report != nil, let onOpenReport {
                    Button(action: onOpenReport) {
                        Label("Открыть последний отчёт", systemImage: "doc.text")
                    }.buttonStyle(GhostButtonStyle())
                } else if report == nil, let onUpload {
                    Button(action: onUpload) {
                        Label("Загрузить первый файл", systemImage: "doc.badge.plus")
                    }.buttonStyle(GoldButtonStyle())
                }
                Text("Попробуйте спросить").font(.headline)
                ForEach(["Почему упала прибыль?", "Какой у меня средний чек?", "Когда самый большой поток продаж?", "Какой индекс здоровья бизнеса?"], id: \.self) { question in
                    Button { speech.text = question; ask(question) } label: {
                        HStack { Text(question).font(.subheadline); Spacer(); Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(Theme.gold) }.card(radius: 14)
                    }.buttonStyle(.plain)
                }
                if !serverNotice.isEmpty {
                    Text(serverNotice).font(.footnote).foregroundStyle(Theme.gold)
                }
                Button {
                    showServerSettings = true
                } label: {
                    Label("Настроить собственный ИИ", systemImage: "server.rack")
                        .font(.subheadline)
                }.buttonStyle(GhostButtonStyle())
                Toggle("Озвучивать ответ", isOn: $aloud).tint(Theme.gold).font(.subheadline)
                Text("Без настроенного сервера анализ работает локально. При подключении M.S Core на выбранный сервер отправляются вопрос, ограниченная история и рассчитанные показатели отчёта. Исходные файлы не отправляются. Проверяйте ответы ИИ.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
        .sheet(isPresented: $showServerSettings) {
            IntelligenceSettingsView()
        }
        .onChange(of: serverEndpoint) { _, _ in
            responseTask?.cancel()
            history = []
            thinking = false
            serverNotice = ""
            answer = ""
            usedAI = false
            usedOwnModel = false
            speech.close()
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: speech.recording) { wasRecording, isRecording in
            guard wasRecording, !isRecording, autoSubmitVoice else { return }
            autoSubmitVoice = false
            let question = speech.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !question.isEmpty { ask(question) }
        }
        .onDisappear {
            autoSubmitVoice = false
            responseTask?.cancel()
            speech.close()
        }
    }
    private func ask(_ question: String) {
        autoSubmitVoice = false
        responseTask?.cancel()
        speech.close()
        usedAI = false
        usedOwnModel = false
        serverNotice = ""
        thinking = false
        let fallback = BusinessAnswers.answer(question, report: report, previous: previous)
        answer = fallback
        guard let r = report, !r.isDemo else {
            if aloud { speech.speak(answer) }
            return
        }
        let calendar = Calendar.current
        var months: [Date: Double] = [:]
        for point in r.daily {
            if let date = calendar.dateInterval(of: .month, for: point.date)?.start {
                months[date, default: 0] += point.revenue
            }
        }
        let monthFacts = months.keys.sorted().suffix(24).map { date in
            "\(date.formatted(.dateTime.year().month().locale(Locale(identifier: "ru_RU")))): \(Fmt.rub(months[date] ?? 0))"
        }.joined(separator: "; ")
        let productFacts = r.items.prefix(15).map { "\($0.name): \(Fmt.rub($0.revenue))" }.joined(separator: "; ")
        let facts = [
            "Период: \(r.periodTitle). Демо: \(r.isDemo).",
            BusinessAnswers.answer("выручка", report: r, previous: previous),
            BusinessAnswers.answer("прибыль", report: r, previous: previous),
            BusinessAnswers.answer("индекс здоровья", report: r, previous: previous),
            BusinessAnswers.answer("пиковые часы", report: r, previous: previous),
            BusinessAnswers.answer("товары", report: r, previous: previous),
            BusinessAnswers.answer("менеджеры", report: r, previous: previous),
            BusinessAnswers.answer("регионы", report: r, previous: previous),
            "Количество товаров: " + (r.quantityDataComplete == true ? Fmt.num(r.itemsSold) : "данных недостаточно"),
            "Месячная выручка по доступным датам (до 24 месяцев): " + monthFacts,
            "До 15 ведущих товаров, положительные продажи до возвратов: " + productFacts,
            "Находки: " + r.insights.prefix(5).map { "\($0.title): \($0.detail)" }.joined(separator: "; ")
        ].joined(separator: "\n")
        if !serverEndpoint.isEmpty {
            thinking = true
            let endpoint = serverEndpoint
            let prior = history
            let isLite = IntelligenceClient.isLite(endpoint)
            let liteFacts: [String: String] = [
                "period": r.periodTitle,
                "revenue": BusinessAnswers.answer("выручка", report: r, previous: previous),
                "profit": BusinessAnswers.answer("прибыль", report: r, previous: previous),
                "health": BusinessAnswers.answer("индекс здоровья", report: r, previous: previous),
                "hours": BusinessAnswers.answer("пиковые часы", report: r, previous: previous),
                "managers": BusinessAnswers.answer("менеджеры", report: r, previous: previous),
                "regions": BusinessAnswers.answer("регионы", report: r, previous: previous),
                "months": monthFacts.isEmpty ? "Нет данных по месяцам." : "Выручка по доступным датам: " + monthFacts,
                "products": productFacts.isEmpty ? "Нет данных по товарам." : "Ведущие товары, положительные продажи до возвратов: " + productFacts,
                "quantity": r.quantityDataComplete == true ? "Продано единиц: \(Fmt.num(r.itemsSold))." : "Нет полных данных о количестве.",
                "insights": r.insights.isEmpty ? "Нет рекомендаций по этому отчёту." : r.insights.prefix(4).map { "\($0.title): \($0.detail)" }.joined(separator: "\n")
            ].mapValues { String($0.prefix(700)) }
            let liteJSON = (try? JSONEncoder().encode(liteFacts)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
            responseTask = Task { @MainActor in
                do {
                    let result = try await IntelligenceClient.ask(endpoint: endpoint, question: question, facts: isLite ? liteJSON : facts, history: prior)
                    guard !Task.isCancelled else { return }
                    answer = result.answer
                    usedOwnModel = true
                    history = isLite ? [] : Array((prior + [.init(role: "user", content: question), .init(role: "assistant", content: result.answer)]).suffix(4))
                } catch {
                    guard !Task.isCancelled else { return }
                    answer = fallback
                    serverNotice = "Собственная модель недоступна. Показан локальный расчёт. Проверьте подключение в настройках."
                }
                guard !Task.isCancelled else { return }
                thinking = false
                if aloud { speech.speak(answer) }
            }
            return
        }
        guard aiAvailable else {
            if aloud { speech.speak(answer) }
            return
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            thinking = true
            responseTask = Task { @MainActor in
                do {
                    let session = LanguageModelSession(instructions: "Ты аналитик продаж. Отвечай кратко по-русски, только на основе переданных фактов. Не выдумывай цифры и причины. Не путай валовую и чистую прибыль. При нехватке данных честно сообщи об этом. Демо не выдавай за реальные продажи.")
                    let result = try await session.respond(to: "Факты отчёта:\n\(facts)\nВопрос: \(question)")
                    guard !Task.isCancelled else { return }
                    if !result.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        answer = result.content
                        usedAI = true
                    }
                } catch {
                    guard !Task.isCancelled else { return }
                    answer = fallback
                }
                guard !Task.isCancelled else { return }
                thinking = false
                if aloud { speech.speak(answer) }
            }
        }
        #endif
    }
}


private struct IntelligenceSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(IntelligenceClient.endpointKey) private var endpoint = ""
    @State private var address = ""
    @State private var accessKey = ""
    @AppStorage(IntelligenceClient.autoReviewKey) private var autoReview = false
    @State private var automatic = false
    @State private var consent = false
    @State private var error = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Сервер M.S Intelligence") {
                    Button("Использовать бесплатный M.S Lite") { address = IntelligenceClient.liteEndpoint }
                    Text("Lite отвечает по показателям отчёта, но не является генеративной моделью.").font(.caption).foregroundStyle(.secondary)
                    TextField("HTTPS-адрес сервера", text: $address)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("Ключ доступа сервера", text: $accessKey)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Toggle("Разрешаю передачу вопроса, истории и рассчитанных показателей на этот сервер", isOn: $consent)
                    Toggle("Автоматически дополнять каждый новый отчёт на сервере", isOn: $automatic)
                    Text("При включении рассчитанные показатели новых отчётов будут автоматически отправляться на выбранный сервер. Исходный документ не отправляется.").font(.caption).foregroundStyle(.secondary)
                    Button("Подключить") {
                        guard let url = IntelligenceClient.endpoint(address),
                              accessKey.count >= 32, accessKey.utf8.allSatisfy({ (33...126).contains($0) }),
                              IntelligenceClient.saveToken(accessKey) else {
                            error = "Введите действительный HTTPS-адрес и ключ доступа длиной от 32 символов."
                            return
                        }
                        autoReview = false
                        endpoint = url.absoluteString
                        autoReview = automatic
                        dismiss()
                    }.disabled(!consent)
                    if !error.isEmpty { Text(error).foregroundStyle(.red).font(.footnote) }
                }
                Section {
                    Button("Отключить сервер", role: .destructive) {
                        autoReview = false
                        endpoint = ""
                        IntelligenceClient.clearToken()
                        dismiss()
                    }
                } footer: {
                    Text("Подключайте только свой доверенный HTTPS-сервер. Ключ хранится в Keychain. Исходные документы остаются на iPhone. Без сервера доступна локальная аналитика.")
                }
            }
            .navigationTitle("M.S Intelligence")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Закрыть") { dismiss() } } }
            .onAppear { address = endpoint.isEmpty ? IntelligenceClient.liteEndpoint : endpoint; accessKey = IntelligenceClient.token() ?? ""; automatic = autoReview }
        }
        .preferredColorScheme(.dark)
    }
}
