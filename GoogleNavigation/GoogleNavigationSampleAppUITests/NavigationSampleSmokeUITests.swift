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

import XCTest

final class NavigationSampleSmokeUITests: XCTestCase {
  private var app: XCUIApplication!
  private var permissionMonitor: NSObjectProtocol?

  override func setUpWithError() throws {
    continueAfterFailure = false
    XCUIDevice.shared.orientation = .portrait

    permissionMonitor = addUIInterruptionMonitor(withDescription: "System Permissions") { alert in
      let preferredButtons = ["Allow While Using App", "Allow", "OK", "Don't Allow"]
      for title in preferredButtons {
        let button = alert.buttons[title]
        if button.exists {
          button.tap()
          return true
        }
      }
      if alert.buttons.count > 0 {
        alert.buttons.element(boundBy: 0).tap()
        return true
      }
      return false
    }

    app = XCUIApplication()
    app.launchArguments = ["-UITesting"]
    app.launch()
  }

  override func tearDownWithError() throws {
    if let permissionMonitor {
      removeUIInterruptionMonitor(permissionMonitor)
      self.permissionMonitor = nil
    }
    XCUIDevice.shared.orientation = .portrait
    app?.terminate()
    app = nil
  }

  func testSampleListLaunchesAndDisplaysSectionsAndSamples() {
    XCTAssertTrue(
      app.navigationBars["Navigation SDK Demos"].waitForExistence(timeout: 10),
      "Expected root Navigation SDK Demos navigation bar to appear on launch.")

    let table = app.tables["sampleListTable"]
    XCTAssertTrue(
      table.waitForExistence(timeout: 5),
      "Expected sample list table to exist on launch.")

    let expectedSamples = [
      "Basic Navigation",
      "Routing Options",
      "SideOfRoad",
      "Stopover",
      "UI Options",
      "Data Back",
      "Navigation Session",
      "Minimal",
      "Full",
      "Bottom Sheet",
      "Bottom Sheet Landscape",
    ]

    for sampleTitle in expectedSamples {
      let cell = table.cells["sampleCell.\(sampleTitle)"]
      XCTAssertTrue(
        cell.waitForExistence(timeout: 5),
        "Expected sample row '\(sampleTitle)' to be present in the sample list.")
    }
  }

  func testPushAndPopRepresentativeSamplesInPortraitAndLandscape() {
    let table = app.tables["sampleListTable"]
    XCTAssertTrue(table.waitForExistence(timeout: 10))

    // Representative samples: a BaseSampleViewController demo and a custom NavigationLayoutDelegate
    // demo that both support portrait and landscape orientations.
    let representativeSamples: [(title: String, expectsMenuButton: Bool)] = [
      (title: "Routing Options", expectsMenuButton: true),
      (title: "Full", expectsMenuButton: false),
    ]

    for sample in representativeSamples {
      let cell = table.cells["sampleCell.\(sample.title)"]
      XCTAssertTrue(
        cell.waitForExistence(timeout: 5),
        "Expected cell for '\(sample.title)' to exist.")

      var scrollAttempts = 0
      while !cell.isHittable && scrollAttempts < 3 {
        table.swipeUp()
        scrollAttempts += 1
      }
      cell.tap()

      let sampleNavBar = app.navigationBars[sample.title]
      XCTAssertTrue(
        sampleNavBar.waitForExistence(timeout: 10),
        "Expected navigation bar for '\(sample.title)' after pushing sample.")

      if sample.expectsMenuButton {
        XCTAssertTrue(
          app.buttons["Menu"].waitForExistence(timeout: 5),
          "Expected collapsible Menu button in '\(sample.title)'.")
      }

      XCUIDevice.shared.orientation = .landscapeLeft
      XCTAssertTrue(
        sampleNavBar.waitForExistence(timeout: 5),
        "Expected '\(sample.title)' to remain active after rotating to landscape.")

      XCUIDevice.shared.orientation = .portrait
      XCTAssertTrue(
        sampleNavBar.waitForExistence(timeout: 5),
        "Expected '\(sample.title)' to remain active after rotating back to portrait.")

      let backButton = sampleNavBar.buttons.element(boundBy: 0)
      XCTAssertTrue(
        backButton.waitForExistence(timeout: 5),
        "Expected back button in '\(sample.title)'.")
      backButton.tap()

      XCTAssertTrue(
        app.navigationBars["Navigation SDK Demos"].waitForExistence(timeout: 10),
        "Expected to return to Navigation SDK Demos list after popping '\(sample.title)'.")
    }
  }
}
