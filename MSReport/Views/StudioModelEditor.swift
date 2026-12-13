import SwiftUI
import SceneKit
import UIKit

private enum StudioObject: String, Codable, CaseIterable, Identifiable {
    case table = "Стол", chair = "Стул", counter = "Стойка", shelf = "Стеллаж", plant = "Растение", partition = "Перегородка", zone = "Зона", sofa = "Диван", desk = "Рабочий стол", cabinet = "Шкаф", door = "Дверь", window = "Окно"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .table: return "table.furniture"
        case .chair: return "chair"
        case .counter: return "rectangle.3.group"
        case .shelf: return "books.vertical"
        case .plant: return "leaf.fill"
        case .partition: return "rectangle.split.2x1"
        case .zone: return "square.dashed"
        case .sofa: return "sofa.fill"
        case .desk: return "desktopcomputer"
        case .cabinet: return "cabinet.fill"
        case .door: return "door.left.hand.open"
        case .window: return "window.vertical.open"
        }
    }
    var dimensions: (CGFloat,CGFloat,CGFloat) {
        switch self {
        case .table: return (1.25,0.8,0.85)
        case .chair: return (0.5,0.85,0.5)
        case .counter: return (2,1.05,0.85)
        case .shelf: return (1.2,1.8,0.45)
        case .plant: return (0.55,1.1,0.55)
        case .partition: return (2,2.1,0.12)
        case .zone: return (1.7,0.025,1.7)
        case .sofa: return (1.9,0.9,0.9)
        case .desk: return (1.5,0.8,0.7)
        case .cabinet: return (1.2,1.85,0.55)
        case .door: return (0.95,2.1,0.12)
        case .window: return (1.5,1.3,0.12)
        }
    }
}

private struct StudioPiece: Codable, Identifiable, Equatable {
    var id = UUID()
    var type: StudioObject
    var name: String
    var x: Double = 0
    var z: Double = 0
    var angle: Double = 0
    var scale: Double = 1
    var tint: Int = 0
    var revenue: String = ""
    var occupancy: String = ""
}
private struct StudioLayout: Codable, Equatable {
    var name = "Моё помещение"
    var width: Double = 10
    var depth: Double = 8
    var pieces: [StudioPiece] = []
}

struct StudioModelEditor: View {
    let report: SalesReport?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage private var saved: Data
    init(report: SalesReport?, projectID: String = "original", startWithAI: Bool = false) {
        self.report = report
        _aiBuilder = State(initialValue: startWithAI)
        let base = "ms.studio.layout." + (WorkspaceAccount.shared.userID ?? "locked")
        _saved = AppStorage(wrappedValue: Data(), projectID == "original" ? base : base + "." + projectID)
    }
    @State private var model = StudioLayout()
    @State private var selected: UUID?
    @State private var undoStack: [StudioLayout] = []
    @State private var library = false
    @State private var aiBuilder = false
    @State private var aiSimulation = false
    @State private var resetConfirm = false
    @State private var initialized = false
    @State private var topView = false
    @State private var moveMode = false
    @State private var notice = ""
    private let access = StudioAccess.shared

    private var selectedIndex: Int? { model.pieces.firstIndex { $0.id == selected } }
    private var editable: Bool { access.modelLimit > 0 }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Label("M.S • STUDIO", systemImage: "cube.transparent").font(.caption.bold()).foregroundStyle(Theme.gold)
                        Text("Создайте свой бизнес").font(.title2.bold())
                        Text("Соберите планировку, расставьте объекты и добавьте показатели зон.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { resetConfirm = true } label: { Image(systemName: "arrow.counterclockwise").font(.title3).foregroundStyle(Theme.gold) }.disabled(!editable)
                }
                Button { aiBuilder = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "waveform.and.sparkles").font(.title2).foregroundStyle(Theme.gold)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Создать 3D с MS AI").font(.headline)
                            Text(access.extended ? "Опишите помещение голосом или текстом" : "Доступно с Business").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: access.extended ? "chevron.right" : "lock.fill").foregroundStyle(Theme.gold)
                    }.card(radius: 20)
                }.buttonStyle(PressableStyle()).disabled(!editable || !access.extended)
                StudioSceneHost(model: model, selected: selected, topView: topView, moveMode: moveMode && editable, reduceMotion: reduceMotion, onSelect: { id in
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { selected = id }
                    Haptics.soft()
                }, onMoveStart: { snapshot() }, onMove: { id, x, z in
                    guard editable, let i = model.pieces.firstIndex(where: { $0.id == id }) else { return }
                    model.pieces[i].x = min(model.width/2-0.3,max(-model.width/2+0.3,x))
                    model.pieces[i].z = min(model.depth/2-0.3,max(-model.depth/2+0.3,z))
                }).frame(height: 340).clipShape(RoundedRectangle(cornerRadius: 24))
                    .studioEntrance(0, style: .focus)
                    .overlay(alignment: .topTrailing) {
                        Button { topView.toggle() } label: {
                            Label(topView ? "3D" : "План", systemImage: topView ? "cube" : "square.grid.3x3")
                                .font(.caption.bold()).padding(10).background(.ultraThinMaterial, in: Capsule())
                        }.padding(12)
                    }
                HStack(spacing: 8) {
                    Button { moveMode = false } label: {
                        Label("Камера", systemImage: "camera.rotate").font(.caption.bold()).frame(maxWidth: .infinity).padding(10)
                            .background(!moveMode ? Theme.gold.opacity(0.20) : Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain)
                    Button { moveMode = true } label: {
                        Label("Переместить", systemImage: "arrow.up.and.down.and.arrow.left.and.right").font(.caption.bold()).frame(maxWidth: .infinity).padding(10)
                            .background(moveMode ? Theme.gold.opacity(0.20) : Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain).disabled(!editable)
                }
                Text(moveMode ? "Коснитесь объекта, затем перетащите его по полу. Точные настройки — ниже." : "Касание — выбрать объект. Свайп — вращать камеру, щипок — масштаб.").font(.caption).foregroundStyle(.secondary)
                Button { aiSimulation = true } label: { Label("MS AI · сценарий бизнеса", systemImage: "slider.horizontal.3") }.buttonStyle(GhostButtonStyle()).disabled(!access.extended)
                Text("Симуляция использует введённые финансовые параметры; модель помещения сама по себе не измеряет трафик и расходы.").font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    Button { library = true } label: { Label("Добавить", systemImage: "plus.circle.fill") }.buttonStyle(GoldButtonStyle()).disabled(!editable || model.pieces.count >= access.modelLimit)
                    Button { if let previous = undoStack.popLast() { model = previous; selected = nil } } label: {
                        Image(systemName: "arrow.uturn.backward").frame(width: 48, height: 48).background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain).disabled(!editable || undoStack.isEmpty)
                }
                Text("\(model.pieces.count) объектов · лимит тарифа \(access.modelLimit)").font(.caption).foregroundStyle(.secondary)
                if !editable { Text("Редактирование недоступно. Ваш проект сохранён.").foregroundStyle(Theme.gold).font(.subheadline) }
                if !notice.isEmpty { Text(notice).font(.caption).foregroundStyle(Theme.gold) }
                if model.pieces.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Начните с чистого помещения").font(.headline)
                        Text("Укажите размеры, затем добавляйте нужные предметы из каталога.").font(.subheadline).foregroundStyle(.secondary)
                        Button("Шаблон небольшой кофейни") { template() }.buttonStyle(GhostButtonStyle()).disabled(!editable || access.modelLimit < 5)
                    }.card()
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Помещение").font(.headline)
                    TextField("Название проекта", text: $model.name).textFieldStyle(.roundedBorder)
                    sizeSlider("Ширина", value: $model.width)
                    sizeSlider("Глубина", value: $model.depth)
                }.card().studioEntrance(2, style: .rise).disabled(!editable)
                if let i = selectedIndex {
                    inspector(i).studioEntrance(1, style: .slide).disabled(!editable)
                }
                if !model.pieces.isEmpty {
                    Text("Объекты проекта").font(.headline)
                    ForEach(model.pieces) { piece in
                        Button {
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { selected = piece.id }
                        } label: {
                            HStack {
                                Image(systemName: piece.type.icon).foregroundStyle(Theme.gold)
                                Text(piece.name).lineLimit(1)
                                Spacer()
                                if selected == piece.id { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.gold) }
                            }.card(radius: 14, padding: 12)
                        }.buttonStyle(.plain)
                    }
                }
                if let report, !report.isDemo {
                    Text("Выручка всего бизнеса по отчёту: \(Fmt.rub(report.revenue)). Показатели отдельных зон вводятся вручную: распределять общую выручку автоматически без данных нельзя.").font(.caption).foregroundStyle(.secondary)
                }
                Label("Проект сохраняется автоматически на iPhone", systemImage: "checkmark.seal").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
        .onAppear {
            if !initialized {
                if let stored = try? JSONDecoder().decode(StudioLayout.self, from: saved) { model = stored }
                initialized = true
            }
        }
        .onChange(of: model) { _, value in
            if initialized, let data = try? JSONEncoder().encode(value) { saved = data }
        }
        .sheet(isPresented: $aiSimulation) {
            MS2Sheet(title: "MS AI · Симулятор") { CafeSimulator(report: report) }
        }
        .sheet(isPresented: $aiBuilder) {
            NavigationStack {
                StudioAIDesigner(limit: access.modelLimit) { draft in
                    guard editable, access.extended, draft.pieces.count <= access.modelLimit else { return }
                    snapshot()
                    model = draft
                    selected = nil
                    notice = "Планировка MS AI создана. Проверьте размеры и расположение объектов."
                    Haptics.success()
                    aiBuilder = false
                }
                .navigationTitle("MS AI · 3D Studio")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Закрыть") { aiBuilder = false } } }
            }.preferredColorScheme(.dark)
        }
        .sheet(isPresented: $library) {
            NavigationStack {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))], spacing: 12) {
                        ForEach(StudioObject.allCases) { type in
                            Button { add(type); library = false } label: {
                                VStack(spacing: 12) {
                                    Image(systemName: type.icon).font(.system(size: 30)).foregroundStyle(Theme.gold)
                                    Text(type.rawValue).font(.subheadline.bold())
                                }.frame(maxWidth: .infinity, minHeight: 105).card(radius: 18)
                            }.buttonStyle(.plain)
                        }
                    }.padding(18)
                }.background(Theme.background).navigationTitle("Каталог объектов").toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Закрыть") { library = false } }
                }
            }.presentationDetents([.medium,.large]).preferredColorScheme(.dark)
        }
        .confirmationDialog("Создать новый проект? Текущая планировка будет заменена.", isPresented: $resetConfirm, titleVisibility: .visible) {
            Button("Очистить проект", role: .destructive) { snapshot(); model = StudioLayout(); selected = nil }
        }
    }

    private func snapshot() {
        undoStack.append(model)
        if undoStack.count > 30 { undoStack.removeFirst() }
    }
    private func add(_ type: StudioObject) {
        guard editable, model.pieces.count < access.modelLimit else { return }
        snapshot()
        let n = model.pieces.count
        let p = StudioPiece(type: type, name: type.rawValue + " \(n+1)", x: Double(n%4)-1.5, z: Double((n/4)%4)-1.5)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { model.pieces.append(p); selected = p.id }
        Haptics.success()
    }
    private func template() {
        guard editable, access.modelLimit >= 5 else { return }
        snapshot()
        model.pieces = [
            StudioPiece(type:.counter,name:"Бар",x:-2.5,z:-2),
            StudioPiece(type:.table,name:"Стол 1",x:1.5,z:-1.5),
            StudioPiece(type:.chair,name:"Стул 1",x:1.5,z:-0.6),
            StudioPiece(type:.table,name:"Стол 2",x:1.5,z:1.4),
            StudioPiece(type:.plant,name:"Растение",x:-3,z:2)
        ]; selected = model.pieces.first?.id
    }
    private func sizeSlider(_ title: String, value: Binding<Double>) -> some View {
        VStack {
            HStack { Text(title); Spacer(); Text("\(value.wrappedValue.formatted(.number.precision(.fractionLength(1)))) м").foregroundStyle(Theme.gold) }
            Slider(value:value,in:4...24,step:0.5,onEditingChanged: { editing in if editing { snapshot() } else { clampPositions() } }).tint(Theme.gold)
        }.font(.subheadline)
    }
    private func clampPositions() {
        for i in model.pieces.indices {
            model.pieces[i].x = min(model.width/2-0.3,max(-model.width/2+0.3,model.pieces[i].x))
            model.pieces[i].z = min(model.depth/2-0.3,max(-model.depth/2+0.3,model.pieces[i].z))
        }
    }
    private func binding<T>(_ id: UUID, _ key: WritableKeyPath<StudioPiece,T>, fallback: T) -> Binding<T> {
        Binding(get: { model.pieces.first(where: {$0.id == id})?[keyPath:key] ?? fallback },
                set: { v in if let i = model.pieces.firstIndex(where: {$0.id == id}) { model.pieces[i][keyPath:key] = v } })
    }
    private func inspector(_ i: Int) -> some View {
        let p = model.pieces[i]
        return VStack(alignment:.leading,spacing:12) {
            Label("Настройки объекта",systemImage:p.type.icon).font(.headline).foregroundStyle(Theme.gold)
            TextField("Название",text:binding(p.id,\.name,fallback:p.name)).textFieldStyle(.roundedBorder)
            objectSlider("Влево / вправо", value:binding(p.id,\.x,fallback:p.x), range:(-model.width/2+0.3)...(model.width/2-0.3),step:0.1)
            objectSlider("Вперёд / назад", value:binding(p.id,\.z,fallback:p.z), range:(-model.depth/2+0.3)...(model.depth/2-0.3),step:0.1)
            objectSlider("Поворот, °",value:binding(p.id,\.angle,fallback:p.angle),range:0...360,step:5)
            objectSlider("Размер",value:binding(p.id,\.scale,fallback:p.scale),range:0.5...2,step:0.1)
            HStack {
                ForEach(0..<StudioSceneHost.colors.count,id:\.self) { n in
                    Button { snapshot(); binding(p.id,\.tint,fallback:0).wrappedValue = n } label: {
                        Circle().fill(Color(uiColor:StudioSceneHost.colors[n])).frame(width:32,height:32)
                            .overlay(Circle().strokeBorder(.white,lineWidth:p.tint == n ? 2 : 0))
                    }.buttonStyle(.plain)
                }
            }
            if p.type == .zone {
                Text("Показатели зоны · введены вручную").font(.caption).foregroundStyle(.secondary)
                TextField("Выручка, ₽",text:binding(p.id,\.revenue,fallback:"")).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                TextField("Загрузка, %",text:binding(p.id,\.occupancy,fallback:"")).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                if let rate = Double(p.occupancy.replacingOccurrences(of:",",with:".")), rate.isFinite, (0...100).contains(rate) {
                    ProgressView(value:rate,total:100).tint(Theme.gold)
                } else if !p.occupancy.isEmpty { Text("Введите значение от 0 до 100").font(.caption).foregroundStyle(Theme.danger) }
            }
            HStack {
                Button("Копировать") {
                    guard model.pieces.count < access.modelLimit else { notice = "Лимит объектов тарифа достигнут"; return }
                    snapshot(); var copy = p; copy.id = UUID(); copy.name += " (копия)"; copy.x = min(model.width/2-0.3,copy.x+0.4); model.pieces.append(copy); selected = copy.id
                }.buttonStyle(GhostButtonStyle())
                Button(role:.destructive) { snapshot(); model.pieces.removeAll{$0.id == p.id}; selected = nil } label: { Label("Удалить",systemImage:"trash") }.foregroundStyle(Theme.danger)
            }
        }.card()
    }
    private func objectSlider(_ label:String,value:Binding<Double>,range:ClosedRange<Double>,step:Double) -> some View {
        VStack(alignment:.leading,spacing:4) {
            HStack { Text(label); Spacer(); Text(value.wrappedValue.formatted(.number.precision(.fractionLength(1)))).foregroundStyle(Theme.gold) }.font(.caption)
            Slider(value:value,in:range,step:step,onEditingChanged:{ if $0 { snapshot() } }).tint(Theme.gold)
        }
    }
}

private struct StudioSceneHost: UIViewRepresentable {
    let model: StudioLayout
    let selected: UUID?
    let topView: Bool
    let moveMode: Bool
    let reduceMotion: Bool
    let onSelect: (UUID?) -> Void
    let onMoveStart: () -> Void
    let onMove: (UUID,Double,Double) -> Void
    static let colors: [UIColor] = [.init(red:0.65,green:0.45,blue:0.28,alpha:1),.systemTeal,.systemOrange,.systemGray,.white,.systemGreen]
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context:Context) -> SCNView {
        let view = SCNView()
        let scene = SCNScene()
        scene.background.contents = UIColor(red:0.07,green:0.075,blue:0.09,alpha:1)
        let camera = SCNNode(); camera.camera = SCNCamera(); camera.camera?.usesOrthographicProjection = true; camera.name = "camera"; scene.rootNode.addChildNode(camera)
        let light = SCNNode(); light.light = SCNLight(); light.light?.type = .omni; light.light?.intensity = 1200; light.position = SCNVector3(4,12,8); scene.rootNode.addChildNode(light)
        let ambient = SCNNode(); ambient.light = SCNLight(); ambient.light?.type = .ambient; ambient.light?.intensity = 600; scene.rootNode.addChildNode(ambient)
        view.scene = scene; view.pointOfView = camera; view.allowsCameraControl = true; view.antialiasingMode = .multisampling4X; view.preferredFramesPerSecond = 60
        let tap = UITapGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.tap(_:)))
        view.addGestureRecognizer(tap)
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan(_:)))
        pan.isEnabled = false
        view.addGestureRecognizer(pan)
        context.coordinator.moveGesture = pan
        return view
    }
    func updateUIView(_ view:SCNView,context:Context) {
        let c = context.coordinator; c.onSelect = onSelect; c.onMove = onMove; c.onMoveStart = onMoveStart; c.selected = selected
        view.allowsCameraControl = !moveMode
        c.moveGesture?.isEnabled = moveMode
        guard let scene = view.scene, let camera = scene.rootNode.childNode(withName:"camera",recursively:false) else { return }
        SCNTransaction.begin(); SCNTransaction.animationDuration = reduceMotion || moveMode ? 0 : 0.15
        if c.width != model.width || c.depth != model.depth {
            scene.rootNode.childNode(withName:"floor",recursively:false)?.removeFromParentNode()
            let floor = SCNNode(geometry:SCNBox(width:CGFloat(model.width),height:0.15,length:CGFloat(model.depth),chamferRadius:0.05))
            floor.name = "floor"; floor.position.y = -0.09; floor.geometry?.firstMaterial?.diffuse.contents = UIColor(red:0.42,green:0.36,blue:0.28,alpha:1)
            scene.rootNode.addChildNode(floor)
            c.width = model.width; c.depth = model.depth; c.cameraMode = nil
        }
        if c.cameraMode != topView {
            let span = Float(max(model.width,model.depth))
            camera.camera?.orthographicScale = Double(span)*1.45
            camera.position = topView ? SCNVector3(0,span*1.6,0.001) : SCNVector3(span,span*0.9,span)
            camera.look(at:SCNVector3Zero); view.pointOfView = camera; c.cameraMode = topView
        }
        let wanted = Set(model.pieces.map(\.id))
        for id in Array(c.nodes.keys) where !wanted.contains(id) { c.nodes.removeValue(forKey:id)?.removeFromParentNode() }
        for piece in model.pieces {
            let node:SCNNode
            if let existing = c.nodes[piece.id] { node = existing } else {
                node = Self.geometry(piece.type); node.name = piece.id.uuidString; scene.rootNode.addChildNode(node); c.nodes[piece.id] = node
                if !reduceMotion { node.opacity = 0; node.runAction(.fadeIn(duration:0.22)) }
            }
            node.position = SCNVector3(Float(piece.x),0,Float(piece.z))
            node.eulerAngles.y = Float(piece.angle * .pi / 180)
            let scale = Float(piece.scale); node.scale = SCNVector3(scale,scale,scale)
            let color = Self.colors[min(Self.colors.count-1,max(0,piece.tint))]
            node.enumerateChildNodes { child,_ in
                child.geometry?.firstMaterial?.diffuse.contents = color
                child.geometry?.firstMaterial?.emission.contents = piece.id == selected ? UIColor.systemYellow.withAlphaComponent(0.35) : UIColor.black
            }
        }
        SCNTransaction.commit()
    }
    static func geometry(_ type:StudioObject) -> SCNNode {
        let root = SCNNode()
        func box(_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ x:Float,_ y:Float,_ z:Float) {
            let node = SCNNode(geometry:SCNBox(width:w,height:h,length:d,chamferRadius:0.025))
            node.position = SCNVector3(x,y,z); root.addChildNode(node)
        }
        let (w,h,d) = type.dimensions
        switch type {
        case .table:
            box(w,0.1,d,0,0.75,0)
            for x:Float in [-0.48,0.48] { for z:Float in [-0.3,0.3] { box(0.09,0.7,0.09,x,0.35,z) } }
        case .chair:
            box(0.5,0.08,0.5,0,0.44,0); box(0.5,0.42,0.08,0,0.69,-0.21)
            for x:Float in [-0.19,0.19] { for z:Float in [-0.19,0.19] { box(0.06,0.43,0.06,x,0.215,z) } }
        case .shelf:
            for y:Float in [0.1,0.65,1.2,1.75] { box(w,0.09,d,0,y,0) }
            box(0.08,h,d,-0.56,0.9,0); box(0.08,h,d,0.56,0.9,0)
        case .plant:
            box(0.44,0.35,0.44,0,0.175,0)
            let leaves = SCNNode(geometry:SCNSphere(radius:0.33)); leaves.position = SCNVector3(0,0.68,0); root.addChildNode(leaves)
        case .sofa:
            box(w,0.3,d,0,0.28,0)
            box(w,0.55,0.18,0,0.63,-0.36)
            box(0.18,0.42,d,-0.86,0.47,0); box(0.18,0.42,d,0.86,0.47,0)
        case .desk:
            box(w,0.09,d,0,0.75,0)
            box(0.07,0.7,d,-0.69,0.35,0); box(0.07,0.7,d,0.69,0.35,0)
        case .door:
            box(0.07,h,d,-0.44,1.05,0); box(0.07,h,d,0.44,1.05,0)
            box(w,0.08,d,0,2.06,0)
        case .window:
            box(0.07,h,d,-0.72,1.55,0); box(0.07,h,d,0.72,1.55,0)
            box(w,0.07,d,0,0.93,0); box(w,0.07,d,0,2.17,0)
            box(0.05,h,d,0,1.55,0)
        default: box(w,h,d,0,Float(h/2),0)
        }
        return root
    }
    final class Coordinator:NSObject {
        var nodes:[UUID:SCNNode] = [:]
        var width = 0.0, depth = 0.0
        var cameraMode:Bool?
        var onSelect:((UUID?)->Void)?
        var onMoveStart: (() -> Void)?
        var onMove: ((UUID,Double,Double) -> Void)?
        var selected: UUID?
        weak var moveGesture: UIPanGestureRecognizer?
        private var moving: UUID?
        private var offset = SIMD2<Float>(0,0)
        private func planePoint(_ view: SCNView, _ point: CGPoint) -> SIMD2<Float>? {
            let a = view.unprojectPoint(SCNVector3(Float(point.x),Float(point.y),0))
            let b = view.unprojectPoint(SCNVector3(Float(point.x),Float(point.y),1))
            let dy = b.y-a.y
            guard abs(dy) > 0.00001 else { return nil }
            let t = -a.y/dy
            let x = a.x+(b.x-a.x)*t, z = a.z+(b.z-a.z)*t
            guard x.isFinite, z.isFinite else { return nil }
            return SIMD2<Float>(x,z)
        }
        @objc func pan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view as? SCNView else { return }
            if gesture.state == .ended || gesture.state == .cancelled || gesture.state == .failed { moving = nil; return }
            guard let p = planePoint(view,gesture.location(in:view)) else { return }
            if gesture.state == .began {
                guard let id = selected, let node = nodes[id] else { return }
                moving = id; offset = SIMD2<Float>(node.position.x,node.position.z)-p; onMoveStart?()
            }
            if let id = moving { onMove?(id,Double(p.x+offset.x),Double(p.y+offset.y)) }
        }
        @objc func tap(_ gesture:UITapGestureRecognizer) {
            guard let view = gesture.view as? SCNView else { return }
            for hit in view.hitTest(gesture.location(in:view),options:nil) {
                var node:SCNNode? = hit.node
                while let n = node {
                    if let name = n.name, let id = UUID(uuidString:name), nodes[id] != nil { onSelect?(id); return }
                    node = n.parent
                }
            }
            onSelect?(nil)
        }
    }
}

private struct StudioAIDesigner: View {
    let limit: Int
    let apply: (StudioLayout) -> Void
    @StateObject private var speech = BusinessSpeech()
    @State private var draft: StudioLayout?
    @State private var assumptions = ""
    @State private var status = ""
    @State private var loading = false
    @State private var request: Task<Void,Never>?
    @State private var consent = false
    @State private var confirm = false
    @State private var top = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MS2Heading(brand: "M.S AI • ARCHITECT", title: "Расскажите о помещении", subtitle: "От голоса к редактируемому 3D-проекту")
                VStack(alignment: .leading, spacing: 12) {
                    Text("Например: помещение 10 на 8 метров, справа от входа стойка, слева четыре столика и восемь стульев, вдоль задней стены полки.").font(.caption).foregroundStyle(.secondary)
                    Button {
                        if speech.recording { speech.stop() } else { speech.start() }
                    } label: {
                        Label(speech.recording ? "Завершить запись" : "Описать голосом", systemImage: speech.recording ? "stop.circle.fill" : "mic.circle.fill")
                    }.buttonStyle(GoldButtonStyle()).disabled(loading)
                    TextEditor(text: $speech.text).frame(minHeight: 115).scrollContentBackground(.hidden).padding(8).background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 14))
                        .disabled(loading || speech.recording)
                    if !speech.error.isEmpty { Text(speech.error).font(.caption).foregroundStyle(Theme.danger) }
                    Text("Отправляется только распознанное описание, не аудио. Не включайте конфиденциальные сведения. До \(min(24,limit)) объектов за одну генерацию.").font(.caption).foregroundStyle(.secondary)
                    Button {
                        consent = true
                    } label: {
                        Label(loading ? "Создаю проект…" : "Построить 3D", systemImage: "sparkles")
                    }.buttonStyle(GhostButtonStyle()).disabled(loading || speech.recording || speech.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if loading { ProgressView().tint(Theme.gold).frame(maxWidth: .infinity) }
                    if !status.isEmpty { Text(status).font(.caption).foregroundStyle(Theme.gold) }
                }.card(radius: 24)
                if let draft {
                    StudioSceneHost(model: draft, selected: nil, topView: top, moveMode: false, reduceMotion: reduced, onSelect: { _ in }, onMoveStart: {}, onMove: { _,_,_ in })
                        .frame(height: 310).clipShape(RoundedRectangle(cornerRadius: 24))
                        .overlay(alignment: .topTrailing) {
                            Button { top.toggle() } label: { Label(top ? "3D" : "План", systemImage: "cube").font(.caption.bold()).padding(10).background(.ultraThinMaterial, in: Capsule()) }.padding(12)
                        }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(draft.name).font(.title2.bold())
                        Text("\(draft.width.formatted()) × \(draft.depth.formatted()) м · \(draft.pieces.count) объектов").foregroundStyle(Theme.gold)
                        Text(assumptions).font(.caption).foregroundStyle(.secondary)
                        Text("Это приблизительный макет, не архитектурный проект. Проверьте размеры, проходы и пересечения.").font(.caption).foregroundStyle(.secondary)
                        Button { confirm = true } label: { Label("Применить к проекту", systemImage: "checkmark.circle.fill") }.buttonStyle(GoldButtonStyle()).disabled(loading)
                    }.card()
                }
            }.padding(18)
        }.background(Theme.background)
        .alert("Отправить описание в MS AI?", isPresented: $consent) {
            Button("Создать") { generate() }
            Button("Отмена", role: .cancel) {}
        } message: { Text("Текст описания будет передан языковой модели Cloudflare для создания планировки.") }
        .confirmationDialog("Заменить текущую планировку? Предыдущую можно вернуть кнопкой отмены.", isPresented: $confirm, titleVisibility: .visible) {
            Button("Применить") { if let draft { apply(draft) } }
        }
        .onDisappear { request?.cancel(); speech.close() }
    }
    private func generate() {
        let description = speech.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !description.isEmpty, !loading else { return }
        speech.stop()
        status = ""; draft = nil; loading = true
        request = Task { @MainActor in
            do {
                let plan = try await MSAIClient.generateLayout(description, limit: limit)
                guard !Task.isCancelled else { return }
                let types: [String:StudioObject] = ["table":.table,"chair":.chair,"counter":.counter,"shelf":.shelf,"plant":.plant,"partition":.partition,"zone":.zone,"sofa":.sofa,"desk":.desk,"cabinet":.cabinet,"door":.door,"window":.window]
                let pieces = plan.pieces.compactMap { p -> StudioPiece? in
                    guard let type = types[p.kind] else { return nil }
                    return StudioPiece(type: type, name: String(p.name.prefix(70)), x: p.x, z: p.z, angle: p.angle, scale: p.scale, tint: p.tint)
                }
                guard pieces.count == plan.pieces.count else { throw MSAIClient.Failure.invalid }
                draft = StudioLayout(name: String(plan.name.prefix(80)), width: plan.width, depth: plan.depth, pieces: pieces)
                assumptions = plan.assumptions
                Haptics.success()
            } catch {
                guard !Task.isCancelled else { return }
                status = (error as? MSAIClient.Failure) == .quota ? "Дневной лимит ИИ исчерпан. Ручной редактор доступен." : "Не удалось создать корректную планировку. Уточните размеры и количество объектов."
            }
            loading = false
        }
    }
}
