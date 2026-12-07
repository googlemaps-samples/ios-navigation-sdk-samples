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
import UIKit

/// A minimal layout delegate supporting only the essential navigation UI elements:
/// turn card, ETA card, buttons, Google logo, and viewport.
@MainActor public class MinimalLayoutDelegate: NSObject, NavigationLayoutDelegate {
  /// Duration of the animations that slide a prompt on and off of the screen.
  static let promptAnimationDuration: TimeInterval = 0.4

  /// Runs the view animations requested by this layout delegate.
  private let viewAnimator: any ViewAnimator

  /// Creates a new layout delegate.
  ///
  /// - Parameter viewAnimator: Runs the view animations requested by this layout delegate.
  ///   If nil, an instance of `UIKitViewAnimator` will be used.
  public init(viewAnimator: ViewAnimator? = nil) {
    self.viewAnimator = viewAnimator ?? UIKitViewAnimator.shared
    super.init()
  }

  private var navigationReadyElements: NavigationUIElements?
  private var activeGuidanceElements: NavigationUIElements?
  /// Constraints that should be included in both navigation ready and active guidance states.
  private var allModeConstraints: [NSLayoutConstraint] = []
  private var promptBottomConstraint: NSLayoutConstraint?

  /// This layout guide defines the bottom of the map content area. It will be above the
  /// bottom sheet and above the prompt if one is currently displayed.
  private lazy var mapContentsBottomGuide: UILayoutGuide = {
    let layoutGuide = UILayoutGuide()
    #if DEBUG
      layoutGuide.identifier = "mapContentsBottomLayoutGuide"
    #endif  // DEBUG
    return layoutGuide
  }()

  public func enableNavigationUI(navMap: GMSMapView, newState: NavigationReadyUIState) {
    // Set up navigationReadyElements to record all views/constraints for navigation ready state.
    let elements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [newState.googleLogo, newState.viewport])
    navMap.addLayoutGuide(mapContentsBottomGuide)

    // A low-priority constraint to make the layout guide prefer to stay low.
    let lowPriorityConstraint = mapContentsBottomGuide.bottomAnchor.constraint(
      equalTo: navMap.safeAreaLayoutGuide.bottomAnchor
    ).withIdentifier("mapContentsBottomGuide.bottom.lowPriority")
    lowPriorityConstraint.priority = .defaultLow
    allModeConstraints = [
      mapContentsBottomGuide.heightAnchor.constraint(equalToConstant: 0)
        .withIdentifier("mapContentsBottomGuide.height"),
      lowPriorityConstraint,
    ]

    elements.constraints =
      allModeConstraints + [
        elements.buttonsStackView.trailingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
        ).withIdentifier("navigationReady.buttons.trailing"),
        elements.buttonsStackView.bottomAnchor.constraint(
          equalTo: mapContentsBottomGuide.topAnchor
        ).withIdentifier("navigationReady.buttons.bottom"),
        elements.buttonsStackView.topAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.topAnchor
        ).withIdentifier("navigationReady.buttons.top"),

        newState.googleLogo.leadingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
        ).withIdentifier("navigationReady.googleLogo.leading"),
        newState.googleLogo.bottomAnchor.constraint(
          equalTo: mapContentsBottomGuide.topAnchor
        ).withIdentifier("navigationReady.googleLogo.bottom"),

        newState.viewport.leadingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
        ).withIdentifier("navigationReady.viewport.leading"),
        newState.viewport.trailingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
        ).withIdentifier("navigationReady.viewport.trailing"),
        newState.viewport.topAnchor.constraint(equalTo: navMap.safeAreaLayoutGuide.topAnchor)
          .withIdentifier("navigationReady.viewport.top"),
        newState.viewport.bottomAnchor.constraint(equalTo: mapContentsBottomGuide.topAnchor)
          .withIdentifier("navigationReady.viewport.bottom"),
      ]
    elements.activate()
    self.navigationReadyElements = elements
  }

  public func disableNavigationUI(navMap: GMSMapView, oldState: NavigationReadyUIState) {
    navigationReadyElements?.deactivate()
    navigationReadyElements = nil
    navMap.removeLayoutGuide(mapContentsBottomGuide)
  }

  public func startGuidance(
    navMap: GMSMapView, newState: ActiveGuidanceUIState, oldState: NavigationReadyUIState
  ) {
    navigationReadyElements?.deactivate()

    // Set up elements to record all views/constraints for active guidance state.
    let elements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [
        newState.turnCard, newState.etaCard, newState.viewport, newState.googleLogo,
      ])

    elements.constraints =
      allModeConstraints + [
        newState.turnCard.leadingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
        ).withIdentifier("activeGuidance.turnCard.leading"),
        newState.turnCard.topAnchor.constraint(equalTo: navMap.safeAreaLayoutGuide.topAnchor)
          .withIdentifier("activeGuidance.turnCard.top"),

        newState.etaCard.leadingAnchor.constraint(equalTo: navMap.leadingAnchor)
          .withIdentifier("activeGuidance.etaCard.leading"),
        newState.etaCard.bottomAnchor.constraint(equalTo: navMap.bottomAnchor)
          .withIdentifier("activeGuidance.etaCard.bottom"),

        mapContentsBottomGuide.bottomAnchor.constraint(
          lessThanOrEqualTo: newState.etaCard.topAnchor
        ).withIdentifier("activeGuidance.mapContentsBottomGuide.bottom.aboveEtaCard"),

        elements.buttonsStackView.trailingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
        ).withIdentifier("activeGuidance.buttons.trailing"),
        elements.buttonsStackView.topAnchor.constraint(equalTo: newState.turnCard.bottomAnchor)
          .withIdentifier("activeGuidance.buttons.top"),
        elements.buttonsStackView.bottomAnchor.constraint(
          equalTo: mapContentsBottomGuide.topAnchor
        ).withIdentifier("activeGuidance.buttons.bottom"),

        newState.googleLogo.leadingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
        ).withIdentifier("activeGuidance.googleLogo.leading"),
        newState.googleLogo.bottomAnchor.constraint(equalTo: mapContentsBottomGuide.topAnchor)
          .withIdentifier("activeGuidance.googleLogo.bottom"),

        newState.viewport.leadingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
        ).withIdentifier("activeGuidance.viewport.leading"),
        newState.viewport.trailingAnchor.constraint(
          equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
        ).withIdentifier("activeGuidance.viewport.trailing"),
        newState.viewport.topAnchor.constraint(equalTo: newState.turnCard.bottomAnchor)
          .withIdentifier("activeGuidance.viewport.top"),
        newState.viewport.bottomAnchor.constraint(equalTo: mapContentsBottomGuide.topAnchor)
          .withIdentifier("activeGuidance.viewport.bottom"),
      ]
    elements.activate()
    self.activeGuidanceElements = elements
  }

  public func stopGuidance(
    navMap: GMSMapView, newState: NavigationReadyUIState, oldState: ActiveGuidanceUIState
  ) {
    guard let activeGuidanceElements, let navigationReadyElements else { return }
    activeGuidanceElements.deactivate()
    self.activeGuidanceElements = nil
    navigationReadyElements.activate()
  }

  public func showPrompt(navMap: GMSMapView, newPrompt: NavigationPromptView) {
    navMap.addSubview(newPrompt)
    let promptBottomConstraint = newPrompt.bottomAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: newPrompt.bounds.height)
    self.promptBottomConstraint = promptBottomConstraint
    NSLayoutConstraint.activate([
      promptBottomConstraint.withIdentifier("prompt.bottom"),
      newPrompt.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("prompt.leading"),

      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: newPrompt.topAnchor
      ).withIdentifier("mapContentsBottomGuide.bottom.abovePrompt"),
    ])

    // Run a layout pass to get the prompt in its initial position.
    navMap.layoutIfNeeded()
    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptBottomConstraint.constant = 0
      navMap.layoutIfNeeded()
    }
  }

  public func hidePrompt(navMap: GMSMapView, oldPrompt: NavigationPromptView) {
    guard let promptBottomConstraint else { return }
    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptBottomConstraint.constant = oldPrompt.bounds.height
      navMap.layoutIfNeeded()
    } completion: { _ in
      oldPrompt.removeFromSuperview()
    }
    self.promptBottomConstraint = nil
  }

  public func changePrompt(
    navMap: GMSMapView, newPrompt: NavigationPromptView, oldPrompt: NavigationPromptView
  ) {
    // Trigger both, the animations will run simultaneously.
    hidePrompt(navMap: navMap, oldPrompt: oldPrompt)
    showPrompt(navMap: navMap, newPrompt: newPrompt)
  }

  /// sizeChanged is not needed for this layout delegate, because the layout is flexible w.r.t.
  /// map sizes, and because this delegate does not support wide mode.
  public func sizeChanged(navMap: GMSMapView, newState: NavigationUIState) {}
}

// This minimal sample only supports portrait orientation.
extension MinimalLayoutDelegate: SampleLayoutDelegate {
  public var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    return [.portrait, .portraitUpsideDown]
  }

  public var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
    return .portrait
  }
}
