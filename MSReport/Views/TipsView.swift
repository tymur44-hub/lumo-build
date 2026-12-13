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
        case .model: return "Создайте собственное помещение в 3D"
        case .voice: return "Задайте вопрос о своих продажах"
        case .plans: return "Выберите подходящий план"
        case .tips: return "Практические рекомендации"
        }
    }
}

struct TipsView: View {
    @Environment(ReportStore.self) private var store
    @State private var selected: BusinessTool?
    private let access = StudioAccess.shared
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
                    Text("M.S • BUSINESS HUB").font(.caption2.weight(.bold)).tracking(2).foregroundStyle(Theme.gold)
                    Text("Ваш бизнес").font(.system(size: 34, weight: .bold, design: .rounded)).studioEntrance(0, style: .focus)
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
                    BusinessHubPanels(report: report)
                    Text("Студия и инструменты").font(.title3.bold())
                    ForEach(Array([BusinessTool.simulator, .model, .voice, .plans, .tips].enumerated()), id: \.element.id) { index, tool in
                        Button { Haptics.soft(); selected = ((tool == .simulator || tool == .voice) && !access.extended) ? .plans : tool } label: {
                            HStack(spacing: 14) {
                                Image(systemName: tool.icon).font(.system(size: 24, weight: .semibold))
                                    .foregroundStyle(Theme.gold).frame(width: 54, height: 54)
                                    .background(Theme.gold.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(tool.rawValue).font(.headline)
                                    Text(((tool == .simulator || tool == .voice) && !access.extended) ? "Доступно с Business" : tool.detail).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: ((tool == .simulator || tool == .voice) && !access.extended) ? "lock.fill" : "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Theme.gold)
                            }.card(radius: 20)
                        }.buttonStyle(PressableStyle(scale: 0.98))
                        .studioEntrance(index + 1, style: .slide)
                    }
                }.padding(18)
            }.scrollIndicators(.hidden).toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $selected) { tool in
            BusinessSheet(title: tool.rawValue) {
                switch tool {
                case .health: if let r = report { BusinessHealthView(report: r, previous: previous) }
                case .simulator: if access.extended { CafeSimulator(report: report) } else { StudioPlansView() }
                case .model: StudioProjectsView(report: report)
                case .voice: if access.extended { VoiceAnalystView(report: report, previous: previous) } else { StudioPlansView() }
                case .plans: StudioPlansView()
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

struct HealthFactor: Identifiable {
    let title: String
    let detail: String
    let score: Double
    let weight: Double
    var id: String { title }
}
struct HealthSnapshot {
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
struct HealthRing: View {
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
struct BusinessHealthView: View {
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

struct CafeSimulator: View {
    let report: SalesReport?
    @State private var guests = 100.0
    @State private var check = 350.0
    @State private var cost = 32.0
    @State private var fixed = 350000.0
    @State private var days = 30.0
    @StateObject private var scenarioSpeech = BusinessSpeech()
    @State private var scenarioAnswer = ""
    @State private var scenarioStatus = ""
    @State private var scenarioLoading = false
    @State private var scenarioConsent = false
    @State private var scenarioTask: Task<Void,Never>?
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
                VStack(alignment: .leading, spacing: 12) {
                    Label("MS AI · сценарий голосом", systemImage: "waveform").font(.headline).foregroundStyle(Theme.gold)
                    Text("Например: средний чек 500, гостей 120. Проверьте числа перед применением.").font(.caption).foregroundStyle(.secondary)
                    Button {
                        if scenarioSpeech.recording { scenarioSpeech.stop() } else { scenarioSpeech.start() }
                    } label: { Label(scenarioSpeech.recording ? "Завершить" : "Сказать голосом", systemImage: scenarioSpeech.recording ? "stop.fill" : "mic.fill") }.buttonStyle(GhostButtonStyle()).disabled(scenarioLoading)
                    TextField("Вопрос или параметры", text: $scenarioSpeech.text, axis: .vertical).textFieldStyle(.roundedBorder)
                    if !scenarioSpeech.error.isEmpty { Text(scenarioSpeech.error).font(.caption).foregroundStyle(Theme.danger) }
                    Button("Применить названные параметры") { applySpokenScenario() }.buttonStyle(GhostButtonStyle()).disabled(scenarioSpeech.recording || scenarioLoading)
                    Button { scenarioConsent = true } label: {
                        Label(scenarioLoading ? "Анализирую…" : "Объяснить сценарий с MS AI", systemImage: "sparkles")
                    }.buttonStyle(GoldButtonStyle()).disabled(scenarioLoading || scenarioSpeech.recording)
                    if !scenarioStatus.isEmpty { Text(scenarioStatus).font(.caption).foregroundStyle(Theme.gold) }
                    if !scenarioAnswer.isEmpty { Text(scenarioAnswer).font(.subheadline); Button("Озвучить") { StudioNarrator.shared.speak(scenarioAnswer) }.buttonStyle(GhostButtonStyle()) }
                }.card()
            }.padding(18)
        }.animation(.easeOut(duration: 0.18), value: profit)
        .alert("Запустить MS AI?", isPresented: $scenarioConsent) {
            Button("Разрешить") { explainScenario() }
            Button("Отмена", role: .cancel) {}
        } message: { Text("В Cloudflare передаются только вопрос и рассчитанные параметры симуляции. Это не фактические показатели вашего бизнеса.") }
        .onDisappear { scenarioTask?.cancel(); scenarioSpeech.close() }
        .onChange(of: profit) { _,_ in scenarioTask?.cancel(); scenarioLoading = false; scenarioAnswer = "" }
    }
    private func applySpokenScenario() {
        let q = scenarioSpeech.text.lowercased().replacingOccurrences(of: ",", with: ".")
        func value(_ pattern: String) -> Double? {
            guard let re = try? NSRegularExpression(pattern: pattern),
                  let match = re.firstMatch(in: q, range: NSRange(q.startIndex..., in: q)),
                  let range = Range(match.range(at: 1), in: q) else { return nil }
            return Double(q[range])
        }
        let newCheck = value("(?:средний чек|чек|цена)\\s*(?:до|=|будет)?\\s*(\\d+(?:\\.\\d+)?)")
        let newGuests = value("(?:гостей|посетителей|чеков в день)\\s*(?:до|=|будет)?\\s*(\\d+(?:\\.\\d+)?)")
        var changes = [String]()
        if let n = newCheck, (50...1500).contains(n) { check = n; changes.append("чек " + Fmt.rub(n)) }
        if let n = newGuests, (0...400).contains(n) { guests = n; changes.append("чеков/день " + Fmt.num(n)) }
        scenarioStatus = changes.isEmpty ? "Не распознаны допустимые абсолютные значения. Укажите «чек 500, гостей 120» или настройте ползунки." : "Применено: " + changes.joined(separator: ", ")
    }
    private func explainScenario() {
        let facts = "УСЛОВНЫЙ СЦЕНАРИЙ, НЕ ФАКТ: дней \(Int(days)), чеков/день \(guests), средний чек \(Fmt.rub(check)), переменные расходы \(cost)%, постоянные \(Fmt.rub(fixed)), выручка \(Fmt.rub(revenue)), расчётная прибыль до налогов \(Fmt.rub(profit))."
        let q = scenarioSpeech.text.trimmingCharacters(in: .whitespacesAndNewlines)
        scenarioLoading = true; scenarioStatus = ""; scenarioAnswer = ""
        scenarioTask = Task { @MainActor in
            do {
                let text = try await MSAIClient.answer(q.isEmpty ? "Объясни результат сценария и риски" : q + ". Объясни текущий сценарий; не изменяй цифры без расчёта.", report: nil, previous: nil, history: [], scenarioFacts: facts, explicitConsent: true)
                guard !Task.isCancelled else { return }
                scenarioAnswer = text
            } catch {
                guard !Task.isCancelled else { return }
                scenarioStatus = "MS AI недоступен или достигнут лимит. Расчёты симулятора работают."
            }
            scenarioLoading = false
        }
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

enum BusinessAnswers {
    // Voice answers are computed from the actual report, not from card titles.
    static func answer(_ question: String, report: SalesReport?, previous: SalesReport?) -> String {
        guard let r = report else { return "Пока нет данных для ответа. Загрузите отчёт о продажах, и я смогу его проанализировать." }
        let q = question.lowercased().replacingOccurrences(of: "ё", with: "е")
        func has(_ terms: [String]) -> Bool { terms.contains { q.contains($0) } }
        let period = r.isDemo ? " По демонстрационным данным." : " За период \(r.periodTitle)."
        func units(_ n: Double) -> String {
            n.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "ru_RU")))
        }
        let low = has(["наименее", "хуже", "меньше всего", "миним", "самый низк", "слаб"])
        let product = has(["товар", "продукт", "позиц", "ассортимент", "меню", "блюд"])
        let explicitMoney = has(["выруч", "оборот", "деньг", "рубл", "сумм"])
        let byCount = has(["количеств", "штук", "единиц", "продаваем", "популяр", "спрос", "продается", "продаются", "купили", "покупа", "сколько продано", "сколько продали"])
        let explicitRank = has(["сам", "лидер", "топ", "лучше", "хуже", "больше всего", "меньше всего", "максим", "миним"])
        let leader = explicitRank || has(["какой", "какая", "какие", "кто"])
        if has(["чистая прибыл", "чистую прибыл", "чистой прибыл", "чистой прибыли"]) {
            return "Чистую прибыль по этому отчёту определить нельзя: нужны операционные расходы, зарплаты, аренда и налоги." + period
        }
        if product && has(["прибыл", "марж", "себестоим"]) {
            guard r.grossProfit != nil, !r.items.isEmpty, r.items.allSatisfy({ $0.margin != nil }) else {
                return "Не могу достоверно сравнить прибыльность товаров: необходима полная себестоимость по каждой позиции."
            }
            let marginQuestion = has(["марж", "рентабель"])
            func metric(_ item: ItemStat) -> Double { (item.margin ?? 0) * (marginQuestion ? 1 : item.revenue) }
            guard let item = (low ? r.items.min(by: { metric($0) < metric($1) }) : r.items.max(by: { metric($0) < metric($1) })) else { return "Нет данных о прибыли товаров." }
            let value = marginQuestion ? Fmt.pct(metric(item)) : Fmt.rub(metric(item))
            return "По \(marginQuestion ? "валовой марже" : "валовой прибыли от положительных продаж") \(low ? "наименьший результат" : "лидирует") «\(item.name)» — \(value). Чистая прибыль по товарам неизвестна, возвраты отдельно не вычтены." + period
        }
        if product && !has(["прибыл", "марж", "себестоим"]) {
            let named = r.items.filter { $0.name.count >= 2 && $0.name != "Без названия" && q.contains($0.name.lowercased().replacingOccurrences(of: "ё", with: "е")) }.sorted { $0.name.count > $1.name.count }
            if let item = named.first, !explicitRank {
                if byCount && !explicitMoney {
                    guard r.isDemo || r.quantityDataComplete == true else { return "По товару «\(item.name)» нет полного количества проданных единиц. По положительным продажам его выручка составляет \(Fmt.rub(item.revenue))." + period }
                    return "Товар «\(item.name)» продан в количестве \(units(item.quantity)) единиц. Возвраты не вычтены." + period
                }
                return "Товар «\(item.name)» принёс \(Fmt.rub(item.revenue)) положительных продаж до вычета возвратов." + period
            }
            if leader || byCount || explicitMoney {
                guard !r.items.isEmpty else { return "Не могу назвать товар-лидер: в отчёте нет названий товаров." }
                let countKnown = r.isDemo || r.quantityDataComplete == true
                let wantsCount = !explicitMoney
                let useCount = wantsCount && countKnown
                let ranked = r.items.sorted {
                    let a = useCount ? $0.quantity : $0.revenue
                    let b = useCount ? $1.quantity : $1.revenue
                    return a == b ? $0.name < $1.name : (low ? a < b : a > b)
                }
                guard let first = ranked.first else { return "В отчёте нет продаж по товарам." }
                if first.name == "Без названия" { return "Не могу достоверно назвать товар: у позиции с нужным показателем отсутствует наименование в файле." + period }
                let metric = useCount ? units(first.quantity) + " единиц" : Fmt.rub(first.revenue)
                let criterion = useCount ? "по количеству проданных единиц" : "по сумме положительных продаж"
                let ties = ranked.filter { (useCount ? $0.quantity : $0.revenue) == (useCount ? first.quantity : first.revenue) }
                let subject = ties.count > 1 ? "Одинаковый показатель имеют: " + ties.prefix(3).map(\.name).joined(separator: ", ") + (ties.count > 3 ? " и другие" : "") : "«\(first.name)»"
                let intro = wantsCount && !countKnown ? "В файле нет полного количества продаж, поэтому могу определить товар только по выручке. " : ""
                let rank = low ? "Наименьший результат" : "Лидер"
                return intro + "\(rank) \(criterion) — \(subject): \(metric). Возвраты не вычтены." + period
            }
        }
        if has(["средний чек", "среднего чека", "среднему чеку"]) {
            return (r.checksEstimated ? "Средняя сумма строки продажи составляет \(Fmt.rub(r.avgCheck)). Номера чеков отсутствуют, поэтому настоящий средний чек неизвестен." : "Средний чек составляет \(Fmt.rub(r.avgCheck)). Он рассчитан по положительным продажам.") + period
        }
        if has(["сколько чек", "количество чек", "число чек"]) {
            return (r.checksEstimated ? "В отчёте \(r.checks) строк положительных продаж. Точное число чеков неизвестно." : "Зафиксировано \(r.checks) чеков с положительными продажами.") + period
        }
        if has(["сколько единиц", "сколько товаров продано", "сколько продуктов продано", "количество проданных", "сколько штук"]) {
            guard r.isDemo || r.quantityDataComplete == true else { return "Точное количество проданных единиц неизвестно: в отчёте нет полного столбца количества." }
            return "Всего продано \(units(r.itemsSold)) единиц. Это положительные продажи до вычета возвратов." + period
        }
        if has(["скид"]) && !has(["почему", "сравн", "динамик"]) {
            guard r.isDemo || r.discountDataComplete == true else { return "Не могу достоверно назвать сумму скидок: в файле отсутствуют полные данные о них." }
            return "Общая сумма скидок — \(Fmt.rub(r.discountTotal))." + period
        }
        if has(["возврат"]) && !has(["почему", "сравн", "динамик"]) {
            return "В загруженном файле отражено возвратов на \(Fmt.rub(abs(r.refundTotal)))." + period
        }
        let group: ([GroupStat], String)? = has(["категори"]) ? (r.categories, "категорий") : has(["магазин", "филиал", "точк"]) ? (r.stores, "торговых точек") : has(["менеджер", "продавец", "кассир", "сотрудник"]) ? (r.managers ?? [], "сотрудников") : has(["регион", "город"]) ? (r.regions ?? [], "регионов") : nil
        if let (groups, label) = group, leader && !has(["прибыл", "марж", "себестоим"]) {
            guard let g = (low ? groups.min(by: { $0.revenue < $1.revenue }) : groups.max(by: { $0.revenue < $1.revenue })) else { return "В отчёте нет данных по этой группе." }
            return "\(low ? "Наименьшая" : "Наибольшая") сумма положительных продаж среди \(label) у «\(g.name)» — \(Fmt.rub(g.revenue)). Возвраты не вычтены." + period
        }
        if has(["день недели", "дни недели", "по дням недели"]), leader {
            guard let g = (low ? r.weekdays.min(by: { $0.avgRevenue < $1.avgRevenue }) : r.weekdays.max(by: { $0.avgRevenue < $1.avgRevenue })) else { return "Нет данных для сравнения дней недели." }
            return "По средней выручке \(low ? "минимум" : "лидирует") — \(g.name): \(Fmt.rub(g.avgRevenue))." + period
        }
        if has(["час", "пик", "загруз", "время", "поток"]) {
            guard let g = (low ? r.hourly.min(by: { $0.avgRevenue < $1.avgRevenue }) : r.hourly.max(by: { $0.avgRevenue < $1.avgRevenue })) else { return "В отчёте нет почасовых данных. Не могу определить время пиковых продаж." }
            return "\(low ? "Минимальная" : "Максимальная") средняя выручка наблюдается около \(g.hour):00 — \(Fmt.rub(g.avgRevenue)). Это показатель продаж, а не число посетителей." + period
        }
        if leader && has(["день", "дата", "дню", "дни"]) && !has(["прибыл", "марж"]) {
            guard let g = (low ? r.daily.min(by: { $0.revenue < $1.revenue }) : r.daily.max(by: { $0.revenue < $1.revenue })) else { return "Нет данных о выручке по датам." }
            let date = g.date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "ru_RU")))
            return "\(low ? "Самая низкая" : "Самая высокая") выручка зафиксирована \(date) — \(Fmt.rub(g.revenue))."
        }
        if has(["выруч", "оборот", "заработ", "сумма продаж"]) && !has(["почему", "паден", "упал", "рост", "вырос", "динамик", "сравн", "прибыл", "марж", "месяц"]) {
            return "Выручка составляет \(Fmt.rub(r.revenue)) с учётом возвратов из файла." + period
        }
        if has(["главн", "находк", "риски", "совет", "рекомендац", "улучш", "обзор"]) {
            let notes = r.insights.prefix(3).map { $0.title + ". " + $0.detail }
            if !notes.isEmpty { return "По вашему отчёту я бы обратил внимание на следующее. " + notes.joined(separator: " ") + period }
            return "Выручка за отчётный период составляет \(Fmt.rub(r.revenue)). Чтобы назвать конкретные резервы роста, нужны более подробные показатели." + period
        }
        return detailedAnswer(question, report: report, previous: previous)
    }

    private static func detailedAnswer(_ question: String, report: SalesReport?, previous: SalesReport?) -> String {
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
        return "Не могу уверенно ответить на этот вопрос по доступным показателям. Уточните, что именно нужно узнать о продажах, прибыли, товарах или динамике."
    }
}

@MainActor
final class BusinessSpeech: NSObject, ObservableObject {
    @Published var text = ""
    @Published var recording = false
    @Published var error = ""
    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ru-RU"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false
    private var generation = UUID()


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
        StudioNarrator.shared.stop(immediate: true)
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
        stop()
        StudioNarrator.shared.speak(value)
    }
    func close() { stop(); StudioNarrator.shared.stop() }
}

struct VoiceAnalystView: View {
    let report: SalesReport?
    let previous: SalesReport?
    var onOpenReport: (() -> Void)?
    var onUpload: (() -> Void)?
    @AppStorage(IntelligenceClient.privacyKey) private var permission = "unset"
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var autoSubmitVoice = false
    @StateObject private var speech = BusinessSpeech()
    @State private var result: IntelligencePresentation?
    @State private var fallback = ""
    @State private var showDetails = false
    @State private var notice = ""
    @AppStorage(StudioNarrator.enabledKey) private var aloud = true
    @ObservedObject private var narrator = StudioNarrator.shared
    @State private var thinking = false
    @State private var responseTask: Task<Void, Never>?
    @State private var showPrivacy = false
    @AppStorage(MSAIClient.consentKey) private var aiConsent = false
    @State private var showAIPrivacy = false
    @State private var dialogue: [MSAIClient.Turn] = []
    @State private var generatedByAI = false

    init(report: SalesReport?, previous: SalesReport?, onOpenReport: (() -> Void)? = nil, onUpload: (() -> Void)? = nil) {
        self.report = report
        self.previous = previous
        self.onOpenReport = onOpenReport
        self.onUpload = onUpload
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 12) {
                    Image(systemName: speech.recording ? "waveform.circle.fill" : "waveform.circle")
                        .font(.system(size: 62, weight: .light)).foregroundStyle(Theme.gold)
                        .symbolEffect(.pulse, options: .repeating, isActive: !reducedMotion && (speech.recording || thinking))
                    Text(speech.recording ? "Слушаю…" : thinking ? "Анализирую…" : "Чем помочь?").font(.title2.bold()).contentTransition(.opacity).animation(reducedMotion ? nil : .easeInOut(duration: 0.24), value: speech.recording).animation(reducedMotion ? nil : .easeInOut(duration: 0.24), value: thinking)
                    Text(report == nil ? "Сначала загрузите отчёт" : "Ваш персональный аналитик").font(.caption).foregroundStyle(.secondary)
                    Button { aloud.toggle() } label: { Label(aloud ? "Звук включён" : "Звук выключен", systemImage: aloud ? "speaker.wave.2.fill" : "speaker.slash.fill").font(.subheadline).foregroundStyle(Theme.gold) }.buttonStyle(.plain)
                    if narrator.preparing { Text("Подготавливаю озвучку…").font(.caption).foregroundStyle(.secondary) }
                    Button {
                        if speech.recording { speech.stop() } else {
                            responseTask?.cancel()
                            thinking = false
                            autoSubmitVoice = true
                            speech.start()
                        }
                    } label: {
                        Label(speech.recording ? "Завершить и отправить" : "Спросить голосом",
                              systemImage: speech.recording ? "stop.fill" : "mic.fill")
                    }.buttonStyle(GoldButtonStyle())
                }.card().studioEntrance(0, style: .focus)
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
                }.padding(.horizontal, 12).background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 22)).studioEntrance(1, style: .rise)

                if !fallback.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(generatedByAI ? "Ответ MS AI" : "Ответ аналитика на устройстве", systemImage: "sparkles")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.gold)
                        Text(fallback).font(.body).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button { speech.speak(fallback) } label: {
                            Label("Озвучить ещё раз", systemImage: "speaker.wave.2").font(.subheadline)
                        }.buttonStyle(GhostButtonStyle()).disabled(!aloud)
                        if !notice.isEmpty {
                            Text(notice).font(.caption).foregroundStyle(.secondary)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).card(radius: 18)
                }
                if thinking {
                    HStack(spacing: 10) {
                        ProgressView().tint(Theme.gold)
                        Text("MS AI анализирует вопрос…").font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                if let result {
                    DisclosureGroup(isExpanded: $showDetails) {
                        IntelligenceCards(presentation: result, report: report)
                            .padding(.top, 8)
                    } label: {
                        Label("Подробнее: показатели и карточки", systemImage: "chart.bar.xaxis")
                            .font(.subheadline.weight(.semibold))
                    }.tint(Theme.gold).card(radius: 18)
                }
                if report != nil, let onOpenReport {
                    Button(action: onOpenReport) { Label("Открыть последний отчёт", systemImage: "doc.text") }.buttonStyle(GhostButtonStyle())
                } else if report == nil, let onUpload {
                    Button(action: onUpload) { Label("Загрузить первый файл", systemImage: "doc.badge.plus") }.buttonStyle(GoldButtonStyle())
                }
                Text("Попробуйте спросить").font(.headline)
                ForEach(["Главные находки и риски", "Почему упала прибыль?", "Какой у меня средний чек?", "Когда самый большой поток продаж?", "Какой самый продаваемый продукт?"], id: \.self) { question in
                    Button { speech.text = question; ask(question) } label: {
                        HStack { Text(question).font(.subheadline); Spacer(); Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(Theme.gold) }.card(radius: 14)
                    }.buttonStyle(.plain)
                }
                Button {
                    if aiConsent { aiConsent = false } else { showAIPrivacy = true }
                } label: {
                    Label(aiConsent ? "Отключить языковую модель MS AI" : "Включить языковую модель MS AI",
                          systemImage: "brain.head.profile").font(.subheadline)
                }.buttonStyle(GhostButtonStyle())
                if !dialogue.isEmpty {
                    Button("Начать новый диалог") { responseTask?.cancel(); speech.close(); dialogue = []; fallback = ""; result = nil; notice = ""; thinking = false; generatedByAI = false }
                        .buttonStyle(.plain).foregroundStyle(Theme.gold)
                }
                Toggle("Озвучивать ответ", isOn: $aloud).tint(Theme.gold).font(.subheadline)
                    .onChange(of: aloud) { _, value in if !value { narrator.stop() } }
                Button {
                    if permission == "allowed" {
                        permission = "denied"
                    } else {
                        showPrivacy = true
                    }
                } label: {
                    Label(permission == "allowed" ? "Отключить расширенный анализ" : "Включить расширенный анализ",
                          systemImage: "hand.raised").font(.footnote)
                }.buttonStyle(.plain).foregroundStyle(.secondary)
                Text("Исходные файлы остаются на iPhone. Расширенный анализ использует рассчитанные показатели, названия товаров, необходимые сведения о продажах и заданные вопросы с вашего разрешения.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
        .alert("Включить M.S Intelligence?", isPresented: $showPrivacy) {
            Button("Включить") { permission = "allowed" }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Для расширенного анализа будут отправляться рассчитанные показатели, названия товаров, необходимые сведения о продажах и заданные вопросы. Исходные файлы не отправляются.")
        }
        .alert("Подключить языковую модель MS AI?", isPresented: $showAIPrivacy) {
            Button("Разрешить") { aiConsent = true }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Для генерации ответа сервер M.S передаст Cloudflare рассчитанные показатели, названия товаров и групп, вопрос и до четырёх предыдущих реплик. Исходные файлы, пароли и токены не передаются. Не включайте личные или конфиденциальные данные в вопросы. Доступ можно отключить в любой момент.")
        }
        .onChange(of: aiConsent) { _, _ in
            responseTask?.cancel()
            speech.close()
            dialogue = []
            generatedByAI = false
            thinking = false
            fallback = ""
            notice = ""
            result = nil
        }
        .onChange(of: permission) { _, _ in
            responseTask?.cancel()
            thinking = false
            result = nil
            fallback = ""
            notice = ""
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

    private func ask(_ raw: String) {
        let question = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        autoSubmitVoice = false
        responseTask?.cancel()
        speech.close()
        result = nil
        fallback = ""
        notice = ""
        thinking = false
        showDetails = false
        generatedByAI = false
        let local = BusinessAnswers.answer(question, report: report, previous: previous)
        guard let r = report, !r.isDemo, aiConsent else {
            fallback = local
            if aloud { speech.speak(local) }
            return
        }
        let history = dialogue
        thinking = true
        responseTask = Task { @MainActor in
            do {
                let answer = try await MSAIClient.answer(question, report: r, previous: previous, history: history)
                guard !Task.isCancelled, aiConsent else { return }
                fallback = answer
                generatedByAI = true
                dialogue.append(.init(question: question, answer: answer))
                dialogue = Array(dialogue.suffix(4))
            } catch {
                guard !Task.isCancelled, aiConsent else { return }
                fallback = local
                generatedByAI = false
                if let failure = error as? MSAIClient.Failure, failure == .quota {
                    notice = "Лимит MS AI исчерпан. Ответ рассчитан на устройстве."
                } else {
                    notice = "Языковая модель недоступна. Ответ рассчитан на устройстве."
                }
            }
            thinking = false
            if aloud { speech.speak(fallback) }
            guard IntelligenceClient.allowed else { return }
            if let output = try? await IntelligenceClient.analyze(r, question: question, previous: previous), !Task.isCancelled {
                result = output
            }
        }
    }
}
