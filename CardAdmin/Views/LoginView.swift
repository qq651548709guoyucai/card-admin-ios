import SwiftUI

struct LoginView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMsg = ""
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "key.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.blue)
                    .padding(.bottom, 8)

                Text("卡密管理后台")
                    .font(.title.bold())

                Text("AI 数字人 · 授权管理系统")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    SecureField("管理密码", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)

                    Button {
                        Task { await doLogin() }
                    } label: {
                        HStack {
                            if isLoading { ProgressView().tint(.white) }
                            Text(isLoading ? "登录中..." : "登录")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .disabled(password.isEmpty || isLoading)
                }
                .padding(.horizontal, 32)

                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Spacer()

                Button("服务器设置") {
                    showSettings = true
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .sheet(isPresented: $showSettings) {
                ServerSettingsView()
            }
        }
    }

    private func doLogin() async {
        isLoading = true
        errorMsg = ""
        do {
            let ok = try await api.login(password: password)
            if !ok {
                errorMsg = "密码错误"
            }
        } catch {
            errorMsg = error.localizedDescription
        }
        isLoading = false
    }
}

struct ServerSettingsView: View {
    @EnvironmentObject var api: AdminAPI
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("服务器地址") {
                    TextField("http://IP/card", text: $api.serverURL)
                        .autocapitalization(.none)
                        .keyboardType(.URL)
                }
                Section {
                    Button("完成") { dismiss() }
                }
            }
            .navigationTitle("服务器设置")
        }
    }
}
