/// Copyright 2026 Google LLC. All rights reserved.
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

import GoogleNavigation
import Testing
import UIKit

@testable import GoogleNavigationSampleApp

@Suite("Formatting Extensions & MessagesView")
@MainActor
struct FormattingAndMessagesTests {
  @Test("TimeInterval.toNanoseconds converts seconds accurately")
  func timeIntervalToNanoseconds() {
    #expect(TimeInterval(0).toNanoseconds == 0)
    #expect(TimeInterval(1.5).toNanoseconds == 1_500_000_000)
    #expect(TimeInterval(3.0).toNanoseconds == 3_000_000_000)
  }

  @Test("MessagesView caps displayed messages at 5 and removes expired messages")
  func messagesViewRollingCapAndExpiry() async {
    let messagesView = BaseSampleViewController.MessagesView()
    messagesView.duration = 0.2

    var tasks: [Task<Void, Never>] = []
    for index in 1...7 {
      tasks.append(
        Task {
          await messagesView.add(message: "msg-\(index)")
        })
    }

    // Yield briefly so all tasks append before the 200ms expiry elapses.
    try? await Task.sleep(nanoseconds: 20_000_000)
    #expect((1...5).contains(messagesView.messages.count))

    for task in tasks {
      await task.value
    }

    #expect(messagesView.messages.isEmpty)
    #expect(messagesView.text == "")
  }

  @Test("GMSRouteStatus descriptions cover known cases and unknown raw values safely")
  func routeStatusDescriptions() {
    #expect(GMSRouteStatus.OK.description == "Route status OK")
    #expect(GMSRouteStatus.noRouteFound.description.contains("No route found"))
    #expect(GMSRouteStatus.networkError.description.contains("Network error"))
    #expect(GMSRouteStatus.quotaExceeded.description.contains("quota"))
    #expect(GMSRouteStatus.apiKeyNotAuthorized.description.contains("API key"))
    #expect(GMSRouteStatus.canceled.description.contains("canceled"))
    #expect(GMSRouteStatus.locationUnavailable.description.contains("Location unavailable"))
    #expect(GMSRouteStatus.duplicateWaypointsError.description.contains("Duplicate waypoints"))
    #expect(GMSRouteStatus.noWaypointsError.description.contains("No waypoints"))
    #expect(GMSRouteStatus.internalError.description.contains("Internal error"))
    #expect(GMSRouteStatus.waypointError.description.contains("Waypoint error"))
    #expect(GMSRouteStatus.travelModeUnsupported.description.contains("Unsupported travel mode"))

    if let unknown = GMSRouteStatus(rawValue: 9999) {
      #expect(!unknown.description.isEmpty)
    }
  }

  @Test("Navigation SDK enum CustomStringConvertible extensions never crash on unknown raw values")
  func navigationEnumsUnknownRawValuesDoNotCrash() {
    // GMSNavigationNavState
    #expect(GMSNavigationNavState.rerouting.description == "Rerouting")
    #expect(GMSNavigationNavState.enroute.description == "Enroute")
    #expect(GMSNavigationNavState.stopped.description == "Stopped")
    #expect(GMSNavigationNavState.unknown.description == "Unknown")
    if let unknownNavState = GMSNavigationNavState(rawValue: 9999) {
      #expect(unknownNavState.description == "Unknown (9999)")
    }

    // GMSNavigationCameraMode
    #expect(GMSNavigationCameraMode.allCases.map(\.description) == ["Free", "Follow", "Overview"])
    if let unknownCameraMode = GMSNavigationCameraMode(rawValue: 9999) {
      #expect(unknownCameraMode.description == "Unknown (9999)")
    }

    // GMSNavigationCameraPerspective
    #expect(
      GMSNavigationCameraPerspective.allCases.map(\.description) == [
        "Tilted",
        "Top-down north-up",
        "Top-down heading-up",
      ])
    if let unknownPerspective = GMSNavigationCameraPerspective(rawValue: 9999) {
      #expect(unknownPerspective.description == "Unknown (9999)")
    }

    // GMSMapViewType (including `.none` which previously triggered fatalError)
    #expect(
      GMSMapViewType.allCases.map(\.description) == ["Normal", "Satellite", "Terrain", "Hybrid"])
    #expect(GMSMapViewType.none.description == "None")
    if let unknownMapType = GMSMapViewType(rawValue: 9999) {
      #expect(unknownMapType.description == "Unknown (9999)")
    }

    // GMSNavigationTravelMode
    #expect(
      GMSNavigationTravelMode.allCases.map(\.description) == [
        "Driving",
        "Cycling",
        "Walking",
        "Two Wheeler",
        "Taxicab",
      ])
    if let unknownTravelMode = GMSNavigationTravelMode(rawValue: 9999) {
      #expect(unknownTravelMode.description == "Unknown (9999)")
    }

    // GMSNavigationAlternateRoutesStrategy
    #expect(
      GMSNavigationAlternateRoutesStrategy.allCases.map(\.description) == ["All", "None", "One"])
    if let unknownAltStrategy = GMSNavigationAlternateRoutesStrategy(rawValue: 9999) {
      #expect(unknownAltStrategy.description == "Unknown (9999)")
    }

    // GMSNavigationRoutingStrategy
    #expect(
      GMSNavigationRoutingStrategy.allCases.map(\.description) == [
        "Default",
        "Shorter",
        "Target Distance",
      ])
    if let unknownRoutingStrategy = GMSNavigationRoutingStrategy(rawValue: 9999) {
      #expect(unknownRoutingStrategy.description == "Unknown (9999)")
    }
  }
}
