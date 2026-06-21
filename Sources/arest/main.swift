import Foundation

private let apiBaseURL = URL(string: "https://api.altstore.io")!

@main
struct Arest {
    static func main() async {
        do {
            let command = Array(CommandLine.arguments.dropFirst())
            if command.isEmpty {
                try await runInteractiveMenu()
            } else {
                try await run(command: command)
            }
        } catch ArestError.cancelled {
            print("Cancelled.")
        } catch {
            fputs("arest: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    private static func runInteractiveMenu() async throws {
        print("AltStore REST API helper")
        print("1. Register Developer ID")
        print("2. Check or download ADP")
        print("3. Process ADP")
        print("4. Federate source")
        print("5. Exit")

        switch try prompt("Choose an option") {
        case "1":
            try await register(developerID: promptRequired("Apple Developer ID"), email: promptRequired("Email address"))
        case "2":
            try await getADP(id: promptRequired("Notarized ADP ID"))
        case "3":
            try await processADP(id: promptRequired("Notarized ADP ID"))
        case "4":
            try await federate(source: promptRequired("Source URL"))
        case "5", "q", "quit", "exit":
            return
        default:
            throw ArestError.invalidInput("Choose a number from 1 to 5.")
        }
    }

    private static func run(command: [String]) async throws {
        switch command[0] {
        case "register" where command.count == 3:
            try await register(developerID: command[1], email: command[2])
        case "get-adp" where command.count == 2:
            try await getADP(id: command[1])
        case "process-adp" where command.count == 2:
            try await processADP(id: command[1])
        case "federate" where command.count == 2:
            try await federate(source: command[1])
        case "help", "--help", "-h":
            printUsage()
        default:
            printUsage()
            throw ArestError.invalidInput("Invalid command.")
        }
    }

    private static func register(developerID: String, email: String) async throws {
        guard email.contains("@") else { throw ArestError.invalidInput("Enter a valid email address.") }
        let response = try await request(path: "/register", method: "POST", body: RegisterRequest(developerID: developerID, email: email))
        printResponse(response)
    }

    private static func getADP(id: String) async throws {
        let response = try await request(
            path: "/adps/\(id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id)",
            body: Optional<NoBody>.none
        )
        printResponse(response)

        guard let object = try? JSONSerialization.jsonObject(with: response) as? [String: Any],
              let downloadURL = object["downloadURL"] as? String,
              let url = URL(string: downloadURL) else { return }

        print("Download URL: \(url.absoluteString)")
        if try prompt("Open this URL in your default browser? [y/N]").lowercased() == "y" {
            try openInBrowser(url)
        }
    }

    private static func processADP(id: String) async throws {
        let response = try await request(path: "/adps", method: "POST", body: ADPRequest(adpID: id))
        printResponse(response)
    }

    private static func federate(source: String) async throws {
        guard let url = URL(string: source), let scheme = url.scheme, ["http", "https"].contains(scheme) else {
            throw ArestError.invalidInput("Source must be an HTTP or HTTPS URL.")
        }
        let response = try await request(path: "/federate", method: "POST", body: FederateRequest(source: source))
        printResponse(response)
    }

    private static func request<Body: Encodable>(path: String, method: String = "GET", body: Body? = nil) async throws -> Data {
        var request = URLRequest(url: apiBaseURL.appending(path: path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        }

        let (data, urlResponse) = try await URLSession.shared.data(for: request)
        guard let response = urlResponse as? HTTPURLResponse else { throw ArestError.invalidResponse }
        guard (200...299).contains(response.statusCode) else {
            let detail = String(data: data, encoding: .utf8) ?? "No response body"
            throw ArestError.api(status: response.statusCode, detail: detail)
        }
        return data
    }

    private static func prompt(_ label: String) throws -> String {
        print("\(label): ", terminator: "")
        guard let value = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            throw ArestError.cancelled
        }
        return value
    }

    private static func promptRequired(_ label: String) -> String {
        while true {
            if let value = try? prompt(label) { return value }
            print("A value is required.")
        }
    }

    private static func printResponse(_ data: Data) {
        if let object = try? JSONSerialization.jsonObject(with: data),
           let formatted = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
           let text = String(data: formatted, encoding: .utf8) {
            print(text)
        } else if let text = String(data: data, encoding: .utf8), !text.isEmpty {
            print(text)
        } else {
            print("Request completed successfully.")
        }
    }

    private static func openInBrowser(_ url: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = [url.absoluteString]
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw ArestError.browserOpenFailed }
    }

    private static func printUsage() {
        print("""
        Usage: arest [command]

        Run without arguments for the interactive helper.

        Commands:
          register <developer-id> <email>
          get-adp <adp-id>
          process-adp <adp-id>
          federate <source-url>
        """)
    }
}

private struct RegisterRequest: Encodable {
    let developerID: String
    let email: String
}

private struct ADPRequest: Encodable {
    let adpID: String
}

private struct FederateRequest: Encodable {
    let source: String
}

private struct NoBody: Encodable {}

private enum ArestError: LocalizedError {
    case cancelled
    case invalidInput(String)
    case invalidResponse
    case api(status: Int, detail: String)
    case browserOpenFailed

    var errorDescription: String? {
        switch self {
        case .cancelled: return "Input was cancelled."
        case let .invalidInput(message): return message
        case .invalidResponse: return "The server returned an invalid response."
        case let .api(status, detail): return "API request failed with status \(status): \(detail)"
        case .browserOpenFailed: return "Could not open the download URL in the default browser."
        }
    }
}
