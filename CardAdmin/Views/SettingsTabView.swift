import SwiftUI

struct SettingsTabView: View {
    @EnvironmentObject var api: AdminAPI

    var body: some View {
        NavigationStack {
            Form {
                Section("服务器") {
                    TextField("地址", text: $api.serverURL)
                        .autocapitalization(.none)
                }

                Section("账号") {
                    HStack {
                        Text("管理令牌")
                        Spacer()
                        Text(api.token.isEmpty ? "未登录" : String(api.token.prefix(8)) + "…")
                            .foregroundStyle(.secondary)
                            .font(.system(.caption, design: .monospaced))
                    }
                    Button("退出登录", role: .destructive) {
                        api.logout()
                    }
                }

                Section("关于") {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.1 (2)").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("后端")
                        Spacer()
                        Text("阿里云 47.100.207.19").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
        }
    }
}
