import Foundation

enum ProcessStep: Int, CaseIterable, Hashable {
    case wetClean = 1
    case deposition
    case lithography
    case etching
    case ionImplantation
    case diffusion
    case cmp

    var title: String {
        switch self {
        case .wetClean: return "1. 清洗 (Wet Clean)"
        case .deposition: return "2. 薄膜沉積 (Deposition)"
        case .lithography: return "3. 微影 (Lithography)"
        case .etching: return "4. 蝕刻 (Etching)"
        case .ionImplantation: return "5. 離子植入 (Ion Implantation)"
        case .diffusion: return "6. 擴散 (Diffusion)"
        case .cmp: return "7. 化學機械研磨 (CMP)"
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
        }
    }
}
