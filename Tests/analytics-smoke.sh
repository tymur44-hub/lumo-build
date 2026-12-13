#!/bin/bash
set -euo pipefail
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Synthetic workbook only; no customer data.
python3 - "$tmp/sample.xlsx" <<'PY'
import sys,zipfile
ns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
def sheet(rows):
    out=[]
    for i, row in enumerate(rows,1):
        cells=[]
        for j,v in enumerate(row):
            ref=chr(65+j)+str(i)
            if isinstance(v,(int,float)):
                cells.append(f'<c r="{ref}"><v>{v}</v></c>')
            elif v is not None:
                cells.append(f'<c r="{ref}" t="inlineStr"><is><t>{v}</t></is></c>')
        out.append(f'<row r="{i}">'+''.join(cells)+'</row>')
    return f'<worksheet xmlns="{ns}"><sheetData>'+''.join(out)+'</sheetData></worksheet>'
with zipfile.ZipFile(sys.argv[1],"w",zipfile.ZIP_DEFLATED) as z:
    z.writestr("xl/worksheets/sheet1.xml",sheet([["Месяц","Выручка"]]+[["Январь",900] for _ in range(60)]))
    z.writestr("xl/worksheets/sheet2.xml",sheet([
        ["Дата","Менеджер","Регион","Товар","Кол-во","Цена","Сумма"],
        [46024,"A","X","Товар A",2,100,200],
        [46024,"A","X","Товар B",3,100,300],
        [46055,"B","Y","Товар A",4,100,400],
    ]))
PY
cat > "$tmp/main.swift" <<'SWIFT'
import Foundation
enum Fmt {
    static func rub(_ n: Double) -> String { String(n) }
    static func pct(_ n: Double) -> String { String(n*100) }
    static func period(_ a: Date,_ b: Date) -> String { "\(a) – \(b)" }
}
let url = URL(fileURLWithPath: CommandLine.arguments[1])
let table = try FileLoader.load(url: url)
guard let mapping = ColumnDetector.automaticMapping(for: table) else { fatalError("Valid table must auto-import") }
let r = try ReportBuilder.makeReport(table: table, mapping: mapping, fileName: "synthetic.xlsx")
precondition(r.sourceRows == 3 && r.parsedRows == 3)
precondition(r.revenue == 900 && r.itemsSold == 9)
precondition(r.checks == 3 && r.checksEstimated && r.avgCheck == 300)
precondition(r.grossProfit == nil && r.discountDataComplete == false)
precondition(r.managers?.first?.name == "A" && r.managers?.first?.revenue == 500)
precondition(r.regions?.first?.name == "X" && r.regions?.first?.revenue == 500)
precondition(r.items.first?.revenue == 600)
let decoded = try JSONDecoder().decode(SalesReport.self, from: JSONEncoder().encode(r))
precondition(decoded.managers?.count == 2)
precondition(decoded.intelligenceReview?.findings.contains(where: { $0.title == "Качество исходных данных" }) == true)
precondition(decoded.intelligenceReview?.findings.contains(where: { $0.title == "Зависимость от ассортимента" }) == true)
precondition(decoded.intelligenceReview?.limitations.contains(where: { $0.contains("Валовая прибыль не рассчитана") }) == true)
precondition(decoded.intelligenceReview?.serverConclusion == nil)
precondition(decoded.intelligenceReview?.findings.contains(where: { $0.title == "Динамика последних двух недель" }) == false)
let incomplete = RawTable(headers: ["Дата","Сумма","Себестоимость"], rows: [["46024","100","50"],["46025","200",""]])
let r2 = try ReportBuilder.makeReport(table: incomplete, mapping: ColumnDetector.detect(headers: incomplete.headers), fileName: "incomplete.csv")
precondition(r2.revenue == 300 && r2.grossProfit == nil)
let ambiguous = RawTable(headers: ["Дата","Сумма","Итог"], rows: [["46024","100","90"]])
precondition(ColumnDetector.automaticMapping(for: ambiguous) == nil)
let malformed = RawTable(headers: ["Дата","Сумма"], rows: [["46024","100"],["ошибка","200"]])
precondition(ColumnDetector.automaticMapping(for: malformed) == nil)
let reordered = RawTable(headers: ["Регион","Товар","Total","Date"], rows: [["X","A","120","2026-01-02"]])
precondition(ColumnDetector.automaticMapping(for: reordered) != nil)
let noQty = try ReportBuilder.makeReport(table: reordered, mapping: ColumnDetector.detect(headers: reordered.headers), fileName: "no-qty.csv")
precondition(noQty.quantityDataComplete == false)
let validCard = IntelligenceCard(kind: "finding", title: "Товар", detail: "Проверка", value: "30%", fraction: 0.3)
let valid = IntelligencePresentation(version: 2, mode: "rules", cards: [validCard])
precondition(valid.isValid)
precondition(!IntelligencePresentation(version: 2, mode: "rules", cards: [validCard, validCard]).isValid)
precondition(!IntelligencePresentation(version: 2, mode: "rules", cards: [IntelligenceCard(kind: "risk", title: "Риск", detail: "Тест", value: nil, fraction: 1.5)]).isValid)
var decorated = r
decorated.intelligenceReview?.presentation = valid
let roundTrip = try JSONDecoder().decode(SalesReport.self, from: JSONEncoder().encode(decorated))
precondition(roundTrip.intelligenceReview?.presentation?.isValid == true)
let costTable = RawTable(headers: ["Дата","Менеджер","Сумма","Себестоимость"], rows: [["46024","A","100","40"],["46024","A","200","80"],["46025","B","300","100"]])
let costReport = try ReportBuilder.makeReport(table: costTable, mapping: ColumnDetector.detect(headers: costTable.headers), fileName: "cost.csv")
precondition(costReport.grossProfit == 380)
precondition(costReport.managers?.first(where: { $0.name == "A" })?.grossProfit == 180)
precondition(costReport.managers?.first(where: { $0.name == "B" })?.grossProfit == 200)
precondition(r.managers?.allSatisfy { $0.grossProfit == nil } == true)
let detailCard = IntelligenceCard(kind: "finding", title: "Менеджеры", detail: "Продажи", value: nil, fraction: nil, section: "managers", explanation: "Сравнение", nextStep: "Проверка")
precondition(IntelligencePresentation(version: 3, mode: "rules", cards: [detailCard]).isValid)
// Voice answers must identify the requested metric, not just repeat cards.
var voice = r
voice.items = [
    ItemStat(name: "Капучино", quantity: 3, revenue: 600, share: 0.6, abc: "A", margin: nil),
    ItemStat(name: "Эспрессо", quantity: 8, revenue: 400, share: 0.4, abc: "B", margin: nil)
]
voice.quantityDataComplete = true
let countAnswer = BusinessAnswers.answer("Какой самый продаваемый продукт?", report: voice, previous: nil)
precondition(countAnswer.contains("Эспрессо") && countAnswer.contains("8 единиц") && !countAnswer.contains("Капучино"))
let moneyAnswer = BusinessAnswers.answer("Какой товар приносит больше всего выручки?", report: voice, previous: nil)
precondition(moneyAnswer.contains("Капучино") && !moneyAnswer.contains("Эспрессо"))
let namedAnswer = BusinessAnswers.answer("Какая выручка у товара Эспрессо?", report: voice, previous: nil)
precondition(namedAnswer.contains("Эспрессо") && namedAnswer.contains("400"))
voice.quantityDataComplete = false
let limited = BusinessAnswers.answer("Какой самый продаваемый продукт?", report: voice, previous: nil)
precondition(limited.contains("нет полного количества") && limited.contains("Капучино"))
precondition(BusinessAnswers.answer("Какой у меня средний чек?", report: r, previous: nil).contains("300"))
precondition(BusinessAnswers.answer("Какая чистая прибыль?", report: r, previous: nil).contains("определить нельзя"))
precondition(BusinessAnswers.answer("Какой самый продаваемый продукт?", report: nil, previous: nil).contains("Загрузите отчёт"))
var reviewed = r
reviewed.intelligenceReview?.serverModel = "MS AI 1.0"
reviewed.intelligenceReview?.serverConclusion = "Синтетический вывод"
reviewed.intelligenceReview?.aiReviewStatus = "ready"
let restoredReview = try JSONDecoder().decode(SalesReport.self, from: JSONEncoder().encode(reviewed))
precondition(restoredReview.intelligenceReview?.serverConclusion == "Синтетический вывод")
precondition(restoredReview.revenue == r.revenue)
precondition(restoredReview.itemsSold == r.itemsSold)
precondition(decoded.intelligenceReview?.aiReviewStatus == nil)
print("Analytics smoke tests passed")
SWIFT
# Extract the exact production answer engine and its pure Foundation health model.
{
    echo 'import Foundation'
    sed -n '/^struct HealthFactor: Identifiable {$/,/^struct HealthRing: View {$/p' MSReport/Views/TipsView.swift | sed '$d'
    sed -n '/^enum BusinessAnswers {$/,/^@MainActor$/p' MSReport/Views/TipsView.swift | sed '$d'
} > "$tmp/VoiceAnswers.swift"
swiftc "$tmp/VoiceAnswers.swift" MSReport/Model/Models.swift MSReport/Analysis/ReportBuilder.swift MSReport/Analysis/IntelligenceReview.swift \
    MSReport/Import/ValueParser.swift MSReport/Import/SpreadsheetReaders.swift \
    MSReport/Import/ZipArchive.swift MSReport/Import/FileLoader.swift "$tmp/main.swift" -o "$tmp/analytics"
"$tmp/analytics" "$tmp/sample.xlsx"
