import Foundation

extension APIClient {
    static let plusTokenPath = "/v1/me/plus/token"
    static let plusTransactionsPath = "/v1/me/plus/transactions"

    func plusToken() async throws -> PlusToken {
        try await exchangePlus("GET", path: Self.plusTokenPath, body: nil)
    }

    func postPlusTransaction(_ post: PlusTransactionPost) async throws -> Plus {
        try await exchangePlus("POST", path: Self.plusTransactionsPath, body: Self.jsonEncoder.encode(post))
    }

    private func exchangePlus<Response: Decodable>(_ method: String, path: String, body: Data?) async throws -> Response {
        let answer = try await exchange(method, path: path, encodedBody: body, beforeAttempt: Self.plusAttemptCheck)
        guard answer.status == 200 else {
            throw APIError.http(answer.status, "", requestID: answer.requestID)
        }
        return try Self.decode(Response.self, from: answer)
    }
}
