import SwiftUI
import UIKit

@main struct VeloNativeApp:App {
    @StateObject private var store=VeloStore()
    @Environment(\.scenePhase) private var scene
    var body:some Scene {
        WindowGroup {
            Group { if appRole=="courier"{CourierRoot()}else{CustomerRoot()} }
            .environmentObject(store)
            .tint(accent)
            .preferredColorScheme(store.theme==1 ? .light:store.theme==2 ? .dark:nil)
            .alert("Velo",isPresented:Binding(get:{store.error != nil},set:{if !$0{store.error=nil}})){Button("Понятно",role:.cancel){store.error=nil}}message:{Text(store.error ?? "")}
            .task(id:scene == .active){
                guard scene == .active else{return}
                while !Task.isCancelled {
                    await store.refreshCatalog(force:true)
                    do{try await Task.sleep(nanoseconds:120_000_000_000)}catch{break}
                }
            }
            .task(id:store.signedIn && scene == .active) {
                guard store.signedIn && scene == .active else{return}
                while !Task.isCancelled {
                    await store.refresh()
                    do{try await Task.sleep(nanoseconds:store.pollDelay)}catch{break}
                }
            }
        }
    }
}
struct BrandHeader:View {
    var subtitle:String?=nil
    var body:some View {
        HStack(spacing:10){Text("Velo.").font(.system(size:34,weight:.black,design:.rounded)).foregroundColor(accent);if let subtitle=subtitle{Text(subtitle).font(.system(size:13,weight:.semibold)).padding(.horizontal,10).padding(.vertical,6).background(accent.opacity(0.10),in:Capsule()).foregroundStyle(accent)};Spacer()}
    }
}
struct VeloButton:View {
    var title:String;var icon:String?=nil;var secondary=false;var disabled=false;var action:()->Void
    var body:some View {Button(action:action){HStack(spacing:9){if let icon=icon{Image(systemName:icon)};Text(title).font(.system(size:16,weight:.bold))}.frame(maxWidth:.infinity).padding(.vertical,15).foregroundStyle(secondary ? Color.primary:Color.white).background(secondary ? Color(uiColor:.tertiarySystemFill):accent,in:RoundedRectangle(cornerRadius:18,style:.continuous)).opacity(disabled ? 0.45:1)}.buttonStyle(.plain).disabled(disabled)}
}
struct VeloCard<Content:View>:View { let content:Content
    init(@ViewBuilder content: () -> Content){self.content=content()}
    var body:some View {content.padding(16).frame(maxWidth:.infinity,alignment:.leading).background(surface,in:RoundedRectangle(cornerRadius:23,style:.continuous))}
}
struct VeloField:View {var title:String;@Binding var text:String;var placeholder:String="";var keyboard:UIKeyboardType = .default
    var body:some View{VStack(alignment:.leading,spacing:7){Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary);TextField(placeholder.isEmpty ? title:placeholder,text:$text).keyboardType(keyboard).padding(13).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14,style:.continuous))}}
}
struct ImageTile:View {
    let asset:String
    var body:some View{GeometryReader{geo in AsyncImage(url:serviceURL.appendingPathComponent("velo/"+asset)){phase in
        if let image=phase.image{image.resizable().scaledToFill()}else{ZStack{Color(uiColor:.tertiarySystemFill);Image(systemName:"fork.knife").font(.title2).foregroundStyle(.secondary)}}
    }.frame(width:geo.size.width,height:geo.size.height).clipped()}.accessibilityHidden(true)}
}
struct EmptyVelo:View {
    let symbol:String;let title:String;let detail:String
    var body:some View{VStack(spacing:10){Image(systemName:symbol).font(.system(size:34,weight:.medium)).foregroundStyle(accent).padding(18).background(accent.opacity(0.12),in:Circle());Text(title).font(.title3.bold());Text(detail).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)}.frame(maxWidth:.infinity).padding(25)}
}
struct ConnectionNotice:View{
    let text:String
    var body:some View{HStack(spacing:8){Image(systemName:"wifi.exclamationmark");Text(text).font(.footnote.weight(.medium));Spacer()}.foregroundStyle(.orange).padding(12).background(accent.opacity(0.08),in:RoundedRectangle(cornerRadius:15))}
}
struct LoginCard:View {
    @EnvironmentObject var store:VeloStore
    var customer:Bool=true
    @State private var register=false
    @State private var email=""
    @State private var password=""
    @State private var confirmation=""
    private var valid:Bool {email.contains("@") && email.contains(".") && password.utf8.count>=8 && password.utf8.count<=72 && (!register || password==confirmation)}
    var body:some View {
      VeloCard{VStack(alignment:.leading,spacing:15){
        Label(register ? "Создать аккаунт":(customer ? "Войдите в Velo":"Вход курьера"),systemImage:"person.crop.circle.badge.checkmark").font(.title2.bold())
        Text(customer ? "Заказы и избранное в одном аккаунте.":"Создайте тестовый аккаунт и отправьте анкету на рассмотрение.").foregroundStyle(.secondary).font(.subheadline)
        Picker("Режим входа",selection:$register){Text("Войти").tag(false);Text("Регистрация").tag(true)}.pickerStyle(.segmented)
        VStack(alignment:.leading,spacing:7){Text("Почта").font(.caption.weight(.semibold)).foregroundStyle(.secondary);TextField("name@example.com",text:$email).textContentType(.username).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled().padding(13).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14))}
        passwordField("Пароль",text:$password)
        if register{passwordField("Повторите пароль",text:$confirmation)}
        if register && !confirmation.isEmpty && password != confirmation{Text("Пароли не совпадают").font(.caption).foregroundStyle(.red)}
        Text("Тестовый сервис. Письмо подтверждения не отправляется. Не используйте пароль от другого аккаунта.").font(.caption).foregroundStyle(.secondary)
        VeloButton(title:store.signingIn ? "Подключаемся…":(register ? "Зарегистрироваться":"Войти"),icon:"person.badge.key",disabled:!valid || store.signingIn){Task{await store.login(email:email,password:password,register:register);if store.signedIn{password="";confirmation=""}}}
      }}
    }
    func passwordField(_ title:String,text:Binding<String>)->some View {
      VStack(alignment:.leading,spacing:7){Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary);SecureField("Не менее 8 символов",text:text).textContentType(register ? .newPassword:.password).padding(13).background(Color(uiColor:.tertiarySystemFill),in:RoundedRectangle(cornerRadius:14))}
    }
}
struct Metric:View {let icon:String;let value:String;let title:String
    var body:some View{VeloCard{VStack(alignment:.leading,spacing:8){Image(systemName:icon).foregroundStyle(accent);Text(value).font(.title2.bold());Text(title).font(.caption).foregroundStyle(.secondary)}}}
}
