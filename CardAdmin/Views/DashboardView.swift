import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var stats: CardStats?
    @State private var isLoading = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if isLoading {
                        ProgressView("加载中...")
                            .padding(.top, 40)
                    } else if let stats {
                        // 统计卡片
                        LazyVGrid(columns: [
                            GridItem(.flexible()), GridItem(.flexible())
                        ], spacing: 12) {
                            StatCard(title: "总卡密", value: stats.total, color: .blue, icon: "creditcard.fill")
                            StatCard(title: "已激活", value: stats.active, color: .green, icon: "checkmark.circle.fill")
                            StatCard(title: "未使用", value: stats.unused, color: .gray, icon: "hourglass")
                            StatCard(title: "已过期", value: stats.expired, color: .orange, icon: "clock.badge.exclamationmark")
                            StatCard(title: "已封禁", value: stats.banned, color: .red, icon: "xmark.octagon.fill")
                        }
                        .padding(.horizontal)

                        // 操作按钮
                        VStack(spacing: 8) {
                            Button {
                                Task { await refresh() }
                            } label: {
                                Label("刷新数据", systemImage: "arrow.clockwise")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.horizontal)
                    } else if !errorMsg.isEmpty {
                        VStack(spacing: 8) {
                            Text(errorMsg).foregroundStyle(.red)
                            Button("重试") { Task { await refresh() } }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("概览")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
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
            stats = result.stats
        } catch {
            errorMsg = error.localizedDescription
        }
        isLoading = false
    }
}

private struct StatCard: View {
    let title: String
    let value: Int
    let color: Color
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text("\(value)")
                .font(.title.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
