//
//  SimulatorsView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import SwiftUI
import ComposableArchitecture

struct SimulatorsView: View {

    @Bindable var store: StoreOf<SimulatorsFeature>

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                sidebar
                mainPanel
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
            .disabled(store.isLoading)

            if store.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading...")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .confirmationDialog($store.scope(state: \.confirmationDialog, action: \.confirmationDialog))
        .alert($store.scope(state: \.alert, action: \.alert))
        .task { store.send(.task) }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 22) {
            reclaimableCard
            quickSelectSection
            osBreakdownSection
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(width: 264, alignment: .topLeading)
        .background(Color(nsColor: .underPageBackgroundColor))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(width: 1)
        }
    }

    private var reclaimableCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("RECLAIMABLE")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)
            Text(store.totalLabel)
                .font(.system(size: 30, weight: .bold))
                .monospacedDigit()
                .padding(.top, 2)
            Text("across \(store.simulators.count) simulators")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private var quickSelectSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("QUICK SELECT")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)

            FlowLayout(spacing: 7) {
                FilterChip(
                    title: "Unavailable",
                    count: store.unavailableCount,
                    isActive: store.isUnavailableChipActive,
                    action: { store.send(.quickSelectUnavailable) }
                )
                FilterChip(
                    title: "Tiny < 100 MB",
                    count: store.tinyCount,
                    isActive: store.isTinyChipActive,
                    action: { store.send(.quickSelectTiny) }
                )
                if store.iOS17Count > 0 {
                    FilterChip(
                        title: "iOS 17",
                        count: store.iOS17Count,
                        isActive: store.isiOS17ChipActive,
                        action: { store.send(.quickSelectiOS17) }
                    )
                }
            }
        }
    }

    private var osBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("BY OS VERSION")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                ForEach(store.osBreakdown, id: \.os) { item in
                    VStack(spacing: 5) {
                        HStack {
                            Text(item.os)
                                .font(.system(size: 12))
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(item.label)
                                .font(.system(size: 12))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        ProgressBar(percent: item.pct)
                    }
                }
            }
        }
    }

    // MARK: - Main Panel

    private var mainPanel: some View {
        VStack(spacing: 0) {
            pathBar
            tableHeader
            tableRows
            footerBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var pathBar: some View {
        HStack(spacing: 14) {
            Text("Path")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)

            Picker("", selection: $store.simulatorsPath) {
                ForEach(SimulatorsPath.allCases) { path in
                    Text(path.title).tag(path)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()

            Spacer()

            Text("\(store.simulators.count) simulators")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .frame(height: 52)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(height: 1)
        }
    }

    private var tableHeader: some View {
        HStack(spacing: 0) {
            // checkbox column header
            HeaderCell(width: 38) {
                Toggle(
                    isOn: Binding(
                        get: { store.areAllSelected },
                        set: { _ in store.send(.toggleSelectAll) }
                    )
                ) { EmptyView() }
                .toggleStyle(CheckboxToggleStyle())
                .labelsHidden()
            }
            HeaderCell { Text("NAME") }
            HeaderCell(width: 92) { Text("OS") }
            HeaderCell(width: 234) { Text("STORAGE") }
            HeaderCell(width: 116) { Text("STATUS") }
            HeaderCell(width: 88) { Text("STATE") }
        }
        .font(.system(size: 11, weight: .semibold))
        .tracking(0.5)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 20)
        .frame(height: 38)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(height: 1)
        }
    }

    private var tableRows: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(store.simulators) { sim in
                    SimulatorRow(
                        simulator: sim,
                        maxStorage: store.maxStorage,
                        isSelected: store.selectedSimulators.contains(sim.id),
                        onToggle: { store.send(.toggleSelection(sim.id)) }
                    )
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var footerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                Text("\(store.selectedSimulators.count) selected")
                    .font(.system(size: 13, weight: .semibold))
                Text(" · \(store.selectedLabel)")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(role: .destructive) {
                store.send(.deleteUnavailableTapped)
            } label: {
                Text("Delete Unavailable")
            }
            .buttonStyle(SecondaryActionButtonStyle())

            Button(role: .destructive) {
                store.send(.eraseAllTapped)
            } label: {
                Text("Erase All")
            }
            .buttonStyle(SecondaryActionButtonStyle())

            Button(role: .destructive) {
                store.send(.eraseTapped)
            } label: {
                Text("Erase Selected")
            }
            .buttonStyle(SecondaryActionButtonStyle())
            .disabled(store.deleteDisabled)

            Button {
                store.send(.deleteTapped)
            } label: {
                Text("Delete Selected")
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(store.deleteDisabled)
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
        .background(Color.primary.opacity(0.02))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(height: 1)
        }
    }
}

// MARK: - Row

private struct SimulatorRow: View {
    let simulator: Simulator
    let maxStorage: Int64
    let isSelected: Bool
    let onToggle: () -> Void

    private var pct: Double {
        guard maxStorage > 0 else { return 0 }
        return max(0.03, Double(simulator.storage) / Double(maxStorage))
    }

    private var storageLabel: String {
        ByteCountFormatter.string(fromByteCount: simulator.storage, countStyle: .file)
    }

    var body: some View {
        HStack(spacing: 0) {
            CellContainer(width: 38) {
                Toggle(isOn: Binding(get: { isSelected }, set: { _ in onToggle() })) { EmptyView() }
                    .toggleStyle(CheckboxToggleStyle())
                    .labelsHidden()
            }

            CellContainer {
                VStack(alignment: .leading, spacing: 1) {
                    Text(simulator.name)
                        .font(.system(size: 13.5, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(simulator.id)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 14)
            }

            CellContainer(width: 92) {
                Text(simulator.osVersion)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            CellContainer(width: 234) {
                HStack(spacing: 10) {
                    ProgressBar(percent: pct * 100)
                    Text(storageLabel)
                        .font(.system(size: 12.5))
                        .monospacedDigit()
                        .frame(width: 60, alignment: .trailing)
                        .foregroundStyle(.primary)
                }
                .padding(.trailing, 22)
            }

            CellContainer(width: 116) {
                StatusBadge(available: simulator.available)
            }

            CellContainer(width: 88) {
                Text(simulator.state)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 46)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.primary.opacity(0.045))
                .frame(height: 1)
        }
        .contentShape(Rectangle())
        .onTapGesture { onToggle() }
    }
}

private struct StatusBadge: View {
    let available: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(available ? Color.green : Color.orange)
                .frame(width: 7, height: 7)
            Text(available ? "Available" : "Unavailable")
                .font(.system(size: 12.5))
                .foregroundStyle(available ? .secondary : Color.orange)
        }
    }
}

// MARK: - Shared Components

struct FilterChip: View {
    let title: String
    let count: Int
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(title) · \(count)")
                .font(.system(size: 12.5))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isActive ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(isActive ? Color.accentColor.opacity(0.5) : Color.primary.opacity(0.08), lineWidth: 1)
                )
                .foregroundStyle(isActive ? Color.accentColor : .secondary)
        }
        .buttonStyle(.plain)
    }
}

struct ProgressBar: View {
    let percent: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.1))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * CGFloat(min(max(percent, 0), 100) / 100))
            }
        }
        .frame(height: 6)
    }
}

struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .fill(configuration.isOn ? Color.accentColor : Color.clear)
                    .frame(width: 18, height: 18)
                RoundedRectangle(cornerRadius: 5)
                    .stroke(
                        configuration.isOn ? Color.accentColor : Color.primary.opacity(0.25),
                        lineWidth: 1.5
                    )
                    .frame(width: 18, height: 18)
                if configuration.isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct PrimaryActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor)
                    .shadow(
                        color: isEnabled ? Color.accentColor.opacity(0.4) : .clear,
                        radius: 3, x: 0, y: 1
                    )
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

struct SecondaryActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.primary.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

private struct HeaderCell<Content: View>: View {
    var width: CGFloat? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        Group {
            if let width {
                content()
                    .frame(width: width, alignment: .leading)
            } else {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct CellContainer<Content: View>: View {
    var width: CGFloat? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        Group {
            if let width {
                content()
                    .frame(width: width, alignment: .leading)
            } else {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Flow Layout (for chips)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var totalHeight: CGFloat = 0
        var rowWidth: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth && rowWidth > 0 {
                totalHeight += rowHeight + spacing
                rowWidth = size.width + spacing
                rowHeight = size.height
            } else {
                rowWidth += size.width + spacing
                rowHeight = max(rowHeight, size.height)
            }
        }
        totalHeight += rowHeight
        return CGSize(width: maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        let maxX = bounds.maxX

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    SimulatorsView(
        store: Store(initialState: SimulatorsFeature.State()) {
            SimulatorsFeature()
        }
    )
    .frame(width: 1100, height: 700)
}
