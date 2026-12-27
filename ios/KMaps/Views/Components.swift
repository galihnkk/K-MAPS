import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Bagikan berkas (GPX)

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Tombol bulat di peta

struct MapCircleButton: View {
    let systemName: String
    var label: String = ""
    var highlighted: Bool = false
    var foreground: Color? = nil
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .bold))
                .frame(width: 42, height: 42)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(
                    Circle().stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.45), Color.white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                )
                .shadow(color: Color.black.opacity(0.22), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableStyle())
        .foregroundStyle(foreground ?? (highlighted ? KMapsTheme.accent : Color.primary))
        .accessibilityLabel(Text(label.isEmpty ? systemName : label))
    }
}

// MARK: - Bilah pencarian

struct SearchBarView: View {
    @EnvironmentObject var model: AppModel
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(KMapsTheme.accentGradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: KMapsTheme.accentBlue.opacity(0.35), radius: 6, x: 0, y: 3)

            TextField("Cari tempat atau alamat", text: Binding(
                get: { model.query },
                set: { model.searchTextChanged($0) }
            ))
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .focused($focused)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .onSubmit {
                if let first = model.suggestions.first {
                    model.selectSuggestion(first)
                }
            }

            if model.isSearching {
                ProgressView().controlSize(.small)
            }
            if !model.query.isEmpty {
                Button {
                    Haptics.tap()
                    model.clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Hapus pencarian")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .glassSurface(cornerRadius: 22)
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [KMapsTheme.accentBright, KMapsTheme.accentBlue],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: focused ? 1.6 : 0
                )
                .opacity(focused ? 1 : 0)
        )
        .animation(.easeInOut(duration: 0.22), value: focused)
        .onChange(of: focused) { _, isFocused in
            if isFocused {
                model.showRecents()
            } else {
                model.hideSuggestions()
            }
        }
    }
}

struct SuggestionsCard: View {
    @EnvironmentObject var model: AppModel

    private var showingRecents: Bool {
        model.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(model.suggestions) { s in
                    Button {
                        Haptics.select()
                        model.selectSuggestion(s)
                    } label: {
                        HStack(alignment: .center, spacing: 11) {
                            Image(systemName: showingRecents ? "clock.arrow.circlepath" : "mappin.and.ellipse")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(showingRecents ? Color.secondary : KMapsTheme.accent)
                                .frame(width: 32, height: 32)
                                .background(
                                    (showingRecents ? Color.primary.opacity(0.06) : KMapsTheme.accent.opacity(0.14)),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.name)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                if !s.subtitle.isEmpty {
                                    Text(s.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            Spacer(minLength: 4)
                            if let d = s.distanceMeters {
                                Text(NavFormat.distance(d))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(KMapsTheme.accent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(KMapsTheme.accent.opacity(0.12), in: Capsule())
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(scale: 0.98))

                    if s.id != model.suggestions.last?.id {
                        Divider().padding(.leading, 55).opacity(0.5)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .frame(maxHeight: 320)
        .glassSurface(cornerRadius: 22)
    }
}

// MARK: - Badge batas kecepatan

struct SpeedLimitBadge: View {
    let limit: Int
    let current: Int
    let overspeed: Bool

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(overspeed ? Color.red : Color.white)
                    .frame(width: 48, height: 48)
                    .shadow(color: Color.black.opacity(0.20), radius: 5, x: 0, y: 2)
                Circle()
                    .stroke(overspeed ? Color.white : Color.red, lineWidth: 4)
                    .frame(width: 48, height: 48)
                Text("\(limit)")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(overspeed ? Color.white : Color.black)
                    .minimumScaleFactor(0.6)
            }
            Text(overspeed ? "TERLALU CEPAT" : "km/j")
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .foregroundStyle(overspeed ? Color.red : Color.secondary)
                .lineLimit(1)
                .fixedSize()
        }
        .scaleEffect(overspeed ? 1.04 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: overspeed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Batas kecepatan \(limit) kilometer per jam, kecepatan saat ini \(current)")
    }
}

// MARK: - Banner navigasi atas

struct NavTopBanner: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let hud = model.hud
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(hud.offRoute ? AnyShapeStyle(KMapsTheme.amberGradient) : AnyShapeStyle(KMapsTheme.accentGradient))
                        .frame(width: 62, height: 62)
                        .shadow(
                            color: (hud.offRoute ? KMapsTheme.amber : KMapsTheme.accentBlue).opacity(0.40),
                            radius: 10,
                            x: 0,
                            y: 5
                        )
                    Image(systemName: ManeuverStyle.symbol(for: hud.maneuver))
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                        .contentTransition(.symbolEffect(.replace))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(hud.offRoute ? "Keluar Jalur • \(hud.offRouteDist) m" : hud.distanceText)
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(hud.offRoute ? KMapsTheme.amber : Color.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                    Text(hud.instruction.isEmpty ? "Ikuti rute" : hud.instruction)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    if !streetLine(hud).isEmpty {
                        Text(streetLine(hud))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                if hud.speedLimit > 0 {
                    SpeedLimitBadge(limit: hud.speedLimit, current: hud.speedKmh, overspeed: hud.overspeed)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.10))
                    Capsule()
                        .fill(hud.offRoute ? AnyShapeStyle(KMapsTheme.amberGradient) : AnyShapeStyle(KMapsTheme.accentGradient))
                        .frame(width: max(10, geo.size.width * CGFloat(hud.turnProgress.clamped(to: 0...100)) / 100.0))
                        .animation(.spring(response: 0.55, dampingFraction: 0.85), value: hud.turnProgress)
                }
            }
            .frame(height: 7)

            if hud.headingBack {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.uturn.backward.circle.fill")
                    Text("Heading Back menuju titik awal")
                    Spacer(minLength: 0)
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(.orange)
            }

            if hud.hasElevation {
                HStack(spacing: 6) {
                    elevationChip(icon: "mountain.2.fill", text: "\(hud.currentEle) m")
                    elevationChip(icon: "arrow.up.right", text: "+\(hud.climbAhead) m")
                    elevationChip(icon: "arrow.down.right", text: "−\(hud.descentAhead) m")
                    Spacer(minLength: 0)
                }
                if !hud.nextWpName.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "flag.fill").foregroundStyle(KMapsTheme.accent)
                        Text("\(hud.nextWpName) • \(NavFormat.distance(Double(hud.nextWpDist)))")
                        if hud.nextWpClimb > 0 {
                            Text("• naik \(hud.nextWpClimb) m")
                        }
                        Spacer(minLength: 0)
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
            }
        }
        .padding(13)
        .glassSurface(cornerRadius: 24)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: hud.maneuver)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: hud.offRoute)
    }

    private func elevationChip(icon: String, text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold))
            Text(text)
        }
        .font(.caption2.weight(.bold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.06), in: Capsule())
        .lineLimit(1)
    }

    private func streetLine(_ hud: NavHUD) -> String {
        if !hud.nextStreet.isEmpty {
            return "Lalu ke \(hud.nextStreet)"
        }
        return hud.streetName
    }
}

// MARK: - Bilah navigasi bawah

struct NavBottomBar: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let hud = model.hud
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hud.etaText)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
                Text("Tiba \(hud.arrivalTime) • \(hud.remainingText)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 4) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(KMapsTheme.coral)
                    Text(hud.headingBack ? "Tujuan: Titik Awal" : hud.destinationLabel)
                        .lineLimit(1)
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 2)

            VStack(spacing: 1) {
                if hud.vehicleMode == .walk || hud.vehicleMode == .hike || hud.vehicleMode == .bike {
                    Text(hud.paceText)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                    Text("mnt/km")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(hud.speedKmh)")
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("km/j")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(minWidth: 52)
            .padding(.vertical, 7)
            .padding(.horizontal, 8)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            HStack(spacing: 6) {
                NavBarButton(
                    systemName: model.northUpLocked ? "north.circle.fill" : "north.circle",
                    caption: "Utara",
                    tint: model.northUpLocked ? KMapsTheme.accent : Color.primary,
                    label: "Kunci utara ke atas"
                ) {
                    model.setNorthUpLocked(!model.northUpLocked)
                }

                if hud.trailMode {
                    NavBarButton(
                        systemName: "arrow.uturn.backward.circle.fill",
                        caption: "Kembali",
                        tint: KMapsTheme.amber,
                        label: "Heading Back"
                    ) {
                        model.requestHeadingBack()
                    }
                }

                Button {
                    Haptics.tap()
                    model.stopNavigation()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(KMapsTheme.dangerGradient, in: Circle())
                            .shadow(color: KMapsTheme.coral.opacity(0.40), radius: 6, x: 0, y: 3)
                        Text("Stop")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(KMapsTheme.coral)
                    }
                    .frame(minWidth: 42)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Hentikan navigasi")
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .glassSurface(cornerRadius: 24)
    }
}

private struct NavBarButton: View {
    let systemName: String
    let caption: String
    let tint: Color
    let label: String
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            VStack(spacing: 3) {
                Image(systemName: systemName)
                    .font(.system(size: 21, weight: .semibold))
                Text(caption)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
            }
            .frame(minWidth: 42)
        }
        .buttonStyle(PressableStyle())
        .foregroundStyle(tint)
        .accessibilityLabel(label)
    }
}

// MARK: - Bilah tujuan (rute sudah direncanakan, pratinjau ditutup)

struct DestinationBar: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            GradientIconTile(systemName: "mappin.and.ellipse", size: 38, gradient: KMapsTheme.dangerGradient)
            VStack(alignment: .leading, spacing: 1) {
                Text(model.destinationName)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
                if let r = model.selectedRoute {
                    Text("\(model.routes.count) rute • \(NavFormat.distance(r.totalDistanceMeters)) • \(NavFormat.duration(r.totalDurationSeconds))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Menghitung rute…")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Button {
                Haptics.tap()
                model.openRoutePreview()
            } label: {
                Text("Lihat Rute")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(KMapsTheme.accentGradient, in: Capsule())
                    .shadow(color: KMapsTheme.accentBlue.opacity(0.35), radius: 6, x: 0, y: 3)
            }
            .buttonStyle(PressableStyle())
            Button {
                Haptics.tap()
                model.clearRoute()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Hapus rute")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .glassSurface(cornerRadius: 20)
    }
}

// MARK: - Chip aksi cepat

struct ActionChip: View {
    let title: String
    let systemName: String
    var tint: Color = .primary
    var filled: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: systemName).font(.system(size: 12, weight: .bold))
                Text(title).font(.system(size: 13, weight: .bold, design: .rounded)).lineLimit(1)
            }
            .foregroundStyle(filled ? Color.white : tint)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background {
                if filled {
                    Capsule().fill(tint == .red ? AnyShapeStyle(KMapsTheme.dangerGradient) : AnyShapeStyle(KMapsTheme.accentGradient))
                } else {
                    Capsule().fill(.ultraThinMaterial)
                }
            }
            .overlay(Capsule().stroke(Color.white.opacity(filled ? 0.30 : 0.22), lineWidth: 0.7))
            .shadow(color: Color.black.opacity(0.16), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Baris chip kendaraan (dipakai di layar utama & pratinjau rute)

struct VehicleChipsScroll: View {
    @EnvironmentObject var model: AppModel
    var showAvoidTolls: Bool = true

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(VehicleMode.allCases) { mode in
                    let selected = model.vehicle == mode
                    Button {
                        Haptics.select()
                        model.setVehicle(mode)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: mode.sfSymbol).font(.system(size: 12, weight: .bold))
                            Text(mode.shortLabel).font(.system(size: 13, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(selected ? Color.white : Color.primary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background {
                            if selected {
                                Capsule().fill(KMapsTheme.accentGradient)
                            } else {
                                Capsule().fill(.ultraThinMaterial)
                            }
                        }
                        .overlay(Capsule().stroke(Color.white.opacity(selected ? 0.35 : 0.22), lineWidth: 0.7))
                        .shadow(
                            color: selected ? KMapsTheme.accentBlue.opacity(0.38) : Color.black.opacity(0.16),
                            radius: selected ? 8 : 6,
                            x: 0,
                            y: 3
                        )
                        .scaleEffect(selected ? 1.03 : 1.0)
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(model.isGpxRoute || model.isNavigating)
                    .opacity(model.isGpxRoute ? 0.6 : 1.0)
                }
                if showAvoidTolls && !model.isGpxRoute && (model.vehicle == .car || model.vehicle == .bus) {
                    ActionChip(
                        title: "Hindari Tol",
                        systemName: model.avoidTolls ? "checkmark.circle.fill" : "circle",
                        tint: model.avoidTolls ? KMapsTheme.accent : .primary
                    ) {
                        model.setAvoidTolls(!model.avoidTolls)
                    }
                }
            }
            .padding(.vertical, 3)
            .padding(.horizontal, 2)
            .animation(.spring(response: 0.35, dampingFraction: 0.78), value: model.vehicle)
        }
    }
}

// MARK: - Tombol utama lebar

struct PrimaryActionButton: View {
    let title: String
    let systemName: String
    var tint: Color = KMapsTheme.accent
    var disabled: Bool = false
    let action: () -> Void

    private var backgroundStyle: AnyShapeStyle {
        if disabled {
            return AnyShapeStyle(Color.gray.opacity(0.45))
        } else if tint == .red {
            return AnyShapeStyle(KMapsTheme.dangerGradient)
        } else if tint == KMapsTheme.accent {
            return AnyShapeStyle(KMapsTheme.accentGradient)
        } else {
            return AnyShapeStyle(tint)
        }
    }

    var body: some View {
        Button {
            guard !disabled else { return }
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: systemName).font(.system(size: 15, weight: .bold))
                Text(title).font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(backgroundStyle)
            .foregroundStyle(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(
                color: disabled ? Color.clear : KMapsTheme.accentBlue.opacity(0.32),
                radius: 10,
                x: 0,
                y: 5
            )
        }
        .buttonStyle(PressableStyle())
        .disabled(disabled)
    }
}

// MARK: - Ikon manuver teks (glyph Android)

struct ManeuverGlyph: View {
    let maneuver: String

    var body: some View {
        Text(ManeuverStyle.glyph(for: maneuver))
            .font(.system(size: 18, weight: .bold, design: .rounded))
            .frame(width: 34, height: 34)
            .background(KMapsTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .foregroundStyle(KMapsTheme.accent)
    }
}
