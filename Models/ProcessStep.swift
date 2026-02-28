import Foundation

enum ProcessStep: Int, CaseIterable, Hashable {
    // Part 1: Wafer Manufacturing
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
        case .wetClean: return "1. 清洗 (Wet Clean)"
        case .deposition: return "2. 薄膜沉積 (Deposition)"
        case .lithography: return "3. 微影 (Lithography)"
        case .etching: return "4. 蝕刻 (Etching)"
        case .ionImplantation: return "5. 離子植入 (Ion Implantation)"
        case .diffusion: return "6. 擴散 (Diffusion)"
        case .cmp: return "7. 化學機械研磨 (CMP)"
        case .cpTest: return "1. 晶圓針測 (CP Test)"
        case .dicing: return "2. 切割 (Dicing)"
        case .dieAttach: return "3. 黏晶 (Die Attach)"
        case .wireBond: return "4. 打線 (Wire Bonding)"
        case .molding: return "5. 封膠與印字 (Molding)"
        case .finalTest: return "6. 終測 (Final Test)"
        }
    }

    var description: String {
        switch self {
        case .wetClean:
            return "長按 2 秒後啟動清洗，拖曳噴頭到每個點上停留 1 秒，點會逐漸消失。"
        case .deposition:
            return "向上滑動，讓金色薄膜由下而上覆蓋晶圓。"
        case .lithography:
            return "長按 5 秒觸發 UV 光照，顯影出電路圖案，後續步驟持續保留。"
        case .etching:
            return "用手指在晶圓塗抹，移除多餘薄膜，留下溝槽。"
        case .ionImplantation:
            return "點擊隨機指定目標點完成離子植入，點到其他位置只會短暫閃爍後消失。"
        case .diffusion:
            return "雙指撥開升溫到 0~1500°C，控制在 900~1100°C 讓進度條累積到 100%。"
        case .cmp:
            return "水平摩擦進行研磨，完成後最外圈會形成鍍膜。"
        case .cpTest:
            return "點擊指定探測點，探針落下並顯示 Pass。"
        case .dicing:
            return "沿虛線滑動完成切割，晶圓分裂成多顆裸晶。"
        case .dieAttach:
            return "拖曳長方形裸晶到基板中央完成黏晶。"
        case .wireBond:
            return "點擊焊盤完成打線，共需連接 16 隻腳（上/下/左/右各 4）。"
        case .molding:
            return "點擊後封膠覆蓋，並印上 A15 / TSMC。"
        case .finalTest:
            return "搖晃手機模擬高溫壓力測試，壓力到達門檻後顯示合格。"
        }
    }

    var gestureHint: String {
        switch self {
        case .wetClean: return "Long Press 2s + Drag & Hold"
        case .deposition: return "Swipe Up"
        case .lithography: return "Long Press 5s"
        case .etching: return "Pan / Smear"
        case .ionImplantation: return "Multiple Taps"
        case .diffusion: return "Pinch Out + Keep In Range"
        case .cmp: return "Horizontal Scrub"
        case .cpTest: return "Tap Target Points"
        case .dicing: return "Draw Along Dashed Lines"
        case .dieAttach: return "Drag Die To Center"
        case .wireBond: return "Tap 8 Bond Pads"
        case .molding: return "Tap"
        case .finalTest: return "Shake Device"
        }
    }
}

enum TutorialPhase: Hashable {
    case wafer
    case packaging

    var title: String {
        switch self {
        case .wafer: return "積體電路製造"
        case .packaging: return "封裝與測試"
        }
    }
}
