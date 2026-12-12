import SwiftUI

enum AndroidCopy {
    static func text(_ key: String) -> String {
        let language = UserDefaults.standard.string(forKey: "app.language") ?? "en"
        let url = Bundle.main.url(forResource: "AndroidCopy", withExtension: "json", subdirectory: nil, localization: language)
        guard let url, let data = try? Data(contentsOf: url),
              let values = try? JSONDecoder().decode([String: String].self, from: data) else { return key }
        return values[key] ?? key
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

