import SwiftUI

/// First Flow: only the visible page animates; no live background rendering.
struct WelcomeView: View {
    var onContinue: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    @State private var agree = false
    @State private var warn = false
    private let titles = ["Общение.\nПо-новому.", "Моменты,\nкоторые рядом.", "Личное.\nОстаётся личным."]
    private let details = ["Ближе к тем, кто важен. Откройте новый мир общения.", "Истории, звонки, голосовые и подарки. Всё в одном месте.", "Управляйте приватностью и общайтесь в своём пространстве."]
    private let icons = ["bubble.left.and.bubble.right.fill", "sparkles", "lock.shield.fill"]
    private let cards = [("Привет! ✨", "Голосовое · 0:12"), ("Новая история", "Подарок · 100 люменов"), ("Приватность", "Ваши настройки")]
    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 16) {
                    HStack { Text("Lumo ✦").font(.title2.bold()); Spacer(); Button("Пропустить") { advance(toPhone: true) }.font(.subheadline.weight(.semibold)) }
                    .foregroundColor(Theme.text)
                    Spacer(minLength: 10)
                    TabView(selection: $page) {
                        ForEach(0..<3, id: \.self) { i in
                            VStack(spacing: 15) {
                                ZStack {
                                    Circle().stroke(Theme.a1.opacity(0.18), lineWidth: 1).frame(width: 212, height: 212)
                                    Circle().fill(Theme.a1.opacity(0.09)).frame(width: 174, height: 174)
                                    RoundedRectangle(cornerRadius: 38).fill(Theme.accent).frame(width: 126, height: 126)
                                        .overlay(RoundedRectangle(cornerRadius: 38).stroke(.white.opacity(0.28), lineWidth: 1))
                                        .shadow(color: Theme.a1.opacity(0.28), radius: 16, y: 8)
                                    if i == 0 { Image("LaunchLogo").resizable().scaledToFit().frame(width: 98, height: 98).clipShape(RoundedRectangle(cornerRadius: 27)) }
                                    else { Image(systemName: icons[i]).font(.system(size: 50, weight: .semibold)).foregroundColor(.white) }
                                    Text(cards[i].0).font(.caption.bold()).padding(12).background(Theme.panel, in: Capsule()).overlay(Capsule().stroke(Theme.a1.opacity(0.2))).offset(x: 70, y: -77)
                                    Text(cards[i].1).font(.caption.weight(.semibold)).padding(12).background(Theme.panel, in: Capsule()).overlay(Capsule().stroke(Theme.a1.opacity(0.2))).offset(x: -56, y: 76)
                                }.frame(height: 228)
                                Text("ДОБРО ПОЖАЛОВАТЬ").font(.caption2.weight(.semibold)).tracking(2).foregroundColor(Theme.a1)
                                Text(titles[i]).font(.system(size: 32, weight: .heavy)).foregroundColor(Theme.text).multilineTextAlignment(.center).minimumScaleFactor(0.75)
                                Text(details[i]).font(.subheadline).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(.horizontal, 12)
                            }.tag(i).padding(.horizontal, 8)
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 390)
                    HStack(spacing: 6) { ForEach(0..<3, id: \.self) { i in Capsule().fill(i == page ? Theme.a1 : Theme.muted.opacity(0.3)).frame(width: i == page ? 24 : 6, height: 6) } }
                    Spacer(minLength: 10)
                    if page == 2 || warn { ConsentRow(agree: $agree) }
                    if warn && !agree { Text("Примите Политику конфиденциальности").font(.footnote).foregroundColor(Theme.danger) }
                    GradientButton(title: page == 2 ? "Начать общение" : "Продолжить") { advance(toPhone: page == 2) }
                    Button("У меня уже есть аккаунт") { advance(toPhone: true) }.font(.subheadline.weight(.semibold)).foregroundColor(Theme.a1).padding(.vertical, 8)
                }.padding(.horizontal, 24).padding(.vertical, 18).frame(minHeight: max(0, geo.size.height - 2))
            }.scrollIndicators(.hidden)
        }.background(Theme.bg.ignoresSafeArea())
    }
    private func advance(toPhone: Bool) {
        if toPhone {
            if agree { onContinue() }
            else { withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) { page = 2; warn = true } }
        } else { withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { page = min(2, page + 1) } }
    }
}
