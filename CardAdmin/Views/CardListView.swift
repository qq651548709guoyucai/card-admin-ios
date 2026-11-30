import SwiftUI
import UIKit

struct CardListView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var cards: [CardInfo] = []
    @State private var isLoading = false
    @State private var searchText = ""
    @State private var filterStatus = "all"
    @State private var errorMsg = ""

    var filteredCards: [CardInfo] {
        cards.filter { card in
            (searchText.isEmpty || card.cardKey.localizedCaseInsensitiveContains(searchText) ||
             card.note.localizedCaseInsensitiveContains(searchText)) &&
            (filterStatus == "all" || card.status == filterStatus)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if isLoading {
                    HStack { ProgressView(); Text("加载中...") }
                } else if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red)
                } else if filteredCards.isEmpty {
                    Text("没有卡密").foregroundStyle(.secondary)
                } else {
                    ForEach(filteredCards) { card in
                        CardRowView(card: card)
                            .swipeActions(edge: .trailing) {
                                if card.status == "banned" {
                                    Button {
                                        Task { await unban(card.cardKey) }
                                    } label: { Label("解封", systemImage: "lock.open.fill") }
                                    .tint(.green)
                                } else {
                                    Button(role: .destructive) {
                                        Task { await ban(card.cardKey) }
                                    } label: { Label("封禁", systemImage: "lock.fill") }
                                }
                                Button(role: .destructive) {
                                    Task { await delete(card.cardKey) }
                                } label: { Label("删除", systemImage: "trash") }
                            }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "搜卡密/备注")
            .navigationTitle("卡密列表（\(filteredCards.count)）")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("全部") { filterStatus = "all" }
                        Button("已激活") { filterStatus = "active" }
                        Button("未使用") { filterStatus = "unused" }
                        Button("已过期") { filterStatus = "expired" }
                        Button("已封禁") { filterStatus = "banned" }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task { await refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .onAppear { Task { await refresh() } }
        }
    }

    private func refresh() async {
        isLoading = true
        errorMsg = ""
        do {
            let result = try await api.fetchCards()
            cards = result.cards
        } catch {
            errorMsg = error.localizedDescription
        }
        isLoading = false
    }

    private func ban(_ key: String) async {
        do {
            try await api.ban(cardKey: key)
            await refresh()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func unban(_ key: String) async {
        do {
            try await api.unban(cardKey: key)
            await refresh()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func delete(_ key: String) async {
        do {
            try await api.delete(cardKey: key)
            await refresh()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

private struct CardRowView: View {
    let card: CardInfo
    @State private var copied = false

    var statusColor: Color {
        switch card.status {
        case "active": return .green
        case "unused": return .gray
        case "expired": return .orange
        case "banned": return .red
        default: return .gray
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(card.cardKey)
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.medium)
                    .textSelection(.enabled)
                Spacer()
                if copied {
                    Label("已复制", systemImage: "checkmark.circle.fill")
                        .font(.caption).foregroundStyle(.green)
                        .transition(.opacity)
                } else {
                    Button {
                        copyKey()
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.body)
                            .foregroundStyle(.blue)
                    }
                    .buttonStyle(.borderless)
                    .transition(.opacity)
                }
                Text(card.statusText)
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(statusColor.opacity(0.15))
                    .foregroundStyle(statusColor)
                    .clipShape(Capsule())
            }

            HStack(spacing: 12) {
                Text(card.planLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let dl = card.daysLeft {
                    Text("剩余 \(dl) 天")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if !card.note.isEmpty {
                    Text(card.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture { copyKey() }
    }

    private func copyKey() {
        UIPasteboard.general.string = card.cardKey
        withAnimation { copied = true }
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            withAnimation { copied = false }
        }
    }
}
