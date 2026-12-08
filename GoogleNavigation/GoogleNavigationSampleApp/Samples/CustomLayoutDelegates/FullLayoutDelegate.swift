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

/// A fully implemented layout delegate supporting all essential and optional UI elements,
/// including the speed widget, trip progress bar, and wide mode adaptation.
@MainActor public class FullLayoutDelegate: NSObject, NavigationLayoutDelegate {
  /// Minimum map view height threshold required to display the speed widget.
  private static let speedWidgetMapViewHeightThreshold: CGFloat = 400.0
  
  /// Animation duration in seconds for prompt presentation and dismissal.
  private static let promptAnimationDuration: TimeInterval = 0.4
  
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
  
  /// Encapsulates the UI elements, constraints, and state for active guidance.
  @MainActor private struct ActiveGuidanceUIElements {
    let uiState: ActiveGuidanceUIState
    let nonWideElements: NavigationUIElements
    let wideElements: NavigationUIElements
    let speedWidgetConstraints: [NSLayoutConstraint]
    var isWideMode: Bool
    
    /// Returns the elements set for the current wide/non-wide mode.
    var currentElements: NavigationUIElements {
      isWideMode ? wideElements : nonWideElements
    }
    
    /// Deactivates all guidance elements and speed widget constraints.
    func deactivate() {
      currentElements.deactivate()
      NSLayoutConstraint.deactivate(speedWidgetConstraints)
    }
  }
  
  private var navigationReadyElements: NavigationUIElements?
  private var activeGuidanceUIElements: ActiveGuidanceUIElements?
  private let mapContentsBottomGuide: UILayoutGuide = {
    let guide = UILayoutGuide()
#if DEBUG
    guide.identifier = "mapContentsBottomGuide"
#endif  // DEBUG
    return guide
  }()
  private var promptBottomConstraint: NSLayoutConstraint?
  private var promptConstraints: [NSLayoutConstraint] = []
  private var currentPrompt: NavigationPromptView?
  
  // MARK: - NavigationLayoutDelegate
  
  public func enableNavigationUI(navMap: GMSMapView, newState: NavigationReadyUIState) {
    // Ensure the speedometer and speed limit features are enabled.
    navMap.shouldDisplaySpeedometer = true
    navMap.shouldDisplaySpeedLimit = true
    
    navMap.addLayoutGuide(mapContentsBottomGuide)
    
    let elements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [newState.googleLogo, newState.viewport])
    
    elements.constraints = [
      mapContentsBottomGuide.heightAnchor.constraint(
        equalToConstant: 0
      ).withIdentifier("navigationReady.mapContentsBottomGuide.height"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.bottomAnchor
      ).withPriority(.defaultLow).withIdentifier("navigationReady.mapContentsBottomGuide.bottom"),
      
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
        equalTo: navMap.leadingAnchor
      ).withIdentifier("navigationReady.viewport.leading"),
      newState.viewport.trailingAnchor.constraint(
        equalTo: navMap.trailingAnchor
      ).withIdentifier("navigationReady.viewport.trailing"),
      newState.viewport.topAnchor.constraint(
        equalTo: navMap.topAnchor
      ).withIdentifier("navigationReady.viewport.top"),
      newState.viewport.bottomAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withIdentifier("navigationReady.viewport.bottom"),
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
    
    // Ensure the speedometer and speed limit features are enabled.
    navMap.shouldDisplaySpeedometer = true
    navMap.shouldDisplaySpeedLimit = true
    
    // Shared constraints common to both non-wide and wide layouts.
    let sharedConstraints = [
      newState.turnCard.leadingAnchor.constraint(
        equalTo: navMap.leadingAnchor
      ).withIdentifier("activeGuidance.turnCard.leading"),
      newState.turnCard.topAnchor.constraint(
        equalTo: navMap.topAnchor
      ).withIdentifier("activeGuidance.turnCard.top"),
      
      newState.etaCard.leadingAnchor.constraint(
        equalTo: navMap.leadingAnchor
      ).withIdentifier("activeGuidance.etaCard.leading"),
      newState.etaCard.bottomAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withIdentifier("activeGuidance.etaCard.bottom"),
      
      newState.googleLogo.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("activeGuidance.googleLogo.leading"),
      newState.googleLogo.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("activeGuidance.googleLogo.bottom"),
      
      mapContentsBottomGuide.heightAnchor.constraint(
        equalToConstant: 0
      ).withIdentifier("activeGuidance.mapContentsBottomGuide.height"),
      mapContentsBottomGuide.topAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withPriority(.defaultLow).withIdentifier(
        "activeGuidance.mapContentsBottomGuide.bottom.lowPriority"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: newState.etaCard.topAnchor
      ).withIdentifier("activeGuidance.mapContentsBottomGuide.bottomToEta"),
      
      newState.tripProgressBar.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("activeGuidance.tripProgressBar.leading"),
      newState.tripProgressBar.topAnchor.constraint(
        equalTo: newState.turnCard.bottomAnchor
      ).withIdentifier("activeGuidance.tripProgressBar.top"),
      newState.tripProgressBar.bottomAnchor.constraint(
        equalTo: newState.speedWidget.topAnchor,
        constant: -NavigationStyleValues.headerTopPadding
      ).withIdentifier("activeGuidance.tripProgressBar.bottom.toSpeedWidget"),
      // Add a low-priority constraint to cover the case where the speed widget is hidden.
      newState.tripProgressBar.bottomAnchor.constraint(
        equalTo: newState.googleLogo.topAnchor)
      .withIdentifier("activeGuidance.tripProgressBar.bottom.toGoogleLogo")
      .withPriority(.defaultLow),
    ]
    
    // Speed widget constraints (managed dynamically based on available height).
    let speedWidgetConstraints = [
      newState.speedWidget.leadingAnchor.constraint(
        equalTo: newState.googleLogo.leadingAnchor
      ).withIdentifier("activeGuidance.speedWidget.leading"),
      newState.speedWidget.bottomAnchor.constraint(
        equalTo: newState.googleLogo.topAnchor
      ).withIdentifier("activeGuidance.speedWidget.bottom"),
    ]
    
    // --- Non-Wide Elements ---
    let nonWideElements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [
        newState.viewport,
        newState.googleLogo,
        newState.speedWidget,
        newState.tripProgressBar,
        newState.etaCard,
        newState.turnCard,
      ])
    
    nonWideElements.constraints =
    sharedConstraints + [
      newState.turnCard.trailingAnchor.constraint(
        equalTo: navMap.trailingAnchor
      ).withIdentifier("activeGuidance.nonWide.turnCard.trailing"),
      
      nonWideElements.buttonsStackView.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("activeGuidance.nonWide.buttons.trailing"),
      nonWideElements.buttonsStackView.topAnchor.constraint(
        equalTo: newState.turnCard.bottomAnchor
      ).withIdentifier("activeGuidance.nonWide.buttons.top"),
      nonWideElements.buttonsStackView.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("activeGuidance.nonWide.buttons.bottom"),
      
      newState.viewport.leadingAnchor.constraint(
        equalTo: navMap.leadingAnchor
      ).withIdentifier("activeGuidance.nonWide.viewport.leading"),
      newState.viewport.trailingAnchor.constraint(
        equalTo: navMap.trailingAnchor
      ).withIdentifier("activeGuidance.nonWide.viewport.trailing"),
      newState.viewport.topAnchor.constraint(
        equalTo: newState.turnCard.bottomAnchor
      ).withIdentifier("activeGuidance.nonWide.viewport.top"),
      newState.viewport.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("activeGuidance.nonWide.viewport.bottom"),
    ]
    
    // --- Wide Elements ---
    let wideElements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [
        newState.viewport,
        newState.googleLogo,
        newState.speedWidget,
        newState.tripProgressBar,
        newState.etaCard,
        newState.turnCard,
      ])
    
    wideElements.constraints =
    sharedConstraints + [
      wideElements.buttonsStackView.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("activeGuidance.wide.buttons.trailing"),
      wideElements.buttonsStackView.topAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.topAnchor
      ).withIdentifier("activeGuidance.wide.buttons.top"),
      wideElements.buttonsStackView.bottomAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withIdentifier("activeGuidance.wide.buttons.bottom"),
      
      newState.viewport.leadingAnchor.constraint(
        equalTo: newState.etaCard.layoutMarginsGuide.trailingAnchor
      ).withIdentifier("activeGuidance.wide.viewport.leading"),
      newState.viewport.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("activeGuidance.wide.viewport.trailing"),
      newState.viewport.topAnchor.constraint(
        equalTo: navMap.topAnchor
      ).withIdentifier("activeGuidance.wide.viewport.top"),
      newState.viewport.bottomAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withIdentifier("activeGuidance.wide.viewport.bottom"),
    ]
    
    let elements = ActiveGuidanceUIElements(
      uiState: newState,
      nonWideElements: nonWideElements,
      wideElements: wideElements,
      speedWidgetConstraints: speedWidgetConstraints,
      isWideMode: newState.wideMode)
    
    // Creating each `NavigationUIElements` adds its views, including its buttons stack view, to
    // the map, so remove those of the layout that is not in use before activating the other.
    (elements.isWideMode ? nonWideElements : wideElements).deactivate()
    elements.currentElements.activate()
    self.activeGuidanceUIElements = elements
    
    updateSpeedWidget(navMap: navMap, elements: elements)
  }
  
  public func stopGuidance(
    navMap: GMSMapView, newState: NavigationReadyUIState, oldState: ActiveGuidanceUIState
  ) {
    activeGuidanceUIElements?.deactivate()
    self.activeGuidanceUIElements = nil
    
    navigationReadyElements?.activate()
  }
  
  public func showPrompt(navMap: GMSMapView, newPrompt: NavigationPromptView) {
    self.currentPrompt = newPrompt
    navMap.addSubview(newPrompt)
    
    let promptBottomConstraint = newPrompt.bottomAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: newPrompt.bounds.height
    ).withIdentifier("prompt.bottom")
    self.promptBottomConstraint = promptBottomConstraint
    
    self.promptConstraints = [
      promptBottomConstraint,
      newPrompt.leadingAnchor.constraint(
        equalTo: navMap.leadingAnchor
      ).withIdentifier("prompt.leading"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: newPrompt.topAnchor
      ).withIdentifier("prompt.bottomToGuide"),
    ]
    NSLayoutConstraint.activate(promptConstraints)
    
    navMap.layoutIfNeeded()
    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptBottomConstraint.constant = 0
      navMap.layoutIfNeeded()
    }
  }
  
  public func hidePrompt(navMap: GMSMapView, oldPrompt: NavigationPromptView) {
    guard let promptBottomConstraint else { return }
    
    let constraintsToDeactivate = self.promptConstraints
    self.promptBottomConstraint = nil
    self.promptConstraints.removeAll()
    self.currentPrompt = nil
    
    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptBottomConstraint.constant = oldPrompt.bounds.height
      navMap.layoutIfNeeded()
    } completion: { _ in
      oldPrompt.removeFromSuperview()
      NSLayoutConstraint.deactivate(constraintsToDeactivate)
    }
  }
  
  public func changePrompt(
    navMap: GMSMapView, newPrompt: NavigationPromptView, oldPrompt: NavigationPromptView
  ) {
    hidePrompt(navMap: navMap, oldPrompt: oldPrompt)
    showPrompt(navMap: navMap, newPrompt: newPrompt)
  }
  
  public func sizeChanged(navMap: GMSMapView, newState: NavigationUIState) {
    guard var elements = activeGuidanceUIElements else { return }
    
    if elements.isWideMode != newState.wideMode {
      elements.currentElements.deactivate()
      elements.isWideMode = newState.wideMode
      elements.currentElements.activate()
      self.activeGuidanceUIElements = elements
    }
    
    // Ensure active prompt remains in front of the ETA card across orientation changes.
    if let currentPrompt {
      navMap.bringSubviewToFront(currentPrompt)
    }
    
    updateSpeedWidget(navMap: navMap, elements: elements)
  }
  
  // MARK: - Helpers
  
  private func updateSpeedWidget(
    navMap: GMSMapView, elements: ActiveGuidanceUIElements
  ) {
    let showSpeedWidget = navMap.bounds.height >= Self.speedWidgetMapViewHeightThreshold
    
    // Update speed widget
    elements.uiState.speedWidget.isHidden = !showSpeedWidget
    if showSpeedWidget {
      NSLayoutConstraint.activate(elements.speedWidgetConstraints)
    } else {
      NSLayoutConstraint.deactivate(elements.speedWidgetConstraints)
    }
  }
}

// MARK: - SampleLayoutDelegate

extension FullLayoutDelegate: SampleLayoutDelegate {
  public var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    return .all
  }
  
  public var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
    return .portrait
  }
}
