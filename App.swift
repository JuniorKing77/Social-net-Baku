import SwiftUI

@main
struct EldarKeyboardApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @State private var selectedLanguage = "en"
    @State private var sampleText = "Привет! Как у тебя дела?"
    @State private var translatedText = ""

    var body: some View {
        ZStack {
            Color(red: 0.055, green: 0.065, blue: 0.085).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ELDAR").font(.system(size: 28, weight: .black, design: .rounded))
                            .tracking(3).foregroundStyle(.white)
                        Text("KEYBOARD  ·  TRANSLATE").font(.system(size: 10, weight: .semibold))
                            .tracking(2).foregroundStyle(.gray)
                    }
                    Spacer()
                    Image(systemName: "character.bubble")
                        .font(.system(size: 25)).foregroundStyle(Color.cyan)
                }

                Text("Твой переводчик прямо в клавиатуре")
                    .font(.title3.weight(.semibold)).foregroundStyle(.white)

                VStack(alignment: .leading, spacing: 12) {
                    Text("НАПРАВЛЕНИЕ").font(.caption2.weight(.bold))
                        .tracking(1.5).foregroundStyle(.gray)
                    Picker("Язык", selection: $selectedLanguage) {
                        Text("🇬🇧  English").tag("en")
                        Text("🇦🇿  Azərbaycan dili").tag("az")
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("ПРИМЕР ТЕКСТА").font(.caption2.weight(.bold))
                        .tracking(1.5).foregroundStyle(.gray)
                    TextEditor(text: $sampleText)
                        .scrollContentBackground(.hidden)
                        .foregroundStyle(.white)
                        .frame(minHeight: 90)
                        .padding(10)
                        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                }

                Button {
                    Task {
                        translatedText = (try? await Translator.translate(sampleText, to: selectedLanguage)) ?? "Не удалось перевести. Проверь подключение."
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.left.arrow.right")
                        Text("ПЕРЕВЕСТИ")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity).padding(.vertical, 17)
                    .background(Color.cyan, in: RoundedRectangle(cornerRadius: 14))
                }

                if !translatedText.isEmpty {
                    Text(translatedText).foregroundStyle(.white)
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                        .textSelection(.enabled)
                }

                Spacer()
                Text("Чтобы включить клавиатуру: Настройки → Основные → Клавиатура → Клавиатуры → Добавить новую клавиатуру.")
                    .font(.footnote).foregroundStyle(.gray)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(24)
        }
    }
}

enum Translator {
    static func translate(_ text: String, to language: String) async throws -> String {
        let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "https://api.mymemory.translated.net/get?q=\(encoded)&langpair=ru%7C\(language)"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(MyMemoryResponse.self, from: data)
        return decoded.responseData.translatedText
    }
}

struct MyMemoryResponse: Decodable {
    struct ResponseData: Decodable { let translatedText: String }
    let responseData: ResponseData
}
