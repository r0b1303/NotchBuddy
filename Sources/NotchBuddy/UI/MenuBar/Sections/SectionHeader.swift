import SwiftUI

/// Small uppercase label used at the top of each settings section.
struct SectionHeader: View {
    let title: String
    let icon: String
    var trailing: String = ""

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
                .tracking(0.4)
            Spacer()
            if !trailing.isEmpty {
                Text(trailing)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}
