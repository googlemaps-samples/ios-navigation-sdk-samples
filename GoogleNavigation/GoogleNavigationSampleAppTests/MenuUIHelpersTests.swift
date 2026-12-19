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

private final class ToolbarActionRecorder: NSObject {
  var doneCount = 0
  var cancelCount = 0

  @objc func handleDone() {
    doneCount += 1
  }

  @objc func handleCancel() {
    cancelCount += 1
  }
}

@Suite("MenuUIHelpers & UITextField Toolbar")
@MainActor
struct MenuUIHelpersTests {
  @Test("addDoneCancelToolbar wires onDone and onCancel to their respective buttons")
  func doneCancelToolbarHandlersAreNotSwapped() throws {
    let textField = MenuUIHelpers.makeTextField(placeholder: "Distance", keyboardType: .numberPad)
    let recorder = ToolbarActionRecorder()

    textField.addDoneCancelToolbar(
      onDone: (target: recorder, action: #selector(ToolbarActionRecorder.handleDone)),
      onCancel: (target: recorder, action: #selector(ToolbarActionRecorder.handleCancel)))

    let toolbar = try #require(textField.inputAccessoryView as? UIToolbar)
    let items = try #require(toolbar.items)

    let cancelItem = try #require(items.first { $0.title == "Cancel" })
    let doneItem = try #require(items.first { $0.title == "Done" })

    #expect(cancelItem.target as AnyObject? === recorder)
    #expect(cancelItem.action == #selector(ToolbarActionRecorder.handleCancel))
    #expect(doneItem.target as AnyObject? === recorder)
    #expect(doneItem.action == #selector(ToolbarActionRecorder.handleDone))

    if let cancelAction = cancelItem.action {
      _ = recorder.perform(cancelAction)
    }
    #expect(recorder.cancelCount == 1)
    #expect(recorder.doneCount == 0)

    if let doneAction = doneItem.action {
      _ = recorder.perform(doneAction)
    }
    #expect(recorder.cancelCount == 1)
    #expect(recorder.doneCount == 1)
  }

  @Test("addDoneCancelToolbar falls back to textField self-targets when handlers are nil")
  func doneCancelToolbarDefaultHandlers() throws {
    let textField = MenuUIHelpers.makeTextField()
    textField.addDoneCancelToolbar()

    let toolbar = try #require(textField.inputAccessoryView as? UIToolbar)
    let items = try #require(toolbar.items)
    let cancelItem = try #require(items.first { $0.title == "Cancel" })
    let doneItem = try #require(items.first { $0.title == "Done" })

    #expect(cancelItem.target as AnyObject? === textField)
    #expect(cancelItem.action != nil)
    #expect(doneItem.target as AnyObject? === textField)
    #expect(doneItem.action != nil)
    #expect(cancelItem.action != doneItem.action)
  }

  @Test("MenuUIHelpers factories configure views consistently")
  func menuFactoryHelpers() throws {
    let label = MenuUIHelpers.makeLabel(text: "Hello", numberOfLines: 2)
    #expect(label.text == "Hello")
    #expect(label.numberOfLines == 2)
    #expect(label.adjustsFontSizeToFitWidth)

    let recorder = ToolbarActionRecorder()
    let button = MenuUIHelpers.makeMenuButton(
      title: "Start",
      onTouchUpInside: (target: recorder, action: #selector(ToolbarActionRecorder.handleDone)))
    #expect(button.title(for: .normal) == "Start")
    let actions = button.actions(forTarget: recorder, forControlEvent: .touchUpInside)
    #expect(actions == ["handleDone"])

    let untitledControl = MenuUIHelpers.makeSegmentedControl(
      segmentTitles: ["One", "Two"],
      onValueChanged: (target: recorder, action: #selector(ToolbarActionRecorder.handleDone)),
      selectedSegmentIndex: 1)
    let segmented = try #require(untitledControl as? UISegmentedControl)
    #expect(segmented.numberOfSegments == 2)
    #expect(segmented.selectedSegmentIndex == 1)

    let titledContainer = MenuUIHelpers.makeSegmentedControl(
      title: "Mode",
      segmentTitles: ["A", "B"],
      onValueChanged: (target: recorder, action: #selector(ToolbarActionRecorder.handleDone)))
    let stack = try #require(titledContainer as? UIStackView)
    #expect(stack.axis == .vertical)
    #expect(stack.arrangedSubviews.count == 2)
    #expect((stack.arrangedSubviews[0] as? UILabel)?.text == "Mode")
    #expect(stack.arrangedSubviews[1] is UISegmentedControl)

    let textField = MenuUIHelpers.makeTextField(placeholder: "Miles", keyboardType: .decimalPad)
    #expect(textField.placeholder == "Miles")
    #expect(textField.keyboardType == .decimalPad)
    #expect(textField.borderStyle == .roundedRect)
  }
}
