import SwiftUI
import MapKit
import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

/// Isi overlay peta yang dikirim model ke peta Apple Maps.
struct NavMapContent: Equatable {
    var selectedRoute: [LatLon] = []
    var alternateRoutes: [[LatLon]] = []
    var waypoints: [RouteWaypoint] = []
    var destination: LatLon?
    var droppedPin: LatLon?
    var userLocation: LatLon?
    var hasFix: Bool = false
    var headingDeg: Double = 0
    var rotationRadians: Double = 0
    var darkMode: Bool = true
    var northUp: Bool = false
    var trailMode: Bool = false
}

/// Jembatan imperatif agar model bisa mengatur kamera peta (center/fit/zoom).
final class MapBridge {
    weak var mapView: NavigationMapView?

    func center(on coord: LatLon, zoom: Double? = nil) {
        mapView?.setCenter(coord, zoom: zoom)
    }

    func fit(_ coords: [LatLon], padding: CGFloat = 56) {
        mapView?.fit(coords, padding: padding)
    }

    func zoom(by delta: Double) {
        mapView?.zoomBy(delta)
    }

    var centerCoordinate: LatLon? { mapView?.mapCenter }
    var currentZoom: Double? { mapView?.zoom }
}

// MARK: - Anotasi

/// Anotasi posisi pengguna (panah yang mengikuti arah hadap).
private final class UserAnnotation: NSObject, MKAnnotation {
    @objc dynamic var coordinate: CLLocationCoordinate2D

    init(coordinate: CLLocationCoordinate2D) {
        self.coordinate = coordinate
    }
}

/// Anotasi tempat: tujuan, titik singgah, atau pin hasil tekan-lama.
private final class PlaceAnnotation: NSObject, MKAnnotation {
    enum Kind {
        case destination
        case waypoint(Int)
        case droppedPin
    }

    let kind: Kind
    @objc dynamic var coordinate: CLLocationCoordinate2D
    var title: String?

    init(kind: Kind, coordinate: CLLocationCoordinate2D) {
        self.kind = kind
        self.coordinate = coordinate
    }
}

private struct RouteLineStyle {
    let color: UIColor
    let width: CGFloat
}

private final class UserMarkerView: MKAnnotationView {
    static let reuseID = "kmaps.user"

    private let halo = UIView()
    private let arrow = UIImageView()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 46, height: 46)
        backgroundColor = .clear
        canShowCallout = false
        collisionMode = .circle
        displayPriority = .required

        halo.frame = bounds
        halo.layer.cornerRadius = 23
        halo.backgroundColor = UIColor(hex: 0x22D3EE, alpha: 0.20)
        halo.layer.borderColor = UIColor.white.withAlphaComponent(0.9).cgColor
        halo.layer.borderWidth = 2
        halo.isUserInteractionEnabled = false
        addSubview(halo)

        let config = UIImage.SymbolConfiguration(pointSize: 19, weight: .heavy)
        arrow.image = UIImage(systemName: "location.north.fill", withConfiguration: config)?
            .withTintColor(UIColor(hex: 0x22D3EE), renderingMode: .alwaysOriginal)
        arrow.contentMode = .center
        arrow.frame = bounds
        arrow.isUserInteractionEnabled = false
        addSubview(arrow)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) belum diimplementasikan")
    }

    func setHeading(_ degrees: Double, animated: Bool) {
        let radians = CGFloat(degrees * .pi / 180.0)
        let transform = CGAffineTransform(rotationAngle: radians)
        if animated {
            UIView.animate(withDuration: 0.25, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
                self.arrow.transform = transform
            }
        } else {
            arrow.transform = transform
        }
    }
}

private final class PlaceMarkerView: MKMarkerAnnotationView {
    static let reuseID = "kmaps.place"

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        canShowCallout = false
        displayPriority = .required
        glyphTintColor = .white
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) belum diimplementasikan")
    }

    func configure(kind: PlaceAnnotation.Kind) {
        glyphImage = nil
        glyphText = nil
        switch kind {
        case .destination:
            markerTintColor = UIColor(hex: 0xFF4D6D)
            glyphImage = UIImage(systemName: "flag.fill")?
                .withTintColor(.white, renderingMode: .alwaysOriginal)
        case .waypoint(let index):
            markerTintColor = UIColor(hex: 0x10B981)
            glyphText = "\(index)"
        case .droppedPin:
            markerTintColor = UIColor(hex: 0x22D3EE)
            glyphImage = UIImage(systemName: "mappin")?
                .withTintColor(.white, renderingMode: .alwaysOriginal)
        }
    }
}

// MARK: - Peta Apple Maps (MapKit)

/// Pembungkus `MKMapView`: peta vektor Apple Maps yang gratis, akurat, dan mulus.
/// Mendukung geser, cubit (pinch), rotasi mengikuti arah hadap, rute, waypoint,
/// penanda pengguna, pin tujuan, serta tekan-lama untuk memilih titik.
final class NavigationMapView: MKMapView, MKMapViewDelegate {

    var content = NavMapContent() {
        didSet {
            guard oldValue != content else { return }
            applyContent(from: oldValue)
        }
    }

    private(set) var mapCenter: LatLon = .defaultLocation
    private(set) var zoom: Double = 16.0

    var onLongPress: ((LatLon) -> Void)?

    private var selectedLine: MKPolyline?
    private var casingLine: MKPolyline?
    private var alternateLines: [MKPolyline] = []
    private var lineStyles: [ObjectIdentifier: RouteLineStyle] = [:]

    private var waypointAnnotations: [PlaceAnnotation] = []
    private var destinationAnnotation: PlaceAnnotation?
    private var pinAnnotation: PlaceAnnotation?
    private var userAnnotation: UserAnnotation?

    private var pendingFit: (coords: [LatLon], padding: CGFloat)?
    private var hasAppliedViewport = false
    private var isApplyingViewport = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureMap()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) belum diimplementasikan")
    }

    private func configureMap() {
        delegate = self
        preferredConfiguration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        overrideUserInterfaceStyle = .dark
        isPitchEnabled = false
        isRotateEnabled = false
        isZoomEnabled = true
        isScrollEnabled = true
        showsCompass = false
        showsScale = false
        showsUserLocation = false
        pointOfInterestFilter = .includingAll

        register(PlaceMarkerView.self, forAnnotationViewWithReuseIdentifier: PlaceMarkerView.reuseID)
        register(UserMarkerView.self, forAnnotationViewWithReuseIdentifier: UserMarkerView.reuseID)

        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        longPress.minimumPressDuration = 0.45
        longPress.allowableMovement = 12
        addGestureRecognizer(longPress)
    }

    // MARK: Kamera

    private func clampCenter(_ coord: LatLon) -> LatLon {
        var lon = coord.lon.truncatingRemainder(dividingBy: 360)
        if lon > 180 { lon -= 360 }
        if lon < -180 { lon += 360 }
        return LatLon(lat: coord.lat.clamped(to: -85.0...85.0), lon: lon)
    }

    private func targetHeading() -> CGFloat {
        let degrees = (-content.rotationRadians) * 180.0 / .pi
        return CGFloat(degrees)
    }

    /// Region yang mewakili level zoom ubin (256 px) pada ukuran peta saat ini.
    private func coordinateRegion(center: LatLon, zoom z: Double) -> MKCoordinateRegion {
        let lat = center.lat.clamped(to: -85.0...85.0)
        let metersPerPixel = 156543.03392 * cos(lat * .pi / 180.0) / pow(2.0, z)
        let width = max(1.0, Double(bounds.width))
        let height = max(1.0, Double(bounds.height))
        return MKCoordinateRegion(
            center: center.coordinate,
            latitudinalMeters: metersPerPixel * height * 1.15,
            longitudinalMeters: metersPerPixel * width * 1.15
        )
    }

    private func zoomLevel(for region: MKCoordinateRegion) -> Double {
        let width = max(1.0, Double(bounds.width))
        let span = region.span.longitudeDelta
        guard span > 0 else { return zoom }
        let z = log2(360.0 * width / (256.0 * span))
        return z.clamped(to: 2.0...19.0)
    }

    private func applyViewport(animated: Bool = false) {
        guard bounds.width > 10, bounds.height > 10 else { return }
        isApplyingViewport = true
        setRegion(coordinateRegion(center: mapCenter, zoom: zoom), animated: animated)
        applyHeading()
        isApplyingViewport = false
        hasAppliedViewport = true
    }

    private func applyHeading() {
        guard bounds.width > 10, bounds.height > 10 else { return }
        let heading = targetHeading()
        guard abs(camera.heading - heading) > 0.05 else { return }
        let cam = camera
        cam.heading = heading
        setCamera(cam, animated: false)
    }

    func setCenter(_ coord: LatLon, zoom newZoom: Double? = nil) {
        mapCenter = clampCenter(coord)
        if let newZoom { zoom = newZoom.clamped(to: 2.0...19.0) }
        applyViewport()
    }

    func zoomBy(_ delta: Double) {
        zoom = (zoom + delta).clamped(to: 2.0...19.0)
        applyViewport()
    }

    func fit(_ coords: [LatLon], padding: CGFloat = 56) {
        guard let first = coords.first else { return }
        guard bounds.width > 10, bounds.height > 10 else {
            pendingFit = (coords, padding)
            return
        }
        if coords.count == 1 {
            setCenter(first, zoom: 16.5)
            return
        }
        var rect = MKMapRect.null
        for c in coords {
            let p = MKMapPoint(c.coordinate)
            rect = rect.union(MKMapRect(x: p.x, y: p.y, width: 1, height: 1))
        }
        guard !rect.isNull, rect.size.width.isFinite, rect.size.height.isFinite else { return }
        let marginX = max(rect.size.width * 0.10, 350)
        let marginY = max(rect.size.height * 0.10, 350)
        rect = rect.insetBy(dx: -marginX, dy: -marginY)

        isApplyingViewport = true
        setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: padding, left: padding, bottom: padding, right: padding), animated: false)
        if abs(camera.heading) > 0.05 {
            let cam = camera
            cam.heading = 0
            setCamera(cam, animated: false)
        }
        isApplyingViewport = false
        hasAppliedViewport = true
        pendingFit = nil
        mapCenter = clampCenter(LatLon(centerCoordinate))
        self.zoom = zoomLevel(for: region)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let pending = pendingFit, bounds.width > 10, bounds.height > 10 {
            fit(pending.coords, padding: pending.padding)
        } else if !hasAppliedViewport, bounds.width > 10, bounds.height > 10 {
            applyViewport()
        }
    }

    func coordinate(at point: CGPoint) -> LatLon {
        clampCenter(LatLon(convert(point, toCoordinateFrom: self)))
    }

    // MARK: Gestur

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let point = gesture.location(in: self)
        let coord = coordinate(at: point)
        guard coord.isValid else { return }
        onLongPress?(coord)
    }

    // MARK: Konten

    private func applyContent(from old: NavMapContent) {
        if old.darkMode != content.darkMode {
            overrideUserInterfaceStyle = content.darkMode ? .dark : .light
        }

        let routesChanged = old.selectedRoute != content.selectedRoute
            || old.alternateRoutes != content.alternateRoutes
            || old.trailMode != content.trailMode
            || old.darkMode != content.darkMode
        if routesChanged { rebuildRoutes() }

        let placesChanged = old.waypoints != content.waypoints
            || old.destination != content.destination
            || old.droppedPin != content.droppedPin
        if placesChanged { rebuildPlaceAnnotations() }

        updateUserMarker(animated: old.hasFix && content.hasFix)

        if abs(old.rotationRadians - content.rotationRadians) > 0.004 {
            applyHeading()
        }
        if old.headingDeg != content.headingDeg || old.rotationRadians != content.rotationRadians {
            updateUserHeading(animated: true)
        }
    }

    private func rebuildRoutes() {
        var stale: [MKPolyline] = alternateLines
        if let selectedLine { stale.append(selectedLine) }
        if let casingLine { stale.append(casingLine) }
        if !stale.isEmpty { removeOverlays(stale) }
        lineStyles.removeAll()
        alternateLines = []
        selectedLine = nil
        casingLine = nil

        for alt in content.alternateRoutes where alt.count >= 2 {
            guard let line = makePolyline(alt) else { continue }
            lineStyles[ObjectIdentifier(line)] = RouteLineStyle(
                color: UIColor(hex: 0x64748B, alpha: 0.72),
                width: 5.5
            )
            alternateLines.append(line)
            addOverlay(line, level: .aboveRoads)
        }

        if content.selectedRoute.count >= 2, let main = makePolyline(content.selectedRoute) {
            let casingColor = content.darkMode ? UIColor(hex: 0x0B2545) : UIColor(hex: 0xFFFFFF, alpha: 0.92)
            if let casing = makePolyline(content.selectedRoute) {
                lineStyles[ObjectIdentifier(casing)] = RouteLineStyle(color: casingColor, width: 11.5)
                casingLine = casing
                addOverlay(casing, level: .aboveRoads)
            }
            let routeColor: UIColor
            if content.trailMode {
                routeColor = content.darkMode ? UIColor(hex: 0x38BDF8) : UIColor(hex: 0x0EA5E9)
            } else {
                routeColor = content.darkMode ? UIColor(hex: 0x22E3E3) : UIColor(hex: 0x0A84FF)
            }
            lineStyles[ObjectIdentifier(main)] = RouteLineStyle(color: routeColor, width: 7)
            selectedLine = main
            addOverlay(main, level: .aboveRoads)
        }
    }

    private func makePolyline(_ coords: [LatLon]) -> MKPolyline? {
        guard coords.count >= 2 else { return nil }
        var points = coords.map { $0.coordinate }
        return MKPolyline(coordinates: &points, count: points.count)
    }

    private func rebuildPlaceAnnotations() {
        var stale: [MKAnnotation] = waypointAnnotations
        if let destinationAnnotation { stale.append(destinationAnnotation) }
        if let pinAnnotation { stale.append(pinAnnotation) }
        if !stale.isEmpty { removeAnnotations(stale) }
        waypointAnnotations = []
        destinationAnnotation = nil
        pinAnnotation = nil

        for (index, waypoint) in content.waypoints.enumerated() {
            let annotation = PlaceAnnotation(kind: .waypoint(index + 1), coordinate: waypoint.location.coordinate)
            annotation.title = waypoint.name
            waypointAnnotations.append(annotation)
            addAnnotation(annotation)
        }
        if let destination = content.destination {
            let annotation = PlaceAnnotation(kind: .destination, coordinate: destination.coordinate)
            annotation.title = "Tujuan"
            destinationAnnotation = annotation
            addAnnotation(annotation)
        }
        if let pin = content.droppedPin {
            let annotation = PlaceAnnotation(kind: .droppedPin, coordinate: pin.coordinate)
            annotation.title = "Titik Peta"
            pinAnnotation = annotation
            addAnnotation(annotation)
        }
    }

    private func updateUserMarker(animated: Bool) {
        guard content.hasFix, let location = content.userLocation else {
            if let userAnnotation {
                removeAnnotation(userAnnotation)
                self.userAnnotation = nil
            }
            return
        }
        if let annotation = userAnnotation {
            let current = LatLon(annotation.coordinate)
            if current.distance(to: location) > 0.35 {
                annotation.coordinate = location.coordinate
            }
        } else {
            let annotation = UserAnnotation(coordinate: location.coordinate)
            userAnnotation = annotation
            addAnnotation(annotation)
        }
        updateUserHeading(animated: animated)
    }

    private func updateUserHeading(animated: Bool) {
        guard let annotation = userAnnotation,
              let marker = view(for: annotation) as? UserMarkerView else { return }
        let screenHeading = content.headingDeg + content.rotationRadians * 180.0 / .pi
        marker.setHeading(screenHeading, animated: animated)
    }

    // MARK: MKMapViewDelegate

    func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) {
        guard !isApplyingViewport, bounds.width > 10 else { return }
        mapCenter = clampCenter(LatLon(mapView.centerCoordinate))
        let computed = zoomLevel(for: mapView.region)
        if abs(computed - zoom) > 0.01 { zoom = computed }
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        guard let line = overlay as? MKPolyline, let style = lineStyles[ObjectIdentifier(line)] else {
            return MKOverlayRenderer(overlay: overlay)
        }
        let renderer = MKPolylineRenderer(polyline: line)
        renderer.strokeColor = style.color
        renderer.lineWidth = style.width
        renderer.lineCap = .round
        renderer.lineJoin = .round
        return renderer
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        if annotation is MKUserLocation { return nil }

        if let user = annotation as? UserAnnotation {
            let marker = (mapView.dequeueReusableAnnotationView(withIdentifier: UserMarkerView.reuseID, for: user) as? UserMarkerView)
                ?? UserMarkerView(annotation: user, reuseIdentifier: UserMarkerView.reuseID)
            marker.annotation = user
            marker.setHeading(content.headingDeg + content.rotationRadians * 180.0 / .pi, animated: false)
            return marker
        }

        guard let place = annotation as? PlaceAnnotation else { return nil }
        let marker = (mapView.dequeueReusableAnnotationView(withIdentifier: PlaceMarkerView.reuseID, for: place) as? PlaceMarkerView)
            ?? PlaceMarkerView(annotation: place, reuseIdentifier: PlaceMarkerView.reuseID)
        marker.annotation = place
        marker.configure(kind: place.kind)
        return marker
    }
}

// MARK: - SwiftUI wrapper

struct MapRepresentable: UIViewRepresentable {
    @ObservedObject var model: AppModel

    func makeUIView(context: Context) -> NavigationMapView {
        let view = NavigationMapView()
        view.onLongPress = { [weak model] coord in
            Task { @MainActor in
                model?.handleMapLongPress(coord)
            }
        }
        model.bridge.mapView = view
        view.setCenter(model.currentLocation, zoom: 16.0)
        view.content = model.mapContent
        return view
    }

    func updateUIView(_ view: NavigationMapView, context: Context) {
        if model.isNavigating {
            view.setCenter(model.currentLocation, zoom: nil)
        }
        view.content = model.mapContent
    }
}
