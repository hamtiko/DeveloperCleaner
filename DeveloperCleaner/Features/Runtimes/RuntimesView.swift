//
//  RuntimesView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import SwiftUI
import ComposableArchitecture

struct RuntimesView: View {

    @Bindable var store: StoreOf<RuntimesFeature>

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
            versionBreakdownSection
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
            Text("across \(store.runtimes.count) runtimes")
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
                if store.unusedCount > 0 {
                    FilterChip(
                        title: "Unused / old",
                        count: store.unusedCount,
                        isActive: store.isUnusedChipActive,
                        action: { store.send(.quickSelectUnused) }
                    )
                }
                if store.betaCount > 0 {
                    FilterChip(
                        title: "Beta",
                        count: store.betaCount,
                        isActive: store.isBetaChipActive,
                        action: { store.send(.quickSelectBeta) }
                    )
                }
                if store.diskImageCount > 0 {
                    FilterChip(
                        title: "Disk Image",
                        count: store.diskImageCount,
                        isActive: store.isDiskImageChipActive,
                        action: { store.send(.quickSelectDiskImage) }
                    )
                }
            }
        }
    }

    private var versionBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("BY VERSION")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                ForEach(store.versionBreakdown, id: \.os) { item in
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
            headerBar
            tableHeader
            tableRows
            footerBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var headerBar: some View {
        HStack(spacing: 14) {
            Text("Runtimes")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Spacer()
            Text("\(store.runtimes.count) runtimes")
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
            HeaderCell { Text("RUNTIME") }
            HeaderCell(width: 90) { Text("VERSION") }
            HeaderCell(width: 224) { Text("STORAGE") }
            HeaderCell(width: 138) { Text("KIND") }
            HeaderCell(width: 78) { Text("LAST USED") }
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
                ForEach(store.runtimes) { runtime in
                    RuntimeRow(
                        runtime: runtime,
                        maxStorage: store.maxStorage,
                        isSelected: store.selectedRuntimes.contains(runtime.id),
                        onToggle: { store.send(.toggleSelection(runtime.id)) }
                    )
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var footerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                Text("\(store.selectedRuntimes.count) selected")
                    .font(.system(size: 13, weight: .semibold))
                Text(" · \(store.selectedLabel)")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(role: .destructive) {
                store.send(.deleteAllTapped)
            } label: {
                Text("Delete All")
            }
            .buttonStyle(SecondaryActionButtonStyle())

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

private struct RuntimeRow: View {
    let runtime: RuntimeEntity
    let maxStorage: Int64
    let isSelected: Bool
    let onToggle: () -> Void

    private var pct: Double {
        guard maxStorage > 0 else { return 0 }
        return max(0.03, Double(runtime.storage) / Double(maxStorage))
    }

    private var storageLabel: String {
        ByteCountFormatter.string(fromByteCount: runtime.storage, countStyle: .file)
    }

    private var lastUsedLabel: String {
        guard let lastUsed = runtime.lastUsed else { return "Never" }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM"
        return formatter.string(from: lastUsed)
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
                    Text(runtime.name)
                        .font(.system(size: 13.5, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(runtime.buildVersion)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.tertiary)
                }
                .padding(.trailing, 14)
            }

            CellContainer(width: 90) {
                Text(runtime.version)
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            CellContainer(width: 224) {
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

            CellContainer(width: 138) {
                Text(runtime.kind)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.trailing, 12)
            }

            CellContainer(width: 78) {
                Text(lastUsedLabel)
                    .font(.system(size: 12.5))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 48)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.primary.opacity(0.045))
                .frame(height: 1)
        }
        .contentShape(Rectangle())
        .onTapGesture { onToggle() }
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

#Preview {
    RuntimesView(
        store: Store(initialState: RuntimesFeature.State()) {
            RuntimesFeature()
        }
    )
    .frame(width: 1100, height: 700)
}
