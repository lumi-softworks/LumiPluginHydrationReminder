import SwiftUI

/// iOS 整页视图：由插件插入移动端标签页，不复用菜单栏弹窗。
struct HydrationMobileView: View {
    let accessibilityIdentifierPrefix: String

    @ObservedObject private var manager = HydrationReminderManager.shared

    private let tint = Color.blue

    private static let startTitle = String(localized: "Start", table: "HydrationReminder", bundle: .module)
    private static let stopTitle = String(localized: "Stop", table: "HydrationReminder", bundle: .module)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            statusCard
            intervalSection

            Spacer(minLength: 32)

            HStack {
                Spacer()
                actionButton
                Spacer()
            }

            Spacer(minLength: 32)
        }
        .accessibilityIdentifier("\(accessibilityIdentifierPrefix).mobile")
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "drop.fill")
                    .font(.title2)
                    .foregroundStyle(tint)
                Text("Hydration", tableName: "HydrationReminder", bundle: .module)
                    .font(.headline)
                Spacer()
            }

            if manager.isActive {
                if let nextBreak = manager.nextBreakTime {
                    countdown(to: nextBreak)
                }
                Label(
                    String(
                        format: String(localized: "Today: %lld breaks", table: "HydrationReminder", bundle: .module),
                        manager.todayBreakCount
                    ),
                    systemImage: "checkmark.circle.fill"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            } else {
                Label {
                    Text("Break reminder is off", tableName: "HydrationReminder", bundle: .module)
                } icon: {
                    Image(systemName: "zzz")
                }
                .font(.title3.weight(.medium))
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var actionButton: some View {
        Button {
            if manager.isActive {
                manager.stop()
            } else {
                manager.start()
            }
        } label: {
            Image(systemName: manager.isActive ? "stop.fill" : "play.fill")
                .font(.title.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 80, height: 80)
                .background(manager.isActive ? Color.red : tint, in: Circle())
                .shadow(color: (manager.isActive ? Color.red : tint).opacity(0.35), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(manager.isActive ? Self.stopTitle : Self.startTitle)
        .accessibilityIdentifier("\(accessibilityIdentifierPrefix).mobile.toggle")
    }

    private var intervalSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Interval", tableName: "HydrationReminder", bundle: .module)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            // 预设 + 自定义间隔数量不定；按可用宽度换行，避免横向滚动把选项裁掉。
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 84), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(manager.availableIntervals) { option in
                    intervalChip(option)
                }
            }
        }
    }

    private func intervalChip(_ option: HydrationReminderManager.IntervalOption) -> some View {
        let isSelected = manager.selectedInterval == option.timeInterval
        return Button {
            manager.updateInterval(option.timeInterval)
        } label: {
            Text(option.displayName)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? tint : .primary)
                .background(
                    isSelected ? tint.opacity(0.16) : Color.secondary.opacity(0.12),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    private func countdown(to nextBreak: Date) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            if nextBreak > context.date {
                let minutes = Int(nextBreak.timeIntervalSince(context.date)) / 60
                Label(countdownTitle(minutes: minutes), systemImage: "clock")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        }
    }

    private func countdownTitle(minutes: Int) -> String {
        if minutes < 1 {
            return String(localized: "Next break: less than 1 min", table: "HydrationReminder", bundle: .module)
        }
        if minutes == 1 {
            return String(localized: "Next break: 1 min", table: "HydrationReminder", bundle: .module)
        }
        return String(
            format: String(localized: "Next break: %lld mins", table: "HydrationReminder", bundle: .module),
            minutes
        )
    }
}