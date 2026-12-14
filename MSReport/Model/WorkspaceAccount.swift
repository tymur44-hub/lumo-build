import Foundation
import Security
import Observation
import LocalAuthentication

struct WorkspaceSession: Codable, Equatable {
    let accessToken: String
    let refreshToken: String
    let userID: String
    let email: String
}
struct WorkspaceRecord: Codable {
    let profile: UserProfile
    let tutorialDone: Bool
}

@MainActor @Observable
final class WorkspaceAccount {
    static let shared = WorkspaceAccount()
    static let endpoint = URL(string: "https://suopocomuouoqegimzwu.supabase.co/functions/v1/ms-workspace")!
    private static let service = "MSReport.Workspace.Session"
    private(set) var session: WorkspaceSession?
    private(set) var record: WorkspaceRecord?
    private(set) var restored = false
    private(set) var unlocked = false
    private(set) var busy = false
    var error = ""
    var requiresVerification = false
    private(set) var mfaPending = false
    private(set) var factorID: String?
    private(set) var mfaSecret: String?
    var savedEmail: String { cached?.email ?? "" }
    private var generation = UUID()
    private var refreshTask: Task<WorkspaceSession, Error>?
    private var cached: WorkspaceSession?
    var userID: String? { session?.userID }
    var email: String { session?.email ?? "" }
    var faceIDEnabled: Bool {
        guard let id = (session ?? cached)?.userID else { return false }
        return UserDefaults.standard.bool(forKey: "ms.faceID."+id)
    }
    private struct Reply: Decodable {
        var session: WorkspaceSession?
        var workspace: WorkspaceRecord?
        var verificationRequired: Bool?
        var sent: Bool?
        var factorID: String?
        var secret: String?
        var requiresMFA: Bool?
        var error: String?
    }
    private struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
    }
    private func request(_ body: [String: Any], token: String? = nil) async throws -> Reply {
        var r = URLRequest(url: Self.endpoint, timeoutInterval: 20)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token { r.setValue("Bearer "+token, forHTTPHeaderField: "Authorization") }
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 25
        let network = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { network.finishTasksAndInvalidate() }
        let (data,response) = try await network.data(for: r)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let result = try? JSONDecoder().decode(Reply.self, from: data)
        guard status == 200, let result else {
            let code = result?.error ?? ""
            let message: String
            switch code {
            case "mfa": message = "Не удалось подтвердить второй фактор. Проверьте код."
            case "rate": message = "Слишком много попыток. Попробуйте позже."
            case "login", "confirm": message = "Проверьте почту и пароль. Подтвердите адрес по ссылке из письма."
            case "password": message = "Пароль должен содержать не менее 8 символов."
            case "email": message = "Проверьте адрес электронной почты."
            case "code": message = "Код восстановления неверен или истёк."
            case "signup": message = "Не удалось создать аккаунт. Проверьте адрес или попробуйте войти."
            case "session": message = "Сессия истекла. Войдите заново."
            case "profile": message = "Проверьте данные организации."
            default: message = "Сервис недоступен. Проверьте интернет и повторите."
            }
            throw Failure(message: message)
        }
        return result
    }
    private func keyQuery() -> [String: Any] {
        [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:Self.service,kSecAttrAccount as String:"session"]
    }
    private func load() -> WorkspaceSession? {
        var q = keyQuery(); q[kSecReturnData as String] = true
        var raw: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary,&raw)==errSecSuccess, let d=raw as? Data else { return nil }
        return try? JSONDecoder().decode(WorkspaceSession.self,from:d)
    }
    private func persist(_ s: WorkspaceSession) throws {
        let q = keyQuery(), data = try JSONEncoder().encode(s)
        let status = SecItemUpdate(q as CFDictionary,[kSecValueData as String:data,kSecAttrAccessible as String:kSecAttrAccessibleWhenUnlockedThisDeviceOnly] as CFDictionary)
        if status == errSecItemNotFound {
            var add=q;add[kSecValueData as String]=data;add[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            guard SecItemAdd(add as CFDictionary,nil)==errSecSuccess else { throw Failure(message:"Не удалось сохранить защищённую сессию.") }
        } else if status != errSecSuccess { throw Failure(message:"Не удалось сохранить защищённую сессию.") }
        cached=s
    }
    func restore() async {
        guard !restored else { return }
        cached = load()
        // Existing app PIN is the single local gate; restore the server session silently.
        if let old = cached, MSAppPIN.record(for: old.userID) != nil {
            do {
                let r = try await request(["action":"refresh","refreshToken":old.refreshToken])
                guard let next = r.session, next.userID == old.userID else { throw Failure(message:"Войдите заново.") }
                try await completeLogin(next)
            } catch { session=nil; record=nil; self.error=error.localizedDescription }
        }
        restored = true
    }
    func unlock() async {
        guard let old=cached, !busy else { return }
        // Sessions from a different Supabase project cannot be refreshed here.
        let fields = old.accessToken.split(separator: ".")
        if fields.count == 3 {
            var part = String(fields[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
            while part.count % 4 != 0 { part += "=" }
            if let data = Data(base64Encoded: part), let claims = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let issuer = claims["iss"] as? String, issuer != "https://suopocomuouoqegimzwu.supabase.co/auth/v1" {
                error = "Сервер обновлён. Войдите по паролю один раз, чтобы восстановить Face ID."
                return
            }
        }
        busy=true;error=""
        defer { busy=false }
        if faceIDEnabled {
            let context=LAContext()
            var e:NSError?
            guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,error:&e) else { error="Face ID недоступен. Войдите по паролю.";return }
            do {
                guard try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Войти в рабочее пространство M.S") else { return }
            } catch {
                self.error = "Вход отменён. Можно войти по паролю."
                return
            }
        }
        do {
            let r=try await request(["action":"refresh","refreshToken":old.refreshToken])
            guard let s=r.session,s.userID==old.userID else { throw Failure(message:"Войдите заново.") }
            try await completeLogin(s)
        } catch { session=nil;record=nil;self.error=error.localizedDescription }
    }
    func authenticate(email:String,password:String,register:Bool) async {
        guard !busy else { return }
        busy=true;error="";requiresVerification=false
        defer { busy=false }
        do {
            let r=try await request(["action":register ? "signup":"login","email":email,"password":password])
            if r.verificationRequired == true { requiresVerification=true;return }
            guard let s=r.session, UUID(uuidString:s.userID) != nil else { throw Failure(message:"Подтвердите почту.") }
            try await completeLogin(s)
        } catch { session=nil;record=nil;self.error=error.localizedDescription }
    }
    private func completeLogin(_ s: WorkspaceSession) async throws {
        let status = try await request(["action":"mfa_status"], token:s.accessToken)
        guard let required = status.requiresMFA else { throw Failure(message:"Требуется обновление сервера безопасности.") }
        if required {
            SecItemDelete(keyQuery() as CFDictionary)
            cached=nil; session=s; factorID=status.factorID; mfaSecret=nil; mfaPending=true; unlocked=false
            return
        }
        try await loadRecord(s)
        try persist(s); session=s
        mfaPending=false; factorID=nil; mfaSecret=nil
        UserDefaults.standard.set(s.userID, forKey:"ms.v2.activeAccount")
        unlocked=true
    }
    func enrollMFA() async {
        guard mfaPending, factorID == nil, let s=session, !busy else {return}
        busy=true; error=""; defer{busy=false}
        do {
            let r=try await request(["action":"mfa_enroll"],token:s.accessToken)
            guard let id=r.factorID, let secret=r.secret else {throw Failure(message:"Настройка 2FA недоступна.")}
            factorID=id; mfaSecret=secret
        } catch {self.error=error.localizedDescription}
    }
    func verifyMFA(_ code:String) async {
        guard mfaPending, let s=session, let id=factorID, !busy else{return}
        busy=true; error=""; defer{busy=false}
        do {
            let r=try await request(["action":"mfa_verify","factorID":id,"code":code],token:s.accessToken)
            guard let next=r.session,next.userID==s.userID else {throw Failure(message:"Не удалось подтвердить код.")}
            try await completeLogin(next)
        } catch {self.error=error.localizedDescription}
    }
    func recover(email:String) async -> Bool {
        guard !busy else { return false }
        busy=true;error="";defer{busy=false}
        do { _=try await request(["action":"recover","email":email]);return true }catch{self.error=error.localizedDescription;return false}
    }
    func reset(email:String,code:String,password:String) async -> Bool {
        guard !busy else{return false}
        busy=true;error="";defer{busy=false}
        do { _=try await request(["action":"reset","email":email,"code":code,"password":password]);return true }catch{self.error=error.localizedDescription;return false}
    }
    private func loadRecord(_ s:WorkspaceSession) async throws {
        let r=try await request(["action":"get"],token:s.accessToken)
        record=r.workspace
    }
    func accessToken() async throws -> String {
        guard let s=session, unlocked else { throw Failure(message:"Войдите в аккаунт.") }
        // Refresh proactively before expiry; only one concurrent refresh can rotate the token.
        let fields=s.accessToken.split(separator:".")
        if fields.count==3 {
            var part=String(fields[1]).replacingOccurrences(of:"-",with:"+").replacingOccurrences(of:"_",with:"/")
            while part.count%4 != 0 { part += "=" }
            if let data=Data(base64Encoded:part),let object=try? JSONSerialization.jsonObject(with:data) as? [String:Any],let exp=object["exp"] as? Double, exp>Date().timeIntervalSince1970+90 { return s.accessToken }
        }
        if let task=refreshTask {return try await task.value.accessToken}
        let current=generation
        let task=Task<WorkspaceSession,Error> {
            let r=try await self.request(["action":"refresh","refreshToken":s.refreshToken])
            guard let next=r.session,next.userID==s.userID,self.generation==current else {throw Failure(message:"Сессия изменилась.")}
            try self.persist(next);self.session=next
            return next
        }
        refreshTask=task
        defer { if generation==current{refreshTask=nil} }
        return try await task.value.accessToken
    }
    func setup(_ profile:UserProfile,claim:Bool) async -> Bool {
        guard !busy else{return false}
        busy=true;error="";defer{busy=false}
        do {
            var body:[String:Any]=["action":"setup","profile":try JSONSerialization.jsonObject(with:JSONEncoder().encode(profile))]
            if claim,let legacy=StudioAccess.shared.legacyCredential(){body["legacy"]=legacy}
            let token=try await accessToken()
            let r=try await request(body,token:token)
            guard let data=r.workspace else {throw Failure(message:"Не удалось создать организацию.")}
            if claim, let id = userID { ReportStore.adoptLegacy(accountID: id) }
            record=data;return true
        }catch{self.error=error.localizedDescription;return false}
    }
    func save(_ profile:UserProfile?=nil,tutorial:Bool=false) async -> Bool {
        do{
            var body:[String:Any]=["action":"update","tutorialDone":tutorial]
            if let profile{body["profile"]=try JSONSerialization.jsonObject(with:JSONEncoder().encode(profile))}
            let current=generation
            let token=try await accessToken(), r=try await request(body,token:token)
            guard generation==current,let data=r.workspace else{return false}
            record=data;return true
        }catch{self.error=error.localizedDescription;return false}
    }
    func enableFaceID(_ enabled:Bool) async -> Bool {
        guard let id=userID else{return false}
        if enabled{
            let context=LAContext()
            var e:NSError?
            guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,error:&e) else {error="Биометрия недоступна.";return false}
            do {guard try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,localizedReason:"Защитить вход в M.S") else{return false}}catch{return false}
        }
        UserDefaults.standard.set(enabled,forKey:"ms.faceID."+id);return true
    }
    var hasSavedSession:Bool {cached != nil}
    func signOut() {
        let previous=session
        generation=UUID();refreshTask?.cancel();refreshTask=nil
        unlocked=false;session=nil;record=nil;cached=nil
        mfaPending=false;factorID=nil;mfaSecret=nil
        UserDefaults.standard.removeObject(forKey: "ms.v2.activeAccount")
        SecItemDelete(keyQuery() as CFDictionary)
        StudioAccess.shared.clearAccount()
        if let previous {Task{_ = try? await request(["action":"logout"],token:previous.accessToken)}}
    }
}
