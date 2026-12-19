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

import UIKit
import XCTest

@testable import GoogleNavigationSampleApp

@MainActor
final class LifecycleLeakTests: XCTestCase {
  func testBaseSampleViewControllerDeallocatesAfterKeyboardLifecycle() {
    weak var weakController: BaseSampleViewController?

    autoreleasepool {
      let controller = BaseSampleViewController()
      weakController = controller
      controller.loadViewIfNeeded()

      // Calling viewWillAppear twice verifies duplicate observer registration is guarded.
      controller.viewWillAppear(false)
      controller.viewWillAppear(false)

      let userInfo: [AnyHashable: Any] = [
        UIResponder.keyboardFrameEndUserInfoKey: NSValue(
          cgRect: CGRect(x: 0, y: 500, width: 390, height: 300)),
        UIResponder.keyboardAnimationDurationUserInfoKey: 0.0,
        UIResponder.keyboardAnimationCurveUserInfoKey: UIView.AnimationCurve.easeInOut.rawValue,
      ]
      NotificationCenter.default.post(
        name: UIResponder.keyboardWillShowNotification, object: nil, userInfo: userInfo)
      NotificationCenter.default.post(
        name: UIResponder.keyboardWillHideNotification, object: nil, userInfo: userInfo)

      controller.viewWillDisappear(false)
    }

    XCTAssertNil(weakController, "BaseSampleViewController leaked after viewWillDisappear")
  }

  func testSampleListViewControllerDeallocatesCleanly() {
    weak var weakController: SampleListViewController?

    autoreleasepool {
      let controller = SampleListViewController()
      weakController = controller
      controller.loadViewIfNeeded()
      controller.viewWillAppear(false)
      controller.viewWillDisappear(false)
    }

    XCTAssertNil(weakController, "SampleListViewController leaked")
  }

  func testDirectionsListViewControllerDeallocatesCleanly() {
    weak var weakController: DirectionsListViewController?

    autoreleasepool {
      let controller = DirectionsListViewController()
      weakController = controller
      controller.loadViewIfNeeded()
      controller.viewWillAppear(false)
      controller.viewWillDisappear(false)
    }

    XCTAssertNil(weakController, "DirectionsListViewController leaked")
  }

  func testBasicNavigationViewControllerAndCustomLayoutDelegateDeallocateCleanly() {
    weak var weakController: BasicNavigationViewController?
    weak var weakDelegate: BottomSheetLayoutDelegate?

    autoreleasepool {
      let delegate = BottomSheetLayoutDelegate()
      let controller = BasicNavigationViewController(customLayoutDelegate: delegate)
      weakDelegate = delegate
      weakController = controller
    }

    XCTAssertNil(weakController, "BasicNavigationViewController leaked")
    XCTAssertNil(weakDelegate, "BottomSheetLayoutDelegate leaked")
  }

  func testNavDemoSwitchDeallocatesAndTogglesState() {
    final class SwitchTarget: NSObject {
      @objc func valueChanged(_ sender: UISwitch) {}
    }

    weak var weakSwitch: NavDemoSwitch?

    autoreleasepool {
      let target = SwitchTarget()
      let demoSwitch = NavDemoSwitch(
        title: "Avoid tolls",
        initialState: true,
        onValueChanged: (target: target, action: #selector(SwitchTarget.valueChanged(_:))))
      weakSwitch = demoSwitch

      XCTAssertTrue(demoSwitch.isOn)
      demoSwitch.isOn = false
      XCTAssertFalse(demoSwitch.isOn)

      demoSwitch.isEnabled = false
      XCTAssertFalse(demoSwitch.isEnabled)
      demoSwitch.isEnabled = true
      XCTAssertTrue(demoSwitch.isEnabled)
    }

    XCTAssertNil(weakSwitch, "NavDemoSwitch leaked")
  }
}
