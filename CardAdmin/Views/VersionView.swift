import SwiftUI

struct VersionView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var versions: [AppVersionInfo] = []
    @State private var isLoading = true
    @State private var message = ""

    // 新增/编辑表单
    @State private var editVersion = ""
    @State private var editEnabled = true
    @State private var editForce = false
    @State private var editNote = ""
    @State private var showEditor = false

    var body: some View {
        NavigationStack {
            List {
                if isLoading {
                    HStack { ProgressView(); Text("加载中...") }
                } else {
                    Section("版本规则") {
                        if versions.isEmpty {
                            Text("暂无规则。默认所有版本都可用。").foregroundColor(.secondary)
                        }
                        ForEach(versions) { v in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(v.version)
                                        .font(.system(.body, design: .monospaced)).bold()
                                    Spacer()
                                    if !v.enabled {
                                        Text("已停用").font(.caption.bold())
                                            .padding(.horizontal, 8).padding(.vertical, 2)
                                            .background(Color.red.opacity(0.15))
                                            .foregroundColor(.red).cornerRadius(8)
                                    } else if v.forceUpdate {
                                        Text("强制更新").font(.caption.bold())
                                            .padding(.horizontal, 8).padding(.vertical, 2)
                                            .background(Color.orange.opacity(0.15))
                                            .foregroundColor(.orange).cornerRadius(8)
                                    } else {
                                        Text("正常").font(.caption.bold())
                                            .foregroundColor(.green)
                                    }
                                }
                                if !v.updateNote.isEmpty {
                                    Text(v.updateNote).font(.caption).foregroundColor(.secondary)
                                }
                                HStack(spacing: 12) {
                                    Button(v.enabled ? "停用此版本" : "启用此版本") {
                                        Task { await toggle(v) }
                                    }
                                    .font(.caption)
                                    Button("编辑") {
                                        editVersion = v.version
                                        editEnabled = v.enabled
                                        editForce = v.forceUpdate
                                        editNote = v.updateNote
                                        showEditor = true
                                    }
                                    .font(.caption)
                                }
                            }
                            .padding(.vertical, 4)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    Task { await delete(v) }
                                } label: { Label("删除", systemImage: "trash") }
                            }
                        }
                    }

                    if !message.isEmpty {
                        Section { Text(message).foregroundColor(message.hasPrefix("✅") ? .green : .red) }
                    }
                    Section("说明") {
                        Text("停用某版本后，仍在使用该版本的用户打开 App 会看到更新提示。填入更新地址后用户可点击前往更新。强制更新无法跳过。")
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("版本管理")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editVersion = ""; editEnabled = true; editForce = false; editNote = ""
                        showEditor = true
                    } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showEditor) { editorView }
            .onAppear { Task { await load() } }
        }
    }

    private var editorView: some View {
        NavigationStack {
            Form {
                Section("版本号") {
                    TextField("例如 2.0.10", text: $editVersion)
                        .autocapitalization(.none)
                }
                Section("规则") {
                    Toggle("允许使用", isOn: $editEnabled)
                    Toggle("强制更新（不可跳过）", isOn: $editForce)
                }
                Section("更新提示文字") {
                    TextEditor(text: $editNote).frame(minHeight: 80)
                }
                Section {
                    Button("保存") {
                        Task { await save() }
                    }
                    .disabled(editVersion.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .navigationTitle(editVersion.isEmpty ? "新增版本规则" : "编辑 \(editVersion)")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showEditor = false }
                }
            }
        }
    }

    private func load() async {
        do { versions = try await api.fetchVersions() }
        catch { message = "❌ \(error.localizedDescription)" }
        isLoading = false
    }

    private func save() async {
        do {
            try await api.saveVersion(editVersion, enabled: editEnabled,
                                      forceUpdate: editForce, updateNote: editNote)
            showEditor = false
            message = "✅ 已保存"
            await load()
        } catch { message = "❌ \(error.localizedDescription)" }
    }

    private func toggle(_ v: AppVersionInfo) async {
        do {
            try await api.saveVersion(v.version, enabled: !v.enabled,
                                      forceUpdate: v.forceUpdate, updateNote: v.updateNote)
            await load()
        } catch { message = "❌ \(error.localizedDescription)" }
    }

    private func delete(_ v: AppVersionInfo) async {
        do {
            try await api.deleteVersion(v.version)
            await load()
        } catch { message = "❌ \(error.localizedDescription)" }
    }
}
