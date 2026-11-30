import SwiftUI
import UIKit

struct GenerateView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var plan = "month"
    @State private var count = 1
    @State private var note = ""
    @State private var isLoading = false
    @State private var result: GenerateResult?
    @State private var errorMsg = ""
    @State private var copiedKey = ""

    let plans: [(id: String, label: String, days: Int)] = [
        ("day", "日卡（1天）", 1),
        ("week", "周卡（7天）", 7),
        ("month", "月卡（30天）", 30),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("套餐") {
                    Picker("类型", selection: $plan) {
                        ForEach(plans, id: \.id) { p in
                            Text(p.label).tag(p.id)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("数量") {
                    Stepper("\(count) 张", value: $count, in: 1...100)
                }

                Section("备注（可选）") {
                    TextField("例如：客户张三", text: $note)
                }

                Section {
                    Button {
                        Task { await generate() }
                    } label: {
                        HStack {
                            if isLoading { ProgressView().tint(.white) }
                            Text(isLoading ? "生成中..." : "生成卡密")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(isLoading)
                }

                if let result, result.ok {
                    Section("生成结果（\(result.count) 张）") {
                        ForEach(result.generated, id: \.self) { key in
                            HStack {
                                Text(key)
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                Spacer()
                                if copiedKey == key {
                                    Label("已复制", systemImage: "checkmark.circle.fill")
                                        .font(.caption).foregroundStyle(.green)
                                } else {
                                    Button {
                                        copyOne(key)
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .foregroundStyle(.blue)
                                    }
                                    .buttonStyle(.borderless)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { copyOne(key) }
                        }
                        Button {
                            UIPasteboard.general.string = result.generated.joined(separator: "\n")
                            copiedKey = "__ALL__"
                            resetCopiedLater()
                        } label: {
                            Label("全部复制", systemImage: "doc.on.doc.fill")
                        }
                    }
                }

                if !errorMsg.isEmpty {
                    Section { Text(errorMsg).foregroundStyle(.red) }
                }
            }
            .navigationTitle("生成卡密")
        }
    }

    private func generate() async {
        isLoading = true
        errorMsg = ""
        result = nil
        do {
            let r = try await api.generate(plan: plan, count: count, note: note)
            result = r
        } catch {
            errorMsg = error.localizedDescription
        }
        isLoading = false
    }

    private func copyOne(_ key: String) {
        UIPasteboard.general.string = key
        withAnimation { copiedKey = key }
        resetCopiedLater()
    }

    private func resetCopiedLater() {
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            withAnimation { copiedKey = "" }
        }
    }
}
