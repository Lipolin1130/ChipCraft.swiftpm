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
            return "Utilizes ultrapure water and specific chemical agents (such as hydrogen peroxide and ammonia) to remove dust particles, organic residues, and trace metals."
        case .deposition:
            return "Employs Physical Vapor Deposition (PVD) or Chemical Vapor Deposition (CVD) to grow or deposit an ultra-thin layer of conductive, semiconducting, or insulating material onto the wafer."
        case .lithography:
            return "Projects the designed mask circuitry onto a photoresist-coated wafer using light with an extremely short wavelength (such as EUV at 13.5nm)."
        case .etching:
            return "Categorized into dry etching (using plasma) and wet etching (using chemical solutions) to precisely remove areas not protected by the photoresist."
        case .ionImplantation:
            return "Ionizes dopant atoms (such as boron or phosphorus) and accelerates them using a high-voltage electric field, shooting them into the silicon lattice like bullets."
        case .diffusion:
            return "Occurs within high-temperature furnace tubes ranging from 800°C to 1200°C, allowing implanted ions to move to their correct positions and bond with silicon atoms."
        case .cmp:
            return "Utilizes the chemical reaction of slurry combined with the mechanical friction of a polishing head to grind uneven surfaces flat."
        case .cpTest:
            return "Uses a probe card to contact the pads on each die to verify electrical functionality while still in wafer form."
        case .dicing:
            return "The wafer is mounted on dicing tape and separated into individual dies using a high-speed diamond saw or a laser."
        case .dieAttach:
            return "Each known good die is picked and placed onto a leadframe or substrate using an epoxy or eutectic bonding material."
        case .wireBond:
            return "Fine metal wires (gold, aluminum, or copper) are welded between the chip's bond pads and the package leads using ultrasonic energy and heat."
        case .molding:
            return "The assembly is encapsulated in an epoxy molding compound (EMC), followed by laser marking of product information."
        case .finalTest:
            return "Long-press 3 random wire-bond endpoints for 5 seconds each to complete final verification."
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
        case .finalTest: return "Long Press 3 Points"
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
