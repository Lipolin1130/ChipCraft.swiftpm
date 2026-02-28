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

    var title: String {
        switch self {
        case .wetClean: return "1. Wet Clean"
        case .deposition: return "2. Deposition"
        case .lithography: return "3. Lithography"
        case .etching: return "4. Etching"
        case .ionImplantation: return "5. Ion Implantation"
        case .diffusion: return "6. Diffusion"
        case .cmp: return "7. CMP (Chemical-Mechanical Planarization)"
        case .cpTest: return "1. CP Test (Chip Probing)"
        case .dicing: return "2. Dicing"
        case .dieAttach: return "3. Die Attach"
        case .wireBond: return "4. Wire Bonding"
        case .molding: return "5. Molding"
        case .finalTest: return "6. Final Test"
        }
    }

    var description: String {
        switch self {
        case .wetClean:
            return "Removes particles, organic contaminants, and metallic impurities from the wafer surface."
        case .deposition:
            return "Grows or deposits a thin film of material, such as insulating or conductive layers, onto the wafer surface."
        case .lithography:
            return "Uses a light source to transfer circuit patterns from a photomask onto the photoresist layer of the wafer."
        case .etching:
            return "Removes thin film materials not protected by photoresist to carve out circuit traces."
        case .ionImplantation:
            return "Injects specific dopant ions into the silicon lattice to precisely adjust its electrical conductivity."
        case .diffusion:
            return "Uses high-temperature environments (approx. 800°C to 1200°C) to distribute impurities uniformly and repair lattice damage."
        case .cmp:
            return "Utilizes slurry and a polishing head to grind the wafer surface to extreme flatness."
        case .cpTest:
            return "Tests the electrical properties of each individual die on the wafer before dicing."
        case .dicing:
            return "Separates the wafer into individual dies along the scribe lines."
        case .dieAttach:
            return "Precisely mounts the known good dies onto a leadframe or substrate."
        case .wireBond:
            return "Uses gold, aluminum, or copper wires to connect the bond pads on the chip to the package leads."
        case .molding:
            return "Encapsulates the chip in an epoxy resin protective layer and prints product information on the surface."
        case .finalTest:
            return "Verifies the functionality, electrical performance, and reliability of the finished product."
        }
    }

    var gestureHint: String {
        switch self {
        case .wetClean: return "Long Press + Move"
        case .deposition: return "Swipe Up"
        case .lithography: return "Long Press"
        case .etching: return "Drag"
        case .ionImplantation: return "Multiple Taps"
        case .diffusion: return "Pinch Out"
        case .cmp: return "Scrub"
        case .cpTest: return "Tap"
        case .dicing: return "Draw Line"
        case .dieAttach: return "Drag"
        case .wireBond: return "Tap Pads"
        case .molding: return "Tap"
        case .finalTest: return "Shake"
        }
    }
}

enum TutorialPhase: Hashable {
    case wafer
    case packaging

    var title: String {
        switch self {
        case .wafer: return "IC Manufacturing"
        case .packaging: return "Packaging & Testing"
        }
    }
}
