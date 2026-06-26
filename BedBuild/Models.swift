import Foundation
import SwiftUI
import Combine

// MARK: - Enumerations

enum BedMaterial: String, Codable, CaseIterable, Identifiable {
    case timberBoards, railwaySleepers, metalComposite
    var id: String { rawValue }
    var label: String {
        switch self {
        case .timberBoards: return "Timber Boards"
        case .railwaySleepers: return "Railway Sleepers"
        case .metalComposite: return "Metal / Composite"
        }
    }
    var short: String {
        switch self {
        case .timberBoards: return "Timber"
        case .railwaySleepers: return "Sleeper"
        case .metalComposite: return "Metal"
        }
    }
    var icon: String {
        switch self {
        case .timberBoards: return "rectangle.split.3x1.fill"
        case .railwaySleepers: return "rectangle.roundedbottom.fill"
        case .metalComposite: return "rectangle.split.2x1.fill"
        }
    }
    /// Default board face height (cm) for one course of this material.
    var defaultBoardHeightCm: Double {
        switch self {
        case .timberBoards: return 20
        case .railwaySleepers: return 25
        case .metalComposite: return 30
        }
    }
    /// Default board thickness (cm).
    var defaultThicknessCm: Double {
        switch self {
        case .timberBoards: return 4
        case .railwaySleepers: return 12
        case .metalComposite: return 2
        }
    }
    /// Standard stock length (cm) sold per board/panel/sleeper.
    var stockLengthCm: Double {
        switch self {
        case .timberBoards: return 240
        case .railwaySleepers: return 240
        case .metalComposite: return 120
        }
    }
    /// Default unit price for one stock board/panel/sleeper.
    var defaultUnitPrice: Double {
        switch self {
        case .timberBoards: return 9
        case .railwaySleepers: return 28
        case .metalComposite: return 19
        }
    }
    /// Warm preview fill for the box face.
    var faceColor: Color {
        switch self {
        case .timberBoards: return AppColor.timber
        case .railwaySleepers: return Color(hex: "#8A5A2B")
        case .metalComposite: return Color(hex: "#9AA7B6")
        }
    }
}

enum UseFrequency: String, Codable, CaseIterable, Identifiable {
    case occasional, seasonal, frequent
    var id: String { rawValue }
    var label: String {
        switch self {
        case .occasional: return "Occasional"
        case .seasonal: return "Seasonal"
        case .frequent: return "Frequent"
        }
    }
    var icon: String {
        switch self {
        case .occasional: return "calendar"
        case .seasonal: return "leaf.fill"
        case .frequent: return "calendar.badge.clock"
        }
    }
}

enum SoilMix: String, Codable, CaseIterable, Identifiable {
    case topsoil, compostMix, noDigLayers
    var id: String { rawValue }
    var label: String {
        switch self {
        case .topsoil: return "Topsoil"
        case .compostMix: return "Compost Mix"
        case .noDigLayers: return "No-dig Layers"
        }
    }
    var icon: String {
        switch self {
        case .topsoil: return "square.fill"
        case .compostMix: return "square.stack.3d.up.fill"
        case .noDigLayers: return "square.stack.3d.down.right.fill"
        }
    }
    /// Loose bulk density (kg per m³) — used for weight hints.
    var densityKgM3: Double {
        switch self {
        case .topsoil: return 1300
        case .compostMix: return 900
        case .noDigLayers: return 750
        }
    }
    /// Mix component split (label, fraction). Drives the live preview layers.
    var components: [(String, Double, Color)] {
        switch self {
        case .topsoil:
            return [("Screened topsoil", 1.0, AppColor.soil)]
        case .compostMix:
            return [("Topsoil", 0.6, AppColor.soil),
                    ("Compost", 0.4, AppColor.bedGreen)]
        case .noDigLayers:
            return [("Topsoil cap", 0.35, AppColor.soil),
                    ("Compost", 0.45, AppColor.bedGreen),
                    ("Cardboard / mulch base", 0.20, AppColor.timber)]
        }
    }
}

enum BedSizePreset: String, CaseIterable, Identifiable {
    case small, standard, large
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    /// length, width, height in cm.
    var dims: (Double, Double, Double) {
        switch self {
        case .small: return (120, 80, 30)
        case .standard: return (200, 100, 40)
        case .large: return (240, 120, 50)
        }
    }
}

enum AccessSides: String, Codable, CaseIterable, Identifiable {
    case one, two
    var id: String { rawValue }
    var label: String { self == .one ? "One side" : "Two sides" }
    var icon: String { self == .one ? "arrow.right.to.line" : "arrow.left.and.right" }
    var multiplier: Double { self == .one ? 1 : 2 }
}

enum SunOrientation: String, Codable, CaseIterable, Identifiable {
    case northSouth, eastWest
    var id: String { rawValue }
    var label: String { self == .northSouth ? "Rows N–S" : "Rows E–W" }
    var detail: String {
        self == .northSouth
            ? "Beds run North–South — even sun on both long sides."
            : "Beds run East–West — taller crops to the North end."
    }
    var icon: String { self == .northSouth ? "arrow.up.and.down" : "arrow.left.and.right" }
}

enum BedStatus: String, Codable, CaseIterable, Identifiable {
    case planned, building, filled, done
    var id: String { rawValue }
    var label: String {
        switch self {
        case .planned: return "Planned"
        case .building: return "Building"
        case .filled: return "Filled"
        case .done: return "Done"
        }
    }
    var color: Color {
        switch self {
        case .planned: return AppColor.textSecondary
        case .building: return AppColor.primary
        case .filled: return AppColor.secondary
        case .done: return AppColor.ok
        }
    }
    var icon: String {
        switch self {
        case .planned: return "square.dashed"
        case .building: return "hammer.fill"
        case .filled: return "square.fill.on.square.fill"
        case .done: return "checkmark.seal.fill"
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low, normal, high
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .low: return AppColor.textSecondary
        case .normal: return AppColor.primary
        case .high: return AppColor.action
        }
    }
}

enum SettlingIssue: String, Codable, CaseIterable, Identifiable {
    case boardBowing, rot, soilSettling, cornerSkew, drainageBlock, pestDamage
    var id: String { rawValue }
    var label: String {
        switch self {
        case .boardBowing: return "Board bowing"
        case .rot: return "Timber rot"
        case .soilSettling: return "Soil settled"
        case .cornerSkew: return "Corner skew"
        case .drainageBlock: return "Drainage block"
        case .pestDamage: return "Pest damage"
        }
    }
    var icon: String {
        switch self {
        case .boardBowing: return "wind"
        case .rot: return "drop.triangle.fill"
        case .soilSettling: return "arrow.down.to.line"
        case .cornerSkew: return "skew"
        case .drainageBlock: return "exclamationmark.octagon.fill"
        case .pestDamage: return "ant.fill"
        }
    }
    var fixHint: String {
        switch self {
        case .boardBowing: return "Add a mid-span brace or cross-tie."
        case .rot: return "Re-treat or replace the affected board."
        case .soilSettling: return "Top up soil after the next watering."
        case .cornerSkew: return "Re-square and re-fix the corner post."
        case .drainageBlock: return "Clear drain holes / refresh the gravel base."
        case .pestDamage: return "Add rodent mesh to the base."
        }
    }
}

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case topUpSoil, treatTimber, checkDrainage, seasonalPrep, refillAfterRain
    var id: String { rawValue }
    var label: String {
        switch self {
        case .topUpSoil: return "Top up soil"
        case .treatTimber: return "Treat the timber"
        case .checkDrainage: return "Check drainage"
        case .seasonalPrep: return "Seasonal prep"
        case .refillAfterRain: return "Refill after rain"
        }
    }
    var icon: String {
        switch self {
        case .topUpSoil: return "arrow.up.bin.fill"
        case .treatTimber: return "paintbrush.fill"
        case .checkDrainage: return "drop.triangle.fill"
        case .seasonalPrep: return "leaf.fill"
        case .refillAfterRain: return "cloud.rain.fill"
        }
    }
    var detail: String {
        switch self {
        case .topUpSoil: return "Soil settles after the first rains — top up to the rim."
        case .treatTimber: return "Re-oil or treat the boards so the frame lasts longer."
        case .checkDrainage: return "After heavy rain, confirm water drains and isn't pooling."
        case .seasonalPrep: return "New season — refresh compost and check the frame."
        case .refillAfterRain: return "Check fill depth after rain and top up settled soil."
        }
    }
}

enum HistoryKind: String, Codable {
    case bedAdded, soilFilled, materialSet, settlingLogged, approved, reminderSet, layoutBuilt, repaired, duplicated
    var icon: String {
        switch self {
        case .bedAdded: return "plus.square.fill.on.square.fill"
        case .soilFilled: return "square.fill.on.square.fill"
        case .materialSet: return "rectangle.split.3x1.fill"
        case .settlingLogged: return "exclamationmark.triangle.fill"
        case .approved: return "checkmark.seal.fill"
        case .reminderSet: return "bell.badge.fill"
        case .layoutBuilt: return "square.grid.3x3.fill"
        case .repaired: return "wrench.and.screwdriver.fill"
        case .duplicated: return "plus.square.on.square"
        }
    }
    var color: Color {
        switch self {
        case .bedAdded: return AppColor.primary
        case .soilFilled: return AppColor.volume
        case .materialSet: return AppColor.timber
        case .settlingLogged: return AppColor.warn
        case .approved: return AppColor.ok
        case .reminderSet: return AppColor.secondary
        case .layoutBuilt: return AppColor.path
        case .repaired: return AppColor.primaryGlow
        case .duplicated: return AppColor.primaryGlow
        }
    }
}

enum ApprovalDecision: String, Codable, CaseIterable, Identifiable {
    case approved, hold, rejected
    var id: String { rawValue }
    var label: String {
        switch self {
        case .approved: return "Approved"
        case .hold: return "On hold"
        case .rejected: return "Rework"
        }
    }
    var color: Color {
        switch self {
        case .approved: return AppColor.ok
        case .hold: return AppColor.secondary
        case .rejected: return AppColor.error
        }
    }
    var icon: String {
        switch self {
        case .approved: return "checkmark.circle.fill"
        case .hold: return "pause.circle.fill"
        case .rejected: return "arrow.uturn.backward.circle.fill"
        }
    }
}

enum SiteCondition: String, Codable, CaseIterable, Identifiable {
    case sun, shade, slope, existingBed, wind
    var id: String { rawValue }
    var label: String {
        switch self {
        case .sun: return "Full sun"
        case .shade: return "Shade"
        case .slope: return "Slope"
        case .existingBed: return "Existing bed"
        case .wind: return "Wind"
        }
    }
    var icon: String {
        switch self {
        case .sun: return "sun.max.fill"
        case .shade: return "cloud.fill"
        case .slope: return "triangle.fill"
        case .existingBed: return "leaf.fill"
        case .wind: return "wind"
        }
    }
    var color: Color {
        switch self {
        case .sun: return AppColor.secondary
        case .shade: return AppColor.path
        case .slope: return AppColor.action
        case .existingBed: return AppColor.bedGreen
        case .wind: return AppColor.primary
        }
    }
}

enum LayoutKind: String, Codable, CaseIterable, Identifiable {
    case bed, path, water, tree, compost
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .bed: return "rectangle.fill"
        case .path: return "rectangle.split.2x1"
        case .water: return "drop.fill"
        case .tree: return "tree.fill"
        case .compost: return "trash.fill"
        }
    }
    var color: Color {
        switch self {
        case .bed: return AppColor.timber
        case .path: return AppColor.path
        case .water: return AppColor.primary
        case .tree: return AppColor.bedGreen
        case .compost: return AppColor.soil
        }
    }
}

enum UnitSystem: String, Codable, CaseIterable, Identifiable {
    case metric, imperial
    var id: String { rawValue }
    var label: String { self == .metric ? "Metric (cm, m³)" : "Imperial (in, ft³)" }
}

// MARK: - Core models

struct Bed: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String = "New Bed"
    var material: BedMaterial = .timberBoards
    var lengthCm: Double = 200
    var widthCm: Double = 100
    var heightCm: Double = 40
    var count: Int = 1
    var tolerancePct: Double = 5
    var boardHeightCm: Double = 20
    var thicknessCm: Double = 4
    var coveragePct: Double = 100
    var fillDepthCm: Double = 35
    var soilMix: SoilMix = .compostMix
    // base
    var weedMembrane: Bool = true
    var liner: Bool = false
    var rodentMesh: Bool = false
    var drainage: Bool = true
    // access
    var accessSides: AccessSides = .two
    var reachLimitCm: Double = 60
    var pathWidthCm: Double = 60
    // level / drainage
    var slopePct: Double = 0
    var levelMethod: String = "Dig-in low side"
    var drainHoles: Int = 0
    var basePrep: String = "Tamped gravel"
    // irrigation
    var dripLine: Bool = false
    var waterDemandL: Double = 0
    var connection: String = "Tap timer"
    var irrigationSchedule: String = "Daily AM"
    // build sequence
    var cleared: Bool = false
    var leveled: Bool = false
    var frameBuilt: Bool = false
    var linerIn: Bool = false
    var soilFilled: Bool = false
    var planted: Bool = false
    // sun
    var sunOrientation: SunOrientation = .northSouth
    // meta
    var status: BedStatus = .planned
    var priority: Priority = .normal
    var photoFile: String? = nil
    var notes: String = ""
    var date: Date = Date()
    var createdAt: Date = Date()

    // Derived geometry
    var lengthM: Double { lengthCm / 100 }
    var widthM: Double { widthCm / 100 }
    var heightM: Double { heightCm / 100 }
    var fillDepthM: Double { min(heightCm, fillDepthCm) / 100 }
    var areaM2: Double { lengthM * widthM }
    var perimeterM: Double { 2 * (lengthM + widthM) }
    var volumePerBedM3: Double { areaM2 * fillDepthM }
    var totalVolumeM3: Double { volumePerBedM3 * Double(max(1, count)) }

    /// 0...1 across the 6 build stages.
    var buildProgress: Double {
        let stages = [cleared, leveled, frameBuilt, linerIn, soilFilled, planted]
        return Double(stages.filter { $0 }.count) / Double(stages.count)
    }
}

struct SettlingNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var bedID: UUID
    var type: SettlingIssue
    var severity: Int = 3            // 1...5
    var note: String = ""
    var fixAction: String = ""
    var photoFile: String? = nil
    var createdAt: Date = Date()

    var color: Color {
        switch severity {
        case 1: return AppColor.ok
        case 2, 3: return AppColor.warn
        case 4: return AppColor.action
        default: return AppColor.error
        }
    }
}

struct SiteMarkup: Identifiable, Codable, Equatable {
    var id = UUID()
    var bedID: UUID? = nil
    var photoFile: String? = nil
    var area: String = ""
    var condition: SiteCondition = .sun
    var severity: Int = 2
    var caption: String = ""
    var createdAt: Date = Date()
}

struct SPoint: Codable, Equatable { var x: Double; var y: Double }

struct Approval: Identifiable, Codable, Equatable {
    var id = UUID()
    var bedID: UUID? = nil
    var reviewer: String = ""
    var decision: ApprovalDecision = .approved
    var strokes: [[SPoint]] = []
    var note: String = ""
    var date: Date = Date()
}

struct Reminder: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: ReminderType
    var date: Date
    var note: String = ""
    var enabled: Bool = true
    var notificationId: String = UUID().uuidString
    var bedID: UUID? = nil
}

struct HistoryEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: HistoryKind
    var title: String
    var detail: String
    var date: Date
}

struct LayoutItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: LayoutKind
    var x: Double = 0.5          // 0...1
    var y: Double = 0.5
    var label: String = ""
}

struct LayoutPlan: Codable, Equatable {
    var gridCols: Int = 2
    var pathWidthCm: Double = 60
    var wheelbarrowAccess: Bool = true
    var sunOrientation: SunOrientation = .northSouth
    var canvasNote: String = ""
    var items: [LayoutItem] = []
}

struct UnitPrices: Codable, Equatable {
    var timberBoard: Double = 9
    var sleeper: Double = 28
    var metalPanel: Double = 19
    var cornerPost: Double = 6
    var fixingPack: Double = 8          // box of fixings
    var soilBag: Double = 4             // per bag
    var soilBulkM3: Double = 38         // per m³ bulk
    var membraneM2: Double = 1.2
    var meshM2: Double = 2.4
    var dripPerBed: Double = 14

    func boardPrice(_ m: BedMaterial) -> Double {
        switch m {
        case .timberBoards: return timberBoard
        case .railwaySleepers: return sleeper
        case .metalComposite: return metalPanel
        }
    }
}

// MARK: - AppData (single source of truth + persistence)

final class AppData: ObservableObject {

    @Published var beds: [Bed] = [] { didSet { persist() } }
    @Published var settlingNotes: [SettlingNote] = [] { didSet { persist() } }
    @Published var markups: [SiteMarkup] = [] { didSet { persist() } }
    @Published var approvals: [Approval] = [] { didSet { persist() } }
    @Published var reminders: [Reminder] = [] { didSet { persist() } }
    @Published var history: [HistoryEvent] = [] { didSet { persist() } }
    @Published var layout: LayoutPlan = LayoutPlan() { didSet { persist() } }

    // Preferences / profile
    @Published var defaultMaterial: BedMaterial = .timberBoards { didSet { persist() } }
    @Published var defaultSoilMix: SoilMix = .compostMix { didSet { persist() } }
    @Published var useFrequency: UseFrequency = .seasonal { didSet { persist() } }
    @Published var bagLiters: Double = 50 { didSet { persist() } }     // soil bag size
    @Published var orderBufferPct: Double = 12 { didSet { persist() } } // settling buffer
    @Published var themeMode: ThemeMode = .light { didSet { persist() } }
    @Published var unitSystem: UnitSystem = .metric { didSet { persist() } }
    @Published var currency: String = "$" { didSet { persist() } }
    @Published var prices: UnitPrices = UnitPrices() { didSet { persist() } }
    @Published var notificationsEnabled: Bool = true { didSet { persist() } }

    // Transient selection
    @Published var selectedBedID: UUID?

    private var loaded = false
    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("bedbuild_state.json")
    }()

    init() {
        load()
        loaded = true
        if selectedBedID == nil { selectedBedID = beds.first?.id }
    }

    // MARK: Computed roll-ups

    var totalBeds: Int { beds.reduce(0) { $0 + max(1, $1.count) } }
    var totalArea: Double { beds.reduce(0) { $0 + $1.areaM2 * Double(max(1, $1.count)) } }
    var totalSoilVolume: Double { beds.reduce(0) { $0 + $1.totalVolumeM3 } }

    /// Garden readiness 0...100 — average build progress weighted by bed count.
    var readinessPercent: Double {
        guard !beds.isEmpty else { return 0 }
        let totalUnits = Double(totalBeds)
        let done = beds.reduce(0.0) { $0 + $1.buildProgress * Double(max(1, $1.count)) }
        return totalUnits > 0 ? (done / totalUnits) * 100 : 0
    }

    var soilTopUpNeeded: [Bed] {
        beds.filter { $0.soilFilled && !$0.planted }
    }

    var selectedBed: Bed? {
        guard let id = selectedBedID else { return beds.first }
        return beds.first(where: { $0.id == id }) ?? beds.first
    }

    func bed(_ id: UUID?) -> Bed? {
        guard let id = id else { return nil }
        return beds.first(where: { $0.id == id })
    }
    func bedName(_ id: UUID?) -> String {
        guard let id = id, let b = beds.first(where: { $0.id == id }) else { return "Garden" }
        return b.title
    }
    func notes(for bedID: UUID) -> [SettlingNote] {
        settlingNotes.filter { $0.bedID == bedID }.sorted { $0.createdAt > $1.createdAt }
    }
    func markups(for bedID: UUID) -> [SiteMarkup] {
        markups.filter { $0.bedID == bedID }.sorted { $0.createdAt > $1.createdAt }
    }

    // MARK: Bindings

    func bedBinding(_ id: UUID) -> Binding<Bed>? {
        guard let idx = beds.firstIndex(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { self.beds.indices.contains(idx) ? self.beds[idx] : self.beds[0] },
            set: { nv in if self.beds.indices.contains(idx) { self.beds[idx] = nv } })
    }

    // MARK: Bed mutations

    @discardableResult
    func addBed(_ bed: Bed) -> Bed {
        var b = bed
        b.createdAt = Date()
        beds.append(b)
        selectedBedID = b.id
        log(.bedAdded, title: "Bed added",
            detail: "\(b.title) · \(b.material.short) · \(fmtVol(b.totalVolumeM3))")
        return b
    }

    func updateBed(_ bed: Bed) {
        guard let idx = beds.firstIndex(where: { $0.id == bed.id }) else { return }
        beds[idx] = bed
    }

    func deleteBed(_ bed: Bed) {
        PhotoStore.delete(bed.photoFile)
        for n in settlingNotes where n.bedID == bed.id { PhotoStore.delete(n.photoFile) }
        for m in markups where m.bedID == bed.id { PhotoStore.delete(m.photoFile) }
        settlingNotes.removeAll { $0.bedID == bed.id }
        markups.removeAll { $0.bedID == bed.id }
        beds.removeAll { $0.id == bed.id }
        if selectedBedID == bed.id { selectedBedID = beds.first?.id }
    }

    @discardableResult
    func duplicateBed(_ bed: Bed) -> Bed {
        var copy = bed
        copy.id = UUID()
        copy.title = bed.title + " copy"
        copy.photoFile = nil
        copy.createdAt = Date()
        copy.status = .planned
        copy.cleared = false; copy.leveled = false; copy.frameBuilt = false
        copy.linerIn = false; copy.soilFilled = false; copy.planted = false
        beds.append(copy)
        selectedBedID = copy.id
        log(.duplicated, title: "Bed duplicated", detail: "\(copy.title)")
        return copy
    }

    // MARK: Settling notes

    func addNote(_ note: SettlingNote) {
        settlingNotes.insert(note, at: 0)
        log(.settlingLogged, title: "Issue logged",
            detail: "\(note.type.label) (sev \(note.severity)) on \(bedName(note.bedID))")
    }
    func deleteNote(_ note: SettlingNote) {
        PhotoStore.delete(note.photoFile)
        settlingNotes.removeAll { $0.id == note.id }
    }

    // MARK: Site markups

    func addMarkup(_ m: SiteMarkup) {
        markups.insert(m, at: 0)
    }
    func deleteMarkup(_ m: SiteMarkup) {
        PhotoStore.delete(m.photoFile)
        markups.removeAll { $0.id == m.id }
    }

    // MARK: Approvals

    func addApproval(_ a: Approval) {
        approvals.insert(a, at: 0)
        log(.approved, title: "Bed \(a.decision.label.lowercased())",
            detail: "\(bedName(a.bedID)) · \(a.reviewer.isEmpty ? "Reviewer" : a.reviewer)")
    }
    func deleteApproval(_ a: Approval) {
        approvals.removeAll { $0.id == a.id }
    }

    // MARK: History

    func log(_ kind: HistoryKind, title: String, detail: String) {
        history.insert(HistoryEvent(kind: kind, title: title, detail: detail, date: Date()), at: 0)
        if history.count > 120 { history.removeLast(history.count - 120) }
    }

    // MARK: Reminders

    func addReminder(_ r: Reminder) {
        var rem = r
        if notificationsEnabled && rem.enabled {
            rem.notificationId = NotificationManager.shared.schedule(rem)
        }
        reminders.insert(rem, at: 0)
        log(.reminderSet, title: "Reminder set",
            detail: "\(rem.type.label) · \(bbShortDate.string(from: rem.date))")
    }
    func toggleReminder(_ r: Reminder) {
        guard let idx = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        reminders[idx].enabled.toggle()
        if reminders[idx].enabled {
            reminders[idx].notificationId = NotificationManager.shared.schedule(reminders[idx])
        } else {
            NotificationManager.shared.cancel(identifier: reminders[idx].notificationId)
        }
    }
    func deleteReminder(_ r: Reminder) {
        NotificationManager.shared.cancel(identifier: r.notificationId)
        reminders.removeAll { $0.id == r.id }
    }

    // MARK: Codable snapshot

    private struct Snapshot: Codable {
        var beds: [Bed]
        var settlingNotes: [SettlingNote]
        var markups: [SiteMarkup]
        var approvals: [Approval]
        var reminders: [Reminder]
        var history: [HistoryEvent]
        var layout: LayoutPlan
        var defaultMaterial: BedMaterial
        var defaultSoilMix: SoilMix
        var useFrequency: UseFrequency
        var bagLiters: Double
        var orderBufferPct: Double
        var themeMode: String
        var unitSystem: UnitSystem
        var currency: String
        var prices: UnitPrices
        var notificationsEnabled: Bool
    }

    private func snapshot() -> Snapshot {
        Snapshot(beds: beds, settlingNotes: settlingNotes, markups: markups, approvals: approvals,
                 reminders: reminders, history: history, layout: layout,
                 defaultMaterial: defaultMaterial, defaultSoilMix: defaultSoilMix,
                 useFrequency: useFrequency, bagLiters: bagLiters, orderBufferPct: orderBufferPct,
                 themeMode: themeMode.rawValue, unitSystem: unitSystem, currency: currency,
                 prices: prices, notificationsEnabled: notificationsEnabled)
    }

    private func persist() {
        guard loaded else { return }
        do {
            let data = try JSONEncoder().encode(snapshot())
            try data.write(to: fileURL, options: .atomic)
        } catch { print("BedBuild persist error: \(error)") }
    }

    func exportJSONString() -> String {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let d = try? enc.encode(snapshot()), let s = String(data: d, encoding: .utf8) { return s }
        return "{}"
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        beds = snap.beds
        settlingNotes = snap.settlingNotes
        markups = snap.markups
        approvals = snap.approvals
        reminders = snap.reminders
        history = snap.history
        layout = snap.layout
        defaultMaterial = snap.defaultMaterial
        defaultSoilMix = snap.defaultSoilMix
        useFrequency = snap.useFrequency
        bagLiters = snap.bagLiters
        orderBufferPct = snap.orderBufferPct
        themeMode = ThemeMode(rawValue: snap.themeMode) ?? .light
        unitSystem = snap.unitSystem
        currency = snap.currency
        prices = snap.prices
        notificationsEnabled = snap.notificationsEnabled
    }

    // MARK: Formatting helpers

    func fmtVol(_ m3: Double) -> String {
        if unitSystem == .imperial {
            return String(format: "%.1f ft³", m3 * 35.3147)
        }
        if m3 < 1 { return String(format: "%.0f L", m3 * 1000) }
        return String(format: "%.2f m³", m3)
    }
    func fmtLen(_ cm: Double) -> String {
        if unitSystem == .imperial { return String(format: "%.0f in", cm / 2.54) }
        return cm >= 100 ? String(format: "%.2f m", cm / 100) : String(format: "%.0f cm", cm)
    }
    func money(_ v: Double) -> String { "\(currency)\(Int(v.rounded()))" }

    // MARK: Data management

    func resetAll() {
        for b in beds { PhotoStore.delete(b.photoFile) }
        for n in settlingNotes { PhotoStore.delete(n.photoFile) }
        for m in markups { PhotoStore.delete(m.photoFile) }
        NotificationManager.shared.cancelAll()
        beds = []; settlingNotes = []; markups = []; approvals = []
        reminders = []; history = []
        layout = LayoutPlan()
        selectedBedID = nil
    }

    /// Seed a realistic sample garden (Onboarding "Use Sample" / Settings).
    func loadSampleData() {
        func daysAgo(_ d: Int) -> Date { Calendar.current.date(byAdding: .day, value: -d, to: Date()) ?? Date() }

        var a = Bed(title: "Tomato Long Bed", material: .timberBoards,
                    lengthCm: 240, widthCm: 100, heightCm: 40, count: 1)
        a.fillDepthCm = 36; a.soilMix = .compostMix; a.weedMembrane = true; a.drainage = true
        a.accessSides = .two; a.pathWidthCm = 60; a.dripLine = true; a.waterDemandL = 9
        a.cleared = true; a.leveled = true; a.frameBuilt = true; a.linerIn = true; a.soilFilled = true
        a.status = .filled; a.priority = .high; a.date = daysAgo(8)

        var b = Bed(title: "Herb Square", material: .timberBoards,
                    lengthCm: 100, widthCm: 100, heightCm: 30, count: 2)
        b.fillDepthCm = 26; b.soilMix = .noDigLayers; b.weedMembrane = true
        b.accessSides = .two; b.pathWidthCm = 50
        b.cleared = true; b.leveled = true; b.frameBuilt = true
        b.status = .building; b.priority = .normal; b.date = daysAgo(3)

        var c = Bed(title: "Sleeper Deep Bed", material: .railwaySleepers,
                    lengthCm: 200, widthCm: 120, heightCm: 50, count: 1)
        c.boardHeightCm = 25; c.thicknessCm = 12; c.fillDepthCm = 45; c.soilMix = .topsoil
        c.weedMembrane = true; c.rodentMesh = true; c.drainage = true
        c.accessSides = .two; c.pathWidthCm = 70; c.slopePct = 4; c.drainHoles = 6
        c.status = .planned; c.priority = .normal; c.date = daysAgo(1)

        beds = [a, b, c]
        selectedBedID = a.id

        settlingNotes = [
            SettlingNote(bedID: a.id, type: .soilSettling, severity: 2,
                         note: "Dropped ~3 cm after first watering.",
                         fixAction: "Top up compost to the rim.", createdAt: daysAgo(2)),
            SettlingNote(bedID: c.id, type: .cornerSkew, severity: 3,
                         note: "Down-slope corner pulling out.",
                         fixAction: "Re-square and add a corner stake.", createdAt: daysAgo(1)),
        ]
        markups = [
            SiteMarkup(bedID: a.id, area: "South fence line", condition: .sun, severity: 1,
                       caption: "Best sun all afternoon.", createdAt: daysAgo(9)),
            SiteMarkup(bedID: c.id, area: "Back corner", condition: .slope, severity: 3,
                       caption: "Noticeable fall toward the wall.", createdAt: daysAgo(6)),
        ]
        layout = LayoutPlan(gridCols: 2, pathWidthCm: 60, wheelbarrowAccess: true,
                            sunOrientation: .northSouth, canvasNote: "Tap to drop beds, paths and a water point.",
                            items: [
                                LayoutItem(kind: .bed, x: 0.30, y: 0.30, label: "Tomato"),
                                LayoutItem(kind: .bed, x: 0.70, y: 0.30, label: "Herbs"),
                                LayoutItem(kind: .bed, x: 0.30, y: 0.70, label: "Deep"),
                                LayoutItem(kind: .path, x: 0.5, y: 0.5, label: "Main path"),
                                LayoutItem(kind: .water, x: 0.85, y: 0.85, label: "Tap"),
                            ])
        approvals = [
            Approval(bedID: a.id, reviewer: "Site owner", decision: .approved,
                     note: "Frame square, soil to rim.", date: daysAgo(7)),
        ]
        history = [
            HistoryEvent(kind: .soilFilled, title: "Soil filled", detail: "Tomato Long Bed · 0.86 m³", date: daysAgo(8)),
            HistoryEvent(kind: .settlingLogged, title: "Issue logged", detail: "Soil settled on Tomato Long Bed", date: daysAgo(2)),
            HistoryEvent(kind: .approved, title: "Bed approved", detail: "Tomato Long Bed · Site owner", date: daysAgo(7)),
            HistoryEvent(kind: .layoutBuilt, title: "Layout built", detail: "3 beds · 60 cm paths · N–S", date: daysAgo(6)),
            HistoryEvent(kind: .bedAdded, title: "Bed added", detail: "Sleeper Deep Bed · Sleeper", date: daysAgo(1)),
        ]
    }
}
