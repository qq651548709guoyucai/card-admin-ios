import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var api: AdminAPI
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem { Label("概览", systemImage: "chart.pie.fill") }
                .tag(0)

            GenerateView()
                .tabItem { Label("生成", systemImage: "plus.circle.fill") }
                .tag(1)

            CardListView()
                .tabItem { Label("卡密列表", systemImage: "list.bullet.rectangle.portrait") }
                .tag(2)

            ConfigView()
                .tabItem { Label("配置", systemImage: "text.badge.gi") }
                .tag(3)

            VersionView()
                .tabItem { Label("版本", systemImage: "tag.fill") }
                .tag(4)

            SettingsTabView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
                .tag(5)
        }
    }
}
