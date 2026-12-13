import SwiftUI

struct ReportView: View {
    let report: SalesReport
    var showsClose: Bool = false
    @Environment(\.dismiss) private var dismiss
    @Environment(ReportStore.self) private var store
    @State private var pdfURL: URL?
    @State private var refreshed: SalesReport?
    @State private var refreshing = false
    @State private var analyzingAI = false
    @State private var showAIConsent = false
    @State private var showAIChat = false
    @State private var autoAI = false
    @State private var aiTask: Task<Void, Never>?
    private var displayed: SalesReport { refreshed ?? report }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if refreshing {
                    HStack {
                        ProgressView().tint(Theme.gold)
                        Text("Обновляем подробный анализ Intelligence").font(.subheadline)
                    }.card(radius: 18)
                }
                if !displayed.isDemo, StudioAccess.shared.extended {
                    VStack(alignment: .leading, spacing: 12) {
                        if analyzingAI {
                            HStack {
                                ProgressView().tint(Theme.gold)
                                Text("MS AI анализирует отчёт…").font(.subheadline)
                            }
                        } else {
                            Button {
                                if autoAI { generateReview() } else { showAIConsent = true }
                            } label: {
                                Label(displayed.intelligenceReview?.serverModel == "MS AI 1.0" ? "Обновить вывод MS AI" : "Проанализировать с MS AI", systemImage: "sparkles")
                            }.buttonStyle(GoldButtonStyle()).disabled(refreshing)
                            if displayed.intelligenceReview?.aiReviewStatus == "quota" {
                                Text("Достигнут дневной лимит ИИ. Расчёты отчёта доступны.").font(.caption).foregroundStyle(.secondary)
                            } else if displayed.intelligenceReview?.aiReviewStatus == "unavailable" {
                                Text("ИИ-разбор временно недоступен. Расчёты отчёта сохранены.").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Button { showAIChat = true } label: {
                            Label("Спросить об этом отчёте", systemImage: "waveform")
                        }.buttonStyle(GhostButtonStyle())
                        if autoAI {
                            Button("Отключить автоматический ИИ-разбор новых файлов") {
                                aiTask?.cancel()
                                analyzingAI = false
                                MSAIClient.setReportAnalysisAllowed(false, owner: store.accountID)
                                autoAI = false
                            }.font(.caption).foregroundStyle(.secondary)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).card(radius: 18)
                }
                ReportContent(report: displayed, palette: .app)

            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .background(AmbientBackground())
        .navigationTitle(report.isDemo ? "Пример отчёта" : "Отчёт")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if showsClose {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        Haptics.soft()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Theme.cardRaised, in: Circle())
                    }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                if let pdfURL {
                    ShareLink(item: pdfURL) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.black)
                            .frame(width: 32, height: 32)
                            .background(Theme.goldGradient, in: Circle())
                    }
                    .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
                    .transition(.scale.combined(with: .opacity))
                } else {
                    ProgressView().controlSize(.small)
                }
            }
        }
        .alert("Разрешить ИИ-анализ отчётов?", isPresented: $showAIConsent) {
            Button("Разрешить") {
                MSAIClient.setReportAnalysisAllowed(true, owner: store.accountID)
                autoAI = MSAIClient.reportAnalysisAllowed(owner: store.accountID)
                if autoAI { generateReview() }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("MS AI будет анализировать этот и новые отчёты автоматически. В Cloudflare передаются рассчитанные показатели, названия товаров и групп, а не исходные файлы. Не загружайте конфиденциальные названия в облачный анализ. Разрешение можно отключить в отчёте.")
        }
        .sheet(isPresented: $showAIChat) {
            NavigationStack {
                VoiceAnalystView(report: displayed, previous: comparablePrevious)
                    .navigationTitle("MS AI")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { showAIChat = false } } }
            }.preferredColorScheme(.dark)
        }
        .onDisappear { aiTask?.cancel() }
        .task {
            autoAI = MSAIClient.reportAnalysisAllowed(owner: store.accountID)
            if !displayed.isDemo, StudioAccess.shared.canImport, IntelligenceClient.allowed,
               displayed.intelligenceReview?.presentation?.version != 3 {
                refreshing = true
                let updated = await IntelligenceClient.enrichOnImport(displayed)
                refreshing = false
                if !Task.isCancelled, updated.intelligenceReview?.presentation?.version == 3 {
                    refreshed = updated
                    store.replace(updated)
                }
            }
            if pdfURL == nil, !Task.isCancelled {
                let url = PDFExporter.export(displayed)
                withAnimation(Theme.snappy) { pdfURL = url }
            }
        }
    }
    private var comparablePrevious: SalesReport? {
        store.reports.filter { !$0.isDemo && $0.id != displayed.id && $0.periodEnd < displayed.periodStart && Set($0.stores.map(\.name)) == Set(displayed.stores.map(\.name)) }.max { $0.periodEnd < $1.periodEnd }
    }

    private func generateReview() {
        guard !analyzingAI, !refreshing, autoAI else { return }
        let source = displayed
        analyzingAI = true
        aiTask = Task { @MainActor in
            let updated = await MSAIClient.enrichReport(source, owner: store.accountID, force: true)
            guard !Task.isCancelled else { return }
            analyzingAI = false
            refreshed = updated
            store.replace(updated)
            pdfURL = PDFExporter.export(updated)
        }
    }
}

/// Предложение полного разбора — ведёт в Telegram-бот.
private struct FullReviewCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "person.crop.circle.badge.checkmark")
                    .font(.title2)
                    .foregroundStyle(Theme.goldGradient)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Полный разбор").font(.system(.headline, design: .rounded))
                    Text("по точкам и сменам").font(.caption).foregroundStyle(.secondary)
                }
            }
            Text("Разберём продажи вместе и составим план на неделю: что поменять, чтобы вернуть эти деньги.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                Haptics.tap()
                if let url = URL(string: "https://t.me/ms_sales_report_bot") { UIApplication.shared.open(url) }
            } label: {
                Label("Хочу полный разбор", systemImage: "paperplane.fill")
            }
            .buttonStyle(GoldButtonStyle())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [Theme.card, Theme.gold.opacity(0.14)], startPoint: .top, endPoint: .bottom))
        }
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.gold.opacity(0.3)))
    }
}

@MainActor
enum PDFExporter {
    /// Рисует отчёт в одностраничный PDF (светлая тема, удобно печатать и пересылать).
    static func export(_ report: SalesReport) -> URL? {
        let width: CGFloat = 595
        let content = ReportContent(report: report, palette: .print)
            .padding(28)
            .frame(width: width)
            .background(Color.white)
            .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)

        let safeName = report.periodTitle
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Отчёт M.S \(safeName).pdf")
        try? FileManager.default.removeItem(at: url)

        var ok = false
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let ctx = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            ctx.beginPDFPage(nil)
            draw(ctx)
            ctx.endPDFPage()
            ctx.closePDF()
            ok = true
        }
        return ok ? url : nil
    }
}
