import SwiftUI

struct ConfigView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var appName = ""
    @State private var noticeText = ""
    @State private var updateUrl = ""
    @State private var isLoading = true
    @State private var saving = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                if isLoading {
                    HStack { ProgressView(); Text("加载中...") }
                } else {
                    Section("软件设置") {
                        TextField("软件名称", text: $appName)
                        TextField("更新地址（留空则不显示更新按钮）", text: $updateUrl)
                            .autocapitalization(.none)
                            .keyboardType(.URL)
                    }
                    Section("设置页说明文字（用户可见）") {
                        TextEditor(text: $noticeText)
                            .frame(minHeight: 100)
                    }
                    Section {
                        Button {
                            Task { await save() }
                        } label: {
                            HStack {
                                if saving { ProgressView().tint(.white) }
                                Text(saving ? "保存中..." : "保存配置").fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .disabled(saving)
                    }
                    if !message.isEmpty {
                        Section { Text(message).foregroundColor(message.hasPrefix("✅") ? .green : .red) }
                    }
                    Section("说明") {
                        Text("修改后用户下次进入设置页即可看到新说明文字。更新地址填入后，App 卡密页会显示「检查更新」按钮。")
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("软件配置")
            .onAppear { Task { await load() } }
        }
    }

    private func load() async {
        do {
            let cfg = try await api.fetchConfig()
            appName = cfg.appName
            noticeText = cfg.noticeText
            updateUrl = cfg.updateUrl
        } catch {
            message = "❌ \(error.localizedDescription)"
        }
        isLoading = false
    }

    private func save() async {
        saving = true
        message = ""
        do {
            try await api.saveConfig([
                "appName": appName,
                "noticeText": noticeText,
                "updateUrl": updateUrl
            ])
            message = "✅ 已保存"
        } catch {
            message = "❌ \(error.localizedDescription)"
        }
        saving = false
    }
}
