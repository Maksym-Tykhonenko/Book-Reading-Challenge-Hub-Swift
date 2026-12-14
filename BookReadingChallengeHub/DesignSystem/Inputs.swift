import SwiftUI

/// Themed text field matching styles.input in src/theme/index.ts.
struct FolioTextField: View {
    @Environment(ThemeManager.self) private var theme
    @Environment(Localization.self) private var loc

    @Binding var text: String
    let placeholder: String
    var keyboard: UIKeyboardType = .default
    var editable = true
    var maxLength: Int?

    var body: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty {
                Text(loc.t(placeholder))
                    .foregroundStyle(theme.colors.faint)
                    .font(.system(size: 20, weight: .semibold))
            }
            TextField("", text: $text)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.colors.text)
                .keyboardType(keyboard)
                .disabled(!editable)
                .onChange(of: text) { _, newValue in
                    if let maxLength, newValue.count > maxLength {
                        text = String(newValue.prefix(maxLength))
                    }
                }
        }
        .padding(15)
        .frame(minHeight: 52)
        .background(theme.colors.card)
        .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(theme.colors.border, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 13))
        .opacity(editable ? 1 : 0.6)
    }
}
