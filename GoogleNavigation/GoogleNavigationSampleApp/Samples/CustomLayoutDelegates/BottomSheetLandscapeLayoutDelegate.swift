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

/// A layout delegate showing how to create an application-specific bottom sheet with wide mode support.
@MainActor
public final class BottomSheetLandscapeLayoutDelegate: NSObject, NavigationLayoutDelegate {
  /// Animation duration in seconds for prompt presentation and dismissal.
  private static let promptAnimationDuration: TimeInterval = 0.4

  /// Animation duration in seconds for bottom sheet transitions and snaps.
  private static let bottomSheetAnimationDuration: TimeInterval = 0.3

  /// Runs the view animations requested by this layout delegate.
  private let viewAnimator: any ViewAnimator

  /// Creates a new layout delegate.
  ///
  /// - Parameter viewAnimator: Runs the view animations requested by this layout delegate.
  ///   Defaults to the common instance of `UIKitViewAnimator`, which uses the `UIView` animation
  ///   class methods.
  public init(viewAnimator: (any ViewAnimator)? = nil) {
    self.viewAnimator = viewAnimator ?? UIKitViewAnimator.shared
    super.init()
  }

  /// Explicit detents for landscape/wide mode: 100 pt (collapsed) and 220 pt (expanded).
  private static let landscapeDetents: [CGFloat] = [100, 220]

  /// Default width in points for the bottom sheet in wide navigation-ready mode.
  private static let bottomSheetWidth: CGFloat = 300.0

  /// Encapsulates the UI elements and constraints for an orientation-adaptive navigation mode.
  @MainActor private struct AdaptiveUIElements {
    let nonWideElements: NavigationUIElements
    let wideElements: NavigationUIElements
    let nonWideBottomSheetTopConstraint: NSLayoutConstraint
    let wideBottomSheetTopConstraint: NSLayoutConstraint

    func elements(isWideMode: Bool) -> NavigationUIElements {
      isWideMode ? wideElements : nonWideElements
    }

    func bottomSheetTopConstraint(isWideMode: Bool) -> NSLayoutConstraint {
      isWideMode ? wideBottomSheetTopConstraint : nonWideBottomSheetTopConstraint
    }

    func activate(isWideMode: Bool) {
      elements(isWideMode: !isWideMode).deactivate()
      elements(isWideMode: isWideMode).activate()
    }

    func deactivate() {
      nonWideElements.deactivate()
      wideElements.deactivate()
    }
  }

  private var isWideMode: Bool = false
  private var navigationReadyElements: AdaptiveUIElements?
  private var activeGuidanceElements: AdaptiveUIElements?

  private var currentDetents: [CGFloat] {
    isWideMode ? Self.landscapeDetents : BottomSheet.explicitDetents
  }

  private var defaultDetent: CGFloat {
    currentDetents[0]
  }

  private var currentElements: NavigationUIElements? {
    return activeGuidanceElements?.elements(isWideMode: isWideMode)
    ?? navigationReadyElements?.elements(isWideMode: isWideMode)
  }

  private var bottomSheetTopConstraint: NSLayoutConstraint? {
    return activeGuidanceElements?.bottomSheetTopConstraint(isWideMode: isWideMode)
    ?? navigationReadyElements?.bottomSheetTopConstraint(isWideMode: isWideMode)
  }

  private lazy var bottomSheet: BottomSheet = BottomSheet()
  private let mapContentsBottomGuide: UILayoutGuide = {
    let layoutGuide = UILayoutGuide()
#if DEBUG
    layoutGuide.identifier = "mapContentsBottomGuide"
#endif  // DEBUG
    return layoutGuide
  }()

  private var promptBottomConstraint: NSLayoutConstraint?
  private var promptConstraints: [NSLayoutConstraint] = []
  private var currentPrompt: NavigationPromptView?
  private var bottomSheetTopConstraintInitialOffset: CGFloat = 0

  // MARK: - NavigationLayoutDelegate

  public func enableNavigationUI(navMap: GMSMapView, newState: NavigationReadyUIState) {
    self.isWideMode = newState.wideMode
    navMap.addLayoutGuide(mapContentsBottomGuide)
    bottomSheet.grabberView.addGestureRecognizer(bottomSheetPanGesture)

    let initialDetent = -defaultDetent

    // Shared constraints common to both non-wide and wide layouts in navigation ready state.
    let sharedConstraints = [
      mapContentsBottomGuide.heightAnchor.constraint(
        equalToConstant: 0
      ).withIdentifier("navigationReady.mapContentsBottomGuide.height"),
      mapContentsBottomGuide.topAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withPriority(.defaultLow).withIdentifier(
        "navigationReady.mapContentsBottomGuide.bottom.lowPriority"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: bottomSheet.topAnchor
      ).withIdentifier("navigationReady.mapContentsBottomGuide.bottom.aboveBottomSheet"),

      newState.googleLogo.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("navigationReady.googleLogo.leading"),
      newState.googleLogo.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("navigationReady.googleLogo.bottom"),
    ]

    // --- Non-Wide (Portrait) Navigation Ready ---
    let nonWideElements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [newState.googleLogo, newState.viewport, bottomSheet])

    let nonWideBottomSheetTopConstraint = bottomSheet.topAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: initialDetent
    ).withIdentifier("navigationReady.nonWide.bottomSheet.top")

    nonWideElements.constraints =
    sharedConstraints + [
      nonWideBottomSheetTopConstraint,

      bottomSheet.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor,
        constant: NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("navigationReady.nonWide.bottomSheet.leading"),
      bottomSheet.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor,
        constant: -NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("navigationReady.nonWide.bottomSheet.trailing"),

      newState.viewport.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("navigationReady.nonWide.viewport.leading"),
      newState.viewport.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("navigationReady.nonWide.viewport.trailing"),
      newState.viewport.topAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.topAnchor
      ).withIdentifier("navigationReady.nonWide.viewport.top"),
      newState.viewport.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("navigationReady.nonWide.viewport.bottom"),

      nonWideElements.buttonsStackView.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("navigationReady.nonWide.buttons.trailing"),
      nonWideElements.buttonsStackView.topAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.topAnchor
      ).withIdentifier("navigationReady.nonWide.buttons.top"),
      nonWideElements.buttonsStackView.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("navigationReady.nonWide.buttons.bottom"),
    ]

    // --- Wide (Landscape) Navigation Ready ---
    let wideElements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [newState.googleLogo, newState.viewport, bottomSheet])

    let wideBottomSheetTopConstraint = bottomSheet.topAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: initialDetent
    ).withIdentifier("navigationReady.wide.bottomSheet.top")

    wideElements.constraints =
    sharedConstraints + [
      wideBottomSheetTopConstraint,

      bottomSheet.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("navigationReady.wide.bottomSheet.leading"),
      bottomSheet.widthAnchor.constraint(
        equalToConstant: Self.bottomSheetWidth
      ).withIdentifier("navigationReady.wide.bottomSheet.width"),

      newState.viewport.leadingAnchor.constraint(
        equalTo: bottomSheet.trailingAnchor
      ).withIdentifier("navigationReady.wide.viewport.leading"),
      newState.viewport.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("navigationReady.wide.viewport.trailing"),
      newState.viewport.topAnchor.constraint(
        equalTo: navMap.topAnchor
      ).withIdentifier("navigationReady.wide.viewport.top"),
      newState.viewport.bottomAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withIdentifier("navigationReady.wide.viewport.bottom"),

      wideElements.buttonsStackView.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("navigationReady.wide.buttons.trailing"),
      wideElements.buttonsStackView.topAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.topAnchor
      ).withIdentifier("navigationReady.wide.buttons.top"),
      wideElements.buttonsStackView.bottomAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withIdentifier("navigationReady.wide.buttons.bottom"),
    ]

    let readyElements = AdaptiveUIElements(
      nonWideElements: nonWideElements,
      wideElements: wideElements,
      nonWideBottomSheetTopConstraint: nonWideBottomSheetTopConstraint,
      wideBottomSheetTopConstraint: wideBottomSheetTopConstraint)

    readyElements.activate(isWideMode: isWideMode)
    self.navigationReadyElements = readyElements
  }

  public func disableNavigationUI(navMap: GMSMapView, oldState: NavigationReadyUIState) {
    navigationReadyElements?.deactivate()
    navigationReadyElements = nil
    bottomSheet.grabberView.removeGestureRecognizer(bottomSheetPanGesture)
    navMap.removeLayoutGuide(mapContentsBottomGuide)
  }

  public func startGuidance(
    navMap: GMSMapView, newState: ActiveGuidanceUIState, oldState: NavigationReadyUIState
  ) {
    let currentOffset = bottomSheetTopConstraint?.constant
    navigationReadyElements?.elements(isWideMode: isWideMode).deactivate()
    self.isWideMode = newState.wideMode
    let initialOffset = currentOffset ?? -defaultDetent

    // Shared constraints common to both non-wide and wide layouts following FullLayoutDelegate.
    let sharedConstraints = [
      newState.turnCard.leadingAnchor.constraint(
        equalTo: navMap.leadingAnchor
      ).withIdentifier("activeGuidance.turnCard.leading"),
      newState.turnCard.topAnchor.constraint(
        equalTo: navMap.topAnchor
      ).withIdentifier("activeGuidance.turnCard.top"),

      mapContentsBottomGuide.heightAnchor.constraint(
        equalToConstant: 0
      ).withIdentifier("activeGuidance.mapContentsBottomGuide.height"),
      mapContentsBottomGuide.topAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withPriority(.defaultLow).withIdentifier(
        "activeGuidance.mapContentsBottomGuide.bottom.lowPriority"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: bottomSheet.topAnchor
      ).withIdentifier("activeGuidance.mapContentsBottomGuide.bottom.aboveBottomSheet"),

      newState.googleLogo.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("activeGuidance.googleLogo.leading"),
      newState.googleLogo.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("activeGuidance.googleLogo.bottom"),
    ]

    // --- Non-Wide (Portrait) Active Guidance ---
    let nonWideElements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [
        newState.turnCard,
        newState.viewport,
        newState.googleLogo,
        bottomSheet,
      ])

    let nonWideBottomSheetTopConstraint = bottomSheet.topAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: initialOffset
    ).withIdentifier("activeGuidance.nonWide.bottomSheet.top")

    nonWideElements.constraints =
    sharedConstraints + [
      nonWideBottomSheetTopConstraint,

      newState.turnCard.trailingAnchor.constraint(
        equalTo: navMap.trailingAnchor
      ).withIdentifier("activeGuidance.nonWide.turnCard.trailing"),

      bottomSheet.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor,
        constant: NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("activeGuidance.nonWide.bottomSheet.leading"),
      bottomSheet.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor,
        constant: -NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("activeGuidance.nonWide.bottomSheet.trailing"),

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

    // --- Wide (Landscape) Active Guidance ---
    let wideElements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [
        newState.turnCard,
        newState.viewport,
        newState.googleLogo,
        bottomSheet,
      ])

    let wideBottomSheetTopConstraint = bottomSheet.topAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: initialOffset
    ).withIdentifier("activeGuidance.wide.bottomSheet.top")

    wideElements.constraints =
    sharedConstraints + [
      wideBottomSheetTopConstraint,

      bottomSheet.leadingAnchor.constraint(
        equalTo: newState.turnCard.layoutMarginsGuide.leadingAnchor,
        constant: -NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("activeGuidance.wide.bottomSheet.leading"),
      bottomSheet.trailingAnchor.constraint(
        equalTo: newState.turnCard.layoutMarginsGuide.trailingAnchor
      ).withIdentifier("activeGuidance.wide.bottomSheet.trailing"),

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
        equalTo: bottomSheet.trailingAnchor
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

    let elements = AdaptiveUIElements(
      nonWideElements: nonWideElements,
      wideElements: wideElements,
      nonWideBottomSheetTopConstraint: nonWideBottomSheetTopConstraint,
      wideBottomSheetTopConstraint: wideBottomSheetTopConstraint)

    elements.activate(isWideMode: isWideMode)
    self.activeGuidanceElements = elements
  }

  public func stopGuidance(
    navMap: GMSMapView, newState: NavigationReadyUIState, oldState: ActiveGuidanceUIState
  ) {
    let currentOffset = bottomSheetTopConstraint?.constant
    activeGuidanceElements?.deactivate()
    self.activeGuidanceElements = nil

    self.isWideMode = newState.wideMode
    if let readyElements = navigationReadyElements {
      readyElements.activate(isWideMode: isWideMode)
      readyElements.bottomSheetTopConstraint(isWideMode: isWideMode).constant =
      currentOffset ?? -defaultDetent
    }
  }

  public func showPrompt(navMap: GMSMapView, newPrompt: NavigationPromptView) {
    self.currentPrompt = newPrompt

    // Target detent: lowest detent for the current orientation.
    let targetOffset = -defaultDetent

    newPrompt.roundedCorners = .all

    // Layer the prompt in front of turnCard, but behind bottomSheet so it emerges cleanly from below.
    navMap.insertSubview(newPrompt, belowSubview: bottomSheet)

    // Initial constraint: tuck prompt behind the bottom sheet.
    let promptBottomConstraint = newPrompt.bottomAnchor.constraint(
      equalTo: bottomSheet.topAnchor,
      constant: newPrompt.bounds.height + NavigationStyleValues.headerTopPadding
    ).withIdentifier("prompt.bottom")
    self.promptBottomConstraint = promptBottomConstraint

    let promptLeadingConstraint = newPrompt.leadingAnchor.constraint(
      equalTo: navMap.leadingAnchor
    ).withIdentifier("prompt.leading")

    var constraints = [promptBottomConstraint, promptLeadingConstraint]

    // Push map contents up so Google Logo and non-wide content stay above the prompt.
    let guideConstraint = mapContentsBottomGuide.bottomAnchor.constraint(
      lessThanOrEqualTo: newPrompt.topAnchor
    ).withIdentifier("mapContentsBottomGuide.bottom.abovePrompt")
    constraints.append(guideConstraint)

    self.promptConstraints = constraints
    NSLayoutConstraint.activate(constraints)
    navMap.layoutIfNeeded()

    // Animate bottom sheet to lowest detent and slide prompt up simultaneously.
    viewAnimator.animate(
      withDuration: Self.promptAnimationDuration, delay: 0,
      options: [.beginFromCurrentState, .curveEaseOut],
      animations: {
        self.bottomSheetTopConstraint?.constant = targetOffset
        promptBottomConstraint.constant = -NavigationStyleValues.headerTopPadding
        navMap.layoutIfNeeded()
      }, completion: nil)
  }

  public func hidePrompt(navMap: GMSMapView, oldPrompt: NavigationPromptView) {
    guard let promptBottomConstraint else { return }

    let constraintsToDeactivate = self.promptConstraints
    self.promptBottomConstraint = nil
    self.promptConstraints.removeAll()
    self.currentPrompt = nil

    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptBottomConstraint.constant =
      oldPrompt.bounds.height + NavigationStyleValues.headerTopPadding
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
    guard isWideMode != newState.wideMode else { return }

    let currentOffset = bottomSheetTopConstraint?.constant ?? 0
    self.isWideMode = newState.wideMode

    let targetDetent = -bottomSheet.closestDetent(
      to: currentOffset, in: navMap, detents: currentDetents)

    if let guidanceElements = activeGuidanceElements {
      guidanceElements.activate(isWideMode: isWideMode)
      if currentPrompt != nil {
        NSLayoutConstraint.activate(promptConstraints)
      }
      guidanceElements.bottomSheetTopConstraint(isWideMode: isWideMode).constant = targetDetent
    } else if let readyElements = navigationReadyElements {
      readyElements.activate(isWideMode: isWideMode)
      readyElements.bottomSheetTopConstraint(isWideMode: isWideMode).constant = targetDetent
    }

    // Keep readyElements top constraint in sync while guidance is active.
    if activeGuidanceElements != nil, let readyElements = navigationReadyElements {
      readyElements.bottomSheetTopConstraint(isWideMode: isWideMode).constant = targetDetent
    }

    // Ensure active prompt remains properly layered across orientation changes.
    if let currentPrompt {
      navMap.insertSubview(currentPrompt, belowSubview: bottomSheet)
    }
  }

  // MARK: - Pan Gesture Handling

  /// Gesture recognizer for dragging the bottom sheet.
  private lazy var bottomSheetPanGesture: UIPanGestureRecognizer = {
    let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
    gesture.minimumNumberOfTouches = 1
    gesture.maximumNumberOfTouches = 1
    gesture.delegate = self
    return gesture
  }()

  /// Moves the bottom sheet with the user's finger, and snaps it to the closest detent when the
  /// gesture ends.
  @objc func handlePanGesture(_ gestureRecognizer: UIPanGestureRecognizer) {
    guard let navMap = currentElements?.navMap else { return }

    let translation = gestureRecognizer.translation(in: navMap)
    switch gestureRecognizer.state {
    case .began:
      bottomSheetTopConstraintInitialOffset = bottomSheetTopConstraint?.constant ?? 0
    case .changed:
      let newTopOffset = bottomSheetTopConstraintInitialOffset + translation.y
      bottomSheetTopConstraint?.constant = newTopOffset
    case .ended:
      let newTopOffset = bottomSheetTopConstraintInitialOffset + translation.y
      let detentTopOffset = -bottomSheet.closestDetent(
        to: newTopOffset, in: navMap, detents: currentDetents)
      animateBottomSheetToDetent(to: detentTopOffset, in: navMap)
    default:
      animateBottomSheetToDetent(to: bottomSheetTopConstraintInitialOffset, in: navMap)
    }
  }

  private func animateBottomSheetToDetent(to topOffset: CGFloat, in navMap: GMSMapView) {
    guard let bottomSheetTopConstraint else { return }
    viewAnimator.animate(
      withDuration: Self.bottomSheetAnimationDuration, delay: 0,
      options: [.beginFromCurrentState, .curveEaseOut],
      animations: {
        bottomSheetTopConstraint.constant = topOffset
        navMap.layoutIfNeeded()
      }, completion: nil)
  }
}

// MARK: - UIGestureRecognizerDelegate

extension BottomSheetLandscapeLayoutDelegate: UIGestureRecognizerDelegate {
  public func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
  ) -> Bool {
    return otherGestureRecognizer.view is GMSMapView
  }
}

// MARK: - SampleLayoutDelegate

extension BottomSheetLandscapeLayoutDelegate: SampleLayoutDelegate {
  public var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    return .all
  }

  public var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
    return .portrait
  }
}
