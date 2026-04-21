import SwiftUI

struct DevicesScreen: View {
    @Bindable var vm: CoachViewModel

    var body: some View {
        let online = vm.ui.sensors.filter { $0.isConnected }.count
        let selected = vm.ui.sensors.filter { $0.selected }.count

        ScrollView {
            VStack(spacing: 12) {
                Spacer().frame(height: 8)

                HStack(spacing: 10) {
                    KpiCard(value: "\(vm.ui.sensors.count)",
                            label: "Total", accent: Palette.blue)
                    KpiCard(value: "\(online)", label: "Online",
                            accent: Palette.teal)
                    KpiCard(value: "\(selected)", label: "Selected",
                            accent: Palette.gold)
                }

                SectionHeader(title: "Discovery")
                discoveryCard

                SectionHeader(title: "Connected Sensors")
                if vm.ui.sensors.isEmpty {
                    EmptyState(title: "No sensors found",
                               subtitle: "Tap Scan Network to discover IMU sensors on your local Wi-Fi.")
                }
                ForEach(vm.ui.sensors) { sensor in
                    SensorCard(sensor: sensor, vm: vm)
                }

                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 16)
        }
        .background(Palette.navy.ignoresSafeArea())
    }

    private var discoveryCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: vm.ui.isHotspot
                          ? "personalhotspot" : "wifi")
                        .foregroundStyle(Palette.teal)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(vm.ui.networkSsid)
                            .font(AppFont.bodyStrong)
                            .foregroundStyle(Palette.textPrimary)
                        Text(vm.ui.networkPrefixes.map { "\($0).*" }
                            .joined(separator: ", "))
                            .font(.system(size: 12, weight: .regular,
                                          design: .rounded))
                            .foregroundStyle(Palette.textMuted)
                    }
                    Spacer()
                    GlowDot(color: Palette.teal,
                            glowColor: Palette.teal.opacity(0.5), size: 8)
                }

                TealButton(title: vm.ui.isScanning ? "Scanning…" : "Scan Network",
                           systemImage: vm.ui.isScanning ? "hourglass" : "magnifyingglass",
                           enabled: !vm.ui.isScanning) {
                    vm.scanSensors()
                }

                HStack(alignment: .bottom, spacing: 8) {
                    GlassTextField(title: "Manual IP",
                                   text: Binding(
                                    get: { vm.ui.manualSensorIp },
                                    set: { vm.updateManualSensorIp($0) }),
                                   keyboard: .decimalPad)
                    GhostButton(title: "Add", systemImage: "plus") {
                        vm.addOrRefreshManualSensor()
                    }
                }
            }
        }
    }
}
