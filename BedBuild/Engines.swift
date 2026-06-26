import Foundation

// MARK: - Soil Volume Engine
//
// Core of the app. Fill volume = length × width × fill-depth (capped at the
// board height). The result is translated into bags (by bag size) and loose
// bulk (m³), then split by the chosen mix. A settling buffer adds order margin
// so the bed can be topped to the rim after the first rains.

struct SoilComponent: Identifiable {
    let id = UUID()
    let label: String
    let fraction: Double
    let volumeM3: Double
}

struct SoilVolumeResult {
    let perBedM3: Double
    let count: Int
    let netM3: Double            // perBed × count
    let bufferM3: Double         // settling buffer
    let orderM3: Double          // net + buffer (what to actually buy)
    let bags: Int                // order volume in bags
    let bulkM3: Double           // order volume as loose bulk
    let weightKg: Double         // approx delivered weight
    let components: [SoilComponent]
    let note: String
}

enum SoilVolumeEngine {

    static func compute(bed: Bed, bagLiters: Double, bufferPct: Double) -> SoilVolumeResult {
        let perBed = max(0, bed.volumePerBedM3)
        let count = max(1, bed.count)
        let net = perBed * Double(count)
        let buffer = net * (max(0, bufferPct) / 100)
        let order = net + buffer

        let bagM3 = max(0.001, bagLiters / 1000)
        let bags = Int((order / bagM3).rounded(.up))
        let weight = order * bed.soilMix.densityKgM3

        let components = bed.soilMix.components.map { comp in
            SoilComponent(label: comp.0, fraction: comp.1, volumeM3: order * comp.1)
        }

        let note: String
        if perBed <= 0 {
            note = "Set a fill depth above zero to calculate the soil volume."
        } else {
            note = "Fill \(count) bed\(count > 1 ? "s" : "") to \(Int(bed.fillDepthCm)) cm. Order ~\(String(format: "%.2f", order)) m³ — that's \(bags) × \(Int(bagLiters)) L bags or \(String(format: "%.2f", order)) m³ loose, including a \(Int(bufferPct))% settling buffer."
        }

        return SoilVolumeResult(perBedM3: perBed, count: count, netM3: net,
                                bufferM3: buffer, orderM3: order, bags: bags,
                                bulkM3: order, weightKg: weight,
                                components: components, note: note)
    }
}

// MARK: - Reach & Width Engine
//
// A bed is only useful if you can reach the centre without standing on the soil.
// Comfortable reach is ~reachLimit from each accessible side. With two-side
// access the reachable span is 2×reachLimit; with one side it is reachLimit.
// We also recommend a path width that clears a wheelbarrow.

struct ReachResult {
    let widthCm: Double
    let reachableCm: Double          // total reachable span
    let centreReachable: Bool
    let overshootCm: Double           // how far the centre is beyond reach (0 if ok)
    let recommendedMaxWidthCm: Double
    let pathOk: Bool
    let verdict: String
    let advice: String
    let isGood: Bool
}

enum ReachWidthEngine {

    static let wheelbarrowMinCm: Double = 60

    static func check(bed: Bed) -> ReachResult {
        let reach = max(20, bed.reachLimitCm)
        let reachable = reach * bed.accessSides.multiplier
        let half = bed.widthCm / 2
        // From a given side you must reach the far edge of YOUR half (two-side)
        // or the whole width (one-side).
        let neededReach = bed.accessSides == .two ? half : bed.widthCm
        let centreReachable = neededReach <= reach + 0.5
        let overshoot = max(0, neededReach - reach)
        let recommendedMax = reach * bed.accessSides.multiplier

        let pathOk = bed.pathWidthCm >= wheelbarrowMinCm

        let verdict: String
        let advice: String
        if centreReachable {
            verdict = "Centre within reach"
            advice = bed.accessSides == .two
                ? "Both long sides reach past the middle — no stepping on the soil."
                : "From one side you can reach the far edge — good for a wall-side bed."
        } else {
            verdict = "Too wide to reach"
            advice = bed.accessSides == .two
                ? "Narrow to ≤ \(Int(recommendedMax)) cm, or open access on both long sides, to reach the centre."
                : "One-side access needs width ≤ \(Int(reach)) cm. Add access on the other side or narrow the bed."
        }

        return ReachResult(widthCm: bed.widthCm, reachableCm: reachable,
                           centreReachable: centreReachable, overshootCm: overshoot,
                           recommendedMaxWidthCm: recommendedMax, pathOk: pathOk,
                           verdict: verdict, advice: advice,
                           isGood: centreReachable && pathOk)
    }
}

// MARK: - Board & Corner Engine
//
// Courses (layers) = ceil(height / board face). Linear board metres = perimeter
// × layers. Boards = linear ÷ stock length. 4 corner posts per bed, plus fixings
// for each course-to-post joint and mid-span fixings.

struct BoardResult {
    let layers: Int
    let perimeterM: Double
    let linearMetresPerBed: Double
    let boardsPerBed: Int
    let cornerPostsPerBed: Int
    let fixingsPerBed: Int
    let count: Int
    let boardsTotal: Int
    let postsTotal: Int
    let fixingsTotal: Int
    let stockLengthCm: Double
}

enum BoardEngine {

    static func compute(bed: Bed) -> BoardResult {
        let layers = max(1, Int((bed.heightCm / max(1, bed.boardHeightCm)).rounded(.up)))
        let perimeter = bed.perimeterM
        let stock = bed.material.stockLengthCm
        let linearPerBed = perimeter * Double(layers)
        let boardsPerBed = max(4, Int((linearPerBed / (stock / 100)).rounded(.up)))
        let posts = 4
        // 4 fixings per course at each of 4 corners, plus 2 mid fixings per board.
        let fixingsPerBed = layers * 4 * 4 + boardsPerBed * 2
        let count = max(1, bed.count)

        return BoardResult(layers: layers, perimeterM: perimeter,
                           linearMetresPerBed: linearPerBed, boardsPerBed: boardsPerBed,
                           cornerPostsPerBed: posts, fixingsPerBed: fixingsPerBed,
                           count: count, boardsTotal: boardsPerBed * count,
                           postsTotal: posts * count, fixingsTotal: fixingsPerBed * count,
                           stockLengthCm: stock)
    }
}

// MARK: - Material List Engine (aggregates the whole garden)

enum MaterialEngine {

    struct Line: Identifiable {
        let id = UUID()
        let item: String
        let quantity: String
        let group: String
    }

    static func list(beds: [Bed], bagLiters: Double, bufferPct: Double) -> [Line] {
        guard !beds.isEmpty else { return [] }

        var boards = 0, posts = 0, fixings = 0
        var soilM3 = 0.0
        var membraneM2 = 0.0, meshM2 = 0.0
        var dripBeds = 0
        var byMaterial: [BedMaterial: Int] = [:]

        for bed in beds {
            let b = BoardEngine.compute(bed: bed)
            boards += b.boardsTotal
            posts += b.postsTotal
            fixings += b.fixingsTotal
            byMaterial[bed.material, default: 0] += b.boardsTotal

            let v = SoilVolumeEngine.compute(bed: bed, bagLiters: bagLiters, bufferPct: bufferPct)
            soilM3 += v.orderM3

            let footprint = bed.areaM2 * Double(max(1, bed.count))
            if bed.weedMembrane || bed.liner { membraneM2 += footprint }
            if bed.rodentMesh { meshM2 += footprint }
            if bed.dripLine { dripBeds += bed.count }
        }
        let bags = Int((soilM3 / max(0.001, bagLiters / 1000)).rounded(.up))

        var lines: [Line] = []
        for (mat, qty) in byMaterial.sorted(by: { $0.value > $1.value }) {
            lines.append(Line(item: "\(mat.label) (\(Int(mat.stockLengthCm)) cm)",
                              quantity: "\(qty) pcs", group: "Boards & posts"))
        }
        lines.append(Line(item: "Corner posts", quantity: "\(posts) pcs", group: "Boards & posts"))
        lines.append(Line(item: "Screws / fixings", quantity: "\(fixings) pcs", group: "Boards & posts"))

        lines.append(Line(item: "Soil / mix (loose)", quantity: String(format: "%.2f m³", soilM3), group: "Soil & mix"))
        lines.append(Line(item: "Soil in bags", quantity: "\(bags) × \(Int(bagLiters)) L", group: "Soil & mix"))

        if membraneM2 > 0 {
            lines.append(Line(item: "Weed membrane / liner", quantity: String(format: "%.1f m²", membraneM2), group: "Membrane & mesh"))
        }
        if meshM2 > 0 {
            lines.append(Line(item: "Rodent mesh", quantity: String(format: "%.1f m²", meshM2), group: "Membrane & mesh"))
        }
        if dripBeds > 0 {
            lines.append(Line(item: "Drip line kits", quantity: "\(dripBeds) bed(s)", group: "Irrigation"))
        }
        return lines
    }
}

// MARK: - Cost Engine

struct CostBreakdown: Identifiable {
    let id = UUID()
    let label: String
    let amount: Double
}

struct CostResult {
    let lines: [CostBreakdown]
    let subtotal: Double
    let reserve: Double
    let total: Double
}

enum CostEngine {

    static func estimate(beds: [Bed], prices: UnitPrices,
                         bagLiters: Double, bufferPct: Double,
                         reservePct: Double = 10) -> CostResult {
        var boardsCost = 0.0, postsCost = 0.0, fixingsCost = 0.0
        var soilCost = 0.0, membraneCost = 0.0, meshCost = 0.0, dripCost = 0.0

        for bed in beds {
            let b = BoardEngine.compute(bed: bed)
            boardsCost += Double(b.boardsTotal) * prices.boardPrice(bed.material)
            postsCost += Double(b.postsTotal) * prices.cornerPost
            fixingsCost += (Double(b.fixingsTotal) / 100.0) * prices.fixingPack

            let v = SoilVolumeEngine.compute(bed: bed, bagLiters: bagLiters, bufferPct: bufferPct)
            // Use the cheaper of bagged vs bulk for this bed.
            let bags = Double(Int((v.orderM3 / max(0.001, bagLiters / 1000)).rounded(.up)))
            let bagged = bags * prices.soilBag
            let bulk = v.orderM3 * prices.soilBulkM3
            soilCost += min(bagged, bulk)

            let footprint = bed.areaM2 * Double(max(1, bed.count))
            if bed.weedMembrane || bed.liner { membraneCost += footprint * prices.membraneM2 }
            if bed.rodentMesh { meshCost += footprint * prices.meshM2 }
            if bed.dripLine { dripCost += Double(bed.count) * prices.dripPerBed }
        }

        var lines: [CostBreakdown] = [
            CostBreakdown(label: "Boards / sleepers / panels", amount: boardsCost),
            CostBreakdown(label: "Corner posts", amount: postsCost),
            CostBreakdown(label: "Fixings", amount: fixingsCost),
            CostBreakdown(label: "Soil & mix", amount: soilCost),
        ]
        if membraneCost > 0 { lines.append(CostBreakdown(label: "Membrane / liner", amount: membraneCost)) }
        if meshCost > 0 { lines.append(CostBreakdown(label: "Rodent mesh", amount: meshCost)) }
        if dripCost > 0 { lines.append(CostBreakdown(label: "Irrigation", amount: dripCost)) }

        let subtotal = lines.reduce(0) { $0 + $1.amount }
        let reserve = subtotal * (reservePct / 100)
        return CostResult(lines: lines, subtotal: subtotal, reserve: reserve, total: subtotal + reserve)
    }
}
