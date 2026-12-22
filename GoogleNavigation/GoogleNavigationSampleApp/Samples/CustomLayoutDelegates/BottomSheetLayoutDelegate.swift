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

extension CACornerMask {
  static var all: CACornerMask {
    return [
      .layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner,
    ]
  }
}
/// A portrait-only layout delegate showing how to create an application-specific bottom sheet.
@MainActor public final class BottomSheetLayoutDelegate: NSObject, NavigationLayoutDelegate {
  /// Duration of the animations that slide a prompt on and off of the screen.
  private static let promptAnimationDuration: TimeInterval = 0.4

  /// Duration of the animation that snaps the bottom sheet to a detent.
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

  private var navigationReadyElements: NavigationUIElements?
  private var activeGuidanceElements: NavigationUIElements?
  private var elements: NavigationUIElements? { return activeGuidanceElements ?? navigationReadyElements }

  /// Constraints that should be included in both navigation ready and active guidance states.
  private var allModeConstraints: [NSLayoutConstraint] = []

  private var promptBottomConstraint: NSLayoutConstraint?
  private lazy var bottomSheet: BottomSheet = BottomSheet()
  private var navigationReadyBottomSheetTopConstraint: NSLayoutConstraint?
  private var activeGuidanceBottomSheetTopConstraint: NSLayoutConstraint?
  private var bottomSheetTopConstraint: NSLayoutConstraint? {
    return activeGuidanceBottomSheetTopConstraint ?? navigationReadyBottomSheetTopConstraint
  }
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
      topLevelViews: [newState.googleLogo, newState.viewport, bottomSheet])
    bottomSheet.grabberView.addGestureRecognizer(bottomSheetPanGesture)

    let navigationReadyBottomSheetTopConstraint = bottomSheet.topAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: -BottomSheet.defaultDetent
    ).withIdentifier("navigationReady.bottomSheet.top")

    navMap.addLayoutGuide(mapContentsBottomGuide)

    allModeConstraints = [
      bottomSheet.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor,
        constant: NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("bottomSheet.leading"),
      bottomSheet.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor,
        constant: -NavigationStyleValues.headerFooterHorizontalPadding
      ).withIdentifier("bottomSheet.trailing"),

      mapContentsBottomGuide.heightAnchor.constraint(
        equalToConstant: 0
      ).withIdentifier("mapContentsBottomGuide.height"),
      mapContentsBottomGuide.topAnchor.constraint(
        equalTo: navMap.bottomAnchor
      ).withPriority(.defaultLow).withIdentifier("mapContentsBottomGuide.bottom.lowPriority"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: bottomSheet.topAnchor
      ).withIdentifier("mapContentsBottomGuide.bottom.aboveBottomSheet"),

      newState.googleLogo.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("googleLogo.leading"),
      newState.googleLogo.bottomAnchor.constraint(equalTo: mapContentsBottomGuide.topAnchor)
        .withIdentifier("googleLogo.bottom"),

      newState.viewport.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("viewport.leading"),
      newState.viewport.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("viewport.trailing"),
      newState.viewport.bottomAnchor.constraint(equalTo: mapContentsBottomGuide.topAnchor)
        .withIdentifier("viewport.bottom"),
    ]

    elements.constraints =
    allModeConstraints + [
      navigationReadyBottomSheetTopConstraint,

      elements.buttonsStackView.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("navigationReady.buttons.trailing"),
      elements.buttonsStackView.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      ).withIdentifier("navigationReady.buttons.bottom"),
      elements.buttonsStackView.topAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.topAnchor
      ).withIdentifier("navigationReady.buttons.top"),

      newState.viewport.topAnchor.constraint(equalTo: navMap.safeAreaLayoutGuide.topAnchor)
        .withIdentifier("navigationReady.viewport.top"),
    ]
    elements.activate()
    self.navigationReadyElements = elements
    self.navigationReadyBottomSheetTopConstraint = navigationReadyBottomSheetTopConstraint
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
    navigationReadyElements?.deactivate()

    // Set up elements to record all views/constraints for active guidance state.
    let elements = NavigationUIElements(
      navMap: navMap,
      buttons: newState.buttons,
      topLevelViews: [
        newState.turnCard, newState.viewport, newState.googleLogo, bottomSheet,
      ])

    let activeGuidanceBottomSheetTopConstraint = bottomSheet.topAnchor.constraint(
      equalTo: navMap.bottomAnchor,
      constant: navigationReadyBottomSheetTopConstraint?.constant ?? -BottomSheet.defaultDetent
    ).withIdentifier("activeGuidance.bottomSheet.top")

    elements.constraints =
    allModeConstraints + [
      newState.turnCard.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("activeGuidance.turnCard.leading"),
      newState.turnCard.topAnchor.constraint(equalTo: navMap.safeAreaLayoutGuide.topAnchor)
        .withIdentifier("activeGuidance.turnCard.top"),

      activeGuidanceBottomSheetTopConstraint,

      elements.buttonsStackView.trailingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.trailingAnchor
      ).withIdentifier("activeGuidance.buttons.trailing"),
      elements.buttonsStackView.topAnchor.constraint(equalTo: newState.turnCard.bottomAnchor)
        .withIdentifier("activeGuidance.buttons.top"),
      elements.buttonsStackView.bottomAnchor.constraint(
        equalTo: mapContentsBottomGuide.topAnchor
      )
      .withIdentifier("activeGuidance.buttons.bottom"),

      newState.viewport.topAnchor.constraint(equalTo: newState.turnCard.bottomAnchor)
        .withIdentifier("activeGuidance.viewport.top"),
    ]
    elements.activate()
    self.activeGuidanceElements = elements
    self.activeGuidanceBottomSheetTopConstraint = activeGuidanceBottomSheetTopConstraint
  }

  public func stopGuidance(
    navMap: GMSMapView, newState: NavigationReadyUIState, oldState: ActiveGuidanceUIState
  ) {
    guard let activeGuidanceElements, let navigationReadyElements else { return }
    let bottomSheetTopOffset = bottomSheetTopConstraint?.constant ?? 0
    activeGuidanceElements.deactivate()
    self.activeGuidanceElements = nil
    self.activeGuidanceBottomSheetTopConstraint = nil
    navigationReadyElements.activate()
    bottomSheetTopConstraint?.constant = bottomSheetTopOffset
  }

  public func showPrompt(navMap: GMSMapView, newPrompt: NavigationPromptView) {
    // Collapse the bottom sheet to its lowest detent if it's not already there.
    animateBottomSheetToDetent(to: -BottomSheet.explicitDetents[0], in: navMap)

    newPrompt.roundedCorners = .all
    // Insert the prompt below the bottom sheet, so that the prompt appears to slide up from the
    // behind it
    navMap.insertSubview(newPrompt, belowSubview: bottomSheet)

    let promptTopTemporaryConstraint = newPrompt.topAnchor.constraint(
      equalTo: navMap.bottomAnchor, constant: -BottomSheet.explicitDetents[0]
    ).withIdentifier("prompt.top.temporary")
    NSLayoutConstraint.activate([
      promptTopTemporaryConstraint,
      newPrompt.leadingAnchor.constraint(
        equalTo: navMap.safeAreaLayoutGuide.leadingAnchor
      ).withIdentifier("prompt.leading"),
      mapContentsBottomGuide.bottomAnchor.constraint(
        lessThanOrEqualTo: newPrompt.topAnchor
      ).withIdentifier("mapContentsBottomGuide.bottom.abovePrompt"),
    ])
    // Run a layout pass to get the prompt in its initial position below the screen.
    navMap.layoutIfNeeded()

    let promptBottomFinalConstraint = newPrompt.bottomAnchor.constraint(
      equalTo: bottomSheet.topAnchor, constant: -NavigationStyleValues.headerTopPadding
    ).withIdentifier("prompt.bottom")
    self.promptBottomConstraint = promptBottomFinalConstraint
    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptTopTemporaryConstraint.isActive = false
      promptBottomFinalConstraint.isActive = true
      navMap.layoutIfNeeded()
    }
  }

  public func hidePrompt(navMap: GMSMapView, oldPrompt: NavigationPromptView) {
    guard let promptBottomConstraint else { return }
    let promptTopTemporaryConstraint = oldPrompt.topAnchor.constraint(
      equalTo: navMap.bottomAnchor, constant: -BottomSheet.explicitDetents[0]
    ).withIdentifier("prompt.top.temporary")
    viewAnimator.animate(withDuration: Self.promptAnimationDuration) {
      promptBottomConstraint.isActive = false
      promptTopTemporaryConstraint.isActive = true
      navMap.layoutIfNeeded()
    } completion: { _ in
      promptTopTemporaryConstraint.isActive = false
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

  // MARK: - Pan Gesture Handling

  /// Gesture recognizer for dragging the bottom sheet.
  private lazy var bottomSheetPanGesture: UIPanGestureRecognizer = {
    let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
    gesture.minimumNumberOfTouches = 1
    gesture.maximumNumberOfTouches = 1
    gesture.delegate = self
    return gesture
  }()

  /// Records the bottom sheet's offset at the time a drag gesture begins.
  private var bottomSheetTopConstraintInitialOffset: CGFloat = 0

  /// Moves the bottom sheet with the user's finger, and snaps it to the closest detent when the
  /// gesture ends.
  @objc func handlePanGesture(_ gestureRecognizer: UIPanGestureRecognizer) {
    guard let navMap = elements?.navMap else { return }

    // Get the changes in the X and Y directions relative to the bottom sheet's coordinate space.
    // the superview's coordinate space.
    let translation = gestureRecognizer.translation(in: navMap)
    switch gestureRecognizer.state {
    case .began:
      // Save the view's original position. Note this offset will be negative.
      bottomSheetTopConstraintInitialOffset = bottomSheetTopConstraint?.constant ?? 0
    case .changed:
      // Add the Y translation to the view's original position.
      let newTopOffset = bottomSheetTopConstraintInitialOffset + translation.y
      bottomSheetTopConstraint?.constant = newTopOffset
    case .ended:
      // Find the closest detent to the final drag position and animate the snap to it.
      let newTopOffset = bottomSheetTopConstraintInitialOffset + translation.y
      let detentTopOffset = -bottomSheet.closestDetent(to: newTopOffset, in: navMap)
      animateBottomSheetToDetent(to: detentTopOffset, in: navMap)
    default:
      // On cancellation, return the piece to its original location.
      animateBottomSheetToDetent(to: bottomSheetTopConstraintInitialOffset, in: navMap)
    }
  }

  /// Animates the bottom sheet to the given detent.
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

// Allows the bottom sheet's pan gesture to coexist with GMSMapView's gesture recognizers.
extension BottomSheetLayoutDelegate: UIGestureRecognizerDelegate {
  public func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
  ) -> Bool {
    return otherGestureRecognizer.view is GMSMapView
  }
}

// This minimal sample only supports portrait orientation.
extension BottomSheetLayoutDelegate: SampleLayoutDelegate {
  public var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    return [.portrait, .portraitUpsideDown]
  }

  public var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
    return .portrait
  }
}
