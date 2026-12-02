import SwiftUI

struct StatusBadge: View {
    let text: String
    let color: Color
    var systemImage: String?

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2)
            }
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.14))
        .foregroundStyle(color)
        .clipShape(Capsule())
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(color)
                Spacer()
            }
            Text(value)
                .font(.title.bold())
                .foregroundStyle(.primary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CampTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct AvatarView: View {
    let initials: String
    var color: Color = CampTheme.primary
    var size: CGFloat = 42

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient)
            .clipShape(Circle())
    }
}


#Preview {
    VStack(spacing: 16) {
        StatCard(
            title: "Arrived at Camp",
            value: "2/3",
            subtitle: "Total squad",
            systemImage: "figure.walk.arrival",
            color: CampTheme.primary
        )
        HStack(spacing: 12) {
            AvatarView(initials: "RU", color: CampTheme.primary)
            StatusBadge(text: "Available", color: CampTheme.accent, systemImage: "checkmark.circle.fill")
        }
    }
    .padding()
    .background(CampTheme.background)
}
