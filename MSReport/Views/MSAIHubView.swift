import SwiftUI

/// The dedicated AI tab reuses the established gold / glass components.
struct MSAIHubView: View {
    @Environment(ReportStore.self) private var store
    @Environment(ImportFlow.self) private var flow
    @State private var showVoice = false
    @State private var showPrivacy = false
    private var latest: SalesReport? {
        store.reports.filter { !$0.isDemo }.max { $0.periodEnd < $1.periodEnd }
    }
    private var previous: SalesReport? {
        guard let latest else { return nil }
        return MS2Local.previous(latest, in: store.reports)
    }
    private var permitted: Bool {
        MSAIClient.reportAnalysisAllowed(owner: store.accountID)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    MS2Heading(brand: "M.S • AI DIRECTOR",
                               title: "MS AI",
                               subtitle: "Ваши данные — ваши решения")
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 30, weight: .light)).foregroundStyle(Theme.gold)
                        Text("Ваш бизнес. Ваш интеллект.")
                            .font(.title2.bold())
                        Text("Анализ, прогнозы, документы и 3D-модель организации — в одном разделе.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Button { showVoice = true } label: {
                            Label("Спросить MS AI", systemImage: "waveform")
                        }.buttonStyle(GoldButtonStyle())
                    }.card(radius: 24)

                    if let latest {
                        HStack(spacing: 8) {
                            Image(systemName: "doc.text").foregroundStyle(Theme.gold)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Активный отчёт").font(.caption).foregroundStyle(.secondary)
                                Text(latest.periodTitle).font(.subheadline.weight(.semibold))
                            }
                            Spacer()
                        }.card(radius: 18)
                    } else {
                        Text("После импорта Excel или CSV инструменты используют показатели вашего реального отчёта.").font(.caption).foregroundStyle(.secondary)
                    }

                    AIWorkbenchPanel(report: latest)

                    Button {
                        showPrivacy = true
                    } label: {
                        Label("Настройки анализа данных", systemImage: "hand.raised")
                            .font(.caption).foregroundStyle(.secondary)
                    }.buttonStyle(.plain)
                }.padding(18)
            }.scrollIndicators(.hidden)
                .background(Theme.background)
                .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showVoice) {
            NavigationStack {
                VoiceAnalystView(report: latest, previous: previous)
                    .navigationTitle("MS AI")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Готово") { showVoice = false }.foregroundStyle(Theme.gold)
                        }
                    }
            }.preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showPrivacy) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 16) {
                    Label("Анализ MS AI", systemImage: "lock.shield").font(.title2.bold()).foregroundStyle(Theme.gold)
                    Text("Для AI-анализа в защищённый сервис передаются рассчитанные показатели из отчётов, необходимые названия товаров и групп и ваши вопросы. Исходный загруженный файл целиком не передаётся.")
                        .font(.subheadline)
                    Text("Можно отключить AI-анализ в любой момент. Локальные отчёты и расчёты останутся доступны.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Button(permitted ? "Отключить AI-анализ" : "Разрешить AI-анализ") {
                        let enable = !permitted
                        MSAIClient.setReportAnalysisAllowed(enable, owner: store.accountID)
                        UserDefaults.standard.set(enable, forKey: MSAIClient.consentKey)
                        UserDefaults.standard.set(enable ? "allowed" : "denied", forKey: IntelligenceClient.privacyKey)
                        showPrivacy = false
                    }.buttonStyle(GoldButtonStyle())
                    Spacer()
                }.padding(20)
                .navigationTitle("Конфиденциальность")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { showPrivacy = false } } }
            }.presentationDetents([.medium, .large])
        }
    }
}
