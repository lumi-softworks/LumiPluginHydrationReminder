import SwiftUI

/// 喝水提醒间隔选择器。
///
/// 浮层空间有限：最高频的几个档位以 chip 形式常驻标题右侧，
/// 其余预设档位与全部自定义档位收进最右侧的 overflow 下拉。
/// 下拉按钮在「当前选中项被收进下拉」时回显当前档位，否则显示通用的「More」。
struct HydrationIntervalPicker: View {
    @ObservedObject private var manager = HydrationReminderManager.shared

    let prefix: String

    private var availableIntervals: [HydrationReminderManager.IntervalOption] {
        manager.availableIntervals
    }

    /// 常驻 chip 档位（保持 `availableIntervals` 内的既有顺序）。
    private var pinnedIntervals: [HydrationReminderManager.IntervalOption] {
        availableIntervals.filter { Self.pinnedSet.contains($0) }
    }

    /// 收进 overflow 下拉的档位。
    private var overflowIntervals: [HydrationReminderManager.IntervalOption] {
        availableIntervals.filter { !Self.pinnedSet.contains($0) }
    }

    private static let pinnedSet: Set<HydrationReminderManager.IntervalOption> = {
        Set(HydrationReminderManager.pinnedIntervals)
    }()

    /// 当前选中项是否被收进了下拉。
    private var selectedIsInOverflow: Bool {
        overflowIntervals.contains { $0.timeInterval == manager.selectedInterval }
    }

    /// 下拉按钮标题：回显当前档位，否则使用通用的「More」。
    private var overflowLabel: String {
        guard let selected = overflowIntervals.first(where: { $0.timeInterval == manager.selectedInterval }) else {
            return String(localized: "More", table: "HydrationReminder", bundle: .module, comment: "Label for the overflow menu holding additional reminder interval options")
        }
        return selected.displayName
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(pinnedIntervals) { option in
                HydrationIntervalButton(
                    title: option.displayName,
                    isSelected: manager.selectedInterval == option.timeInterval,
                    identifier: "\(prefix).interval.\(Int(option.timeInterval))",
                    action: { manager.updateInterval(option.timeInterval) }
                )
            }

            if !overflowIntervals.isEmpty {
                overflowMenu
            }
        }
    }

    /// 最右侧的 overflow 下拉，收纳其余预设与自定义档位。
    private var overflowMenu: some View {
        Menu {
            ForEach(overflowIntervals) { option in
                Button {
                    manager.updateInterval(option.timeInterval)
                } label: {
                    HStack {
                        Text(option.displayName)
                        Spacer()
                        if manager.selectedInterval == option.timeInterval {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .semibold))
                        }
                    }
                }
                .accessibilityIdentifier("\(prefix).interval.\(Int(option.timeInterval))")
            }
        } label: {
            // macOS Menu 按钮自带下拉指示箭头，这里不再手写 chevron，
            // 否则会出现两个向下箭头。
            Text(overflowLabel)
                .font(.system(size: 10))
                .foregroundColor(selectedIsInOverflow ? .white : .secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(selectedIsInOverflow ? Color.accentColor : Color.secondary.opacity(0.1))
                .cornerRadius(3)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityIdentifier("\(prefix).interval.more")
        .accessibilityValue(selectedIsInOverflow ? "selected" : "not selected")
    }
}

// MARK: - Interval Selection Button

private struct HydrationIntervalButton: View {
    let title: String
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(isSelected ? .white : .secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.1))
                .cornerRadius(3)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityValue(isSelected ? "selected" : "not selected")
    }
}
