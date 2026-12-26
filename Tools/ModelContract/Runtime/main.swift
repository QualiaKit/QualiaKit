import Foundation
import QualiaBert

// The verifier compares these production outputs with the independent reference.
// Only the numeric results and case identifiers leave the private workspace.
private struct Request: Decodable {
    struct Sample: Decodable {
        let id: String
        let text: String
        let inputIds: [Int]
        let attentionMask: [Int]
    }

    let cases: [Sample]
}

private struct Response: Encodable {
    struct Prediction: Encodable {
        let id: String
        let value: Double
    }

    let helperSchemaVersion = 1
    let backend = "BertModelWrapper"
    let computeUnits = "production-default"
    let processIdentifier = ProcessInfo.processInfo.processIdentifier
    let cases: [Prediction]
}

private enum VerificationError: Error {
    case missingInputs
    case tokenizerMismatch
    case invalidPrediction
}

private func run() throws {
    let environment = ProcessInfo.processInfo.environment
    guard let model = environment["QUALIAKIT_TEST_MODEL_PATH"],
          let vocabulary = environment["QUALIAKIT_TEST_VOCAB_PATH"],
          let input = environment["QUALIAKIT_CONTRACT_CAPTURE_REQUEST_PATH"],
          let output = environment["QUALIAKIT_CONTRACT_CAPTURE_RESPONSE_PATH"] else {
        throw VerificationError.missingInputs
    }
    let data = try Data(contentsOf: URL(fileURLWithPath: input))
    let request = try JSONDecoder().decode(Request.self, from: data)
    guard !request.cases.isEmpty else { throw VerificationError.missingInputs }
    let tokenizer = try BertTokenizer(vocabURL: URL(fileURLWithPath: vocabulary))
    let wrapper = try BertModelWrapper(modelURL: URL(fileURLWithPath: model))
    let predictions = try request.cases.map { sample -> Response.Prediction in
        let tokens = tokenizer.tokenize(text: sample.text)
        guard tokens.inputIds == sample.inputIds, tokens.attentionMask == sample.attentionMask else {
            throw VerificationError.tokenizerMismatch
        }
        let value = try wrapper.predictSentiment(inputIds: tokens.inputIds, attentionMask: tokens.attentionMask)
        guard value.isFinite else { throw VerificationError.invalidPrediction }
        return Response.Prediction(id: sample.id, value: value)
    }
    let result = try JSONEncoder().encode(Response(cases: predictions))
    try result.write(to: URL(fileURLWithPath: output), options: .atomic)
}

do {
    try run()
} catch {
    let message = (error as? VerificationError).map { String(describing: $0) } ?? "runtime failure"
    FileHandle.standardError.write(Data("ModelRuntime: \(message)\n".utf8))
    exit(1)
}
