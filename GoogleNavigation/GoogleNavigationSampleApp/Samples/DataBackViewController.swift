/// Copyright 2022 Google LLC. All rights reserved.
///
///
/// Licensed under the Apache License, Version 2.0 (the "License"); you may not use this
/// file except in compliance with the License. You may obtain a copy of the License at
///
///     http://www.apache.org/licenses/LICENSE-2.0
///
/// Unless required by applicable law or agreed to in writing, software distributed under
/// the License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF
/// ANY KIND, either express or implied. See the License for the specific language governing
/// permissions and limitations under the License.

import Combine
import CoreLocation
import GoogleNavigation
import UIKit

/// Demonstrates data and events that can be returned via various callback mechanisms.
///
/// - Note: A real app may not use all the callback mechanisms. Several mechanisms are shown here
///   just to demonstrate.
class DataBackViewController: BaseSampleViewController {
  /// The main map view.
  private lazy var mapView: GMSMapView = {
    let mapView = GMSMapView()
    mapView.isNavigationEnabled = true
    mapView.settings.compassButton = true
    mapView.delegate = self
    return mapView
  }()

  private lazy var instructionLabel: UILabel = {
    let label = MenuUIHelpers.makeLabel(text: "Tap map to add waypoint.")
    label.textAlignment = .center
    label.textColor = .systemRed
    return label
  }()

  /// Used to store custom waypoints set by the user.
  private var waypoints = [GMSNavigationWaypoint]()

  private var previousNavState: GMSNavigationNavState?

  // MARK: - Use Combine to update the remaining time and distance label.

  @Published private var remainingTime: TimeInterval = 0
  @Published private var remainingDistance: CLLocationDistance = 0

  private lazy var timeAndDistanceLabel: UILabel = {
    let label = MenuUIHelpers.makeLabel(
      text: "Remaining Time: 0.0\nRemaining Distance: 0.0 meters",
      numberOfLines: 0)
    timeAndDistanceSubscriber = updatedTimeAndDistance.assign(to: \.text, on: label)
    return label
  }()

  private var updatedTimeAndDistance: AnyPublisher<String?, Never> {
    return Publishers.CombineLatest($remainingTime, $remainingDistance)
      .map { remainingTime, remainingDistance in
        guard remainingTime != CLTimeIntervalMax && remainingDistance != CLLocationDistanceMax
        else { return nil }
        return String(
          format: "Remaining Time: %.1f\nRemaining Distance: %.1f meters", remainingTime,
          remainingDistance)
      }
      .eraseToAnyPublisher()
  }

  // Hold a reference to the subscriber so it doesn't dealloc.
  private var timeAndDistanceSubscriber: AnyCancellable?

  // MARK: - Use AsyncStream to update the current road snapped location label.

  private var roadSnappedLocationUpdateContinuation: AsyncStream<CLLocation>.Continuation?
  private var roadSnappedLocationTask: Task<Void, Never>?
  private var isObservingNavigation = false

  private lazy var roadSnappedLocationLabel: UILabel = {
    MenuUIHelpers.makeLabel(text: "Road snapped location: (0, 0)", numberOfLines: 0)
  }()

  // MARK: - UIViewController methods.

  override func viewDidLoad() {
    super.viewDidLoad()

    if mapView.navigator == nil || mapView.roadSnappedLocationProvider == nil {
      // Normally there would be some fallback mechanism in case the SDK fails to load.
      showErrorMessage(title: "SDK failure", message: "Google Navigation failed to load.")
    }

    // Add a map.
    primaryStackView.insertArrangedSubview(mapView, at: 0)

    // Add a label with instructions for adding waypoints.
    addMenuSubview(instructionLabel)

    // Add buttons to request/clear the route.
    addMenuSubview(
      MenuUIHelpers.makeStackView(arrangedSubviews: [
        MenuUIHelpers.makeMenuButton(
          title: "Request route",
          onTouchUpInside: (target: self, action: #selector(requestRoute))),
        MenuUIHelpers.makeMenuButton(
          title: "Clear route",
          onTouchUpInside: (target: self, action: #selector(clearRoute))),
      ]))

    // Add buttons to start/stop guidance.
    addMenuSubview(
      MenuUIHelpers.makeStackView(arrangedSubviews: [
        MenuUIHelpers.makeMenuButton(
          title: "Start guidance",
          onTouchUpInside: (target: self, action: #selector(startGuidance))),
        MenuUIHelpers.makeMenuButton(
          title: "Stop guidance",
          onTouchUpInside: (target: self, action: #selector(stopGuidance))),
      ]))

    // Add button to continue to the next waypoint.
    addMenuSubview(
      MenuUIHelpers.makeMenuButton(
        title: "Continue to next waypoint",
        onTouchUpInside: (target: self, action: #selector(continueToNextWaypoint))))

    // Add buttons to start/stop simulation.
    addMenuSubview(
      MenuUIHelpers.makeStackView(arrangedSubviews: [
        MenuUIHelpers.makeMenuButton(
          title: "Start simulation",
          onTouchUpInside: (target: self, action: #selector(startSimulation))),
        MenuUIHelpers.makeMenuButton(
          title: "Stop simulation",
          onTouchUpInside: (target: self, action: #selector(stopSimulation))),
      ]))

    // Add a label to display the remaining time and distance.
    addMenuSubview(timeAndDistanceLabel)

    // Add a label to display the current road snapped location.
    addMenuSubview(roadSnappedLocationLabel)
  }

  override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated)
    startObservingNavigation()
  }

  override func viewWillDisappear(_ animated: Bool) {
    super.viewWillDisappear(animated)
    stopObservingNavigation()
  }

  deinit {
    // Finish the stream and cancel the task so no suspended Task can outlive this controller.
    roadSnappedLocationUpdateContinuation?.finish()
    roadSnappedLocationTask?.cancel()
    timeAndDistanceSubscriber?.cancel()
  }

  private func startObservingNavigation() {
    guard !isObservingNavigation else { return }
    isObservingNavigation = true

    if let navigator = mapView.navigator,
      let roadSnappedLocationProvider = mapView.roadSnappedLocationProvider
    {
      navigator.add(self)
      roadSnappedLocationProvider.add(self)
      roadSnappedLocationProvider.startUpdatingLocation()
    }

    // Use weak self so the AsyncStream loop does not form a retain cycle with the view controller.
    let locations = AsyncStream(CLLocation.self) { [weak self] continuation in
      self?.roadSnappedLocationUpdateContinuation = continuation
    }
    roadSnappedLocationTask = Task { @MainActor [weak self] in
      for await location in locations {
        guard let self else { break }
        self.roadSnappedLocationLabel.text = String(
          format: "Road snapped location: (%.8f, %.8f)",
          location.coordinate.latitude,
          location.coordinate.longitude)
      }
    }
  }

  private func stopObservingNavigation() {
    guard isObservingNavigation else { return }
    isObservingNavigation = false

    // Detach SDK listeners and stop location updates so the controller can deallocate cleanly.
    mapView.navigator?.remove(self)
    mapView.roadSnappedLocationProvider?.remove(self)
    mapView.roadSnappedLocationProvider?.stopUpdatingLocation()

    roadSnappedLocationUpdateContinuation?.finish()
    roadSnappedLocationUpdateContinuation = nil
    roadSnappedLocationTask?.cancel()
    roadSnappedLocationTask = nil
  }

  // MARK: - Menu handlers

  /// Requests a route with the selected destination type, travel mode and options.
  @objc private func requestRoute() {
    // Clear any custom markers first to reduce clutter on the map.
    mapView.clear()

    // Clear previous destinations and set the new destinations.
    let navigator = mapView.navigator
    navigator?.clearDestinations()
    navigator?.setDestinations(waypoints) { [weak self] routeDescription, error in
      self?.handleRouteCallback(with: routeDescription, error: error)
    }
  }

  /// Clears the current route if one is loaded.
  @objc private func clearRoute() {
    mapView.navigator?.clearDestinations()
    waypoints.removeAll()
    mapView.clear()
    mapView.cameraMode = .following
  }

  /// Starts guidance.
  @objc private func startGuidance() {
    mapView.cameraMode = .following
    mapView.navigator?.isGuidanceActive = true
  }

  /// Stops guidance.
  @objc private func stopGuidance() {
    mapView.navigator?.isGuidanceActive = false
    previousNavState = nil
  }

  /// Continues to the next destination in a multi-waypoint route.
  @objc private func continueToNextWaypoint() {
    if !waypoints.isEmpty {
      waypoints.removeFirst()
      requestRoute()
    }
  }

  /// Starts simulating along the current route.
  @objc private func startSimulation() {
    mapView.locationSimulator?.simulateLocationsAlongExistingRoute()
  }

  /// Stops the simulation, returning the user location marker to the GPS-reported location.
  @objc private func stopSimulation() {
    mapView.locationSimulator?.stopSimulation()
  }

  // MARK: - Private helpers

  override func handleRouteCallback(with routeDescription: NavigationRouteDescription?, error: Error?) {
    if routeDescription?.routeStatus == .OK {
      mapView.cameraMode = .overview
      return
    }
    super.handleRouteCallback(with: routeDescription, error: error)
  }

}

// MARK: - GMSMapViewDelegate

extension DataBackViewController: GMSMapViewDelegate {
  func mapView(_ mapView: GMSMapView, didTapAt coordinate: CLLocationCoordinate2D) {
    // Create a waypoint at the location that was tapped on.
    let waypointTitle = "Custom waypoint \(waypoints.count)"
    guard
      let newWaypoint = GMSNavigationWaypoint(
        location: coordinate,
        title: waypointTitle)
    else {
      showErrorMessage(title: "Failed to create custom waypoint", message: nil)
      return
    }

    // Store the waypoint to use later when calling setDestinations.
    waypoints.append(newWaypoint)

    // Add a custom marker to make it easier to track where they've been placed. This is not a
    // necessary step and is just for convenience.
    let marker = GMSMarker(position: coordinate)
    marker.title = waypointTitle
    marker.map = mapView
  }
}

// MARK: - GMSNavigatorListener

extension DataBackViewController: GMSNavigatorListener {
  func navigator(_ navigator: GMSNavigator, didUpdateRemainingTime time: TimeInterval) {
    remainingTime = time
  }

  func navigator(
    _ navigator: GMSNavigator,
    didUpdateRemainingDistance distance: CLLocationDistance
  ) {
    remainingDistance = distance
  }

  func navigator(_ navigator: GMSNavigator, didArriveAt waypoint: GMSNavigationWaypoint) {
    previousNavState = nil
    Task {
      await messagesView.add(message: "Arrived at \(waypoint.title)!")
    }
  }

  func navigator(_ navigator: GMSNavigator, didUpdate navInfo: GMSNavigationNavInfo) {
    let newNavState = navInfo.navState
    if newNavState != previousNavState {
      previousNavState = newNavState
      Task {
        await messagesView.add(message: "\(newNavState)")
      }
    }
  }
}

// MARK: - GMSRoadSnappedLocationProviderListener

extension DataBackViewController: GMSRoadSnappedLocationProviderListener {
  func locationProvider(
    _ locationProvider: GMSRoadSnappedLocationProvider,
    didUpdate location: CLLocation
  ) {
    roadSnappedLocationUpdateContinuation?.yield(location)
  }
}

// MARK: - Other Extensions

extension GMSNavigationNavState: @retroactive CustomStringConvertible {
  public var description: String {
    switch self {
    case .rerouting:
      return "Rerouting"
    case .enroute:
      return "Enroute"
    case .stopped:
      return "Stopped"
    case .unknown:
      return "Unknown"
    @unknown default:
      return "Unknown (\(rawValue))"
    }
  }
}
