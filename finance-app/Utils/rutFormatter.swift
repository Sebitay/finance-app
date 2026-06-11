import Foundation

enum RUTFormatter {
    static func format(_ input: String) -> String {
        let parsed = parse(input)
        let formattedBody = formatBodyWithDots(parsed.body)

        guard !parsed.verifier.isEmpty else {
            return formattedBody
        }

        return "\(formattedBody)-\(parsed.verifier)"
    }

    static func plain(_ input: String) -> String {
        let parsed = parse(input)

        guard !parsed.verifier.isEmpty else {
            return parsed.body
        }

        return "\(parsed.body)-\(parsed.verifier)"
    }

    static func isComplete(_ input: String) -> Bool {
        let parsed = parse(input)
        return parsed.body.count >= 7 && !parsed.verifier.isEmpty
    }

    private static func parse(_ input: String) -> (body: String, verifier: String) {
        let upper = input.uppercased()
        var body = ""
        var verifier = ""

        for character in upper where character.isNumber || character == "K" {
            if character.isNumber {
                if body.count < 8 {
                    body.append(character)
                } else if verifier.isEmpty {
                    verifier = String(character)
                }
            } else if verifier.isEmpty && !body.isEmpty {
                verifier = "K"
            }
        }

        return (body, verifier)
    }

    private static func formatBodyWithDots(_ body: String) -> String {
        var result = ""

        for (index, character) in body.enumerated() {
            if index > 0 && (body.count - index) % 3 == 0 {
                result.append(".")
            }
            result.append(character)
        }

        return result
    }
}
