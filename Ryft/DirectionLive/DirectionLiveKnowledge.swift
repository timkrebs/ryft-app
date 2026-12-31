import Foundation

extension KnowledgeReference {
    /// An external source opens only on an explicit tap.
    var url: URL? {
        let address: String = switch self {
        case .hrv: "https://www.frontiersin.org/journals/public-health/articles/10.3389/fpubh.2017.00258/full"
        case .pulse: "https://www.heart.org/en/health-topics/high-blood-pressure/the-facts-about-high-blood-pressure/all-about-heart-rate-pulse/"
        case .spo2: "https://medlineplus.gov/lab-tests/pulse-oximetry/"
        case .fda: "https://www.fda.gov/medical-devices/products-and-medical-procedures/pulse-oximeters"
        case .breath: "https://medlineplus.gov/healthdefinitions/generalhealthdefinitions.html"
        case .stages: "https://www.nhlbi.nih.gov/health/sleep/stages-of-sleep"
        case .trackers: "https://pubmed.ncbi.nlm.nih.gov/33378539/"
        case .rest: "https://medlineplus.gov/ency/patientinstructions/000807.htm"
        case .sports: "https://www.betterhealth.vic.gov.au/health/healthyliving/sporting-performance-and-food"
        case .muscle: "https://pubmed.ncbi.nlm.nih.gov/29368185/"
        case .protein: "https://medlineplus.gov/ency/article/002467.htm"
        case .carbs: "https://medlineplus.gov/ency/article/002469.htm"
        case .fat: "https://medlineplus.gov/ency/patientinstructions/000104.htm"
        case .water: "https://medlineplus.gov/ency/article/002471.htm"
        }
        return URL(string: address)
    }
}
