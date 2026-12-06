import Foundation

/// A coded 404 must stay distinct from a missing Plus route, even when the code is unknown to this build.
struct CodedPlusNotFound: Error {
    let requestID: String?
}

enum PlusDelivery: Equatable, Sendable {
    case confirmed(Plus)
    case finish(PlusFailure)
    case keep(PlusFailure)
    case silent

    static func classify(_ result: Result<Plus, Error>) -> Self {
        switch result {
        case .success(let plus): return .confirmed(plus)
        case .failure(let error):
            switch error as? APIError {
            case .http(409, _, _, .plusOtherAccount, _): return .finish(.otherAccount)
            case .http(409, _, _, .plusUnlinked, _): return .finish(.unlinked)
            case .http(409, _, _, .plusPurchaseNotFound, _): return .finish(.notConfirmed)
            case .http(404, _, _, nil, _): return .keep(.unavailable)
            case .http(429, _, _, _, _), .http(500...599, _, _, _, _): return .keep(.unavailable)
            case .http(403, _, _, .appAttestRequired, _): return .silent
            default: break
            }
            switch FailureKind.of(error) {
            case .cancelled, .signedOut, .gate: return .silent
            case .transient: return .keep(.unavailable)
            default:
                let requestID = (error as? APIError)?.requestID ?? (error as? CodedPlusNotFound)?.requestID
                return .keep(.couldNotActivate(requestID: requestID))
            }
        }
    }

    static func routeUnavailable(_ error: Error) -> Bool {
        if case .http(404, _, _, nil, _)? = error as? APIError { return true }
        return false
    }
}
