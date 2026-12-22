import SwiftUI
import AVKit
import PhotosUI
import CoreImage

/// Кольцо вокруг аватара истории (цветное — есть новые)
struct StoryRing: View {
    let unseen: Bool
    let mine: Bool
    var body: some View {
        Circle().strokeBorder(
            unseen || mine
                ? AnyShapeStyle(AngularGradient(colors: mine ? [Theme.a1, Theme.a2, Theme.a1] : [Theme.a1, Color(hex: 0xB49AFF), Theme.a2, Theme.a1], center: .center))
                : AnyShapeStyle(Theme.line),
            lineWidth: 3)
    }
}

struct StoriesBar: View {
    @EnvironmentObject var model: AppModel
    let open: (String) -> Void
    let add: () -> Void
    var menu: ((String) -> Void)? = nil

    var body: some View {
        let mine = model.stories.first { $0.userId == model.myId }
        let others = model.stories.filter { $0.userId != model.myId }.sorted { $0.unseen && !$1.unseen }
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 13) {
                VStack(spacing: 6) {
                    ZStack(alignment: .bottomTrailing) {
                        Button { if mine != nil, let id = model.myId { open(id) } else { add() } } label: {
                            AvatarView(name: model.me?.name ?? "", url: model.me?.avatarURL, color: model.me?.color ?? 0, size: 58)
                                .padding(4)
                                .overlay(Circle().strokeBorder(Theme.a1.opacity(0.65), style: StrokeStyle(lineWidth: 2, dash: mine == nil ? [5, 4] : [])))
                                .overlay { SeasonalStoryRing() }
                        }.buttonStyle(.plain)
                        Button { add() } label: {
                            Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                                .frame(width: 25, height: 25).background(Circle().fill(Theme.a1))
                                .overlay(Circle().strokeBorder(Theme.bg, lineWidth: 2))
                        }.buttonStyle(.plain).accessibilityLabel("Добавить историю")
                    }
                    Text("Мои истории").font(.system(size: 11, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1)
                    Text(mine == nil ? "Добавить" : "Посмотреть").font(.system(size: 10)).foregroundColor(Theme.a1)
                }.frame(width: 80)
                    .contextMenu {
                        Button { add() } label: { Label("Добавить историю", systemImage: "plus") }
                        if let m = menu {
                            Button { m("posts") } label: { Label("Опубликованные истории", systemImage: "square.grid.3x3") }
                            Button { m("archive") } label: { Label("Архив историй", systemImage: "archivebox") }
                        }
                    }
                ForEach(others) { g in
                    Button { open(g.userId) } label: {
                        VStack(spacing: 6) {
                            AvatarView(name: g.name, url: g.avatarURL, color: g.color, size: 58)
                                .padding(4)
                                .overlay(StoryRing(unseen: g.unseen, mine: false))
                            Text(g.name.split(separator: " ").first.map(String.init) ?? g.name)
                                .font(.system(size: 12, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1)
                            Text(g.unseen ? "Новое" : "Просмотрено").font(.system(size: 10)).foregroundColor(g.unseen ? Theme.a1 : Theme.muted)
                        }.frame(width: 78)
                    }.buttonStyle(.plain)
                }
                if others.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Поделись моментом").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.text)
                        Text("Истории друзей появятся здесь").font(.system(size: 12)).foregroundColor(Theme.muted)
                    }.frame(height: 84).padding(.horizontal, 5)
                }
            }.padding(.horizontal, 14).padding(.top, 5).padding(.bottom, 8)
        }
    }
}

/// Просмотр историй: полоски сверху, касание слева/справа — назад/вперёд, удержание — пауза, вниз — закрыть
struct StoryViewer: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let startUser: String
    var startId: Int? = nil

    @State private var orderedIDs: [String] = []
    @State private var shareItem: StoryItem?
    @State private var addingStory=false
    @State private var ownArchive=false
    @State private var ownMenu=false
    @State private var sendingReply = false
    @State private var gi = 0
    @State private var ii = 0
    @State private var progress: Double = 0
    @State private var paused = false
    @State private var manualPause = false
    @State private var entered = false
    @State private var closing = false
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var reply = ""
    @State private var player: AVPlayer?
    @State private var loadTask: Task<Void, Never>?
    @State private var loaded = false
    @State private var dragY: CGFloat = 0
    @State private var viewers: ViewersList?
    @State private var confirmDelete = false
    @FocusState private var replyFocused: Bool
    private let tick = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    private var groups: [StoryGroup] { orderedIDs.isEmpty ? model.stories : orderedIDs.compactMap { id in model.stories.first { $0.userId == id } } }
    private var group: StoryGroup? { groups.indices.contains(gi) ? groups[gi] : nil }
    private var item: StoryItem? { group.flatMap { $0.items.indices.contains(ii) ? $0.items[ii] : nil } }
    private var mine: Bool { group?.userId == model.myId }
    @State private var postMenu=false
    @State private var joinSource:StorySource?
    private var isPaused: Bool { postMenu || joinSource != nil || paused || manualPause || replyFocused || viewers != nil || confirmDelete || closing || shareItem != nil || sendingReply || addingStory || ownArchive || ownMenu }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let s = item {
                VStack(spacing: 0) {
                ZStack {
                Color(white: 0.075)
                GeometryReader { geo in storyContent(s,geo) }
                postButton(s)
                VStack(spacing: 10) {
                    HStack(spacing: 4) {
                        ForEach(Array((group?.items ?? []).enumerated()), id: \.offset) { k, _ in
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.3))
                                    Capsule().fill(Color.white)
                                        .frame(width: geo.size.width * CGFloat(k < ii ? 1 : k == ii ? progress : 0))
                                }
                            }
                            .frame(height: 3)
                        }
                    }
                    HStack(spacing: 10) {
                        Group {
                        AvatarView(name: group?.name ?? "", url: group?.avatarURL, color: group?.color ?? 0, size: 38)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(mine ? "Моя история" : (group?.name ?? "")).font(.subheadline.weight(.bold)).foregroundColor(.white)
                            Text(ago(s.createdAt)).font(.caption).foregroundColor(.white.opacity(0.85))
                        }
                        }.contentShape(Rectangle()).onTapGesture{profile(s.userId)}
                        Spacer()
                        Button { manualPause.toggle() } label: {
                            Image(systemName: manualPause ? "play.fill" : "pause.fill").font(.system(size: 15, weight: .semibold)).foregroundColor(.white).frame(width: 40, height: 40).background(Circle().fill(.white.opacity(0.13)))
                        }.buttonStyle(BouncyButtonStyle(drop: true))
                        if mine {
                            Button { paused = true; confirmDelete = true } label: {
                                Image(systemName: "trash").foregroundColor(.white).frame(width: 40, height: 40)
                            }
                        }
                        Button { closeFlow() } label: {
                            Image(systemName: "xmark").font(.headline).foregroundColor(.white).frame(width: 40, height: 40).background(Circle().fill(Color.white.opacity(0.14)))
                        }
                    }
                    .padding(8)
                    .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 20))
                    Spacer()
                    if !s.caption.isEmpty {
                        Text(s.caption).font(.system(size: 16)).foregroundColor(.white).multilineTextAlignment(.center)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom))
                    }
                }
                .padding(.horizontal, 10).padding(.top, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                footer(s).padding(.horizontal, 10).padding(.top, 12).background(Color.black)
                }
            }
        }
        .mask(RoundedRectangle(cornerRadius: dragY > 0 ? 28 : 0, style: .continuous).ignoresSafeArea())
        .scaleEffect(reducedMotion ? 1 : (entered ? 1 - min(0.18, dragY / 1400) : 0.91))
        .opacity(entered ? 1 : 0)
        .offset(y: reducedMotion ? 0 : dragY)
        .background(StoryClearBackground())
        .onAppear {
            withAnimation(reducedMotion ? nil : .spring(response: 0.38, dampingFraction: 0.87)) { entered = true }
            orderedIDs = model.stories.map(\.userId)
            gi = groups.firstIndex { $0.userId == startUser } ?? 0
            if let id = startId {
                guard let index = group?.items.firstIndex(where: { $0.id == id }) else { model.say("История больше недоступна"); dismiss(); return }
                ii = index
            } else if let g = group, g.userId != model.myId { ii = g.items.firstIndex { !$0.seen } ?? 0 }
            show()
        }
        .alert("Открыть публикацию?",isPresented:Binding(get:{joinSource != nil},set:{if !$0 {joinSource=nil}}),presenting:joinSource){ src in
            Button("Подписаться и перейти"){Task{await model.join(src.chat);if model.chat(src.chat) != nil {go(src)}}}
            Button("Отмена",role:.cancel){}
        }message:{_ in Text("Для перехода нужно подписаться на канал.")}
        .onReceive(tick) { _ in step() }
        .onChange(of: isPaused) { value in if value { player?.pause() } else { player?.play() } }
        .onDisappear { loadTask?.cancel(); loadTask = nil; player?.pause(); player = nil }
        .sheet(item: $shareItem) { item in StoryForwardSheet(story:item).environmentObject(model).presentationDetents([.fraction(0.72),.large]).presentationDragIndicator(.visible) }
        .fullScreenCover(isPresented:$addingStory){AddStoryView().environmentObject(model)}
        .sheet(isPresented:$ownArchive){StoryArchiveView(postsOnly:false).environmentObject(model)}
        .sheet(item: $viewers, onDismiss: { paused = false }) { v in
            ViewersSheet(profile:profile,rows:v.rows)
        }
        .confirmationDialog("Удалить эту историю?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                if let s = item { Task { await model.deleteStory(s); if model.stories.first(where: { $0.userId == model.myId }) == nil { dismiss() } else { ii = 0; show() } } }
            }
            Button("Отмена", role: .cancel) { paused = false }
        }
        .preferredColorScheme(.dark)
    }

    private func storyContent(_ s:StoryItem,_ geo:GeometryProxy)->some View {
                Group {
                    if s.noShot && !mine { ScreenShield { media(s) } } else { media(s) }
                }
                    .id(s.id)
                    .transition(.opacity)
                    .animation(reducedMotion ? nil : .easeInOut(duration: 0.18), value: s.id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            paused = true
                            if v.translation.height > 0 && v.translation.height > abs(v.translation.width) { dragY = v.translation.height }
                        }
                        .onEnded { v in
                            paused = false
                            if mine && v.translation.height < -65 && abs(v.translation.height)>abs(v.translation.width) { Task { viewers=ViewersList(rows:await model.storyViewers(s)) }; return }
                            if dragY > 0 && (v.translation.height > 90 || v.predictedEndTranslation.height > 280) { closeFlow(); return }
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) { dragY = 0 }
                            if abs(v.translation.width) > 70 && abs(v.translation.width) > abs(v.translation.height) {
                                v.translation.width < 0 ? nextGroup() : prevGroup()
                            } else if abs(v.translation.width) < 12 && abs(v.translation.height) < 12 {
                                if postMenu {postMenu=false;return}
                                if let src=s.repost {
                                    let w=min(geo.size.width,geo.size.height*9/16),h=w*16/9
                                    let dx=v.location.x-geo.size.width/2-(src.x-0.5)*w
                                    let dy=v.location.y-geo.size.height/2-(src.y-0.5)*h
                                    let a=src.angle * .pi / 180
                                    if abs(dx*cos(a)+dy*sin(a))<=w*src.w/2 && abs(dy*cos(a)-dx*sin(a))<=h*src.h/2 {
                                        withAnimation(.spring(response:0.24,dampingFraction:0.84)){postMenu=true};return
                                    }
                                }
                                if v.location.x < UIScreen.main.bounds.width / 3 { prev() } else { next() }
                            }
                        })
    }
    @ViewBuilder private func postButton(_ s:StoryItem)->some View {
                if postMenu,let src=s.repost {
                    Button {
                        postMenu=false
                        if model.chat(src.chat) != nil { go(src) } else {joinSource=src}
                    }label:{
                        Label("Перейти к сообщению",systemImage:"arrow.up.right.circle.fill").font(.headline).padding().foregroundColor(Theme.text).background(.regularMaterial,in:Capsule())
                    }.transition(.scale.combined(with:.opacity)).zIndex(2)
                }
    }
    private func go(_ src:StorySource){
        guard model.chat(src.chat)?.isChannel == true else {model.say("Пост недоступен");return}
        dismiss()
        model.storyTarget=src
        model.open(src.chat)
    }
    private func profile(_ uid:String){
        viewers=nil;dismiss()
        if uid == model.myId {model.tab = .settings}
        else {Task{await model.openProfile(uid)}}
    }
    private func closeFlow() {
        guard !closing else { return }
        closing = true; loadTask?.cancel(); player?.pause()
        if reducedMotion { dismiss(); return }
        withAnimation(.easeOut(duration: 0.22)) { entered = false }
        Task { try? await Task.sleep(nanoseconds: 220_000_000); dismiss() }
    }

    @ViewBuilder private func media(_ s: StoryItem) -> some View {
        if s.kind == "video" {
            if let p = player { PlayerLayerView(player: p, fill: false) }
            else { ProgressView().tint(.white) }
        } else if let u = URL(string: s.mediaURL) {
            CachedImage(url: u) { img in img.resizable().scaledToFit() } placeholder: { ProgressView().tint(.white) }
        }
    }

    @ViewBuilder private func footer(_ s: StoryItem) -> some View {
        HStack(spacing: 8) {
            if mine {
                Button {
                    paused = true
                    Task { viewers = ViewersList(rows: await model.storyViewers(s)) }
                } label: {
                    Label("\(s.views) просмотров", systemImage: "eye").font(.subheadline.weight(.bold)).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 10).background(Capsule().fill(Color.white.opacity(0.15)))
                }
                Spacer(minLength:0)
                if !s.noShot {Button{shareItem=s}label:{Image(systemName:"arrowshape.turn.up.right").font(.title3).frame(width:40,height:40).lumoGlass(Circle(),interactive:true)}.buttonStyle(BouncyButtonStyle(drop:true))}
                Button{addingStory=true}label:{Image(systemName:"plus").font(.title3).frame(width:40,height:40).lumoGlass(Circle(),interactive:true)}.buttonStyle(BouncyButtonStyle(drop:true))
                Menu {Button("Архив историй",systemImage:"archivebox"){ownArchive=true};Button("Удалить",systemImage:"trash",role:.destructive){confirmDelete=true}}label:{Image(systemName:"ellipsis").font(.title3).frame(width:40,height:40).lumoGlass(Circle(),interactive:true)}
            } else {
                TextField("Ответить сообщением…", text: $reply)
                    .focused($replyFocused)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).frame(height: 44)
                    .background(Color(white:0.13), in: Capsule())
                    .onChange(of: replyFocused) { f in paused = f }
                    .onSubmit { sendReply(s) }
                if reply.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
                    if !s.noShot {
                        Button { shareItem = s } label: {
                            Image(systemName:"arrowshape.turn.up.right").font(.system(size:25,weight:.regular)).foregroundColor(.white).frame(width:42,height:44)
                        }.buttonStyle(BouncyButtonStyle(drop:true)).accessibilityLabel("Переслать историю")
                    }
                } else {
                    Button { sendReply(s) } label: {
                        Image(systemName:"arrow.up").font(.headline).foregroundColor(.white).frame(width:42,height:42).background(Theme.accent,in:Circle())
                    }.disabled(sendingReply).buttonStyle(BouncyButtonStyle(drop:true))
                }
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    Task { await model.reactStory(s) }
                } label: {
                    Image(systemName: s.liked ? "heart.fill" : "heart").font(.title3)
                        .foregroundColor(s.liked ? Color(hex: 0xff3b5c) : .white)
                        .frame(width: 44, height: 44)
                        .scaleEffect(s.liked ? 1.12 : 1)
                        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: s.liked)
                }

            }
        }
        .padding(.bottom, 12)
    }

    private func sendReply(_ s: StoryItem) {
        let t = reply.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty, !sendingReply else { return }
        sendingReply = true
        Task {
            let ok = await model.replyStory(s, text: t)
            if ok { reply = ""; replyFocused = false }
            sendingReply = false
        }
    }

    private func ago(_ d: Date) -> String {
        let m = Int(Date().timeIntervalSince(d) / 60)
        if m < 1 { return "только что" }
        if m < 60 { return "\(m) мин назад" }
        if m < 60 * 24 { return "\(m / 60) ч назад" }
        let dd = m / (60 * 24)
        return dd == 1 ? "вчера" : "\(dd) дн. назад"
    }

    private func show() {
        postMenu=false
        progress = 0
        loaded = false
        loadTask?.cancel(); loadTask = nil
        player?.pause()
        player = nil
        guard let s = item else { return }
        model.viewStory(s)
        if s.kind == "video", let u = URL(string: s.mediaURL) {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            // видео скачивается один раз и потом играет с телефона
            loadTask = Task {
                let lu = await MediaCache.shared.fetch(u)
                guard !Task.isCancelled, !closing, item?.id == s.id else { return }
                let p = AVPlayer(url: lu)
                player = p
                if !isPaused { p.play() }
                loaded = true
            }
            return
        }
        loaded = true
    }

    private func step() {
        guard loaded, !isPaused, let s = item else {
            if isPaused { player?.pause() }
            return
        }
        if s.kind == "video", let p = player {
            if p.timeControlStatus != .playing && p.currentItem?.status == .readyToPlay { p.play() }
            let d = p.currentItem?.duration.seconds ?? 0
            if d.isFinite && d > 0 {
                progress = min(1, p.currentTime().seconds / d)
                if progress >= 0.999 { next() }
            }
        } else {
            progress += 0.05 / 5
            if progress >= 1 { next() }
        }
    }

    private func next() {
        guard let g = group else { closeFlow(); return }
        if ii < g.items.count - 1 { ii += 1; show() } else { nextGroup() }
    }

    private func prev() {
        if ii > 0 { ii -= 1; show() } else if gi > 0 { gi -= 1; ii = 0; show() } else { progress = 0; player?.seek(to: .zero) }
    }

    private func nextGroup() {
        if gi < groups.count - 1 {
            gi += 1
            let g = groups[gi]
            ii = g.userId == model.myId ? 0 : (g.items.firstIndex { !$0.seen } ?? 0)
            show()
        } else { closeFlow() }
    }

    private func prevGroup() {
        if gi > 0 { gi -= 1; ii = 0; show() }
    }
}

struct ViewersList: Identifiable {
    let id = UUID()
    let rows: [JSON]
}

struct ViewersSheet: View {
    var profile: (String)->Void = {_ in}
    let rows: [JSON]
    var body: some View {
        NavigationStack {
            List {
                if rows.isEmpty {
                    Text("Пока никто не посмотрел").foregroundColor(Theme.muted)
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { _, v in
                    HStack(spacing: 12) {
                        AvatarView(name: v.str("name") ?? "", url: v.str("avatar_url"), color: v.int("color") ?? 0, size: 40)
                        VStack(alignment: .leading) {
                            Text(v.str("name") ?? "").font(.headline)
                            Text(Fmt.clock(v.date("viewed_at"))).font(.caption).foregroundColor(Theme.muted)
                        }
                        Spacer()
                        if let r = v.str("reaction") { Text(r).font(.title3) }
                    }.contentShape(Rectangle()).onTapGesture{if let uid=v.str("user_id") ?? v.str("viewer_id") ?? v.str("id"){profile(uid)}}
                    .listRowBackground(Theme.panel2)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle("Просмотры")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}

/// Новая история: фото или видео до 60 секунд, подпись
struct AddStoryView: View {
    @State private var draftPost:StoryPostDraft?
    init(repost:StoryPostDraft? = nil) {
        _image=State(initialValue:repost?.layer)
        _data=State(initialValue:repost?.layer.pngData())
        _draftPost=State(initialValue:repost)
        var initial=StoryPhotoDesign()
        initial.wall=repost?.wall
        _design=State(initialValue:initial)
    }
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var storyGallery = GalleryModel()
    @State private var galleryLoading = false
    @State private var pick: PhotosPickerItem?
    @State private var data: Data?
    @State private var image: UIImage?
    @State private var videoURL: URL?
    @State private var isVideo = false
    @State private var caption = ""
    @State private var hours = 24
    @State private var choice = "all"
    @State private var excl: Set<String> = []
    @State private var sel: Set<String> = []
    @State private var pinned = true
    @State private var shots = true
    @State private var share = false
    @State private var muted = false
    @State private var editPlayer: AVPlayer?
    @FocusState private var captionFocused: Bool
    @State private var busy = false
    @State private var duration: Double = 0
    @State private var videoOptions = StoryVideoOptions()
    @State private var videoPanel = false
    @State private var creativeSheet=false
    @State private var cleanPreview=false
    @GestureState private var holdingPreview=false
    @State private var clipPick: PhotosPickerItem?
    @State private var musicPick = false
    @StateObject private var cam = StoryCam()
    @State private var videoMode = false
    @State private var grid = false
    @State private var secs = 0
    @State private var cameraOpen = false
    @State private var design = StoryPhotoDesign()
    @State private var layers:[StoryLayer]=[]
    @State private var selectedLayer:UUID?
    @State private var editingLayer:UUID?
    @State private var drawing = false
    @State private var tool: String?
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    var body: some View {
        Group {
            if data != nil { editorView.transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .center))) }
            else if cameraOpen { cameraView.transition(.opacity) }
            else { startView.transition(.opacity) }
        }
        .animation(reducedMotion ? nil : .spring(response: 0.36, dampingFraction: 0.88), value: data == nil)
        .animation(reducedMotion ? nil : .easeInOut(duration: 0.2), value: cameraOpen)
        .onChange(of: pick) { item in
            guard let item = item else { return }
            Task { await load(item) }
        }
        .onChange(of: clipPick) { item in
            guard let item else { return }
            Task {
                guard videoOptions.clips.count < 5, let bytes = try? await item.loadTransferable(type: Data.self), bytes.count <= 60*1024*1024 else { model.say("Не удалось добавить фрагмент"); return }
                let video = item.supportedContentTypes.contains { $0.conforms(to: .movie) }
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("lumo-story-\(UUID().uuidString)." + (video ? "mov" : "jpg"))
                do {
                    if video { try bytes.write(to:url) }
                    else { guard let img=UIImage(data:bytes),let jpeg=img.jpegData(compressionQuality:0.87) else { throw CocoaError(.fileReadCorruptFile) }; try jpeg.write(to:url) }
                    videoOptions.clips.append(StoryVideoClip(url:url,photo:!video))
                } catch { model.say("Не удалось добавить фрагмент") }
                clipPick=nil
            }
        }
        .fileImporter(isPresented:$musicPick,allowedContentTypes:[.audio]) { result in
            if case .success(let url)=result {
                let allowed=url.startAccessingSecurityScopedResource()
                defer { if allowed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let target=FileManager.default.temporaryDirectory.appendingPathComponent("lumo-music-\(UUID().uuidString)." + url.pathExtension)
                    try FileManager.default.copyItem(at:url,to:target)
                    videoOptions.music=target
                } catch { model.say("Не удалось открыть аудио") }
            }
        }
    }

    private var startView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { circleBtn("camera.fill") { videoMode=false;cameraOpen=true }; Spacer(); Text("Новая история").font(.headline); Spacer(); circleBtn("xmark"){dismiss()} }
            HStack { Text("Недавние").font(.headline);Spacer(); PhotosPicker(selection:$pick,matching:.any(of:[.images,.videos])){Image(systemName:"photo.on.rectangle").font(.headline)} }
            if galleryLoading { ProgressView().tint(.white).frame(maxWidth:.infinity) }
            ScrollView {
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:2),count:3),spacing:2){
                    ForEach(storyGallery.assets,id:\.localIdentifier){ asset in
                        Color.clear.aspectRatio(1,contentMode:.fit).overlay{GridThumb(asset:asset)}.clipped()
                            .overlay(alignment:.bottomTrailing){if asset.mediaType == .video {Text(Fmt.duration(asset.duration)).font(.caption2.bold()).padding(4).background(.black.opacity(0.55),in:Capsule()).padding(4)}}
                            .contentShape(Rectangle()).onTapGesture{
                                guard !galleryLoading else{return};galleryLoading=true
                                Task {
                                    let parts=await AttachLoader.parts([asset]){model.say($0)}
                                    defer{galleryLoading=false}
                                    guard let part=parts.first else{return}
                                    if asset.mediaType == .video {
                                        let u=FileManager.default.temporaryDirectory.appendingPathComponent("story-"+UUID().uuidString+".mov")
                                        do{try part.data.write(to:u);await ingestVideo(u)}catch{model.say("Не удалось открыть видео")}
                                    }else if let img=UIImage(data:part.data){image=img;data=part.data;isVideo=false}
                                }
                            }
                    }
                }
                if storyGallery.assets.isEmpty {PhotosPicker(selection:$pick,matching:.any(of:[.images,.videos])){Label("Выбрать фото или видео",systemImage:"photo").padding(20)}}
            }.frame(maxHeight:.infinity)
            if StoryVideoDraft.exists(model.myId) {
                Button {
                    if let draft=StoryVideoDraft.load(model.myId),let bytes=try? Data(contentsOf:draft.source) {
                        videoURL=draft.source;isVideo=true;duration=draft.duration;videoOptions=draft.options;layers=draft.options.resolvedLayers;caption=draft.caption;muted=draft.muted;data=bytes
                    } else { model.say("Не удалось открыть черновик") }
                } label: { Label("Продолжить черновик видео",systemImage:"clock.arrow.circlepath").font(.headline).frame(maxWidth:.infinity).padding(14).background(StoryUI.panel,in:RoundedRectangle(cornerRadius:18)) }
                    .buttonStyle(BouncyButtonStyle(drop:true))
            }
            Button {
                let img = StoryPhotoDesign.textBackground()
                image = img; data = img.jpegData(compressionQuality: 0.9); isVideo = false
                design = StoryPhotoDesign(); addLayer(text:"Мой момент",sticker:false)
            } label: {
                Label("Создать текстовую историю", systemImage: "textformat").font(.headline).frame(maxWidth: .infinity).padding(17)
                    .background(Theme.accent, in: Capsule())
            }.buttonStyle(BouncyButtonStyle(drop: true))
        }.padding(16).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.top).foregroundColor(.white).background(StoryUI.bg.ignoresSafeArea()).preferredColorScheme(.dark).task{await storyGallery.load()}
    }
    private func startTile(_ icon: String, _ name: String) -> some View {
        VStack(spacing: 12) { Image(systemName: icon).font(.system(size: 26, weight: .semibold)); Text(name).font(.caption.weight(.semibold)) }
            .foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 110)
            .background(StoryUI.panel, in: RoundedRectangle(cornerRadius: 23))
            .overlay(RoundedRectangle(cornerRadius: 23).strokeBorder(.white.opacity(0.12)))
    }

    // MARK: камера (ФОТО / ВИДЕО, сетка, вспышка, галерея, переворот)

    private func circleBtn(_ icon: String, on: Bool = false, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundColor(on ? .black : .white)
                .frame(width: 46, height: 46).background(Circle().fill(on ? Color.white : Color.black.opacity(0.35)))
        }
    }

    private var cameraView: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28).fill(Color(white: 0.1))
                    CameraPreview(session: cam.session).clipShape(RoundedRectangle(cornerRadius: 28))
                    if grid {
                        Canvas { ctx, sz in
                            var p = Path()
                            for i in 1...2 {
                                let x = sz.width * CGFloat(i) / 3, y = sz.height * CGFloat(i) / 3
                                p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: sz.height))
                                p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: sz.width, y: y))
                            }
                            ctx.stroke(p, with: .color(.white.opacity(0.45)), lineWidth: 1)
                        }
                        .allowsHitTesting(false)
                    }
                    VStack {
                        HStack(spacing: 10) {
                            if cam.recording {
                                Text(String(format: "%d:%02d", secs / 60, secs % 60)).font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                    .padding(.horizontal, 10).padding(.vertical, 4).background(Capsule().fill(Color.red))
                            }
                            Spacer()
                            circleBtn("grid", on: grid) { grid.toggle() }
                            circleBtn(cam.flash ? "bolt.fill" : "bolt.slash.fill", on: cam.flash) { cam.flash.toggle(); cam.applyTorch(video: videoMode) }
                            circleBtn("xmark") { cam.stop(); dismiss() }
                        }
                        .padding(12)
                        Spacer()
                    }
                }
                .padding(.top, 4)
                VStack(spacing: 14) {
                    Button { shoot() } label: {
                        ZStack {
                            Circle().stroke(Color.white.opacity(0.55), lineWidth: 4).frame(width: 78, height: 78)
                            Circle().fill(videoMode ? Color.red : Color.white).frame(width: 64, height: 64)
                            if cam.recording { RoundedRectangle(cornerRadius: 5).fill(Color.white).frame(width: 24, height: 24) }
                        }
                    }
                    HStack {
                        PhotosPicker(selection: $pick, matching: .any(of: [.images, .videos])) {
                            Image(systemName: "photo.on.rectangle").font(.system(size: 22)).foregroundColor(.white)
                                .frame(width: 54, height: 54).background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.18)))
                        }
                        Spacer()
                        HStack(spacing: 0) {
                            ForEach([(true, "ВИДЕО"), (false, "ФОТО")], id: \.1) { m in
                                Text(m.1).font(.system(size: 15, weight: .bold)).foregroundColor(videoMode == m.0 ? Color(hex: 0xffd60a) : .white)
                                    .padding(.horizontal, 22).padding(.vertical, 12)
                                    .background(Capsule().fill(videoMode == m.0 ? Color.white.opacity(0.18) : Color.clear))
                                    .onTapGesture { if !cam.recording { videoMode = m.0; cam.applyTorch(video: m.0) } }
                            }
                        }
                        .padding(4).background(Capsule().fill(Color.white.opacity(0.16)))
                        Spacer()
                        Button { if !cam.recording { cam.flip() } } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera").font(.system(size: 22)).foregroundColor(.white)
                                .frame(width: 54, height: 54).background(Circle().fill(Color.white.opacity(0.18)))
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            }
        }
        .task {
            cam.onPhoto = { d in
                if let img = UIImage(data: d), let res = Media.jpeg(img) { image = img; data = res.0; isVideo = false }
            }
            cam.onVideo = { u in Task { await ingestVideo(u) } }
            await cam.start()
        }
        .task(id: cam.recording) {
            secs = 0
            while cam.recording { try? await Task.sleep(nanoseconds: 1_000_000_000); if cam.recording { secs += 1 } }
        }
        .onDisappear { cam.stop() }
        .preferredColorScheme(.dark)
    }

    private func shoot() {
        if videoMode { cam.recording ? cam.stopRecording() : cam.startRecording() }
        else { cam.takePhoto() }
    }

    private func ingestVideo(_ u: URL) async {
        let asset = AVURLAsset(url: u.px)
        let dur = (try? await asset.load(.duration))?.seconds ?? 0
        guard let d = try? Data(contentsOf: u) else { model.say("Не удалось открыть видео"); return }
        if d.count > 60 * 1024 * 1024 { model.say("Видео слишком большое (до 60 МБ)"); return }
        isVideo = true; duration = dur; videoOptions.end=min(dur,60); videoURL = u; data = d
    }

    // MARK: подготовка и публикация (как в Telegram: полноэкранный предпросмотр, подпись, «Далее»)

    private var editorView: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing:6) {
                GeometryReader{g in
                let w=min(g.size.width,g.size.height*9/16)
                let h=w*16/9
                ZStack {
                    RoundedRectangle(cornerRadius: 22).fill(Color(white: 0.08))
                    if let i = image, !isVideo {
                        StoryPhotoCanvas(image: i, design: $design, drawing: drawing)
                            .aspectRatio(9.0 / 16.0, contentMode: .fit)
                    } else if let p = editPlayer { PlayerLayerView(player: p, fill: videoOptions.fillFrame ?? true)
                        .brightness(videoOptions.brightness).contrast(videoOptions.contrast).saturation(videoOptions.saturation) }
                    if cleanPreview || holdingPreview {Image(uiImage:StoryLayer.composite(layers)).resizable().allowsHitTesting(false)}else{StoryLayerCanvas(layers:$layers,selected:$selectedLayer,editing:$editingLayer,enabled:!drawing)}
                }
                .frame(width:w,height:h)
                .simultaneousGesture(MagnificationGesture().onChanged{v in if !isVideo && selectedLayer==nil && !drawing && !cleanPreview {design.gestureZoom=Double(v)}}.onEnded{v in if !isVideo && selectedLayer==nil && !drawing {design.zoom=max(0.35,min(5,design.zoom*Double(v)))};design.gestureZoom=1})
                .simultaneousGesture(RotationGesture().onChanged{v in if !isVideo && selectedLayer==nil && !drawing && !cleanPreview {design.gestureAngle=v.degrees}}.onEnded{v in if !isVideo && selectedLayer==nil && !drawing {design.angle += v.degrees};design.gestureAngle=0})
                .simultaneousGesture(DragGesture(minimumDistance:12).onChanged{v in if !isVideo && selectedLayer==nil && !drawing && !cleanPreview && !holdingPreview {design.gestureOffset=CGPoint(x:v.translation.width/max(1,w),y:v.translation.height/max(1,h))}}.onEnded{_ in if !isVideo && selectedLayer==nil && !drawing && !cleanPreview{design.offset=CGPoint(x:max(-1,min(1,design.offset.x+design.gestureOffset.x)),y:max(-1,min(1,design.offset.y+design.gestureOffset.y)))};design.gestureOffset = .zero})
                .simultaneousGesture(TapGesture(count:2).onEnded{if selectedLayer==nil && !drawing{toggleFrame()}})
                .simultaneousGesture(LongPressGesture(minimumDuration:0.45).sequenced(before:DragGesture(minimumDistance:0)).updating($holdingPreview){value,state,_ in if case .second(true,_) = value,selectedLayer==nil && !drawing{state=true}})
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(alignment: .topTrailing) {
                    if !holdingPreview {HStack(spacing:6){Button{withAnimation(.easeInOut(duration:0.18)){cleanPreview.toggle()}}label:{Image(systemName:cleanPreview ? "eye.slash":"eye").frame(width:36,height:36).background(.black.opacity(0.48),in:Circle())}.accessibilityLabel("Чистый предпросмотр")
                    if !cleanPreview {Button { resetEditor() } label: {
                        Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                            .frame(width: 40, height: 40).background(Circle().fill(Color.black.opacity(0.4)))
                    }
                    }}.padding(9)}
                }
                .overlay(alignment: .topLeading) {
                    if !cleanPreview && !holdingPreview && isVideo {
                        Button { muted.toggle(); editPlayer?.isMuted = muted } label: {
                            Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill").font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(width: 40, height: 40).background(Circle().fill(Color.black.opacity(0.4)))
                        }
                        .padding(12)
                    }
                }
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                }
                if !cleanPreview && !holdingPreview {VStack(spacing:5){
                if selectedLayer != nil {
                    StoryLayerToolbar(layers:$layers,selected:$selectedLayer,editing:$editingLayer)
                        .transition(.scale(scale:0.95,anchor:.top).combined(with:.opacity))
                } else if editingLayer == nil {
                if isVideo {
                    StoryVideoTools(options:$videoOptions, duration:duration, source:videoURL, expanded:$videoPanel,
                        onSeek:{ seconds in editPlayer?.seek(to:CMTime(seconds:seconds,preferredTimescale:600)) },
                        onMusic:{musicPick=true},onSave:{
                            guard let url=videoURL else {return}
                            do { var options=videoOptions;options.layers=layers;options.title="";options.sticker="";try StoryVideoDraft.save(model.myId,source:url,duration:duration,options:options,caption:caption,muted:muted);model.say("Черновик сохранён");dismiss() }
                            catch {model.say("Не удалось сохранить черновик")}
                        },clipPick:$clipPick)
                        .onChange(of:videoOptions.speed){v in editPlayer?.rate=Float(v)}
                        .onChange(of:videoOptions.volume){v in editPlayer?.volume=Float(v)}
                }
                HStack(spacing:12){
                    compactTool("arrow.up.left.and.arrow.down.right","Размер"){toggleFrame()}
                    if !isVideo {compactTool("camera.filters","Фильтры"){tool="filters"};compactTool(drawing ? "checkmark":"pencil.tip",drawing ? "Готово":"Рисовать"){selectedLayer=nil;editingLayer=nil;drawing.toggle()};if drawing{compactTool("arrow.uturn.backward","Отменить"){if !design.strokes.isEmpty{design.strokes.removeLast()}}}}
                    Spacer(minLength:0)
                    Button{creativeSheet=true}label:{Label("Элементы",systemImage:"chevron.up").font(.caption.bold()).padding(8).background(.white.opacity(0.10),in:Capsule())}.buttonStyle(BouncyButtonStyle(drop:true)).simultaneousGesture(DragGesture(minimumDistance:12).onEnded{v in if v.translation.height < -12{creativeSheet=true}})
                }
                HStack(spacing: 8) {
                    TextField("Добавить подпись…", text: $caption, axis: .vertical)
                        .lineLimit(1...2)
                        .focused($captionFocused)
                        .foregroundColor(.white)
                        .padding(.horizontal, 15).padding(.vertical, 9)
                        .background(Color(white:0.17),in:RoundedRectangle(cornerRadius:22))
                        .overlay(RoundedRectangle(cornerRadius:22).strokeBorder(.white.opacity(0.12)))
                    if captionFocused {
                        Button { captionFocused = false } label: {
                            Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundColor(.black)
                                .frame(width: 40, height: 40).background(Circle().fill(Color.white))
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: captionFocused)
                HStack {
                    Spacer()
                    Button { captionFocused = false; editingLayer=nil;selectedLayer=nil;editPlayer?.pause(); share = true } label: {
                        HStack(spacing: 6) {
                            Text("Далее").font(.system(size: 16, weight: .bold))
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold))
                        }
                        .foregroundColor(.white).padding(.horizontal, 20).frame(height: 44)
                        .background(Theme.accent, in: Capsule())
                    }
                    .buttonStyle(BouncyButtonStyle(drop: true, glass: true))
                }
                }
            }
                .padding(.horizontal,6).padding(.bottom,3)}
            }
            .animation(reducedMotion ? nil : .spring(response:0.32,dampingFraction:0.88),value:editingLayer != nil)
            .padding(.horizontal, 6).padding(.top, 4).padding(.bottom, 6)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented:$creativeSheet){VStack(spacing:20){Text("Добавить на историю").font(.title2.bold());LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:16){editorTool("textformat","Текст"){creativeSheet=false;addLayer(text:"Текст",sticker:false)};editorTool("face.smiling","Стикеры"){creativeSheet=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.35){tool="stickers"}};if isVideo {editorTool("music.note","Музыка"){creativeSheet=false;DispatchQueue.main.asyncAfter(deadline:.now()+0.35){musicPick=true}}}};Spacer()}.padding(20).presentationDetents([.medium]).presentationDragIndicator(.visible).preferredColorScheme(.dark)}
        .onAppear { startEditPlayer() }
        .onDisappear { editPlayer?.pause() }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { n in
            if let p = editPlayer, (n.object as? AVPlayerItem) === p.currentItem { p.seek(to:CMTime(seconds:videoOptions.start,preferredTimescale:600)); p.rate=Float(videoOptions.speed) }
        }
        .sheet(isPresented: Binding(get: { tool != nil }, set: { if !$0 { tool = nil } })) {
            if let tool {
                VStack(alignment: .leading, spacing: 18) {
                    Capsule().fill(.white.opacity(0.25)).frame(width: 34, height: 4).frame(maxWidth: .infinity)
                    Text(tool == "text" ? "Текст истории" : tool == "stickers" ? "Стикеры и эмоции" : "Фильтры").font(.title2.bold())
                    if tool == "text" {
                        TextField("Напишите что-нибудь…", text: $design.text, axis: .vertical).lineLimit(1...4).padding(12).background(StoryUI.panel, in: RoundedRectangle(cornerRadius: 15))
                        HStack(spacing: 15) {
                            ForEach(StoryPhotoDesign.colors.indices, id: \.self) { i in
                                Button { design.colorIndex = i } label: {
                                    Circle().fill(Color(uiColor: StoryPhotoDesign.colors[i])).frame(width: 32, height: 32)
                                        .overlay(Circle().strokeBorder(design.colorIndex == i ? Theme.a1 : .white.opacity(0.18), lineWidth: 3))
                                }
                            }
                        }
                        Slider(value: $design.textSize, in: 0.045...0.105).tint(Theme.a1)
                        HStack { ForEach(0..<3) { i in Button { design.alignment = i } label: { Image(systemName: ["text.alignleft","text.aligncenter","text.alignright"][i]).padding(12).background(design.alignment == i ? Theme.a1 : StoryUI.panel, in: RoundedRectangle(cornerRadius: 12)) } } }
                    } else if tool == "stickers" {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5)) {
                            ForEach(["✨","🤍","🌙","❄️","☕","🎄","💜","⭐","🌸","🫶","🎁","🔥","🥰","🌈",""], id: \.self) { emoji in
                                Button { if !emoji.isEmpty { addLayer(text:emoji,sticker:true) }; self.tool = nil } label: { Text(emoji.isEmpty ? "×" : emoji).font(.system(size: 28)).frame(maxWidth: .infinity).frame(height: 48).background(StoryUI.panel, in: RoundedRectangle(cornerRadius: 13)) }
                            }
                        }
                    } else {
                        HStack { ForEach(0..<4) { i in Button { design.filter = i } label: { VStack { if let image { Image(uiImage: image).resizable().scaledToFill().frame(height: 72).clipped().saturation(StoryPhotoDesign.saturation(i)).clipShape(RoundedRectangle(cornerRadius: 12)) }; Text(["Оригинал","Яркий","Моно","Мягкий"][i]).font(.caption2) }.foregroundColor(design.filter == i ? Theme.a1 : .white).frame(maxWidth: .infinity) } } }
                    }
                    Button("Готово") { self.tool = nil }.font(.headline).frame(maxWidth: .infinity).padding(14).background(Theme.accent, in: Capsule())
                }.padding(20).foregroundColor(.white).presentationDetents([.medium, .large]).presentationDragIndicator(.hidden).preferredColorScheme(.dark)
            }
        }
        .sheet(isPresented: $share, onDismiss: { if !busy { editPlayer?.play() } }) {
            StoryShareSheet(choice: $choice, excl: $excl, sel: $sel, pinned: $pinned, shots: $shots, hours: $hours, busy: busy) { publish() }
                .environmentObject(model)
                .presentationDetents([.large])
                .interactiveDismissDisabled(busy)
        }
    }

    private func addLayer(text:String,sticker:Bool) {
        guard layers.count<20 else {model.say("До 20 объектов в истории");return}
        var layer=StoryLayer();layer.text=text;layer.sticker=sticker;layer.y=0.43+Double(layers.count%4)*0.07
        withAnimation(reducedMotion ? nil : .spring(response:0.32,dampingFraction:0.84)){layers.append(layer);selectedLayer=layer.id;editingLayer=nil;drawing=false}
    }
    private func toggleFrame(){withAnimation(.spring(response:0.28,dampingFraction:0.9)){if isVideo {videoOptions.fillFrame = !(videoOptions.fillFrame ?? true)}else{design.fillFrame.toggle();design.zoom=1;design.angle=0;design.offset = .zero;design.gestureOffset = .zero}}}
    private func compactTool(_ icon:String,_ title:String,_ action:@escaping()->Void)->some View{Button(action:action){Image(systemName:icon).font(.system(size:17,weight:.semibold)).frame(width:35,height:35).background(.white.opacity(0.10),in:Circle())}.buttonStyle(BouncyButtonStyle(drop:true)).accessibilityLabel(title)}
    private func editorTool(_ icon: String, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).frame(width: 42, height: 42)
                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
                Text(title).font(.system(size: 10, weight: .medium)).lineLimit(1)
            }.foregroundColor(.white).frame(maxWidth: .infinity)
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private func startEditPlayer() {
        guard isVideo, let v = videoURL else { return }
        let p = AVPlayer(url: v)
        p.isMuted = muted
        p.volume=Float(videoOptions.volume)
        editPlayer = p
        p.seek(to:CMTime(seconds:videoOptions.start,preferredTimescale:600))
        p.rate=Float(videoOptions.speed)
    }

    private func resetEditor() {
        if draftPost != nil { dismiss();return }
        design = StoryPhotoDesign(); layers=[];selectedLayer=nil;editingLayer=nil;drawing = false; tool = nil; cameraOpen = false; videoOptions=StoryVideoOptions(); videoPanel=false
        editPlayer?.pause(); editPlayer = nil
        data = nil; image = nil; videoURL = nil; pick = nil; isVideo = false; caption = ""; muted = false
    }

    private func load(_ item: PhotosPickerItem) async {
        isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) }
        guard let d = try? await item.loadTransferable(type: Data.self) else { model.say("Не удалось открыть файл"); return }
        if isVideo {
            if d.count > 60 * 1024 * 1024 { model.say("Видео слишком большое (до 60 МБ)"); return }
            let u = FileManager.default.temporaryDirectory.appendingPathComponent("story-\(randomId()).mov")
            try? d.write(to: u)
            let asset = AVURLAsset(url: u.px)
            let dur = (try? await asset.load(.duration))?.seconds ?? 0
            guard dur.isFinite && dur>0 else { model.say("Не удалось определить длительность"); return }
            duration = dur
            videoOptions.end = min(dur,60)
            videoURL = u
            data = d
        } else if let img = UIImage(data: d), let res = Media.jpeg(img) {
            image = img
            data = res.0
        }
    }

    private func publish() {
        guard let d = data else { return }
        busy = true
        let (aud, allow): (String, Set<String>) = {
            switch choice {
            case "contacts": return ("contacts", excl)
            case "close": return ("close", [])
            case "only": return ("only", sel)
            default: return excl.isEmpty ? ("all", []) : ("except", excl)
            }
        }()
        var meta: JSON = isVideo ? ["dur": duration] : [:]
        if let post=draftPost {
            guard abs(design.offset.x)<0.5,abs(design.offset.y)<0.5 else {model.say("Переместите пост ближе к центру");busy=false;return}
            let source:JSON=["chat":post.chat,"message":post.message,"x":0.5+design.offset.x,"y":0.5+design.offset.y,"w":post.width*design.zoom,"h":post.height*design.zoom,"angle":design.angle]
            meta["repost"]=source
        }
        if !shots { meta["noshot"] = true }
        var photoDesign = design
        photoDesign.layers=layers
        photoDesign.text="";photoDesign.sticker=""
        Task {
            var payload = d
            var thumb: Data? = nil
            if isVideo, let v = videoURL {
                do {
                    var options=videoOptions;options.layers=layers;options.title="";options.sticker=""
                    let output=try await StoryVideoExport.render(source:v,options:options,muted:muted)
                    defer { try? FileManager.default.removeItem(at:output) }
                    payload=try Data(contentsOf:output)
                    let asset=AVURLAsset(url:output)
                    let seconds=try await asset.load(.duration).seconds
                    guard seconds<=60.5,payload.count<=60*1024*1024 else { throw StoryVideoError.invalidLength }
                    meta["dur"]=seconds
                    thumb=StoryVideoExport.cover(output,at:videoOptions.cover)
                } catch {
                    busy=false;model.say("Не удалось подготовить видео: "+error.localizedDescription);return
                }
            }
            if !isVideo {
                let rendered = await Task.detached(priority: .userInitiated) { photoDesign.render(d) }.value
                guard let rendered else { busy = false; model.say("Не удалось обработать фото"); return }
                payload = rendered
            }
            let ok = await model.addStory(kind: isVideo ? "video" : "image", data: payload, ext: isVideo ? "mov" : "jpg",
                                          contentType: isVideo ? "video/quicktime" : "image/jpeg",
                                          caption: caption, meta: meta, hours: hours, aud: aud, allow: Array(allow),
                                          pinned: pinned, thumb: thumb)
            busy = false
            if ok { if isVideo { StoryVideoDraft.remove(model.myId) };share = false; editPlayer?.pause(); dismiss() }
        }
    }
}

/// Камера для историй: фото и видео, вспышка, переворот
final class StoryCam: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate, AVCaptureFileOutputRecordingDelegate {
    let session = AVCaptureSession()
    private let photoOut = AVCapturePhotoOutput()
    private let movieOut = AVCaptureMovieFileOutput()
    private var position: AVCaptureDevice.Position = .back
    private var device: AVCaptureDevice?
    private var started = false
    @Published var flash = false
    @Published var recording = false
    var onPhoto: ((Data) -> Void)?
    var onVideo: ((URL) -> Void)?

    func start() async {
        guard await AVCaptureDevice.requestAccess(for: .video) else { return }
        _ = await AVCaptureDevice.requestAccess(for: .audio)
        configure()
        if !started {
            started = true
            DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
        } else if !session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
        }
    }

    func stop() {
        if recording { movieOut.stopRecording() }
        applyTorchOff()
        DispatchQueue.global(qos: .userInitiated).async { if self.session.isRunning { self.session.stopRunning() } }
    }

    private func configure() {
        session.beginConfiguration()
        session.sessionPreset = .high
        for i in session.inputs { session.removeInput(i) }
        if let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position), let inp = try? AVCaptureDeviceInput(device: d), session.canAddInput(inp) {
            session.addInput(inp); device = d
        }
        if let a = AVCaptureDevice.default(for: .audio), let inp = try? AVCaptureDeviceInput(device: a), session.canAddInput(inp) { session.addInput(inp) }
        if !session.outputs.contains(photoOut), session.canAddOutput(photoOut) { session.addOutput(photoOut) }
        if !session.outputs.contains(movieOut), session.canAddOutput(movieOut) {
            movieOut.maxRecordedDuration = CMTime(seconds: 60, preferredTimescale: 600)
            session.addOutput(movieOut)
        }
        session.commitConfiguration()
        for o in [photoOut as AVCaptureOutput, movieOut as AVCaptureOutput] {
            if let c = o.connection(with: .video), c.isVideoOrientationSupported { c.videoOrientation = .portrait }
            if let c = o.connection(with: .video), c.isVideoMirroringSupported { c.automaticallyAdjustsVideoMirroring = false; c.isVideoMirrored = position == .front }
        }
    }

    func flip() {
        position = position == .back ? .front : .back
        applyTorchOff()
        configure()
    }

    func applyTorch(video: Bool) {
        guard let d = device, d.hasTorch, position == .back else { return }
        try? d.lockForConfiguration()
        d.torchMode = (flash && video) ? .on : .off
        d.unlockForConfiguration()
    }
    private func applyTorchOff() {
        guard let d = device, d.hasTorch else { return }
        try? d.lockForConfiguration(); d.torchMode = .off; d.unlockForConfiguration()
    }

    func takePhoto() {
        let s = AVCapturePhotoSettings()
        if photoOut.supportedFlashModes.contains(flash ? .on : .off) { s.flashMode = flash ? .on : .off }
        photoOut.capturePhoto(with: s, delegate: self)
    }

    func startRecording() {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("story-cam-\(UUID().uuidString).mov")
        movieOut.startRecording(to: u, recordingDelegate: self)
        DispatchQueue.main.async { self.recording = true }
    }
    func stopRecording() { movieOut.stopRecording() }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let d = photo.fileDataRepresentation() else { return }
        DispatchQueue.main.async { self.onPhoto?(d) }
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        DispatchQueue.main.async {
            self.recording = false
            self.applyTorchOff()
            self.onVideo?(outputFileURL)
        }
    }
}


/// Выбор людей из контактов для аудитории истории
struct AudiencePicker: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let title: String
    @Binding var sel: Set<String>
    var body: some View {
        NavigationStack {
            List {
                if model.contacts.isEmpty { Text("В контактах пока никого").foregroundColor(Theme.muted) }
                ForEach(model.contacts, id: \.self) { id in
                    Button {
                        if sel.contains(id) { sel.remove(id) } else { sel.insert(id) }
                    } label: {
                        HStack(spacing: 12) {
                            AvatarView(name: model.displayName(id), url: model.profiles[id]?.avatarURL, color: model.profiles[id]?.color ?? 0, size: 40)
                            Text(model.displayName(id)).foregroundColor(Theme.text)
                            Spacer()
                            Image(systemName: sel.contains(id) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(sel.contains(id) ? Theme.a1 : Theme.muted)
                                .scaleEffect(sel.contains(id) ? 1.15 : 1)
                                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: sel)
                        }
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { dismiss() } } }
        }
    }
}


/// Прозрачный фон полноэкранного окна: при смахивании истории вниз виден список чатов
struct StoryClearBackground: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        DispatchQueue.main.async { v.superview?.superview?.backgroundColor = .clear }
        return v
    }
    func updateUIView(_ v: UIView, context: Context) {}
}


/// Photo composition is flattened to a standard 9:16 JPEG at publication.
/// Only the current editor preview uses live layers; no server or playback renderer is required.
private struct StoryPhotoDesign {
    var wall:UIImage?
    var text = ""
    var sticker = ""
    var textSize: Double = 0.065
    var alignment = 1
    var colorIndex = 0
    var filter = 0
    var fillFrame=true
    var zoom=1.0
    var angle=0.0
    var offset=CGPoint.zero
    var gestureZoom=1.0
    var gestureAngle=0.0
    var gestureOffset=CGPoint.zero
    var textPos = CGPoint(x: 0.5, y: 0.55)
    var stickerPos = CGPoint(x: 0.5, y: 0.30)
    var strokes: [[CGPoint]] = []
    var layers:[StoryLayer]=[]
    static let colors: [UIColor] = [.white, .black, UIColor(red: 0.9, green: 0.68, blue: 1, alpha: 1), UIColor(red: 1, green: 0.8, blue: 0.55, alpha: 1), UIColor(red: 0.65, green: 1, blue: 0.9, alpha: 1)]
    static func saturation(_ i: Int) -> Double { [1.0, 1.45, 0.0, 0.65][max(0,min(i,3))] }
    static func textBackground() -> UIImage {
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1; fmt.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width:720,height:1280), format:fmt).image { r in
            let cs = CGColorSpaceCreateDeviceRGB()
            let g = CGGradient(colorsSpace:cs, colors:[UIColor(red:0.18,green:0.12,blue:0.40,alpha:1).cgColor, UIColor(red:0.51,green:0.31,blue:0.84,alpha:1).cgColor] as CFArray, locations:[0,1])!
            r.cgContext.drawLinearGradient(g,start:.zero,end:CGPoint(x:720,y:1280),options:[])
        }
    }
    func render(_ data: Data) -> Data? {
        guard let original = UIImage(data:data) else { return nil }
        let source: UIImage
        if filter != 0, let ci = CIImage(data:data,options:[.applyOrientationProperty:true]),
           let cg = CIContext().createCGImage(ci.applyingFilter("CIColorControls",parameters:[kCIInputSaturationKey:Self.saturation(filter)]),from:ci.extent) {
            source = UIImage(cgImage:cg)
        } else { source = original }
        let size=CGSize(width:720,height:1280)
        let fmt=UIGraphicsImageRendererFormat(); fmt.scale=1; fmt.opaque=true
        let image=UIGraphicsImageRenderer(size:size,format:fmt).image { r in
            UIColor.black.setFill(); r.fill(CGRect(origin:.zero,size:size))
            let bgScale=max(size.width/max(source.size.width,1),size.height/max(source.size.height,1))
            let bw=source.size.width*bgScale,bh=source.size.height*bgScale
            let soft=UIGraphicsImageRenderer(size:CGSize(width:18,height:32),format:fmt).image{_ in source.draw(in:CGRect(x:(18-bw/40)/2,y:(32-bh/40)/2,width:bw/40,height:bh/40))}
            soft.draw(in:CGRect(origin:.zero,size:size));UIColor.black.withAlphaComponent(0.28).setFill();r.fill(CGRect(origin:.zero,size:size))
            wall?.draw(in:CGRect(origin:.zero,size:size))
            let sx=size.width/max(source.size.width,1),sy=size.height/max(source.size.height,1)
            let k=(fillFrame ? max(sx,sy):min(sx,sy))*zoom
            let w=source.size.width*k,h=source.size.height*k
            r.cgContext.saveGState();r.cgContext.translateBy(x:size.width*(0.5+offset.x),y:size.height*(0.5+offset.y));r.cgContext.rotate(by:angle * .pi / 180)
            source.draw(in:CGRect(x:-w/2,y:-h/2,width:w,height:h));r.cgContext.restoreGState()
            let ctx=r.cgContext
            ctx.setStrokeColor(UIColor.white.cgColor); ctx.setLineWidth(7); ctx.setLineCap(.round); ctx.setLineJoin(.round)
            for stroke in strokes where stroke.count>1 {
                ctx.beginPath(); ctx.move(to:CGPoint(x:stroke[0].x*size.width,y:stroke[0].y*size.height))
                for p in stroke.dropFirst() { ctx.addLine(to:CGPoint(x:p.x*size.width,y:p.y*size.height)) }; ctx.strokePath()
            }
            let paragraph=NSMutableParagraphStyle()
            paragraph.alignment=[NSTextAlignment.left,.center,.right][max(0,min(alignment,2))]
            let shadow=NSShadow(); shadow.shadowColor=UIColor.black.withAlphaComponent(0.6); shadow.shadowBlurRadius=6; shadow.shadowOffset=CGSize(width:0,height:2)
            let attr:[NSAttributedString.Key:Any]=[.font:UIFont.boldSystemFont(ofSize:CGFloat(textSize)*size.width),.foregroundColor:Self.colors[max(0,min(colorIndex,Self.colors.count-1))],.paragraphStyle:paragraph,.shadow:shadow]
            let textWidth=size.width*0.86
            let str=String(text.prefix(300)) as NSString
            let rect=str.boundingRect(with:CGSize(width:textWidth,height:size.height*0.6),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attr,context:nil)
            str.draw(with:CGRect(x:max(0,min(size.width-textWidth,textPos.x*size.width-textWidth/2)),y:max(0,min(size.height-rect.height,textPos.y*size.height-rect.height/2)),width:textWidth,height:ceil(rect.height)+8),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attr,context:nil)
            StoryLayer.composite(layers).draw(in:CGRect(origin:.zero,size:size))
            if !sticker.isEmpty {
                let em=String(sticker.prefix(4)) as NSString
                let ea:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:100)]
                let es=em.size(withAttributes:ea)
                em.draw(at:CGPoint(x:stickerPos.x*size.width-es.width/2,y:stickerPos.y*size.height-es.height/2),withAttributes:ea)
            }
        }
        return image.jpegData(compressionQuality:0.88)
    }
}

private struct StoryPhotoCanvas: View {
    let image: UIImage
    @Binding var design: StoryPhotoDesign
    let drawing: Bool
    @State private var strokeIndex: Int?
    var body: some View {
        GeometryReader { geo in
            let size=geo.size
            ZStack {
                Color.black
                Image(uiImage:image).resizable().scaledToFill().frame(width:size.width,height:size.height).clipped().blur(radius:22).overlay(.black.opacity(0.28)).saturation(StoryPhotoDesign.saturation(design.filter))
                if let wall=design.wall {Image(uiImage:wall).resizable()}
                Image(uiImage:image).resizable().aspectRatio(contentMode:design.fillFrame ? .fill:.fit).saturation(StoryPhotoDesign.saturation(design.filter))
                    .frame(width:size.width,height:size.height).scaleEffect(max(0.35,min(5,design.zoom*design.gestureZoom))).rotationEffect(.degrees(design.angle+design.gestureAngle)).offset(x:(design.offset.x+design.gestureOffset.x)*size.width,y:(design.offset.y+design.gestureOffset.y)*size.height)
                Canvas { ctx,_ in
                    for points in design.strokes where points.count>1 {
                        var p=Path(); p.move(to:CGPoint(x:points[0].x*size.width,y:points[0].y*size.height))
                        for v in points.dropFirst(){p.addLine(to:CGPoint(x:v.x*size.width,y:v.y*size.height))}
                        ctx.stroke(p,with:.color(.white),style:StrokeStyle(lineWidth:max(2,size.width*7/720),lineCap:.round,lineJoin:.round))
                    }
                }.allowsHitTesting(false)
                if !design.text.isEmpty {
                    Text(design.text).font(.system(size:CGFloat(design.textSize)*size.width,weight:.bold))
                        .multilineTextAlignment([TextAlignment.leading,.center,.trailing][max(0,min(design.alignment,2))])
                        .foregroundColor(Color(uiColor:StoryPhotoDesign.colors[design.colorIndex])).shadow(color:.black.opacity(0.6),radius:3,y:1)
                        .frame(width:size.width*0.86).position(x:design.textPos.x*size.width,y:design.textPos.y*size.height)
                        .gesture(DragGesture(coordinateSpace:.named("storyDesign")).onChanged { v in design.textPos = point(v.location,size) })
                        .allowsHitTesting(!drawing)
                }
                if !design.sticker.isEmpty {
                    Text(design.sticker).font(.system(size:size.width*100/720)).position(x:design.stickerPos.x*size.width,y:design.stickerPos.y*size.height)
                        .gesture(DragGesture(coordinateSpace:.named("storyDesign")).onChanged { v in design.stickerPos = point(v.location,size) })
                        .allowsHitTesting(!drawing)
                }
                if drawing {
                    Color.clear.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0,coordinateSpace:.named("storyDesign")).onChanged { v in
                        if strokeIndex == nil {
                            if design.strokes.count < 50 { design.strokes.append([point(v.location,size)]); strokeIndex = design.strokes.indices.last }
                        } else if let i=strokeIndex, design.strokes.indices.contains(i), design.strokes[i].count<600 { design.strokes[i].append(point(v.location,size)) }
                    }.onEnded { _ in strokeIndex = nil })
                }
            }.coordinateSpace(name:"storyDesign").clipped()
        }
    }
    private func point(_ p: CGPoint,_ size:CGSize) -> CGPoint {
        CGPoint(x:max(0,min(1,p.x/max(1,size.width))),y:max(0,min(1,p.y/max(1,size.height))))
    }
}


/// Remove the actual audio track before uploading. A failure never publishes the original sound.
private enum StorySilentVideo {
    static func export(_ url: URL) async -> Data? {
        let asset = AVURLAsset(url: url)
        do {
            guard let source = try await asset.loadTracks(withMediaType: .video).first else { return nil }
            let duration = try await asset.load(.duration)
            let composition = AVMutableComposition()
            guard let track = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else { return nil }
            try track.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: source, at: .zero)
            track.preferredTransform = try await source.load(.preferredTransform)
            guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough),
                exporter.supportedFileTypes.contains(.mov) else { return nil }
            let out = FileManager.default.temporaryDirectory.appendingPathComponent("lumo-silent-\(UUID().uuidString).mov")
            defer { try? FileManager.default.removeItem(at:out) }
            exporter.outputURL = out; exporter.outputFileType = .mov
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                exporter.exportAsynchronously { continuation.resume() }
            }
            guard exporter.status == .completed else { return nil }
            return try Data(contentsOf:out)
        } catch { return nil }
    }
}


private struct StoryForwardSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let story: StoryItem
    @State private var search = ""
    @State private var selected: Set<String> = []
    @State private var busy = false
    @State private var comment=""
    var body: some View {
        NavigationStack {
            VStack(spacing:12) {
                HStack{Image(systemName:"circle.dashed.inset.filled").font(.title).foregroundColor(Theme.a1);VStack(alignment:.leading){Text("История").font(.headline);Text(story.kind=="video" ? "Видео":"Фото").font(.caption).foregroundColor(Theme.muted)};Spacer()}.padding(12).lumoGlass(RoundedRectangle(cornerRadius:16)).padding(.horizontal)
                TextField("Поиск чатов",text:$search).padding(12).lumoGlass(Capsule(),interactive:true).padding(.horizontal)
                Text("Историю смогут открыть только пользователи, которым она доступна.").font(.caption).foregroundColor(Theme.muted).padding(.horizontal)
                ScrollView {
                    LazyVStack(spacing:3) {
                        ForEach(model.chats.filter { $0.canPost && (search.isEmpty || $0.displayName.localizedCaseInsensitiveContains(search)) }) { c in
                            Button { if selected.contains(c.id) { selected.remove(c.id) } else { selected.insert(c.id) } } label: {
                                HStack {
                                    AvatarView(name:c.displayName,url:c.displayAvatar,color:c.displayColor,size:44)
                                    Text(c.displayName).foregroundColor(Theme.text)
                                    Spacer()
                                    Image(systemName:selected.contains(c.id) ? "checkmark.circle.fill":"circle").foregroundColor(selected.contains(c.id) ? Theme.a1 : Theme.muted)
                                }.padding(14).background(Theme.panel,in:RoundedRectangle(cornerRadius:14))
                            }.buttonStyle(.plain)
                        }
                    }.padding(.horizontal)
                }
                TextField("Добавить комментарий…",text:$comment).padding(12).lumoGlass(Capsule(),interactive:true).padding(.horizontal)
                Button {
                    busy=true
                    Task {
                        var count=0
                        for id in selected { if await model.shareStory(story,to:id,comment:comment) { count += 1 } }
                        busy=false
                        if count==selected.count { model.say("История переслана"); dismiss() } else { model.say("Отправлено: \(count) из \(selected.count)") }
                    }
                } label: { Text(busy ? "Отправляем…" : "Переслать").font(.headline).foregroundColor(.white).frame(maxWidth:.infinity).padding(15).background(Theme.accent,in:Capsule()) }
                    .disabled(selected.isEmpty || busy).opacity(selected.isEmpty ? 0.5:1).padding()
            }.background(Theme.bg).navigationTitle("Переслать историю").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.cancellationAction){ Button("Отмена"){dismiss()}.disabled(busy) } }
                .interactiveDismissDisabled(busy)
        }
    }
}
