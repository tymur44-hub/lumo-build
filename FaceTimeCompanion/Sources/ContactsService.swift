import Combine
import Contacts
import Foundation

struct CompanionContact: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let phones: [String]
    let emails: [String]
}

@MainActor
final class ContactsService: ObservableObject {
    @Published private(set) var contacts: [CompanionContact] = []
    @Published private(set) var status = "Контакты ещё не загружены."

    func loadContacts() async throws {
        let store = CNContactStore()
        let current = CNContactStore.authorizationStatus(for: .contacts)
        var allowed = current == .authorized
        if current == .notDetermined { allowed = try await store.requestAccess(for: .contacts) }
        if #available(iOS 18.0, *), current == .limited { allowed = true }
        guard allowed else {
            throw NSError(domain: "FaceTimeCompanion", code: 10,
                          userInfo: [NSLocalizedDescriptionKey: "Разрешите FaceTime Companion доступ к контактам в настройках iPhone."])
        }

        let fetched = try await Task.detached(priority: .userInitiated) { () throws -> [CompanionContact] in
            let backgroundStore = CNContactStore()
            let keys: [CNKeyDescriptor] = [
                CNContactIdentifierKey as CNKeyDescriptor,
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactOrganizationNameKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactEmailAddressesKey as CNKeyDescriptor
            ]
            let request = CNContactFetchRequest(keysToFetch: keys)
            var output: [CompanionContact] = []
            try backgroundStore.enumerateContacts(with: request) { contact, _ in
                let fullName = CNContactFormatter.string(from: contact, style: .fullName)
                let name = (fullName?.isEmpty == false) ? fullName! : (contact.organizationName.isEmpty ? "Без имени" : contact.organizationName)
                output.append(CompanionContact(
                    id: contact.identifier,
                    name: name,
                    phones: contact.phoneNumbers.map { $0.value.stringValue },
                    emails: contact.emailAddresses.map { String($0.value) }
                ))
            }
            return output.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value
        contacts = fetched
        status = "Загружено контактов: \(fetched.count)"
    }
}