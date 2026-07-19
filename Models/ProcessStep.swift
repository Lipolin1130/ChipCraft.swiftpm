import Foundation

enum ProcessStep: Int, CaseIterable, Hashable {
    // Part 1: IC Manufacturing
    case wetClean = 1
    case deposition
    case lithography
    case etching
    case ionImplantation
    case diffusion
    case cmp
    // Part 2: Packaging & Testing
    case cpTest
    case dicing
    case dieAttach
    case wireBond
    case molding
    case finalTest

    var titleKey: String {
        switch self {
        case .wetClean: return "process.wet_clean.title"
        case .deposition: return "process.deposition.title"
        case .lithography: return "process.lithography.title"
        case .etching: return "process.etching.title"
        case .ionImplantation: return "process.ion_implantation.title"
        case .diffusion: return "process.diffusion.title"
        case .cmp: return "process.cmp.title"
        case .cpTest: return "process.cp_test.title"
        case .dicing: return "process.dicing.title"
        case .dieAttach: return "process.die_attach.title"
        case .wireBond: return "process.wire_bond.title"
        case .molding: return "process.molding.title"
        case .finalTest: return "process.final_test.title"
        }
    }

    var descriptionKey: String {
        "process.\(localizationID).description"
    }

    var gestureHintKey: String {
        "process.\(localizationID).gesture"
    }

    var shortGestureHintKey: String {
        "process.\(localizationID).gesture_short"
    }

    var localizationID: String {
        switch self {
        case .wetClean: return "wet_clean"
        case .deposition: return "deposition"
        case .lithography: return "lithography"
        case .etching: return "etching"
        case .ionImplantation: return "ion_implantation"
        case .diffusion: return "diffusion"
        case .cmp: return "cmp"
        case .cpTest: return "cp_test"
        case .dicing: return "dicing"
        case .dieAttach: return "die_attach"
        case .wireBond: return "wire_bond"
        case .molding: return "molding"
        case .finalTest: return "final_test"
        }
    }
}

enum TutorialPhase: Hashable {
    case wafer
    case packaging

    var titleKey: String {
        switch self {
        case .wafer: return "phase.manufacturing"
        case .packaging: return "phase.packaging_testing"
        }
    }
}
