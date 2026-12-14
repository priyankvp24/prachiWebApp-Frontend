// Generated from NBEO's Part I ABS Content Outline (condition-based).
// Each area lists its discipline sections and the lettered topics (A, B, C…) under each.
// Emergencies / Trauma has no section of its own: NBEO embeds those items within the
// other Normal Health / Disease / Trauma areas.

struct OutlineTopic: Identifiable, Hashable {
    let id: String
    let letter: String
    let title: String
}

struct OutlineSection: Identifiable {
    let id: String
    /// Heading as printed after the area name, e.g. "Optics (Geometrical)".
    let title: String
    let discipline: NBEODiscipline
    let topics: [OutlineTopic]
}

enum NBEOOutline {
    static let partITopicCount = 266

    /// Condition id (NBEOCondition.id) → its sections in outline order.
    static let partI: [String: [OutlineSection]] = [
        "ametropia": [
            OutlineSection(id: "ametropia/optics-geometrical", title: "Optics (Geometrical)", discipline: .optics, topics: [
                OutlineTopic(id: "ametropia/optics-geometrical/A", letter: "A", title: "Refraction at single spherical or plane surfaces"),
                OutlineTopic(id: "ametropia/optics-geometrical/B", letter: "B", title: "Thin lenses"),
                OutlineTopic(id: "ametropia/optics-geometrical/C", letter: "C", title: "Thick lenses"),
                OutlineTopic(id: "ametropia/optics-geometrical/D", letter: "D", title: "Aberrations"),
                OutlineTopic(id: "ametropia/optics-geometrical/E", letter: "E", title: "Stops, pupils, and ports"),
                OutlineTopic(id: "ametropia/optics-geometrical/F", letter: "F", title: "Spherocylindrical lenses"),
                OutlineTopic(id: "ametropia/optics-geometrical/G", letter: "G", title: "Thin prisms"),
                OutlineTopic(id: "ametropia/optics-geometrical/H", letter: "H", title: "Ophthalmic and optical instruments"),
            ]),
            OutlineSection(id: "ametropia/optics-physical", title: "Optics (Physical)", discipline: .optics, topics: [
                OutlineTopic(id: "ametropia/optics-physical/A", letter: "A", title: "Wave optics"),
                OutlineTopic(id: "ametropia/optics-physical/B", letter: "B", title: "Interaction of light and matter"),
            ]),
            OutlineSection(id: "ametropia/optics-physiological", title: "Optics (Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "ametropia/optics-physiological/A", letter: "A", title: "Refractive states: emmetropia, myopia, hyperopia, astigmatism, presbyopia, anisometropia"),
                OutlineTopic(id: "ametropia/optics-physiological/B", letter: "B", title: "Anomalies of refraction: aphakia, pseudophakia, and aniseikonia"),
                OutlineTopic(id: "ametropia/optics-physiological/C", letter: "C", title: "Schematic eye models"),
                OutlineTopic(id: "ametropia/optics-physiological/D", letter: "D", title: "Dioptrics of the eye"),
                OutlineTopic(id: "ametropia/optics-physiological/E", letter: "E", title: "Image quality"),
                OutlineTopic(id: "ametropia/optics-physiological/F", letter: "F", title: "Radiation and the eye"),
            ]),
        ],
        "spectacles": [
            OutlineSection(id: "spectacles/optics-geometrical", title: "Optics (Geometrical)", discipline: .optics, topics: [
                OutlineTopic(id: "spectacles/optics-geometrical/A", letter: "A", title: "Ophthalmic and optical instruments"),
            ]),
            OutlineSection(id: "spectacles/optics-physical", title: "Optics (Physical)", discipline: .optics, topics: [
                OutlineTopic(id: "spectacles/optics-physical/A", letter: "A", title: "Polarization"),
            ]),
            OutlineSection(id: "spectacles/optics-ophthalmic", title: "Optics (Ophthalmic)", discipline: .optics, topics: [
                OutlineTopic(id: "spectacles/optics-ophthalmic/A", letter: "A", title: "Physical characteristics of ophthalmic lenses"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/B", letter: "B", title: "Reflection"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/C", letter: "C", title: "Optical characteristics of ophthalmic lenses"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/D", letter: "D", title: "Ophthalmic prisms and prismatic effects of lenses"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/E", letter: "E", title: "Multifocal lenses"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/F", letter: "F", title: "Physical characteristics and biological compatibility of frame materials"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/G", letter: "G", title: "Fitting, adjustment, specification, and nomenclature of frames"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/H", letter: "H", title: "Optical and frame consideration of high-powered lenses: spheric, aspheric, and high refractive index materials"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/I", letter: "I", title: "Absorptive lenses"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/J", letter: "J", title: "Impact resistance"),
                OutlineTopic(id: "spectacles/optics-ophthalmic/K", letter: "K", title: "Optical tolerances and physical requirements of ophthalmic lenses and frame materials (FDA, ANSI Z80 and Z87, OSHA)"),
            ]),
        ],
        "contacts": [
            OutlineSection(id: "contacts/optics-geometrical", title: "Optics (Geometrical)", discipline: .optics, topics: [
                OutlineTopic(id: "contacts/optics-geometrical/A", letter: "A", title: "Ophthalmic and optical instruments"),
            ]),
            OutlineSection(id: "contacts/optics-ophthalmic", title: "Optics (Ophthalmic)", discipline: .optics, topics: [
                OutlineTopic(id: "contacts/optics-ophthalmic/A", letter: "A", title: "Optical characteristics of contact lenses"),
            ]),
            OutlineSection(id: "contacts/optics-physiological", title: "Optics (Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "contacts/optics-physiological/A", letter: "A", title: "Basic theories and methods of fitting, and contact lens selection and designs"),
                OutlineTopic(id: "contacts/optics-physiological/B", letter: "B", title: "Patient selection and post-fitting complications"),
            ]),
            OutlineSection(id: "contacts/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "contacts/pharmacology/A", letter: "A", title: "Preparations used with contact lenses"),
                OutlineTopic(id: "contacts/pharmacology/B", letter: "B", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "lowvision": [
            OutlineSection(id: "lowvision/optics-ophthalmic-and-physiological", title: "Optics (Ophthalmic and Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "lowvision/optics-ophthalmic-and-physiological/A", letter: "A", title: "Epidemiology"),
                OutlineTopic(id: "lowvision/optics-ophthalmic-and-physiological/B", letter: "B", title: "Examination and testing"),
                OutlineTopic(id: "lowvision/optics-ophthalmic-and-physiological/C", letter: "C", title: "Management and rehabilitation"),
            ]),
        ],
        "accommodation": [
            OutlineSection(id: "accommodation/optics-physiological", title: "Optics (Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "accommodation/optics-physiological/A", letter: "A", title: "Eye movements"),
                OutlineTopic(id: "accommodation/optics-physiological/B", letter: "B", title: "Anomalies of eye movements"),
                OutlineTopic(id: "accommodation/optics-physiological/C", letter: "C", title: "Accommodation and accommodative vergence"),
                OutlineTopic(id: "accommodation/optics-physiological/D", letter: "D", title: "Pupils"),
            ]),
            OutlineSection(id: "accommodation/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "accommodation/pharmacology/A", letter: "A", title: "Autonomic and/or neuromuscular junction drugs"),
            ]),
        ],
        "amblyopia": [
            OutlineSection(id: "amblyopia/optics-physiological", title: "Optics (Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "amblyopia/optics-physiological/A", letter: "A", title: "Sensory anomalies of binocular vision/strabismus"),
            ]),
        ],
        "perception": [
            OutlineSection(id: "perception/optics-physiological", title: "Optics (Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "perception/optics-physiological/A", letter: "A", title: "Anomalies secondary to acquired neurological impairment"),
                OutlineTopic(id: "perception/optics-physiological/B", letter: "B", title: "Space perception"),
                OutlineTopic(id: "perception/optics-physiological/C", letter: "C", title: "Form perception"),
                OutlineTopic(id: "perception/optics-physiological/D", letter: "D", title: "Light perception"),
                OutlineTopic(id: "perception/optics-physiological/E", letter: "E", title: "Motion perception"),
                OutlineTopic(id: "perception/optics-physiological/F", letter: "F", title: "Temporal perception"),
                OutlineTopic(id: "perception/optics-physiological/G", letter: "G", title: "Entoptic phenomena"),
                OutlineTopic(id: "perception/optics-physiological/H", letter: "H", title: "Color perception"),
                OutlineTopic(id: "perception/optics-physiological/I", letter: "I", title: "Basic psychophysical methods and theory"),
                OutlineTopic(id: "perception/optics-physiological/J", letter: "J", title: "Psychophysical scaling methods and theory"),
                OutlineTopic(id: "perception/optics-physiological/K", letter: "K", title: "Signal detection methods and theory"),
            ]),
        ],
        "development": [
            OutlineSection(id: "development/optics-physiological", title: "Optics (Physiological)", discipline: .optics, topics: [
                OutlineTopic(id: "development/optics-physiological/A", letter: "A", title: "Vision development in infant and child"),
                OutlineTopic(id: "development/optics-physiological/B", letter: "B", title: "Effects of early environmental restrictions"),
                OutlineTopic(id: "development/optics-physiological/C", letter: "C", title: "Changes in vision with aging"),
                OutlineTopic(id: "development/optics-physiological/D", letter: "D", title: "Visual perceptual-motor skills"),
                OutlineTopic(id: "development/optics-physiological/E", letter: "E", title: "Anomalies of child development"),
            ]),
        ],
        "adnexa": [
            OutlineSection(id: "adnexa/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "adnexa/anatomy-gross/A", letter: "A", title: "Eyelid"),
                OutlineTopic(id: "adnexa/anatomy-gross/B", letter: "B", title: "Eyebrow (structure and function)"),
                OutlineTopic(id: "adnexa/anatomy-gross/C", letter: "C", title: "Lacrimal system"),
                OutlineTopic(id: "adnexa/anatomy-gross/D", letter: "D", title: "Orbit"),
                OutlineTopic(id: "adnexa/anatomy-gross/E", letter: "E", title: "Extraocular muscles"),
                OutlineTopic(id: "adnexa/anatomy-gross/F", letter: "F", title: "Blood supply"),
            ]),
            OutlineSection(id: "adnexa/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "adnexa/anatomy-developmental/A", letter: "A", title: "Orbit"),
                OutlineTopic(id: "adnexa/anatomy-developmental/B", letter: "B", title: "Extraocular muscles"),
                OutlineTopic(id: "adnexa/anatomy-developmental/C", letter: "C", title: "Eyelid"),
                OutlineTopic(id: "adnexa/anatomy-developmental/D", letter: "D", title: "Lacrimal apparatus"),
            ]),
            OutlineSection(id: "adnexa/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "adnexa/physiology/A", letter: "A", title: "Eyelids"),
                OutlineTopic(id: "adnexa/physiology/B", letter: "B", title: "Tears and lacrimal apparatus"),
                OutlineTopic(id: "adnexa/physiology/C", letter: "C", title: "Extraocular muscles"),
            ]),
            OutlineSection(id: "adnexa/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "adnexa/pathology/A", letter: "A", title: "Orbit, adnexa, lacrimal system"),
            ]),
            OutlineSection(id: "adnexa/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "adnexa/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "adnexa/pharmacology/B", letter: "B", title: "Anti-infective agents"),
                OutlineTopic(id: "adnexa/pharmacology/C", letter: "C", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "adnexa/pharmacology/D", letter: "D", title: "Aesthetic/cosmetic agents"),
                OutlineTopic(id: "adnexa/pharmacology/E", letter: "E", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "cornea": [
            OutlineSection(id: "cornea/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "cornea/anatomy-gross/A", letter: "A", title: "Cornea"),
                OutlineTopic(id: "cornea/anatomy-gross/B", letter: "B", title: "Conjunctiva"),
            ]),
            OutlineSection(id: "cornea/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "cornea/anatomy-developmental/A", letter: "A", title: "Conjunctiva"),
                OutlineTopic(id: "cornea/anatomy-developmental/B", letter: "B", title: "Cornea"),
            ]),
            OutlineSection(id: "cornea/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "cornea/physiology/A", letter: "A", title: "Cornea"),
            ]),
            OutlineSection(id: "cornea/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "cornea/pathology/A", letter: "A", title: "Cornea/external disease"),
            ]),
            OutlineSection(id: "cornea/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "cornea/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "cornea/pharmacology/B", letter: "B", title: "Ocular anesthetics"),
                OutlineTopic(id: "cornea/pharmacology/C", letter: "C", title: "Antihistamines"),
                OutlineTopic(id: "cornea/pharmacology/D", letter: "D", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "cornea/pharmacology/E", letter: "E", title: "Lubricants and tear substitutes"),
                OutlineTopic(id: "cornea/pharmacology/F", letter: "F", title: "Dyes"),
                OutlineTopic(id: "cornea/pharmacology/G", letter: "G", title: "Hyperosmotic agents"),
                OutlineTopic(id: "cornea/pharmacology/H", letter: "H", title: "Mast cell stabilizers"),
                OutlineTopic(id: "cornea/pharmacology/I", letter: "I", title: "Vasoconstrictors"),
                OutlineTopic(id: "cornea/pharmacology/J", letter: "J", title: "Immune modulators"),
                OutlineTopic(id: "cornea/pharmacology/K", letter: "K", title: "Anti-infective agents"),
                OutlineTopic(id: "cornea/pharmacology/L", letter: "L", title: "Nutritional supplements"),
                OutlineTopic(id: "cornea/pharmacology/M", letter: "M", title: "Biologics"),
                OutlineTopic(id: "cornea/pharmacology/N", letter: "N", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "lens": [
            OutlineSection(id: "lens/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "lens/anatomy-gross/A", letter: "A", title: "Lens, zonule"),
            ]),
            OutlineSection(id: "lens/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "lens/anatomy-developmental/A", letter: "A", title: "Lens, zonule"),
            ]),
            OutlineSection(id: "lens/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "lens/physiology/A", letter: "A", title: "Lens"),
            ]),
            OutlineSection(id: "lens/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "lens/pathology/A", letter: "A", title: "Lens/cataract"),
            ]),
            OutlineSection(id: "lens/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "lens/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "lens/pharmacology/B", letter: "B", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "lens/pharmacology/C", letter: "C", title: "Anti-infective agents"),
                OutlineTopic(id: "lens/pharmacology/D", letter: "D", title: "Lubricants and tear substitutes"),
                OutlineTopic(id: "lens/pharmacology/E", letter: "E", title: "Dyes"),
                OutlineTopic(id: "lens/pharmacology/F", letter: "F", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "uvea": [
            OutlineSection(id: "uvea/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "uvea/anatomy-gross/A", letter: "A", title: "Sclera"),
                OutlineTopic(id: "uvea/anatomy-gross/B", letter: "B", title: "Anterior chamber and angle"),
                OutlineTopic(id: "uvea/anatomy-gross/C", letter: "C", title: "Iris"),
                OutlineTopic(id: "uvea/anatomy-gross/D", letter: "D", title: "Posterior chamber"),
                OutlineTopic(id: "uvea/anatomy-gross/E", letter: "E", title: "Ciliary body"),
            ]),
            OutlineSection(id: "uvea/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "uvea/anatomy-developmental/A", letter: "A", title: "Sclera"),
                OutlineTopic(id: "uvea/anatomy-developmental/B", letter: "B", title: "Anterior chamber and angle"),
                OutlineTopic(id: "uvea/anatomy-developmental/C", letter: "C", title: "Iris/pupil"),
                OutlineTopic(id: "uvea/anatomy-developmental/D", letter: "D", title: "Posterior chamber"),
                OutlineTopic(id: "uvea/anatomy-developmental/E", letter: "E", title: "Ciliary body"),
            ]),
            OutlineSection(id: "uvea/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "uvea/physiology/A", letter: "A", title: "Uvea"),
            ]),
            OutlineSection(id: "uvea/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "uvea/pathology/A", letter: "A", title: "Uvea, sclera/episclera"),
            ]),
            OutlineSection(id: "uvea/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "uvea/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "uvea/pharmacology/B", letter: "B", title: "Mydriatics and cycloplegics"),
                OutlineTopic(id: "uvea/pharmacology/C", letter: "C", title: "Miotics"),
                OutlineTopic(id: "uvea/pharmacology/D", letter: "D", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "uvea/pharmacology/E", letter: "E", title: "Lubricants and tear substitutes"),
                OutlineTopic(id: "uvea/pharmacology/F", letter: "F", title: "Dyes"),
                OutlineTopic(id: "uvea/pharmacology/G", letter: "G", title: "Vasoconstrictors"),
                OutlineTopic(id: "uvea/pharmacology/H", letter: "H", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "retina": [
            OutlineSection(id: "retina/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "retina/anatomy-gross/A", letter: "A", title: "Choroid"),
                OutlineTopic(id: "retina/anatomy-gross/B", letter: "B", title: "Vitreous"),
                OutlineTopic(id: "retina/anatomy-gross/C", letter: "C", title: "Retina"),
            ]),
            OutlineSection(id: "retina/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "retina/anatomy-developmental/A", letter: "A", title: "Choroid"),
                OutlineTopic(id: "retina/anatomy-developmental/B", letter: "B", title: "Vitreous"),
                OutlineTopic(id: "retina/anatomy-developmental/C", letter: "C", title: "Retina"),
            ]),
            OutlineSection(id: "retina/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "retina/physiology/A", letter: "A", title: "Vitreous"),
                OutlineTopic(id: "retina/physiology/B", letter: "B", title: "Retina"),
            ]),
            OutlineSection(id: "retina/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "retina/pathology/A", letter: "A", title: "Retina/vitreous"),
            ]),
            OutlineSection(id: "retina/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "retina/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "retina/pharmacology/B", letter: "B", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "retina/pharmacology/C", letter: "C", title: "Anti-infective agents"),
                OutlineTopic(id: "retina/pharmacology/D", letter: "D", title: "Dyes"),
                OutlineTopic(id: "retina/pharmacology/E", letter: "E", title: "Nutritional supplements"),
                OutlineTopic(id: "retina/pharmacology/F", letter: "F", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "neuro": [
            OutlineSection(id: "neuro/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "neuro/anatomy-gross/A", letter: "A", title: "Ocular and orbital nerves"),
                OutlineTopic(id: "neuro/anatomy-gross/B", letter: "B", title: "Optic nerve"),
                OutlineTopic(id: "neuro/anatomy-gross/C", letter: "C", title: "Visual pathway"),
            ]),
            OutlineSection(id: "neuro/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "neuro/anatomy-developmental/A", letter: "A", title: "Optic nerve and visual pathway"),
            ]),
            OutlineSection(id: "neuro/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "neuro/physiology/A", letter: "A", title: "Neurophysiology"),
                OutlineTopic(id: "neuro/physiology/B", letter: "B", title: "Visual pathway"),
                OutlineTopic(id: "neuro/physiology/C", letter: "C", title: "Pupillary pathways"),
            ]),
            OutlineSection(id: "neuro/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "neuro/pathology/A", letter: "A", title: "Neuro-ophthalmic disorders"),
            ]),
            OutlineSection(id: "neuro/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "neuro/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "neuro/pharmacology/B", letter: "B", title: "Mydriatics and cycloplegics"),
                OutlineTopic(id: "neuro/pharmacology/C", letter: "C", title: "Miotics"),
                OutlineTopic(id: "neuro/pharmacology/D", letter: "D", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "neuro/pharmacology/E", letter: "E", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "glaucoma": [
            OutlineSection(id: "glaucoma/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "glaucoma/anatomy-gross/A", letter: "A", title: "Anterior chamber and angle"),
                OutlineTopic(id: "glaucoma/anatomy-gross/B", letter: "B", title: "Ciliary body"),
                OutlineTopic(id: "glaucoma/anatomy-gross/C", letter: "C", title: "Choroid"),
                OutlineTopic(id: "glaucoma/anatomy-gross/D", letter: "D", title: "Vitreous"),
                OutlineTopic(id: "glaucoma/anatomy-gross/E", letter: "E", title: "Retina"),
                OutlineTopic(id: "glaucoma/anatomy-gross/F", letter: "F", title: "Optic nerve"),
                OutlineTopic(id: "glaucoma/anatomy-gross/G", letter: "G", title: "Cornea"),
                OutlineTopic(id: "glaucoma/anatomy-gross/H", letter: "H", title: "Lens"),
            ]),
            OutlineSection(id: "glaucoma/anatomy-developmental", title: "Anatomy (Developmental)", discipline: .anatomy, topics: [
                OutlineTopic(id: "glaucoma/anatomy-developmental/A", letter: "A", title: "Anterior chamber and angle"),
                OutlineTopic(id: "glaucoma/anatomy-developmental/B", letter: "B", title: "Iris/pupil"),
                OutlineTopic(id: "glaucoma/anatomy-developmental/C", letter: "C", title: "Ciliary body"),
                OutlineTopic(id: "glaucoma/anatomy-developmental/D", letter: "D", title: "Retina"),
                OutlineTopic(id: "glaucoma/anatomy-developmental/E", letter: "E", title: "Optic nerve and visual pathway"),
            ]),
            OutlineSection(id: "glaucoma/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "glaucoma/physiology/A", letter: "A", title: "Intraocular pressure"),
                OutlineTopic(id: "glaucoma/physiology/B", letter: "B", title: "Aqueous"),
            ]),
            OutlineSection(id: "glaucoma/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "glaucoma/pathology/A", letter: "A", title: "Glaucoma"),
            ]),
            OutlineSection(id: "glaucoma/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "glaucoma/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "glaucoma/pharmacology/B", letter: "B", title: "Antiglaucoma agents"),
                OutlineTopic(id: "glaucoma/pharmacology/C", letter: "C", title: "Hyperosmotic agents"),
                OutlineTopic(id: "glaucoma/pharmacology/D", letter: "D", title: "Mydriatics and cycloplegics"),
                OutlineTopic(id: "glaucoma/pharmacology/E", letter: "E", title: "Indications/contraindications/side effects/drug interactions"),
            ]),
        ],
        "systemic": [
            OutlineSection(id: "systemic/anatomy-gross", title: "Anatomy (Gross)", discipline: .anatomy, topics: [
                OutlineTopic(id: "systemic/anatomy-gross/A", letter: "A", title: "Head and neck"),
                OutlineTopic(id: "systemic/anatomy-gross/B", letter: "B", title: "Thorax"),
                OutlineTopic(id: "systemic/anatomy-gross/C", letter: "C", title: "Abdomen/pelvis"),
                OutlineTopic(id: "systemic/anatomy-gross/D", letter: "D", title: "Systemic circulation of blood and lymph"),
            ]),
            OutlineSection(id: "systemic/anatomy-neuroanatomy", title: "Anatomy (Neuroanatomy)", discipline: .anatomy, topics: [
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/A", letter: "A", title: "Spinal cord"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/B", letter: "B", title: "Autonomic nerve system"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/C", letter: "C", title: "Medulla"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/D", letter: "D", title: "Pons"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/E", letter: "E", title: "Midbrain"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/F", letter: "F", title: "Diencephalon"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/G", letter: "G", title: "Cerebrum"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/H", letter: "H", title: "Cerebellum"),
                OutlineTopic(id: "systemic/anatomy-neuroanatomy/I", letter: "I", title: "Blood supply"),
            ]),
            OutlineSection(id: "systemic/anatomy-histology", title: "Anatomy (Histology)", discipline: .anatomy, topics: [
                OutlineTopic(id: "systemic/anatomy-histology/A", letter: "A", title: "Generalized cell"),
                OutlineTopic(id: "systemic/anatomy-histology/B", letter: "B", title: "Tissue types"),
                OutlineTopic(id: "systemic/anatomy-histology/C", letter: "C", title: "Organ systems"),
                OutlineTopic(id: "systemic/anatomy-histology/D", letter: "D", title: "Neurohistology"),
            ]),
            OutlineSection(id: "systemic/biochemistry", title: "Biochemistry", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "systemic/biochemistry/A", letter: "A", title: "Cellular biochemistry"),
                OutlineTopic(id: "systemic/biochemistry/B", letter: "B", title: "Proteins"),
                OutlineTopic(id: "systemic/biochemistry/C", letter: "C", title: "Bioenergetics and energy storage"),
                OutlineTopic(id: "systemic/biochemistry/D", letter: "D", title: "Carbohydrate biochemistry"),
                OutlineTopic(id: "systemic/biochemistry/E", letter: "E", title: "Lipid biochemistry"),
                OutlineTopic(id: "systemic/biochemistry/F", letter: "F", title: "Molecular biology"),
                OutlineTopic(id: "systemic/biochemistry/G", letter: "G", title: "Nutrition"),
            ]),
            OutlineSection(id: "systemic/physiology", title: "Physiology", discipline: .biochemPhysiology, topics: [
                OutlineTopic(id: "systemic/physiology/A", letter: "A", title: "Cellular functions"),
                OutlineTopic(id: "systemic/physiology/B", letter: "B", title: "Respiration"),
                OutlineTopic(id: "systemic/physiology/C", letter: "C", title: "Gastrointestinal activity"),
                OutlineTopic(id: "systemic/physiology/D", letter: "D", title: "Muscle"),
                OutlineTopic(id: "systemic/physiology/E", letter: "E", title: "Body fluids"),
                OutlineTopic(id: "systemic/physiology/F", letter: "F", title: "Renal system and body fluids"),
                OutlineTopic(id: "systemic/physiology/G", letter: "G", title: "Circulatory system"),
                OutlineTopic(id: "systemic/physiology/H", letter: "H", title: "Endocrine system"),
                OutlineTopic(id: "systemic/physiology/I", letter: "I", title: "Reproductive system"),
                OutlineTopic(id: "systemic/physiology/J", letter: "J", title: "Electrophysiology of the nerve cell"),
            ]),
            OutlineSection(id: "systemic/immunology", title: "Immunology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "systemic/immunology/A", letter: "A", title: "Antigens, chemistry and origin"),
                OutlineTopic(id: "systemic/immunology/B", letter: "B", title: "Antibodies"),
                OutlineTopic(id: "systemic/immunology/C", letter: "C", title: "Antigen-antibody interactions"),
                OutlineTopic(id: "systemic/immunology/D", letter: "D", title: "Complement chemistry, function and pathways"),
                OutlineTopic(id: "systemic/immunology/E", letter: "E", title: "Cytokines, origin and function"),
                OutlineTopic(id: "systemic/immunology/F", letter: "F", title: "Nonspecific immunity"),
                OutlineTopic(id: "systemic/immunology/G", letter: "G", title: "Specific immunity"),
                OutlineTopic(id: "systemic/immunology/H", letter: "H", title: "Tissue transplantation and graft rejection (mechanisms)"),
                OutlineTopic(id: "systemic/immunology/I", letter: "I", title: "Autoimmunity"),
                OutlineTopic(id: "systemic/immunology/J", letter: "J", title: "Tumor immunology"),
            ]),
            OutlineSection(id: "systemic/microbiology", title: "Microbiology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "systemic/microbiology/A", letter: "A", title: "Bacteriology"),
                OutlineTopic(id: "systemic/microbiology/B", letter: "B", title: "Virology"),
                OutlineTopic(id: "systemic/microbiology/C", letter: "C", title: "Mycology"),
                OutlineTopic(id: "systemic/microbiology/D", letter: "D", title: "Parasitology"),
            ]),
            OutlineSection(id: "systemic/pathology", title: "Pathology", discipline: .immunoMicroPath, topics: [
                OutlineTopic(id: "systemic/pathology/A", letter: "A", title: "General health"),
                OutlineTopic(id: "systemic/pathology/B", letter: "B", title: "Inflammation and repair"),
                OutlineTopic(id: "systemic/pathology/C", letter: "C", title: "Immunologic system"),
                OutlineTopic(id: "systemic/pathology/D", letter: "D", title: "Host defenses and responses to infection"),
                OutlineTopic(id: "systemic/pathology/E", letter: "E", title: "Cellular disease"),
                OutlineTopic(id: "systemic/pathology/F", letter: "F", title: "Musculoskeletal system"),
                OutlineTopic(id: "systemic/pathology/G", letter: "G", title: "Integumentary system"),
                OutlineTopic(id: "systemic/pathology/H", letter: "H", title: "Head and neck"),
                OutlineTopic(id: "systemic/pathology/I", letter: "I", title: "Genetic principles and disorders"),
                OutlineTopic(id: "systemic/pathology/J", letter: "J", title: "Neoplasia"),
                OutlineTopic(id: "systemic/pathology/K", letter: "K", title: "Hematopoietic and lymphoid system"),
                OutlineTopic(id: "systemic/pathology/L", letter: "L", title: "Respiratory system"),
                OutlineTopic(id: "systemic/pathology/M", letter: "M", title: "Gastrointestinal system"),
                OutlineTopic(id: "systemic/pathology/N", letter: "N", title: "Cardiovascular system"),
                OutlineTopic(id: "systemic/pathology/O", letter: "O", title: "Endocrine/metabolic system"),
                OutlineTopic(id: "systemic/pathology/P", letter: "P", title: "Nervous system and neuromuscular disease"),
                OutlineTopic(id: "systemic/pathology/Q", letter: "Q", title: "Renal and urogenital system"),
                OutlineTopic(id: "systemic/pathology/R", letter: "R", title: "Reproductive system"),
                OutlineTopic(id: "systemic/pathology/S", letter: "S", title: "Nutrition"),
                OutlineTopic(id: "systemic/pathology/T", letter: "T", title: "Liver and biliary tract"),
                OutlineTopic(id: "systemic/pathology/U", letter: "U", title: "Mental illness and behavioral disorders"),
                OutlineTopic(id: "systemic/pathology/V", letter: "V", title: "Congenital/hereditary conditions"),
                OutlineTopic(id: "systemic/pathology/W", letter: "W", title: "Anomalies and child development"),
                OutlineTopic(id: "systemic/pathology/X", letter: "X", title: "Anomalies of the aging adult"),
            ]),
            OutlineSection(id: "systemic/pharmacology", title: "Pharmacology", discipline: .pharmacology, topics: [
                OutlineTopic(id: "systemic/pharmacology/A", letter: "A", title: "General principles"),
                OutlineTopic(id: "systemic/pharmacology/B", letter: "B", title: "Autonomic and/or neuromuscular junction drugs"),
                OutlineTopic(id: "systemic/pharmacology/C", letter: "C", title: "Autacoid agonists and antagonists"),
                OutlineTopic(id: "systemic/pharmacology/D", letter: "D", title: "Drugs affecting the respiratory system"),
                OutlineTopic(id: "systemic/pharmacology/E", letter: "E", title: "Gastrointestinal agents"),
                OutlineTopic(id: "systemic/pharmacology/F", letter: "F", title: "Chemotherapeutic agents"),
                OutlineTopic(id: "systemic/pharmacology/G", letter: "G", title: "Immunopharmacological agents"),
                OutlineTopic(id: "systemic/pharmacology/H", letter: "H", title: "Anti-inflammatory agents"),
                OutlineTopic(id: "systemic/pharmacology/I", letter: "I", title: "Major drugs acting on the central nervous system"),
                OutlineTopic(id: "systemic/pharmacology/J", letter: "J", title: "General and local anesthetics"),
                OutlineTopic(id: "systemic/pharmacology/K", letter: "K", title: "Major drugs acting on the endocrine system"),
                OutlineTopic(id: "systemic/pharmacology/L", letter: "L", title: "Major cardiovascular drugs"),
                OutlineTopic(id: "systemic/pharmacology/M", letter: "M", title: "Major drugs acting on the kidneys"),
                OutlineTopic(id: "systemic/pharmacology/N", letter: "N", title: "Nutritional supplements"),
                OutlineTopic(id: "systemic/pharmacology/O", letter: "O", title: "Indications/contraindications/side effects/drug interactions"),
                OutlineTopic(id: "systemic/pharmacology/P", letter: "P", title: "Drug use and metabolism in pregnancy and breast feeding"),
            ]),
        ],
    ]
}
