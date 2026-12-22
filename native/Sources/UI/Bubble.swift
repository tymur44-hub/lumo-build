import SwiftUI
import Combine
import UIKit

// A single inline attachment cannot collapse at the end of a wrapped line.
// Reuse four transparent images across the feed. Keep their height below the text baseline.
private enum ReceiptSlot {
    private static let images: [UIImage] = (0..<4).map { flags in
        let clockFont = UIFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        let clock = ("00:00" as NSString).size(withAttributes: [.font: clockFont]).width
        let editFont = UIFont.systemFont(ofSize: 11)
        let edit = ("изм." as NSString).size(withAttributes: [.font: editFont]).width
        let checks: CGFloat = flags & 1 == 0 ? 0 : 19
        let prefix: CGFloat = flags & 2 == 0 ? 0 : ceil(edit) + 3
        let width = ceil(clock) + checks + prefix + 7
        let size = CGSize(width: width, height: 12)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            ctx.cgContext.clear(CGRect(origin: .zero, size: size))
        }.withRenderingMode(.alwaysOriginal)
    }

    static func image(outgoing: Bool, edited: Bool) -> UIImage {
        images[(outgoing ? 1 : 0) + (edited ? 2 : 0)]
    }
}

private struct ChatSearchTermKey: EnvironmentKey { static let defaultValue = "" }
extension EnvironmentValues {
    var chatSearchTerm: String {
        get { self[ChatSearchTermKey.self] }
        set { self[ChatSearchTermKey.self] = newValue }
    }
}
private func searchMarked(_ input: AttributedString, _ query: String) -> AttributedString {
    let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !q.isEmpty else { return input }
    var a = input
    let plain = String(a.characters) as NSString
    var remaining = NSRange(location: 0, length: plain.length)
    while remaining.length > 0 {
        let match = plain.range(of: q, options: [.caseInsensitive], range: remaining)
        guard match.location != NSNotFound, match.length > 0 else { break }
        if let r = Range<AttributedString.Index>(match, in: a) {
            a[r].backgroundColor = Color(hex: 0xEACB65)
            a[r].foregroundColor = Color.black
        }
        let end = match.location + match.length
        remaining = NSRange(location: end, length: plain.length - end)
    }
    return a
}

struct IdentifiedURL: Identifiable {
    let id = UUID()
    let url: URL
}

/// Текст со ссылками, @упоминаниями и простым **жирным** / *курсивом* (как на сайте)
func richText(_ s0: String, cmds: Bool = false, spoilerKey: String? = nil) -> AttributedString {
    // __курсив__ (как на сайте) и ||скрытый|| — в разметку, которую понимает Markdown
    var s = s0
    if let re = try? NSRegularExpression(pattern: "(?<!_)__([^_\\n]+)__(?!_)") {
        s = re.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length), withTemplate: "*$1*")
    }
    var spoilers = 0
    if let re = try? NSRegularExpression(pattern: "\\|\\|([^|\\n]+)\\|\\|") {
        let ns = s as NSString; var out = ""; var last = 0
        for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: last, length: m.range.location - last))
            let inner = ns.substring(with: m.range(at: 1)).replacingOccurrences(of: "[", with: "(").replacingOccurrences(of: "]", with: ")")
            out += "[\(inner)](lumo://spoiler/\(spoilers))"; spoilers += 1
            last = m.range.location + m.range.length
        }
        out += ns.substring(from: last); s = out
    }
    var a = (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(s0)
    let plain = String(a.characters)
    let ns = plain as NSString
    if let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
        for m in det.matches(in: plain, range: NSRange(location: 0, length: ns.length)) {
            guard let url = m.url, let r = Range<AttributedString.Index>(m.range, in: a) else { continue }
            a[r].link = url
            a[r].underlineStyle = .single
        }
    }
    if let re = try? NSRegularExpression(pattern: "(?<![\\w@])@([a-zA-Z0-9_]{3,32})") {
        for m in re.matches(in: plain, range: NSRange(location: 0, length: ns.length)) {
            let name = ns.substring(with: m.range(at: 1))
            guard let r = Range<AttributedString.Index>(m.range, in: a), let u = URL(string: "lumo://user/" + name) else { continue }
            a[r].link = u
            a[r].underlineStyle = .single
        }
    }
    if cmds, let re = try? NSRegularExpression(pattern: "(?<![\\w/])/([A-Za-z][A-Za-z0-9_]{0,31})(?![A-Za-z0-9_])") {
        for m in re.matches(in: plain, range: NSRange(location: 0, length: ns.length)) {
            let name = ns.substring(with: m.range(at: 1))
            guard let r = Range<AttributedString.Index>(m.range, in: a), let u = URL(string: "lumo://cmd/" + name) else { continue }
            a[r].link = u
            a[r].underlineStyle = .single
        }
    }
    // дата — подчёркнута, по нажатию показывается полностью; скрытый текст — «шум», открывается по нажатию
    let open = spoilerKey.map { SpoilerState.shared.open.contains($0) } ?? false
    // позиции считаем в символах: после замены одной части индексы AttributedString становятся недействительными
    var spans: [(Int, Int, URL)] = []
    for run in a.runs {
        guard let u = run.link, u.scheme == "date" || (u.scheme == "lumo" && u.host == "spoiler") else { continue }
        let st = a.characters.distance(from: a.startIndex, to: run.range.lowerBound)
        spans.append((st, a.characters.distance(from: run.range.lowerBound, to: run.range.upperBound), u))
    }
    for (st, len, u) in spans.reversed() {
        let lo = a.index(a.startIndex, offsetByCharacters: st), hi = a.index(lo, offsetByCharacters: len)
        let r = lo..<hi
        if u.scheme == "date" {
            a[r].link = URL(string: "lumo://date/" + u.absoluteString.dropFirst(5))
            a[r].underlineStyle = .single
        } else if open {
            a[r].link = nil
            a[r].backgroundColor = Color.gray.opacity(0.22)
        } else {
            var hidden = AttributedString(String(String(a[r].characters).map { $0 == " " || $0 == "\n" ? $0 : "\u{2592}" }))
            hidden.link = URL(string: "lumo://spoiler/" + (spoilerKey ?? "_"))
            a.replaceSubrange(r, with: hidden)
        }
    }
    return a
}

/// Текст сообщения, разбитый на обычные части и цитаты («> » в начале строки)
func quoteSegments(_ s: String) -> [(quote: Bool, text: String)] {
    guard s.hasPrefix("> ") || s.contains("\n> ") else { return [(false, s)] }
    var out: [(Bool, String)] = []
    for line in s.components(separatedBy: "\n") {
        let q = line.hasPrefix("> ")
        let t = q ? String(line.dropFirst(2)) : line
        if let l = out.last, l.0 == q { out[out.count - 1].1 += "\n" + t } else { out.append((q, t)) }
    }
    return out.map { (quote: $0.0, text: $0.1) }
}

func isOnlyEmoji(_ t: String?) -> Bool {
    guard let s = t?.trimmingCharacters(in: .whitespaces), !s.isEmpty, s.count <= 6 else { return false }
    return s.unicodeScalars.allSatisfy { $0.properties.isEmojiPresentation || $0.properties.isEmoji && $0.value > 0x238C || $0.value == 0x200D || $0.value == 0xFE0F || $0 == " " }
}

struct DayLabel: View {
    let date: Date
    @ObservedObject private var vice = ViceState.shared
    var body: some View {
        if vice.on {
            VicePlaque(text: Fmt.day(date)).frame(maxWidth: .infinity).padding(.vertical, 8)
        } else { plain }
    }
    private var plain: some View {
        Text(Fmt.day(date))
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Capsule().fill(Color.black.opacity(0.38)))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }
}

/// A row always fits the measured message width, including many narrow buttons.
private struct BotButtonRowLayout: Layout {
    private func cellWidth(_ width: CGFloat, _ count: Int) -> CGFloat {
        max(0, (width - CGFloat(max(0, count - 1)) * 5) / CGFloat(max(1, count)))
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 250
        let cell = cellWidth(width, subviews.count)
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: cell, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cell = cellWidth(bounds.width, subviews.count)
        for (i, view) in subviews.enumerated() {
            view.place(at: CGPoint(x: bounds.minX + CGFloat(i) * (cell + 5), y: bounds.midY), anchor: .leading,
                       proposal: ProposedViewSize(width: cell, height: bounds.height))
        }
    }
}

/// A private-chat bubble takes the natural width of its content, not the whole available column.
private struct CompactChatBubbleLayout: Layout {
    private func measure(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (CGFloat, [CGSize]) {
        let cap = max(1, min(proposal.width ?? 560, min(UIScreen.main.bounds.width * 0.78, 560)))
        let natural = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let proposed = max(1, min(cap, natural))
        let measured = subviews.map { $0.sizeThatFits(ProposedViewSize(width: proposed,height:nil)) }
        let width = min(cap,max(proposed,measured.map(\.width).max() ?? proposed))
        let sizes = width == proposed ? measured : subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
        return (width, sizes)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (width, sizes) = measure(proposal, subviews)
        return CGSize(width: width, height: sizes.reduce(0) { $0 + $1.height })
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for child in subviews {
            let p = ProposedViewSize(width: bounds.width, height: nil)
            let size = child.sizeThatFits(p)
            child.place(at: CGPoint(x: bounds.minX, y: y), anchor: .topLeading, proposal: p)
            y += size.height
        }
    }
}

/// Timestamp is a real layout item: short text stays compact, long text gets a separate right-aligned line.
private struct ChatTextTimeLayout: Layout {
    private func measure(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (CGFloat, CGSize, CGSize, Bool) {
        let natural = subviews[0].sizeThatFits(.unspecified)
        let meta = subviews[1].sizeThatFits(.unspecified)
        let width = max(1, proposal.width ?? (natural.width + 7 + meta.width))
        let inline = natural.width + 7 + meta.width <= width
        let text = subviews[0].sizeThatFits(ProposedViewSize(width: inline ? natural.width : width, height: nil))
        return (width, text, meta, inline)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let (width, text, meta, inline) = measure(proposal, subviews)
        return CGSize(width: width, height: inline ? max(text.height, meta.height) : text.height + 2 + meta.height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let (_, text, meta, inline) = measure(ProposedViewSize(width: bounds.width, height: nil), subviews)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: inline ? bounds.maxY - text.height : bounds.minY),
                          anchor: .topLeading, proposal: ProposedViewSize(width: text.width, height: text.height))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.maxY), anchor: .bottomTrailing,
                          proposal: ProposedViewSize(width: meta.width, height: meta.height))
    }
}

/// Two-line call details: width is based on the title or the real footer.
private struct CallDetailsLayout: Layout {
    private func measure(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (CGFloat, CGSize, CGSize, CGSize) {
        let title = subviews[0].sizeThatFits(.unspecified)
        let duration = subviews[1].sizeThatFits(.unspecified)
        let meta = subviews[2].sizeThatFits(.unspecified)
        let gap: CGFloat = duration.width > 0 ? 8 : 0
        let natural = max(title.width, duration.width + gap + meta.width)
        let width = max(1, min(natural, proposal.width ?? natural))
        let titleSize = subviews[0].sizeThatFits(ProposedViewSize(width: width, height: nil))
        let durationSize = subviews[1].sizeThatFits(ProposedViewSize(width: max(0, width - gap - meta.width), height: nil))
        return (width, titleSize, durationSize, meta)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 3 else { return .zero }
        let (width, title, duration, meta) = measure(proposal, subviews)
        return CGSize(width: width, height: title.height + 2 + max(duration.height, meta.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let (_, title, duration, meta) = measure(ProposedViewSize(width: bounds.width, height: nil), subviews)
        let footerY = bounds.minY + title.height + 2 + max(duration.height, meta.height) / 2
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: title.width, height: title.height))
        subviews[1].place(at: CGPoint(x: bounds.minX, y: footerY), anchor: .leading,
                          proposal: ProposedViewSize(width: duration.width, height: duration.height))
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: footerY), anchor: .trailing,
                          proposal: ProposedViewSize(width: meta.width, height: meta.height))
    }
}

/// Wrap channel reactions instead of letting their intrinsic width stretch media or overlap metadata.
private struct ChannelReactionLayout: Layout {
    private func arrange(_ subviews: Subviews, width: CGFloat?) -> (CGSize, [CGRect]) {
        let limit = max(1, width ?? .greatestFiniteMagnitude)
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, usedWidth: CGFloat = 0
        var rects: [CGRect] = []
        for view in subviews {
            let ideal = view.sizeThatFits(.unspecified)
            let size = view.sizeThatFits(ProposedViewSize(width: min(ideal.width, limit), height: nil))
            if x > 0 && x + size.width > limit {
                y += rowHeight + 4; x = 0; rowHeight = 0
            }
            rects.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            usedWidth = max(usedWidth, x + size.width)
            rowHeight = max(rowHeight, size.height)
            x += size.width + 4
        }
        return (CGSize(width: min(limit, usedWidth), height: y + rowHeight), rects)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width).0
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(subviews, width: bounds.width).1
        for (i, view) in subviews.enumerated() {
            let rect = frames[i]
            view.place(at: CGPoint(x: bounds.minX + rect.minX, y: bounds.minY + rect.minY), anchor: .topLeading,
                       proposal: ProposedViewSize(width: rect.width, height: rect.height))
        }
    }
}

/// Keep time and views at the lower right, on the same row when there is room.
private struct ChannelPostMetaLayout: Layout {
    private func measure(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (CGFloat, CGSize, CGSize, Bool) {
        let ideal = subviews[0].sizeThatFits(.unspecified)
        let meta = subviews[1].sizeThatFits(.unspecified)
        let width = max(1, proposal.width ?? (ideal.width + 8 + meta.width))
        let inline = ideal.width + 8 + meta.width <= width
        let chips = subviews[0].sizeThatFits(ProposedViewSize(width: inline ? ideal.width : width, height: nil))
        return (width, chips, meta, inline)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let (width, chips, meta, inline) = measure(proposal, subviews)
        return CGSize(width: width, height: inline ? max(chips.height, meta.height) : chips.height + 3 + meta.height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let (_, chips, meta, inline) = measure(ProposedViewSize(width: bounds.width, height: nil), subviews)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: inline ? bounds.maxY - chips.height : bounds.minY),
                          anchor: .topLeading, proposal: ProposedViewSize(width: chips.width, height: chips.height))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.maxY), anchor: .bottomTrailing,
                          proposal: ProposedViewSize(width: meta.width, height: meta.height))
    }
}

/// Measure the message independently. Buttons cannot propose a wider size back to the bubble.
private struct BotMessageLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let limit = max(1, min(proposal.width ?? 320, min(UIScreen.main.bounds.width * 0.78, 560)))
        let bubble = subviews[0].sizeThatFits(ProposedViewSize(width: limit, height: nil))
        let width = min(limit, bubble.width)
        let buttons = subviews[1].sizeThatFits(ProposedViewSize(width: width, height: nil))
        return CGSize(width: width, height: bubble.height + 4 + buttons.height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let p = ProposedViewSize(width: bounds.width, height: nil)
        let bubble = subviews[0].sizeThatFits(p)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading, proposal: p)
        subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + bubble.height + 4), anchor: .topLeading, proposal: p)
    }
}

private final class RowTextCache {
    private struct Key: Hashable {
        let body: String
        let commands: Bool
        let message: Int
        let search: String
        let spoilerOpen: Bool
    }
    private var values: [Key: AttributedString] = [:]
    func text(_ body: String, commands: Bool, message: Int, search: String) -> AttributedString {
        let spoilerKey = String(message)
        let key = Key(body: body, commands: commands, message: message, search: search,
                      spoilerOpen: SpoilerState.shared.open.contains(spoilerKey))
        if let value = values[key] { return value }
        let value = searchMarked(richText(body, cmds: commands, spoilerKey: spoilerKey), search)
        if values.count >= 12 { values.removeAll(keepingCapacity: true) }
        values[key] = value
        return value
    }
}

/// Одна строка ленты: сообщение с учётом группировки (как на сайте: «хвостик» у последнего, аватар в группах)
struct MessageRow: View {
    @Environment(\.chatSearchTerm) private var searchTerm
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var look: Appearance
    @ObservedObject private var ex = ExtraStore.shared
    @ObservedObject private var spoilers = SpoilerState.shared
    let m: Message
    let chat: ChatItem?
    let first: Bool
    let last: Bool
    /// Альбом: все фото/видео одного отправления (если больше одного)
    var album: [Message] = []
    var onReply: (Message) -> Void
    var onEdit: (Message) -> Void
    var onForward: (Message) -> Void
    var onImage: (URL) -> Void
    var onVideo: (URL) -> Void
    var onReport: (Message) -> Void
    var onMenu: (Message) -> Void = { _ in }
    /// Системное меню (как при долгом нажатии на чат): пункты и превью собирает чат
    var ctxItems: ((Message) -> AnyView)? = nil
    var ctxPreview: ((Message) -> AnyView)? = nil
    var swipeEnabled = true
    /// Режим выбора нескольких сообщений
    var selecting = false
    var isSelected = false
    var onToggle: (Message) -> Void = { _ in }
    var onComments: (Message) -> Void = { _ in }
    /// Тап по цитате ответа — перейти к исходному сообщению
    var onJump: (Int) -> Void = { _ in }
    @ObservedObject private var lumens = Lumens.shared
    @State private var lumenSheet = false
    @State private var swipe: CGFloat = 0
    @State private var pressing = false
    @State private var swipeHit = false
    @State private var swipeActive = false
    @State private var noteText: String?
    @State private var rowTextCache = RowTextCache()
    @State private var reactionSnapshot: [Reaction]?
    private var messageReactions: [Reaction] { reactionSnapshot ?? model.reactions[m.id] ?? [] }

    @ObservedObject private var postProtection = ProtStore.shared
    private var sharePost: some View {
        Group {
            if chat?.isChannel == true && m.id > 0 && !m.deleted && !selecting && postProtection.map[m.chatId] == false {
                Button { onForward(m) } label: {
                    Image(systemName:"arrowshape.turn.up.right.fill").font(.system(size:16))
                        .foregroundColor(.white).frame(width:33,height:33).background(.black.opacity(0.32),in:Circle())
                        .frame(width:44,height:44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("Поделиться постом")
            }
        }
    }
    private var mine: Bool { m.senderId == model.myId }
    private var isGroup: Bool { chat?.type == "group" }
    private func showSender(){if let id=m.senderId {Task{await model.openProfile(id)}}}
    private var senderName: String { model.displayName(m.senderId) }
    private var senderColor: Color { Theme.nameColor(m.senderId.flatMap { model.profiles[$0]?.color } ?? 0) }
    static let quick = ["❤️", "👍", "😂", "😮", "😢", "🔥", "👏", "🎉"]

    var body: some View {
        AnyView(rowBody)
            .onAppear {
                reactionSnapshot = model.reactions[m.id] ?? []
                if (model.demo == "chat" || model.demo == "bot"), m.id == 6 {
                    NSLog("LUMODBG chat smoke row rendered: %@", model.demo ?? "")
                }
            }
            .onReceive(model.reactionChanges.filter { $0 == m.id }) { _ in
                reactionSnapshot = model.reactions[m.id] ?? []
            }
            .onChange(of: model.myId) { _ in reactionSnapshot = model.reactions[m.id] ?? [] }
    }

    @ViewBuilder private var rowBody: some View {
        if !m.deleted && ["lumen_transfer", "premium_gift", "gift"].contains(m.kind) {
            VStack(spacing: 5) {
                if m.kind == "gift" { GiftMessageCard(m: m, chat: chat) }
                else { WalletReceiptCard(m: m, chat: chat) }
                reactionsRow
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                guard !selecting, m.id > 0 else { return }
                Task { await model.react(m, "❤️") }
            }
            .onLongPressGesture(minimumDuration: 0.165, maximumDistance: 8) {
                if !selecting && m.id > 0 { onMenu(m) }
            }
            .gesture(swipeGesture)
            .offset(x: swipe)
            .overlay {
                if selecting { Color.clear.contentShape(Rectangle()).onTapGesture { onToggle(m) } }
            }
            .background(isSelected ? Theme.a1.opacity(0.12) : Color.clear)
        } else if m.kind == "capsule" {
            HStack(alignment: .bottom, spacing: 6) {
                if mine { Spacer(minLength: 44) }
                if isGroup && !mine {
                    AvatarView(name: senderName, url: m.senderId.flatMap { model.profiles[$0]?.avatarURL },
                               color: m.senderId.flatMap { model.profiles[$0]?.color } ?? 0, size: 34).onTapGesture{showSender()}
                }
                VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
                    if isGroup && !mine { Text(senderName).font(.system(size: 13, weight: .bold)).foregroundColor(senderColor).onTapGesture{showSender()}.padding(.leading, 6) }
                    CapsuleBubble(m: m, mine: mine, isGroup: chat?.type != "private")
                        .onLongPressGesture(minimumDuration: 0.165) {
                            guard !selecting, m.id > 0 else { return }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            onMenu(m)
                        }
                    reactionsRow
                }
                if !mine { Spacer(minLength: 44) }
            }
            .padding(.top, first ? 6 : 0)
        } else if m.kind == "dice" || m.kind == "game" {
            HStack(alignment: .bottom, spacing: 6) {
                if mine { Spacer(minLength: 44) }
                if isGroup && !mine {
                    AvatarView(name: senderName, url: m.senderId.flatMap { model.profiles[$0]?.avatarURL },
                               color: m.senderId.flatMap { model.profiles[$0]?.color } ?? 0, size: 34).onTapGesture{showSender()}
                }
                VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
                    if isGroup && !mine { Text(senderName).font(.system(size: 13, weight: .bold)).foregroundColor(senderColor).onTapGesture{showSender()}.padding(.leading, 6) }
                    Group {
                        if m.kind == "dice" {
                            // нажатие на брошенный кубик / мяч / монетку — бросить такой же от себя (как в Telegram)
                            ThrowBubble(m: m, mine: mine)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    guard !selecting, chat?.isChannel != true else { return }
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    let k = m.meta.str("g") ?? "dice", cid = m.chatId
                                    Task {
                                        do { _ = try await API.shared.rpc("lm_throw", ["p_chat": cid, "p_kind": k]) }
                                        catch { model.say(error.localizedDescription) }
                                    }
                                }
                        } else { GameBubble(m: m, mine: mine) }
                    }
                    .onLongPressGesture(minimumDuration: 0.165) {
                        guard !selecting, m.id > 0 else { return }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onMenu(m)
                    }
                    reactionsRow
                }
                if !mine { Spacer(minLength: 44) }
            }
            .padding(.top, first ? 6 : 0)
        } else if m.kind == "capsule_open" {
            Button { if let id = m.meta.int("capsule") { onJump(id) } } label: {
                HStack(spacing: 6) {
                    Image(systemName: "gift.fill").font(.system(size: 12, weight: .bold))
                    Text((mine ? "Ваша капсула открылась" : model.displayName(m.senderId) + ": капсула открылась") + " · посмотреть")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(Color(hex: 0x8a5a1a))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(LinearGradient(colors: [Color(hex: 0xfff1d6), Color(hex: 0xffe0b0)], startPoint: .leading, endPoint: .trailing), in: Capsule())
            }
            .buttonStyle(BouncyButtonStyle())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        } else if m.kind == "system" && (m.meta.keys.contains("streak") || m.meta.keys.contains("streak_lost")) {
            StreakSystemPill(m: m)
        } else if m.kind == "system" {
            // как плашка с датой: тёмная полупрозрачная подложка и белый текст — читается на любых обоях
            HStack(spacing: 6) {
                if m.meta["gcall"] != nil { Image(systemName: "phone.fill").font(.system(size: 11, weight: .bold)) }
                Text(m.body ?? "").multilineTextAlignment(.center)
            }
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Capsule().fill(Color.black.opacity(0.38)))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        } else {
            HStack(alignment: .bottom, spacing: 6) {
                if mine { Spacer(minLength: 44).frame(height:44).overlay(alignment:.trailing) { sharePost } }
                if isGroup && !mine {
                    if last {
                        AvatarView(name: senderName, url: m.senderId.flatMap { model.profiles[$0]?.avatarURL },
                                   color: m.senderId.flatMap { model.profiles[$0]?.color } ?? 0, size: 34).onTapGesture{showSender()}
                    } else {
                        Color.clear.frame(width: 34, height: 1)
                    }
                }
                VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
                    if m.meta.bool("urgent") { UrgentTag() }
                    if !m.buttons.isEmpty && !m.deleted {
                        BotMessageLayout {
                            interactiveContent
                            botButtons
                        }
                    } else {
                        interactiveContent
                    }
                    if !reactionsInBubble { reactionsRow }

                    if chat?.isChannel != true { TipPill(id: m.id) }
                }.layoutPriority(1)
                if !mine { Spacer(minLength: 44).frame(height:44).overlay(alignment:.leading) { sharePost } }
            }
            // режим выбора не меняет размеры строк (иначе текст пересчитывается и всё мерцает):
            // чужие сообщения просто сдвигаются вправо, а кружок рисуется поверх слева
            .offset(x: swipe + (selecting && !mine ? 32 : 0))
            .overlay(alignment: .leading) {
                if selecting {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 23))
                        .foregroundStyle(isSelected ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.muted))
                        .frame(width: 28)
                        .padding(.leading, 2).padding(.bottom, 6)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .trailing) {
                if swipe < 0 {
                    Image(systemName: "arrowshape.turn.up.left.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(swipeHit ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.black.opacity(0.3))))
                        .scaleEffect(min(1, -swipe / 60))
                        .opacity(min(1, -swipe / 40))
                        .padding(.trailing, 4)
                }
            }
            .contentShape(Rectangle())
            .background {
                Color.clear.contentShape(Rectangle()).onTapGesture(count: 2) {
                    guard !selecting, !m.deleted, m.id > 0 else { return }
                    Task { await model.react(m, "❤️") }
                }
            }
            .simultaneousGesture(swipeGesture)
            .sheet(isPresented: $lumenSheet) { LumenReactSheet(message: m, channelName: chat?.displayName ?? "канала").environmentObject(model) }
            .overlay {
                // в режиме выбора нажатие по строке отмечает сообщение
                if selecting {
                    Color.clear.contentShape(Rectangle())
                        .onTapGesture { if !m.deleted && m.id > 0 { onToggle(m) } }
                }
            }
            .background(isSelected ? Theme.a1.opacity(0.12) : Color.clear)
            .animation(.easeOut(duration: 0.18), value: selecting)
            .padding(.top, first ? 6 : 0)
        }
    }

    private var interactiveContent: some View {
        // Erase the complex content type before applying gesture wrappers.
        // Otherwise both conditional branches embed the full message tree.
        let rendered = AnyView(content)
        let interactive = reactionsInBubble ? rendered : messageGestures(rendered)
        return interactive
        .task(id: m.id) { if m.id > 0 && !m.deleted { lumens.request(m.id, withComments: chat?.isChannel == true && lumens.linked(chat?.id) != nil) } }
        .scaleEffect(pressing ? 0.96 : 1)
    }

    // Only the message body owns these gestures. Reaction buttons are real siblings,
    // not a second overlay competing with the double tap / long press recognizers.
    private func messageGestures(_ view: AnyView) -> AnyView {
        AnyView(view
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                guard !selecting, !m.deleted, m.id > 0 else { return }
                Task { await model.react(m, "❤️") }
            }
            .onLongPressGesture(minimumDuration: 0.165, maximumDistance: 8, pressing: { p in
                guard !selecting, !m.deleted, m.id > 0 else { return }
                withAnimation(.easeOut(duration: 0.12)) { pressing = p }
            }, perform: {
                guard !selecting, !m.deleted, m.id > 0 else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.easeOut(duration: 0.12)) { pressing = false }
                onMenu(m)
            }))
    }

    /// Свайп влево по сообщению — ответить
    private var canSwipe: Bool { swipeEnabled && !selecting && !m.deleted && m.id > 0 && (chat?.canPost ?? true) }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 18, coordinateSpace: .local)
            .onChanged { v in
                guard canSwipe else { return }
                let dx = v.translation.width, dy = v.translation.height
                if !swipeActive {
                    // начинаем только при явно горизонтальном движении влево, чтобы не мешать прокрутке
                    guard dx < -12, abs(dx) > abs(dy) * 1.6 else { return }
                    swipeActive = true
                }
                let raw = min(0, dx)
                let shown = raw > -70 ? raw : -70 + (raw + 70) * 0.25
                swipe = shown
                let hit = raw <= -60
                if hit != swipeHit {
                    swipeHit = hit
                    if hit { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                }
            }
            .onEnded { _ in
                guard swipeActive else { return }
                if swipeHit { onReply(m) }
                swipeActive = false
                swipeHit = false
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { swipe = 0 }
            }
    }

    // MARK: реакции под сообщением

    @ViewBuilder private var botButtons: some View {
        let rows = m.buttons
        if !rows.isEmpty && !m.deleted {
            VStack(spacing: 5) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    BotButtonRowLayout {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, b in
                            Button { model.botPress(m, b) } label: {
                                Text(b.text).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.65)
                                    .foregroundColor(Theme.a1).frame(maxWidth: .infinity).padding(.vertical, 9)
                                    .background(Theme.muted.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(BouncyButtonStyle())
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .clipped()
        }
    }

    private var showComments: Bool { chat?.isChannel == true && lumens.linked(chat?.id) != nil && m.id > 0 && !m.deleted }

    /// Плашка комментариев внизу пузыря поста, как в Telegram: линия, аватарки последних комментаторов, «N комментариев», стрелка
    private var commentsFooter: some View {
        let n = lumens.comments[m.id] ?? 0
        let hs = Array((lumens.heads[m.id] ?? []).prefix(3))
        return Button { onComments(m) } label: {
            VStack(spacing: 0) {
                Rectangle().fill(mine ? Color.white.opacity(0.18) : Theme.line).frame(height: 0.7)
                HStack(spacing: 7) {
                    if n > 0, !hs.isEmpty {
                        HStack(spacing: -10) {
                            ForEach(Array(hs.enumerated()), id: \.offset) { i, uid in
                                AvatarView(name: model.displayName(uid), url: model.profiles[uid]?.avatarURL, color: model.profiles[uid]?.color ?? 0, size: 27)
                                    .overlay(Circle().stroke(mine ? Color.white.opacity(0.8) : Theme.bubble, lineWidth: 1.5))
                                    .zIndex(Double(3 - i))
                            }
                        }
                    } else {
                        Image(systemName: "bubble.left").font(.system(size: 17, weight: .regular))
                    }
                    Text(n == 0 ? "Оставить комментарий" : "\(n) \(commentWord(n))")
                        .font(.system(size: 14.5, weight: .medium)).lineLimit(1).minimumScaleFactor(0.76)
                        .layoutPriority(1)
                    Spacer(minLength: 3)
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(mine ? Color.white.opacity(0.92) : Theme.a2)
                .padding(.horizontal, 10).padding(.vertical, 9)
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(BouncyButtonStyle())
    }

    /// у обычных сообщений реакции внутри пузыря; у стикеров, крупных эмодзи и кружков — под ними
    private var reactionsInBubble: Bool {
        !(m.kind == "sticker" || m.kind == "video_note" || m.deleted
          || (m.kind == "text" && isOnlyEmoji(m.body) && m.replyTo == nil && m.forwardedFrom == nil && m.meta["story"] == nil))
    }

    private var channelLumen: Bool { chat?.isChannel == true && m.id > 0 && !m.deleted }
    @ViewBuilder private var reactionsRow: some View {
        let list = messageReactions
        if !list.isEmpty || channelLumen {
            // Stable positions: the counter must not move chips around when somebody reacts.
            let groups = Dictionary(grouping: list, by: { $0.emoji }).sorted { $0.key < $1.key }
            let layout = AnyLayout(ChannelReactionLayout())
            layout {
                if channelLumen {
                    LumenReactChip(count: lumens.tips[m.id] ?? 0) { lumenSheet = true }
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "sparkle").font(.system(size: 7)).foregroundStyle(Theme.a2)
                                .offset(x: 2,y: -2).allowsHitTesting(false)
                        }
                }
                ForEach(groups, id: \.key) { e, rs in
                    ReactionChip(mid: m.id, emoji: e, count: rs.count, mine: rs.contains { $0.userId == model.myId }, onAccent: mine && reactionsInBubble) {
                        Task { await model.react(m, e) }
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 4)
            // No implicit layout animation on the whole row; only the tapped chip animates.
        }
    }

    // MARK: содержимое

    @ViewBuilder private var content: some View {
        if m.deleted {
            bubble {
                HStack(alignment: .bottom, spacing: 8) {
                    Text("Сообщение удалено").italic().foregroundColor(Theme.muted)
                    timeLine(onMedia: false).offset(y: 2)
                }
            }
        } else if m.kind == "sticker" || (m.kind == "text" && isOnlyEmoji(m.body) && m.replyTo == nil && m.forwardedFrom == nil && m.meta["story"] == nil) {
            VStack(alignment: mine ? .trailing : .leading, spacing: 2) {
                if m.kind == "sticker", m.meta["anim"] != nil { AnimatedEmoji(emoji: m.body ?? "", size: 96, tappable: true) }
                else if m.kind == "sticker" { StickerBodyView(body_: m.body, size: 96) }
                else { NotoEmojiRow(text: m.body ?? "") }
                timeLine(onMedia: true)
            }
        } else if m.kind == "video_note" {
            VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
                HStack(alignment: .bottom, spacing: 8) {
                    if let u = m.mediaURL.flatMap(URL.init(string:)) {
                        VideoNoteView(url: u, message: m) { Listened.mark(m, mine: mine) }
                            .overlay(alignment: .bottomTrailing) {
                                if Listened.unheard(m, mine: mine) {
                                    Circle().fill(Theme.a1).frame(width: 12, height: 12)
                                        .overlay(Circle().stroke(Theme.bg, lineWidth: 2.5)).padding(14)
                                }
                            }
                    }
                    else { ZStack { Circle().fill(Theme.panel2); ProgressView() }.frame(width: 210, height: 210) }
                    TranscribeButton(m: m, mine: false, ext: "mp4", text: $noteText)
                }
                if let t = noteText {
                    Text(t).font(.system(size: 15)).foregroundColor(Theme.text).padding(10)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.panel2)).frame(maxWidth: 260, alignment: .leading)
                }
                timeLine(onMedia: true)
            }
        } else {
            bubble {
                VStack(alignment: .leading, spacing: 4) {
                    if first && !mine && isGroup {
                        Text(senderName).font(.system(size: 13.5, weight: .heavy)).foregroundColor(senderColor).onTapGesture{showSender()}
                    }
                    if let f = m.forwardedFrom, !f.isEmpty {
                        let uid = m.meta.str("forward_author_id")
                        let person = uid.flatMap { model.profiles[$0] }
                        Button {
                            if let uid { Task { await model.openProfile(uid) } }
                        } label: {
                            HStack(spacing: 4) {
                                Text("Переслано от").font(.system(size: 12,weight:.medium)).lineLimit(1).minimumScaleFactor(0.72).layoutPriority(1)
                                AvatarView(name:person?.name ?? f,url:person?.avatarURL,color:person?.color ?? 0,size:20)
                                Text(person?.name ?? f).font(.system(size:13,weight:.semibold)).lineLimit(1)
                            }.foregroundColor(mine ? .white.opacity(0.8) : Theme.a2)
                        }.buttonStyle(.plain)
                         .disabled(uid == nil)
                         .task(id: uid) { if let uid, person == nil { await model.loadProfiles([uid]) } }
                    }
                    if let st = m.meta["story"] as? JSON, let id = st.int("id") {
                        StoryReplyQuote(id: id, kind: st.str("kind") ?? "image", shared: st.str("mode") == "share", mine: mine)
                    }
                    if let r = m.replyTo { replyQuote(r) }
                    if m.kind == "text", m.body == E2E.locked {
                        LockedMessageView(chatId: m.chatId, mine: mine)
                        HStack { Spacer(minLength: 0); timeLine(onMedia: false) }
                    } else if m.kind == "text", let sp = SpecialMsg.parse(m.body) {
                        VStack(alignment: .leading, spacing: 4) {
                            switch sp {
                            case .location(let t, let la, let lo): LocationCard(title: t, lat: la, lng: lo, mine: mine)
                            case .contact(let n, let id): ContactCard(name: n, id: id, mine: mine)
                            case .live(let id): LumoLiveCard(id:id,chat:m.chatId,mine:mine)
                            }
                            HStack { Spacer(minLength: 0); timeLine(onMedia: false) }
                        }
                    } else if m.kind == "call" {
                        callRecord
                    } else if let original = m.body, !original.isEmpty {
                        let b = storyBody(original)
                        media
                        // время — в одной строке с концом текста (как на сайте), без лишней строки снизу
                        let isBot = (model.chat(m.chatId)?.peerBot == true) || (m.senderId.flatMap { model.profiles[$0]?.isBot } ?? false) || (model.chat(m.chatId)?.peerId.flatMap { model.profiles[$0]?.isBot } ?? false)
                        let segs = quoteSegments(b)
                        if segs.count == 1 && !segs[0].quote {
                            let styled = Text(rowTextCache.text(b, commands: isBot, message: m.id, search: searchTerm))
                                .foregroundColor(mine ? .white : Theme.text)
                                .font(.system(size: look.fontSize))
                            if timeInReacts {
                                styled.tint(mine ? .white : Theme.a2).fixedSize(horizontal: false, vertical: true)
                            } else if chat?.isChannel != true {
                                let slot = ReceiptSlot.image(outgoing: mine, edited: m.editedAt != nil)
                                (styled + Text(Image(uiImage: slot)))
                                    .tint(mine ? .white : Theme.a2)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .overlay(alignment: .bottomTrailing) {
                                        timeLine(onMedia: false).fixedSize()
                                    }
                            } else {
                                ViewThatFits(in: .horizontal) {
                                    HStack(alignment: .lastTextBaseline, spacing: 7) {
                                        styled.fixedSize(horizontal: true, vertical: false)
                                        timeLine(onMedia: false).fixedSize()
                                    }
                                    VStack(alignment: .trailing, spacing: 2) {
                                        styled.fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                                        timeLine(onMedia: false).fixedSize()
                                    }
                                }.tint(mine ? .white : Theme.a2)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(Array(segs.enumerated()), id: \.offset) { k, sg in
                                    let t = Text(rowTextCache.text(sg.text, commands: isBot, message: m.id, search: searchTerm)).foregroundColor(mine ? .white : Theme.text)
                                        .font(.system(size: look.fontSize))
                                        .tint(mine ? .white : Theme.a2)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if sg.quote {
                                        t.padding(.leading, 10).padding(.trailing, 8).padding(.vertical, 5)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(alignment: .leading) {
                                                ZStack(alignment: .leading) {
                                                    RoundedRectangle(cornerRadius: 6).fill((mine ? Color.white : Theme.a1).opacity(0.14))
                                                    Rectangle().fill(mine ? Color.white : Theme.a1).frame(width: 3)
                                                }
                                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                            }
                                    } else {
                                        t
                                    }
                                }
                                if !timeInReacts { HStack { Spacer(minLength: 0); timeLine(onMedia: false).fixedSize() } }
                            }
                        }
                    } else if m.kind == "image" || m.kind == "video" {
                        if chat?.isChannel == true {
                            VStack(alignment: .trailing, spacing: 3) {
                                media
                                if !timeInReacts { timeLine(onMedia: false).padding(.trailing, 5) }
                            }
                        } else {
                            media.overlay(alignment: .bottomTrailing) {
                                if !timeInReacts { timeLine(onMedia: false)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 7).padding(.vertical, 3)
                                    .background(Capsule().fill(Color.black.opacity(0.45)))
                                    .padding(.trailing, 6).padding(.bottom, 3) }
                            }
                        }
                    } else if m.kind == "voice" {
                        // у голосового время на отдельной строке справа, чтобы не налезало на кнопку расшифровки
                        VStack(alignment: .trailing, spacing: 0) {
                            media
                            if chat?.isChannel == true {
                                timeLine(onMedia: false).padding(.top, 1)
                            } else {
                                timeLine(onMedia: false).padding(.top, 1).frame(maxWidth: .infinity, alignment: .trailing)
                            }
                        }
                    } else {
                        if chat?.isChannel == true {
                            HStack(alignment: .bottom, spacing: 8) {
                                media
                                timeLine(onMedia: false).offset(y: 2)
                            }
                        } else {
                            ChatTextTimeLayout {
                                media
                                timeLine(onMedia: false)
                            }
                        }
                    }
                }
                // в посте с комментариями пузырь во всю ширину — время и просмотры прижимаем к правому краю
                .frame(maxWidth: showComments && m.kind != "image" && m.kind != "video" ? .infinity : nil, alignment: .leading)

            }
        }
    }

    private var timeOnBubble: Bool {
        guard m.kind != "call", let b = m.body, !b.isEmpty, b != E2E.locked else { return false }
        return !(m.kind == "text" && SpecialMsg.parse(b) != nil)
    }

    /// есть реакции внутри пузыря — время уезжает в строку реакций, в правый нижний угол (как в Telegram)
    private var timeInReacts: Bool {
        guard reactionsInBubble, (!messageReactions.isEmpty || channelLumen) else { return false }
        return timeOnBubble || m.kind == "image" || m.kind == "video"
    }

    private func bubble<C: View>(@ViewBuilder _ c: () -> C) -> AnyView {
        let big: CGFloat = 18, small: CGFloat = 8, tail: CGFloat = 6
        let shape: BubbleShape = mine
            ? BubbleShape(tl: big, tr: first ? big : small, bl: big, br: last ? tail : small)
            : BubbleShape(tl: first ? big : small, tr: big, bl: last ? tail : small, br: big)
        // фото и видео без подписи — тонкая рамка, как в Telegram
        let mediaOnly = (m.kind == "image" || m.kind == "video") && (m.body ?? "").isEmpty && m.replyTo == nil
            && (m.forwardedFrom ?? "").isEmpty && !(first && !mine && isGroup) && m.meta["story"] == nil
        let hasReacts = !messageReactions.isEmpty || channelLumen
        let channel = chat?.isChannel == true
        let mediaPost = channel && (m.kind == "image" || m.kind == "video") && m.parts.isEmpty
        // All channel media components use 250 pt; the enclosing post uses exactly that width plus its actual insets.
        let postWidth: CGFloat? = mediaPost ? 250 + (mediaOnly ? 5 : 22) : (showComments ? min(UIScreen.main.bounds.width * 0.78, 560) : nil)
        let stack = channel ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(CompactChatBubbleLayout())
        // Build the message once and keep the generic view graph bounded.
        let body = AnyView(c())
        let interactive = reactionsInBubble ? messageGestures(body) : body
        return AnyView(stack {
                interactive.padding(.horizontal, mediaOnly ? 2.5 : 11).padding(.top, mediaOnly ? 2.5 : 6).padding(.bottom, mediaOnly ? 2.5 : 6)
                // реакции — внутри пузыря, как в Telegram
                if hasReacts && reactionsInBubble {
                    Group {
                        if timeInReacts {
                            ChannelPostMetaLayout {
                                reactionsRow
                                timeLine(onMedia: false)
                            }
                        } else {
                            HStack(alignment: .bottom, spacing: 6) {
                                reactionsRow
                                if timeInReacts {
                                    Spacer(minLength: 4)
                                    timeLine(onMedia: false).fixedSize()
                                }
                            }
                        }
                    }
                    .padding(.horizontal, mediaOnly ? 6 : 9).padding(.top, mediaOnly ? 4 : 0).padding(.bottom, channel ? 6 : 4)
                    .transition(.opacity)
                }
                if showComments { commentsFooter.frame(maxWidth: .infinity) }
            }
            .frame(width: postWidth, alignment: .leading)
            .frame(maxWidth: channel && postWidth == nil ? min(UIScreen.main.bounds.width * 0.78, 560) : nil, alignment: .leading)
            .background(
                Group {
                    if mine { shape.fill(ex.bubFill(m.chatId)) } else { shape.fill(Theme.bubble) }
                }
                .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
            )
            .opacity(m.pending ? 0.7 : 1))
    }

    private func timeLine(onMedia: Bool) -> some View {
        HStack(spacing: 3) {
            if m.editedAt != nil && m.kind != "call" { Text("изм.").font(.system(size: 11)) }
            if chat?.isChannel == true, let v = model.msgViews[m.id], v > 0 {
                Image(systemName: "eye").font(.system(size: 11))
                Text(viewsText(v)).font(.system(size: 11.5)).padding(.trailing, 4)
            }
            Text(Fmt.clock(m.createdAt)).font(.system(size: 11.5)).monospacedDigit()
            if mine {
                if m.pending { Image(systemName: "clock").font(.system(size: 10)) }
                else {
                    let read = (chat?.othersReadAt ?? .distantPast) >= m.createdAt
                    ZStack(alignment: .trailing) {
                        Image(systemName: "checkmark").offset(x: read ? -4 : 0)
                        Image(systemName: "checkmark").opacity(read ? 1 : 0).scaleEffect(read ? 1 : 0.5)
                    }.font(.system(size: 10.5, weight: .bold)).frame(width: 16)
                        .animation(.easeInOut(duration: 0.22), value: read)
                }
            }
        }
        .foregroundColor(onMedia ? Theme.muted : (mine ? .white.opacity(0.72) : Theme.muted))
        .padding(onMedia ? .horizontal : [], 6)
        .fixedSize(horizontal: true, vertical: true)
    }

    @ViewBuilder private func replyQuote(_ id: Int) -> some View {
        let r = model.findMessage(id, in: m.chatId)
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2).fill(mine ? Color.white : Theme.a2).frame(width: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.map { model.displayName($0.senderId) } ?? "Сообщение")
                    .font(.system(size: 13, weight: .bold)).foregroundColor(mine ? .white : Theme.a2)
                Text(r?.preview ?? "Сообщение недоступно").font(.system(size: 13)).lineLimit(1)
                    .foregroundColor(mine ? .white.opacity(0.8) : Theme.muted)
            }
        }
        .padding(.vertical, 4).padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(mine ? Color.white.opacity(0.14) : Theme.a2.opacity(0.1)))
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .onTapGesture { onJump(id) }
    }

    private func storyBody(_ text:String)->String{
        guard let st=m.meta["story"] as? JSON,st.int("id") != nil,st.str("mode") != "share" else{return text}
        for prefix in ["↩️ Ответ на историю:","↩ Ответ на историю:","↩︎ Ответ на историю:"] where text.hasPrefix(prefix){
            return String(text.dropFirst(prefix.count)).trimmingCharacters(in:.whitespacesAndNewlines)
        }
        return text
    }
    @ViewBuilder private var media: some View {
        if album.count > 1 {
            AlbumGrid(items: album, onImage: onImage, onVideo: onVideo)
        } else {
            singleMedia
        }
    }

    @ViewBuilder private var singleMedia: some View {
        if !m.parts.isEmpty {
            BigFileBubble(m: m, mine: mine, onVideo: onVideo)
        } else {
        switch m.kind {
        case "image":
            if let u = m.mediaURL.flatMap(URL.init(string:)) {
                let w: CGFloat = 250
                let ratio = (m.width ?? 1) > 0 ? CGFloat((m.height ?? 1) / (m.width ?? 1)) : 1
                let h = min(340, max(120, w * ratio))
                AutoPhoto(url: u, size: m.fileSize) { onImage(u) }
                .frame(idealWidth:w,maxWidth:w).frame(height:h)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            } else {
                UploadMediaBox(id: m.id, w: 250, h: 180)
            }
        case "video":
            if let u = m.mediaURL.flatMap(URL.init(string:)) {
                VideoThumb(url: u, dur: m.duration).onTapGesture { onVideo(u) }
                    .task { if MediaCache.shared.local(u) == nil, AutoDownloadSettings.shared.allow(.video, bytes: m.fileSize) { _ = await MediaCache.shared.fetch(u) } }
            } else {
                UploadMediaBox(id: m.id, w: 250, h: 180)
            }
        case "voice":
            VoiceView(m: m, mine: mine)
        case "file":
            FileBubbleView(m: m, mine: mine)
        case "call":
            callRecord
        default:
            EmptyView()
        }
        }
    }

    private var callRecord: some View {
        let st = m.metaStatus ?? ""
        let failed = st != "ended"
        return HStack(alignment: .center, spacing: 9) {
            Image(systemName: m.isVideoCall ? "video.fill" : "phone.fill")
                .font(.system(size: 19, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(Circle().fill(failed ? Theme.danger.opacity(0.85) : Theme.a1))
                .fixedSize()
            CallDetailsLayout {
                Text(callTitle(st))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(mine ? .white : Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(st == "ended" ? Fmt.duration(m.duration) : "")
                    .font(.system(size: 12.5))
                    .foregroundColor(mine ? .white.opacity(0.75) : Theme.muted)
                    .lineLimit(1)
                timeLine(onMedia: false)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func callTitle(_ st: String) -> String {
        let v = m.isVideoCall ? " видеозвонок" : " звонок"
        if mine { return (st == "ended" ? "Исходящий" : st == "rejected" ? "Отклонённый" : "Отменённый") + v }
        return (st == "ended" ? "Входящий" : st == "rejected" ? "Отклонённый" : "Пропущенный") + v
    }
}


func viewsText(_ n: Int) -> String {
    if n >= 1000 { return String(format: "%.1fK", Double(n) / 1000).replacingOccurrences(of: ".0K", with: "K") }
    return "\(n)"
}




/// Сообщение, которое это устройство не смогло расшифровать: понятное объяснение и кнопка «Запросить ключ заново»
struct LockedMessageView: View {
    let chatId: String
    let mine: Bool
    @EnvironmentObject var model: AppModel
    @State private var busy = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "lock.trianglebadge.exclamationmark").font(.system(size: 17, weight: .semibold))
                Text("Не удалось открыть зашифрованное сообщение").font(.system(size: 15, weight: .semibold))
            }
            Text("Похоже, ключ шифрования на этом устройстве устарел. Обновите ключ — обычно сообщение сразу откроется.")
                .font(.system(size: 13)).opacity(0.8).fixedSize(horizontal: false, vertical: true)
            Button {
                guard !busy else { return }
                busy = true
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                Task {
                    await E2E.shared.forceRefresh(chatId, peer: model.chat(chatId)?.peerId)
                    await model.loadMessages(chatId)
                    busy = false
                    if (model.messages[chatId] ?? []).contains(where: { $0.body == E2E.locked }) {
                        model.say("Не открылось — попросите собеседника отправить сообщение ещё раз")
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    if busy { ProgressView().scaleEffect(0.7) } else { Image(systemName: "key.fill") }
                    Text("Запросить ключ заново")
                }
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 12).frame(height: 34)
                .background(Capsule().fill((mine ? Color.white : Theme.a1).opacity(0.18)))
            }
            .buttonStyle(BouncyButtonStyle())
        }
        .foregroundColor(mine ? .white : Theme.text)
        .frame(maxWidth: 260, alignment: .leading)
    }
}


private struct StoryReplyQuote: View {
    @EnvironmentObject var model: AppModel
    let id: Int
    let kind: String
    let shared: Bool
    let mine: Bool
    @State private var selected: StoryItem?
    @State private var loading = false
    private var story: StoryItem? { model.stories.flatMap(\.items).first { $0.id == id } }
    var body: some View {
        Button {
            guard !loading else { return }
            loading = true
            Task {
                selected = await model.resolveStory(id)
                loading = false
                if selected == nil { model.say("История больше недоступна") }
            }
        } label: {
            HStack(spacing: 8) {
                Capsule().fill(mine ? .white : Theme.a1).frame(width: 3, height: 46)
                if let s = story, s.kind != "video", !s.noShot, let u = URL(string: s.mediaURL) {
                    CachedImage(url: u) { $0.resizable().scaledToFill() } placeholder: { Color.white.opacity(0.1) }
                        .frame(width: 38,height: 48).clipShape(RoundedRectangle(cornerRadius: 7))
                } else {
                    Image(systemName: kind == "video" ? "play.circle.fill" : "photo").font(.system(size: 28))
                        .frame(width: 36,height: 36)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("История").font(.system(size: 13, weight: .bold))
                    Text(story == nil ? "Открыть историю" : (kind == "video" ? "Видео" : "Фото"))
                        .font(.system(size: 12)).opacity(0.8)
                }
                if loading { ProgressView().tint(mine ? .white : Theme.a1).frame(width: 16, height: 16) }
                else { Image(systemName:"chevron.right").font(.system(size: 15)).frame(width: 15) }
            }.foregroundColor(mine ? .white : Theme.a1).padding(7)
                .background((mine ? Color.white : Theme.a1).opacity(0.13),in:RoundedRectangle(cornerRadius:10))
                .fixedSize(horizontal: false, vertical: true).padding(.vertical, 3)
        }.buttonStyle(.plain)
        .accessibilityLabel("Открыть историю")
        .fullScreenCover(item:$selected) { s in StoryViewer(startUser:s.userId,startId:s.id).environmentObject(model) }
    }
}

