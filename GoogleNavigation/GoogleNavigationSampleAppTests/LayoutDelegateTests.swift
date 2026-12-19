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

/// Synchronous test double for `ViewAnimator` that executes animation and completion closures
/// immediately and records every call.
@MainActor
private final class MockViewAnimator: ViewAnimator {
  struct RecordedCall {
    let duration: TimeInterval
    let delay: TimeInterval
    let options: UIView.AnimationOptions
  }

  private(set) var calls: [RecordedCall] = []

  func animate(
    withDuration duration: TimeInterval,
    delay: TimeInterval,
    options: UIView.AnimationOptions,
    animations: @escaping () -> Void,
    completion: ((Bool) -> Void)?
  ) {
    calls.append(RecordedCall(duration: duration, delay: delay, options: options))
    animations()
    completion?(true)
  }
}

@Suite("Custom Layout Delegates, BottomSheet & ViewAnimator")
@MainActor
struct LayoutDelegateTests {
  @Test("ViewAnimator convenience overloads forward default delay and options")
  func viewAnimatorDefaultOverloads() {
    let animator = MockViewAnimator()
    var animated = false
    var completed = false

    animator.animate(withDuration: 0.3) {
      animated = true
    }
    animator.animate(withDuration: 0.4) {
      animated = true
    } completion: { finished in
      completed = finished
    }

    #expect(animated)
    #expect(completed)
    #expect(animator.calls.count == 2)
    #expect(animator.calls[0].duration == 0.3)
    #expect(animator.calls[0].delay == 0)
    #expect(animator.calls[0].options.isEmpty)
    #expect(animator.calls[1].duration == 0.4)
    #expect(UIKitViewAnimator.shared === UIKitViewAnimator.shared)
  }

  @Test("BottomSheet closestDetent snaps to nearest explicit or full-height detent")
  func bottomSheetClosestDetent() {
    let sheet = BottomSheet()
    let container = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))

    #expect(BottomSheet.explicitDetents == [150, 250, 500])
    #expect(BottomSheet.defaultDetent == 150)
    #expect(sheet.tag == 1333)
    #expect(sheet.grabberView.tag == 1334)
    #expect(sheet.grabberView.superview === sheet)

    // Near or below lowest detent (150)
    #expect(sheet.closestDetent(to: -50, in: container) == 150)
    #expect(sheet.closestDetent(to: -150, in: container) == 150)
    #expect(sheet.closestDetent(to: -199, in: container) == 150)

    // Near middle detent (250)
    #expect(sheet.closestDetent(to: -201, in: container) == 250)
    #expect(sheet.closestDetent(to: -370, in: container) == 250)

    // Near high detent (500)
    #expect(sheet.closestDetent(to: -380, in: container) == 500)
    #expect(sheet.closestDetent(to: -650, in: container) == 500)

    // Near implicit full-height detent (844)
    #expect(sheet.closestDetent(to: -750, in: container) == 844)
    #expect(sheet.closestDetent(to: -900, in: container) == 844)

    // Custom landscape detents
    let landscapeDetents: [CGFloat] = [100, 220]
    let landscapeContainer = UIView(frame: CGRect(x: 0, y: 0, width: 844, height: 390))
    #expect(sheet.closestDetent(to: -110, in: landscapeContainer, detents: landscapeDetents) == 100)
    #expect(sheet.closestDetent(to: -200, in: landscapeContainer, detents: landscapeDetents) == 220)
    #expect(sheet.closestDetent(to: -350, in: landscapeContainer, detents: landscapeDetents) == 390)
  }

  @Test("Layout delegates report expected orientation preferences via SampleLayoutDelegate")
  func layoutDelegateOrientations() {
    let animator = MockViewAnimator()
    let minimal = MinimalLayoutDelegate(viewAnimator: animator)
    let full = FullLayoutDelegate(viewAnimator: animator)
    let bottomSheet = BottomSheetLayoutDelegate(viewAnimator: animator)
    let bottomSheetLandscape = BottomSheetLandscapeLayoutDelegate(viewAnimator: animator)

    #expect(minimal.supportedInterfaceOrientations == [.portrait, .portraitUpsideDown])
    #expect(minimal.preferredInterfaceOrientationForPresentation == .portrait)

    #expect(full.supportedInterfaceOrientations == .all)
    #expect(full.preferredInterfaceOrientationForPresentation == .portrait)

    #expect(bottomSheet.supportedInterfaceOrientations == [.portrait, .portraitUpsideDown])
    #expect(bottomSheet.preferredInterfaceOrientationForPresentation == .portrait)

    #expect(bottomSheetLandscape.supportedInterfaceOrientations == .all)
    #expect(bottomSheetLandscape.preferredInterfaceOrientationForPresentation == .portrait)

    // Verify BasicNavigationViewController and OrientationNavigationController forward orientations.
    let minimalVC = BasicNavigationViewController(customLayoutDelegate: minimal)
    let navController = OrientationNavigationController(rootViewController: minimalVC)
    #expect(minimalVC.supportedInterfaceOrientations == [.portrait, .portraitUpsideDown])
    #expect(navController.supportedInterfaceOrientations == [.portrait, .portraitUpsideDown])
    #expect(navController.preferredInterfaceOrientationForPresentation == .portrait)
  }

  @Test("Bottom sheet delegates allow simultaneous gesture recognition only with GMSMapView")
  func bottomSheetSimultaneousGestures() {
    let animator = MockViewAnimator()
    let portraitDelegate = BottomSheetLayoutDelegate(viewAnimator: animator)
    let landscapeDelegate = BottomSheetLandscapeLayoutDelegate(viewAnimator: animator)

    let panGesture = UIPanGestureRecognizer()
    let mapOptions = GMSMapViewOptions()
    mapOptions.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
    let mapView = GMSMapView(options: mapOptions)
    let mapGesture = UIGestureRecognizer()
    mapView.addGestureRecognizer(mapGesture)

    let plainView = UIView()
    let plainGesture = UIGestureRecognizer()
    plainView.addGestureRecognizer(plainGesture)

    #expect(
      portraitDelegate.gestureRecognizer(panGesture, shouldRecognizeSimultaneouslyWith: mapGesture))
    #expect(
      !portraitDelegate.gestureRecognizer(
        panGesture, shouldRecognizeSimultaneouslyWith: plainGesture))
    #expect(
      landscapeDelegate.gestureRecognizer(panGesture, shouldRecognizeSimultaneouslyWith: mapGesture)
    )
    #expect(
      !landscapeDelegate.gestureRecognizer(
        panGesture, shouldRecognizeSimultaneouslyWith: plainGesture))
  }

  @Test("NavigationUIElements activates and deactivates views and constraints cleanly")
  func navigationUIElementsLifecycle() {
    let mapOptions = GMSMapViewOptions()
    mapOptions.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
    let mapView = GMSMapView(options: mapOptions)
    let overlayA = UIView()
    let overlayB = UIView()
    overlayA.translatesAutoresizingMaskIntoConstraints = false
    overlayB.translatesAutoresizingMaskIntoConstraints = false

    let elements = NavigationUIElements(
      navMap: mapView,
      buttons: [],
      topLevelViews: [overlayA, overlayB])

    #expect(overlayA.superview === mapView)
    #expect(overlayB.superview === mapView)
    #expect(elements.buttonsStackView.superview === mapView)

    let widthConstraint = overlayA.widthAnchor.constraint(equalToConstant: 120)
      .withIdentifier("test.overlayA.width")
      .withPriority(.defaultHigh)
    #if DEBUG
      #expect(widthConstraint.identifier == "test.overlayA.width")
    #endif
    #expect(widthConstraint.priority == .defaultHigh)

    elements.constraints = [widthConstraint]
    elements.activate()
    #expect(widthConstraint.isActive)

    elements.deactivate()
    #expect(!widthConstraint.isActive)
    #expect(overlayA.superview == nil)
    #expect(overlayB.superview == nil)
    #expect(elements.buttonsStackView.superview == nil)
  }

  @Test("CACornerMask.all includes all four corners")
  func cornerMaskAll() {
    let all = CACornerMask.all
    #expect(all.contains(.layerMinXMinYCorner))
    #expect(all.contains(.layerMaxXMinYCorner))
    #expect(all.contains(.layerMinXMaxYCorner))
    #expect(all.contains(.layerMaxXMaxYCorner))
  }
}
