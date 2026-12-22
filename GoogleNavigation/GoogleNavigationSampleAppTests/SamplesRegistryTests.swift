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

import Testing
import UIKit

@testable import GoogleNavigationSampleApp

@Suite("Samples Registry & SampleListViewController")
@MainActor
struct SamplesRegistryTests {
  @Test("allSamples returns expected sections and non-empty unique sample titles")
  func allSamplesStructure() {
    let sections = Samples.allSamples()
    #expect(sections.count == 2)
    #expect(sections[0].name == "Navigation")
    #expect(sections[1].name == "Custom Layout Delegates")

    let expectedNavigationTitles = [
      "Basic Navigation",
      "Routing Options",
      "SideOfRoad",
      "Stopover",
      "UI Options",
      "Data Back",
      "Navigation Session",
    ]
    let expectedLayoutDelegateTitles = [
      "Minimal",
      "Full",
      "Bottom Sheet",
      "Bottom Sheet Landscape",
    ]

    #expect(sections[0].samples.map(\.title) == expectedNavigationTitles)
    #expect(sections[1].samples.map(\.title) == expectedLayoutDelegateTitles)

    for section in sections {
      let titles = section.samples.map(\.title)
      #expect(titles.allSatisfy { !$0.isEmpty })
      #expect(Set(titles).count == titles.count)
    }
  }

  @Test("every sample factory instantiates the expected view controller type")
  func sampleFactoriesInstantiateExpectedControllers() {
    let sections = Samples.allSamples()
    let navigationSamples = sections[0].samples
    let layoutDelegateSamples = sections[1].samples

    #expect(navigationSamples[0].viewController is BasicNavigationViewController)
    #expect(navigationSamples[1].viewController is RoutingOptionsViewController)
    #expect(navigationSamples[2].viewController is SideOfRoadViewController)
    #expect(navigationSamples[3].viewController is StopoverViewController)
    #expect(navigationSamples[4].viewController is NavigationUIOptionsViewController)
    #expect(navigationSamples[5].viewController is DataBackViewController)
    #expect(navigationSamples[6].viewController is NavigationSessionViewController)

    for sample in layoutDelegateSamples {
      #expect(sample.viewController is BasicNavigationViewController)
    }
  }

  @Test("SampleListViewController guards out-of-bounds section indices without crashing")
  func sampleListOutOfBoundsSectionSafety() {
    let listController = SampleListViewController()
    listController.loadViewIfNeeded()

    let sectionCount = listController.numberOfSections(in: listController.tableView)
    #expect(sectionCount == 2)

    #expect(listController.tableView(listController.tableView, numberOfRowsInSection: 0) == 7)
    #expect(listController.tableView(listController.tableView, numberOfRowsInSection: 1) == 4)

    // Regression: previously `guard section <= sampleSections.count` crashed at `section == count`.
    #expect(listController.tableView(listController.tableView, numberOfRowsInSection: -1) == 0)
    #expect(
      listController.tableView(listController.tableView, numberOfRowsInSection: sectionCount) == 0)
    #expect(listController.tableView(listController.tableView, numberOfRowsInSection: 99) == 0)

    #expect(
      listController.tableView(listController.tableView, titleForHeaderInSection: 0) == "Navigation"
    )
    #expect(
      listController.tableView(listController.tableView, titleForHeaderInSection: 1)
        == "Custom Layout Delegates")
    #expect(listController.tableView(listController.tableView, titleForHeaderInSection: -1) == nil)
    #expect(
      listController.tableView(listController.tableView, titleForHeaderInSection: sectionCount)
        == nil)
    #expect(listController.tableView(listController.tableView, titleForHeaderInSection: 99) == nil)
  }

  @Test("SampleListViewController configures cells using UIListContentConfiguration")
  func sampleListCellContentConfiguration() {
    let listController = SampleListViewController()
    listController.loadViewIfNeeded()

    let cell = listController.tableView(
      listController.tableView, cellForRowAt: IndexPath(row: 0, section: 0))
    let contentConfig = cell.contentConfiguration as? UIListContentConfiguration
    #expect(contentConfig?.text == "Basic Navigation")
  }
}
