import UIKit

final class KeyboardViewController: UIInputViewController {
    private var targetLanguage = "en"
    private let statusLabel = UILabel()
    private let translateButton = UIButton(type: .system)
    private let languageButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        buildKeyboard()
    }

    private func buildKeyboard() {
        view.backgroundColor = UIColor(red: 0.075, green: 0.085, blue: 0.11, alpha: 1)
        let root = UIStackView()
        root.axis = .vertical
        root.spacing = 9
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -10)
        ])

        let header = UIStackView()
        header.axis = .horizontal
        header.distribution = .equalSpacing
        let brand = UILabel()
        brand.text = "ELDAR  ·  TRANSLATE"
        brand.textColor = .white
        brand.font = .systemFont(ofSize: 12, weight: .bold)
        brand.letterSpacing = 1.5
        languageButton.setTitle("🇬🇧 EN ▾", for: .normal)
        languageButton.tintColor = .cyan
        languageButton.titleLabel?.font = .boldSystemFont(ofSize: 13)
        languageButton.addTarget(self, action: #selector(toggleLanguage), for: .touchUpInside)
        header.addArrangedSubview(brand)
        header.addArrangedSubview(languageButton)
        root.addArrangedSubview(header)

        statusLabel.text = "Пиши по-русски, затем нажми Translate"
        statusLabel.textColor = .lightGray
        statusLabel.font = .systemFont(ofSize: 11)
        root.addArrangedSubview(statusLabel)

        let rows = ["й ц у к е н г ш щ з х", "ф ы в а п р о л д ж э", "⇧ я ч с м и т ь б ю ⌫"]
        for row in rows {
            let stack = UIStackView()
            stack.axis = .horizontal
            stack.spacing = 4
            stack.distribution = .fillEqually
            for key in row.split(separator: " ").map(String.init) {
                let button = makeKey(key)
                stack.addArrangedSubview(button)
            }
            root.addArrangedSubview(stack)
            stack.heightAnchor.constraint(equalToConstant: 39).isActive = true
        }

        let bottom = UIStackView()
        bottom.axis = .horizontal
        bottom.spacing = 6
        let space = makeKey("пробел")
        space.addTarget(self, action: #selector(insertSpace), for: .touchUpInside)
        let returnKey = makeKey("ввод")
        returnKey.addTarget(self, action: #selector(insertReturn), for: .touchUpInside)
        bottom.addArrangedSubview(space)
        bottom.addArrangedSubview(returnKey)
        root.addArrangedSubview(bottom)
        bottom.heightAnchor.constraint(equalToConstant: 39).isActive = true

        translateButton.setTitle("⇄  TRANSLATE & INSERT", for: .normal)
        translateButton.setTitleColor(.black, for: .normal)
        translateButton.titleLabel?.font = .boldSystemFont(ofSize: 14)
        translateButton.backgroundColor = .cyan
        translateButton.layer.cornerRadius = 10
        translateButton.addTarget(self, action: #selector(translateAndInsert), for: .touchUpInside)
        root.addArrangedSubview(translateButton)
        translateButton.heightAnchor.constraint(equalToConstant: 42).isActive = true
    }

    private func makeKey(_ title: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.backgroundColor = UIColor(white: 0.22, alpha: 1)
        button.layer.cornerRadius = 6
        if title == "⌫" {
            button.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
        } else if title.count == 1 && title != "⇧" {
            button.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
        }
        return button
    }

    @objc private func keyTapped(_ sender: UIButton) {
        guard let value = sender.title(for: .normal) else { return }
        textDocumentProxy.insertText(value)
    }

    @objc private func deleteTapped() { textDocumentProxy.deleteBackward() }
    @objc private func insertSpace() { textDocumentProxy.insertText(" ") }
    @objc private func insertReturn() { textDocumentProxy.insertText("\n") }

    @objc private func toggleLanguage() {
        targetLanguage = targetLanguage == "en" ? "az" : "en"
        languageButton.setTitle(targetLanguage == "en" ? "🇬🇧 EN ▾" : "🇦🇿 AZ ▾", for: .normal)
    }

    @objc private func translateAndInsert() {
        guard let text = textDocumentProxy.documentContextBeforeInput, !text.isEmpty else {
            statusLabel.text = "Сначала напиши текст"
            return
        }
        statusLabel.text = "Перевожу…"
        translateButton.isEnabled = false
        Task {
            do {
                let translated = try await translate(text, to: targetLanguage)
                await MainActor.run {
                    for _ in text { self.textDocumentProxy.deleteBackward() }
                    self.textDocumentProxy.insertText(translated)
                    self.statusLabel.text = "Готово · \(self.targetLanguage.uppercased())"
                    self.translateButton.isEnabled = true
                }
            } catch {
                await MainActor.run {
                    self.statusLabel.text = "Ошибка перевода. Проверь интернет."
                    self.translateButton.isEnabled = true
                }
            }
        }
    }

    private func translate(_ text: String, to language: String) async throws -> String {
        let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let address = "https://api.mymemory.translated.net/get?q=\(encoded)&langpair=ru%7C\(language)"
        guard let url = URL(string: address) else { throw URLError(.badURL) }
        let (data, _) = try await URLSession.shared.data(from: url)
        let result = try JSONDecoder().decode(TranslationResult.self, from: data)
        return result.responseData.translatedText
    }
}

private struct TranslationResult: Decodable {
    struct ResponseData: Decodable { let translatedText: String }
    let responseData: ResponseData
}

private extension UILabel {
    var letterSpacing: CGFloat {
        get { 0 }
        set { }
    }
}
