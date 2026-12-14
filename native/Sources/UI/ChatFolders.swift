import SwiftUI

/// Свои папки и архив чатов. Хранятся на устройстве, отдельно для каждого аккаунта.
@MainActor
final class FolderStore: ObservableObject {
    static let shared = FolderStore()
    struct Folder: Codable, Identifiable, Equatable { var id: String; var name: String; var icon: String; var chats: [String] }
    @Published private(set) var folders: [Folder] = []
    @Published private(set) var archived: Set<String> = []
    @Published private(set) var hiddenBuiltins: Set<String> = []
    @Published private(set) var excluded: [String: [String]] = [:]
    private var uid = ""

    private var keyF: String { "lm_folders_" + uid }
    private var keyA: String { "lm_archive_" + uid }

    /// подхватить данные нужного аккаунта (при входе и переключении)
    func use(_ id: String?) {
        guard let id = id, id != uid else { return }
        uid = id
        folders = (UserDefaults.standard.data(forKey: keyF).flatMap { try? JSONDecoder().decode([Folder].self, from: $0) }) ?? []
        archived = Set(UserDefaults.standard.stringArray(forKey: keyA) ?? [])
        hiddenBuiltins = Set(UserDefaults.standard.stringArray(forKey: "lm_folder_hidden_" + uid) ?? [])
        excluded = (UserDefaults.standard.data(forKey: "lm_folder_excluded_" + uid).flatMap { try? JSONDecoder().decode([String:[String]].self,from: $0) }) ?? [:]
    }

    func save(_ f: Folder) {
        if let i = folders.firstIndex(where: { $0.id == f.id }) { folders[i] = f } else { folders.append(f) }
        persist()
    }
    func includes(_ chat: String, in folder: ChatFolder) -> Bool { !(excluded[folder.rawValue] ?? []).contains(chat) }
    func exclude(_ chat: String, from folder: ChatFolder) {
        guard folder != .all else { return }
        if includes(chat,in: folder) { excluded[folder.rawValue, default: []].append(chat); saveExclusions() }
    }
    func restore(_ chat: String, to folder: ChatFolder) { excluded[folder.rawValue]?.removeAll { $0 == chat }; saveExclusions() }
    private func saveExclusions() { if let d = try? JSONEncoder().encode(excluded) { UserDefaults.standard.set(d,forKey: "lm_folder_excluded_" + uid) } }
    func move(from: IndexSet, to: Int) { folders.move(fromOffsets: from, toOffset: to); persist() }
    func visible(_ f: ChatFolder) -> Bool { f == .all || !hiddenBuiltins.contains(f.rawValue) }
    func setVisible(_ f: ChatFolder, _ on: Bool) {
        guard f != .all else { return }
        if on { hiddenBuiltins.remove(f.rawValue) } else { hiddenBuiltins.insert(f.rawValue) }
        UserDefaults.standard.set(Array(hiddenBuiltins), forKey: "lm_folder_hidden_" + uid)
    }
    func delete(_ id: String) { folders.removeAll { $0.id == id }; persist() }
    func setArchived(_ chatId: String, _ on: Bool) {
        if on { archived.insert(chatId) } else { archived.remove(chatId) }
        UserDefaults.standard.set(Array(archived), forKey: keyA)
    }
    private func persist() { if let d = try? JSONEncoder().encode(folders) { UserDefaults.standard.set(d, forKey: keyF) } }

    static let icons = ["folder.fill", "star.fill", "heart.fill", "briefcase.fill", "house.fill", "graduationcap.fill",
                        "gamecontroller.fill", "music.note", "airplane", "cart.fill", "person.2.fill", "bolt.fill"]
}

/// Создание и правка своей папки: название, значок, какие чаты в ней
struct FolderEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var folder: FolderStore.Folder
    let isNew: Bool
    var onSaved: (String) -> Void = { _ in }
    @State private var picking = false
    @State private var confirmDelete = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 16) {
                        Image(systemName: folder.icon).font(.system(size: 37, weight: .semibold))
                            .frame(width: 75,height: 75).lumoGlass(RoundedRectangle(cornerRadius: 22), tint: .white.opacity(0.2))
                            .id(folder.icon).transition(.scale.combined(with: .opacity))
                        VStack(alignment: .leading, spacing: 6) {
                            Text("МОЯ ПАПКА").font(.caption.weight(.medium)).opacity(0.75)
                            Text(folder.name.isEmpty ? "Новая папка" : folder.name).font(.title2.bold()).lineLimit(1)
                            Text("Чатов: \(folder.chats.count)").font(.subheadline).opacity(0.8)
                        }
                        Spacer(minLength: 0)
                    }.foregroundColor(.white).padding(20)
                        .background(LinearGradient(colors: [Color(hex: 0x48336F), Color(hex: 0x8065C1)], startPoint: .topLeading,endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 25))
                    Text("Название папки").font(.headline)
                    TextField("Например, Работа", text: $folder.name).padding(14).background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(["Работа", "Друзья", "Учёба", "Семья"], id: \.self) { name in
                                Button { folder.name = name } label: { Text(name).font(.subheadline).padding(.horizontal,14).frame(height: 38).lumoGlass(Capsule(),interactive: true) }.buttonStyle(BouncyButtonStyle(glass: false))
                            }
                        }
                    }
                    Text("Значок папки").font(.headline)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 10) {
                        ForEach(FolderStore.icons, id: \.self) { ic in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                withAnimation(.spring(response: 0.28,dampingFraction: 0.76)) { folder.icon = ic }
                            } label: {
                                Image(systemName: ic).font(.system(size: 20,weight: .semibold)).foregroundColor(folder.icon == ic ? .white : Theme.text)
                                    .frame(maxWidth: .infinity).frame(height: 46)
                                    .background(folder.icon == ic ? Theme.a1 : Theme.panel,in: RoundedRectangle(cornerRadius: 13))
                                    .contentShape(Rectangle())
                            }.buttonStyle(BouncyButtonStyle(glass: false))
                        }
                    }
                    Text("Чаты в папке").font(.headline)
                    VStack(spacing: 0) {
                        Button { picking = true } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill").font(.title2).foregroundColor(Theme.a1)
                                Text("Добавить чаты").foregroundColor(Theme.text)
                                Spacer(); Text("\(folder.chats.count)").foregroundColor(Theme.muted)
                                Image(systemName: "chevron.right").foregroundColor(Theme.muted)
                            }.padding(14).contentShape(Rectangle())
                        }.buttonStyle(RowButtonStyle())
                        ForEach(model.chats.filter { folder.chats.contains($0.id) }) { item in
                            Divider().padding(.leading, 14)
                            HStack(spacing: 11) {
                                AvatarView(name: item.displayName,url: item.displayAvatar,color: item.displayColor,size: 38)
                                Text(item.displayName).lineLimit(1)
                                Spacer()
                                Button { folder.chats.removeAll { $0 == item.id } } label: {
                                    Image(systemName: "xmark").foregroundColor(Theme.muted).frame(width: 36,height: 36).contentShape(Rectangle())
                                }.accessibilityLabel("Убрать чат из папки")
                            }.padding(10)
                        }
                    }.background(Theme.panel,in: RoundedRectangle(cornerRadius: 20))
                    if !isNew {
                        Button(role: .destructive) { confirmDelete = true } label: { Label("Удалить папку", systemImage: "trash").frame(maxWidth: .infinity).padding(14).contentShape(Rectangle()) }
                    }
                }.padding(16).foregroundColor(Theme.text)
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    var f = folder
                    f.name = f.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    if f.name.isEmpty { f.name = "Папка" }
                    withAnimation(.spring(response: 0.3,dampingFraction: 0.8)) { FolderStore.shared.save(f) }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onSaved(f.id); dismiss()
                } label: {
                    Text(isNew ? "Создать папку" : "Сохранить").font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(minHeight: 52).lumoGlass(Capsule(),interactive: true,tint: Theme.a1)
                }.buttonStyle(BouncyButtonStyle(glass: false)).padding(16).background(Theme.bg)
            }
            .background(Theme.bg)
            .navigationTitle(isNew ? "Новая папка" : "Изменить папку").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark",label: "Закрыть") { dismiss() } } }
            .sheet(isPresented: $picking) { FolderChatPicker(ids: $folder.chats).environmentObject(model) }
            .confirmationDialog("Удалить папку? Переписки сохранятся.",isPresented: $confirmDelete,titleVisibility: .visible) {
                Button("Удалить папку",role: .destructive) { FolderStore.shared.delete(folder.id); dismiss() }
            }
        }
    }
}

struct FolderChatPicker: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Binding var ids: [String]
    @State private var q = ""
    @State private var filter: ChatFolder = .all
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                SearchField(placeholder: "Поиск чатов",text: $q).padding(.horizontal,16)
                Picker("Тип",selection: $filter) {
                    ForEach(ChatFolder.allCases,id: \.self) { f in Text(f.title).tag(f) }
                }.pickerStyle(.segmented).padding(.horizontal,16)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(model.chats.filter { item in
                            let typeOK = filter == .all || (filter == .privateChats && item.isPrivate) || (filter == .groups && item.type == "group") || (filter == .channels && item.isChannel)
                            return typeOK && (q.isEmpty || item.displayName.localizedCaseInsensitiveContains(q))
                        }) { item in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                if ids.contains(item.id) { ids.removeAll { $0 == item.id } } else { ids.append(item.id) }
                            } label: {
                                HStack(spacing: 12) {
                                    AvatarView(name: item.displayName,url: item.displayAvatar,color: item.displayColor,size: 44)
                                    Text(item.displayName).foregroundColor(Theme.text).lineLimit(1)
                                    Spacer()
                                    Image(systemName: ids.contains(item.id) ? "checkmark.circle.fill" : "circle").font(.title3).foregroundColor(ids.contains(item.id) ? Theme.a1 : Theme.muted)
                                }.padding(12).background(ids.contains(item.id) ? Theme.a1.opacity(0.13) : Theme.panel,in: RoundedRectangle(cornerRadius: 16)).contentShape(Rectangle())
                            }.buttonStyle(RowButtonStyle())
                        }
                    }.padding(.horizontal,16)
                }
                Button { dismiss() } label: {
                    Text("Готово · \(ids.count)").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 52).lumoGlass(Capsule(),interactive: true,tint: Theme.a1)
                }.buttonStyle(BouncyButtonStyle(glass: false)).padding(16)
            }.background(Theme.bg).navigationTitle("Добавить чаты").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark",label: "Закрыть") { dismiss() } } }
        }
    }
}

struct FolderManagementView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = FolderStore.shared
    @State private var editing: FolderStore.Folder?
    var body: some View {
        NavigationStack {
            List {
                Section("Стандартные папки") {
                    ForEach(ChatFolder.allCases.filter { $0 != .all },id: \.self) { f in
                        Toggle(f.title,isOn: Binding(get: { store.visible(f) },set: { store.setVisible(f,$0) })).tint(Theme.a1)
                    }
                }
                Section("Мои папки") {
                    ForEach(store.folders) { f in
                        Button { editing = f } label: {
                            HStack { Image(systemName: f.icon).foregroundColor(Theme.a1); Text(f.name).foregroundColor(Theme.text); Spacer(); Text("\(f.chats.count)").foregroundColor(Theme.muted) }
                        }
                    }.onMove { store.move(from: $0,to: $1) }
                }
            }.scrollContentBackground(.hidden).background(Theme.bg)
                .navigationTitle("Папки чатов").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark",label: "Закрыть") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { EditButton() } }
                .sheet(item: $editing) { f in FolderEditor(folder: f,isNew: false).environmentObject(model) }
        }
    }
}

/// Архив: чаты, убранные из общего списка
struct ArchiveView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var store = FolderStore.shared
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    let list = model.chats.filter { store.archived.contains($0.id) }
                    if list.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "archivebox").font(.system(size: 44)).foregroundColor(Theme.muted)
                            Text("Архив пуст").font(.headline)
                            Text("Смахните чат влево и нажмите «В архив», чтобы убрать его сюда").font(.subheadline).foregroundColor(Theme.muted)
                                .multilineTextAlignment(.center).padding(.horizontal, 40)
                        }
                        .padding(.top, 80)
                    }
                    ForEach(list) { c in
                        Button { dismiss(); model.path.append(c.id) } label: { ChatRow(chat: c) }
                            .buttonStyle(RowButtonStyle())
                            .contextMenu {
                                Button { withAnimation { store.setArchived(c.id, false) } } label: { Label("Вернуть из архива", systemImage: "tray.and.arrow.up") }
                            }
                    }
                }
                .padding(.horizontal, 8)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Архив").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { dismiss() } } }
        }
    }
}
