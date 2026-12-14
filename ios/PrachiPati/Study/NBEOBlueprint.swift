import Foundation

/// NBEO Part I ABS content matrix (dated April 30, 2026), as published by the
/// National Board of Examiners in Optometry. 350 scored items (370 including
/// 20 pre-test items), two sessions.
///
/// Rows are the 17 condition areas in two groups; columns are the five
/// disciplines. `disciplines` lists the checkmarks in each row of the matrix.

enum NBEODiscipline: String, Codable, CaseIterable, Identifiable {
    case anatomy, biochemPhysiology, immunoMicroPath, optics, pharmacology
    var id: String { rawValue }

    var name: String {
        switch self {
        case .anatomy: "Anatomy"
        case .biochemPhysiology: "Biochemistry / Physiology"
        case .immunoMicroPath: "Immunology / Microbiology / Pathology"
        case .optics: "Optics"
        case .pharmacology: "Pharmacology"
        }
    }

    var short: String {
        switch self {
        case .anatomy: "Anatomy"
        case .biochemPhysiology: "Biochem / Physiology"
        case .immunoMicroPath: "Immuno / Micro / Path"
        case .optics: "Optics"
        case .pharmacology: "Pharmacology"
        }
    }

    /// The matrix's sub-heading, where it gives one.
    var detail: String? {
        switch self {
        case .anatomy: "Gross, neuroanatomy, histology, developmental"
        case .optics: "Geometrical, physical, ophthalmic, physiological"
        default: nil
        }
    }

    var icon: String {
        switch self {
        case .anatomy: "figure.stand"
        case .biochemPhysiology: "flask"
        case .immunoMicroPath: "allergens"
        case .optics: "eye"
        case .pharmacology: "pills"
        }
    }

    /// Share of the exam, in percent.
    var percent: ClosedRange<Int> {
        switch self {
        case .anatomy: 12...18
        case .biochemPhysiology: 10...14
        case .immunoMicroPath: 22...30
        case .optics: 31...35
        case .pharmacology: 11...17
        }
    }

    var items: ClosedRange<Int> {
        switch self {
        case .anatomy: 42...62
        case .biochemPhysiology: 35...49
        case .immunoMicroPath: 77...105
        case .optics: 108...122
        case .pharmacology: 40...60
        }
    }
}

enum NBEOGroup: String, Codable, CaseIterable {
    case refractive, health

    var name: String {
        switch self {
        case .refractive: "Refractive Status / Sensory Processes / Oculomotor Processes"
        case .health: "Normal Health / Disease / Trauma"
        }
    }

    var short: String {
        switch self {
        case .refractive: "Refractive · Sensory · Oculomotor"
        case .health: "Normal Health · Disease · Trauma"
        }
    }

    var items: Int {
        switch self {
        case .refractive: 122
        case .health: 228
        }
    }
}

struct NBEOCondition: Identifiable {
    let id: String
    /// Name as printed in the matrix.
    let official: String
    /// Shorter label for chips and rows.
    let name: String
    let group: NBEOGroup
    let items: ClosedRange<Int>
    let disciplines: [NBEODiscipline]
    var note: String? = nil

    var midpointItems: Double { Double(items.lowerBound + items.upperBound) / 2 }
    /// Midpoint share of the 350 scored items.
    var share: Double { midpointItems / Double(NBEOBlueprint.partIScoredItems) }
}

enum NBEOBlueprint {
    static let partIScoredItems = 350
    static let partITotalItems = 370
    static let partISource = "NBEO Part I ABS content matrix, April 30, 2026"

    private static let health: [NBEODiscipline] = [.anatomy, .biochemPhysiology, .immunoMicroPath, .pharmacology]

    static let partI: [NBEOCondition] = [
        // Refractive Status / Sensory Processes / Oculomotor Processes — 122 items
        NBEOCondition(id: "ametropia", official: "Ametropia", name: "Ametropia",
                      group: .refractive, items: 29...39, disciplines: [.optics]),
        NBEOCondition(id: "spectacles", official: "Ophthalmic Optics / Spectacles", name: "Ophthalmic Optics / Spectacles",
                      group: .refractive, items: 17...25, disciplines: [.optics]),
        NBEOCondition(id: "contacts", official: "Contact Lenses", name: "Contact Lenses",
                      group: .refractive, items: 8...14, disciplines: [.optics, .pharmacology]),
        NBEOCondition(id: "lowvision", official: "Low Vision", name: "Low Vision",
                      group: .refractive, items: 5...9, disciplines: [.optics]),
        NBEOCondition(id: "accommodation", official: "Accommodation / Vergence / Oculomotor Function",
                      name: "Accommodation / Vergence / Oculomotor",
                      group: .refractive, items: 10...18, disciplines: [.optics, .pharmacology]),
        NBEOCondition(id: "amblyopia", official: "Amblyopia / Strabismus", name: "Amblyopia / Strabismus",
                      group: .refractive, items: 9...17, disciplines: [.optics]),
        NBEOCondition(id: "perception", official: "Perceptual Function / Color Vision", name: "Perception / Color Vision",
                      group: .refractive, items: 10...18, disciplines: [.optics]),
        NBEOCondition(id: "development", official: "Visual and Human Development", name: "Visual & Human Development",
                      group: .refractive, items: 6...10, disciplines: [.optics]),

        // Normal Health / Disease / Trauma — 228 items
        NBEOCondition(id: "adnexa", official: "Lids / Lashes / Lacrimal System / Ocular Adnexa / Orbit",
                      name: "Lids / Lacrimal / Adnexa / Orbit",
                      group: .health, items: 20...28, disciplines: health),
        NBEOCondition(id: "cornea", official: "Conjunctiva / Cornea / Refractive Surgery",
                      name: "Conjunctiva / Cornea / Refractive Surgery",
                      group: .health, items: 34...50, disciplines: health),
        NBEOCondition(id: "lens", official: "Lens / Cataract / IOL / Pre- and Post-Operative Care",
                      name: "Lens / Cataract / IOL",
                      group: .health, items: 7...13, disciplines: health),
        NBEOCondition(id: "uvea", official: "Episclera / Sclera / Anterior Uvea", name: "Episclera / Sclera / Anterior Uvea",
                      group: .health, items: 16...24, disciplines: health),
        NBEOCondition(id: "retina", official: "Retina / Choroid / Vitreous", name: "Retina / Choroid / Vitreous",
                      group: .health, items: 17...25, disciplines: health),
        NBEOCondition(id: "neuro", official: "Optic Nerve / Neuro-Ophthalmic Pathways", name: "Optic Nerve / Neuro-Ophthalmic",
                      group: .health, items: 14...22, disciplines: health),
        NBEOCondition(id: "glaucoma", official: "Glaucoma", name: "Glaucoma",
                      group: .health, items: 13...21, disciplines: health),
        NBEOCondition(id: "emergencies", official: "Emergencies / Trauma", name: "Emergencies / Trauma",
                      group: .health, items: 8...14, disciplines: health,
                      note: "NBEO embeds these items within the other Normal Health / Disease / Trauma areas."),
        NBEOCondition(id: "systemic", official: "Systemic Health", name: "Systemic Health",
                      group: .health, items: 55...75, disciplines: health),
    ]

    /// Study-plan subject id for a Part I condition.
    static func subjectID(_ condition: NBEOCondition) -> String { "partI-" + condition.id }

    static func condition(forSubjectID id: String) -> NBEOCondition? {
        partI.first { subjectID($0) == id }
    }
}
