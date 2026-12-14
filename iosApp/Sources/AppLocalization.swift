import SwiftUI

enum AndroidCopy {
    private static let copies: [String: [String: String]] = {
        var result: [String: [String: String]] = [:]
        for language in ["en", "hi", "te"] {
            if let url = Bundle.main.url(forResource: "AndroidCopy", withExtension: "json", subdirectory: nil, localization: language),
               let data = try? Data(contentsOf: url),
               let values = try? JSONDecoder().decode([String: String].self, from: data) {
                result[language] = values
            }
        }
        return result
    }()
    static func text(_ key: String) -> String {
        let language = UserDefaults.standard.string(forKey: "app.language") ?? "en"
        return copies[language]?[key] ?? copies["en"]?[key] ?? key
    }
}

struct LanguageScreen: View {
    @AppStorage("app.language") private var language = "en"
    var body: some View {
        Form {
            Picker("Language", selection: $language) {
                Text("English").tag("en")
                Text("हिन्दी").tag("hi")
                Text("తెలుగు").tag("te")
            }.pickerStyle(.inline)
        }.navigationTitle("Language")
    }
}
