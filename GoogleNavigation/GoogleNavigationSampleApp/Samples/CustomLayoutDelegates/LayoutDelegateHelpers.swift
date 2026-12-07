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

extension NSLayoutConstraint {
  /// Fluent-style function for adding a debug-only identifier to a constraint.
  public func withIdentifier(_ identifier: String) -> NSLayoutConstraint {
    #if DEBUG
      self.identifier = identifier
    #endif  // DEBUG
    return self
  }

  /// Fluent-style function for setting a priority on a constraint.
  public func withPriority(_ priority: UILayoutPriority) -> NSLayoutConstraint {
    self.priority = priority
    return self
  }
}

/// A structure that holds the views and constraints for a state of the navigation UI.
@MainActor public class NavigationUIElements {
  /// The stack view that `buttons` will be added to when this object is activated.
  public let buttonsStackView: GMSNavigationHidingStackView

  /// The constraints that will be activated when this object is activated and deactivated when
  /// this object is deactivated. The caller must create these constraints after the object is
  /// initialized, assign them to this property, and then call `activate()`.
  public var constraints: [NSLayoutConstraint] = []

  unowned public let navMap: GMSMapView
  private let buttons: [UIView]
  private let topLevelViews: [UIView]

  // Initializes an Elements structure. `constraints` must be set after the initializer is called
  // because the constraints cannot be created until after the views are added to the view
  // hierarchy.
  public init(navMap: GMSMapView, buttons: [NavigationUIButton], topLevelViews: [UIView]) {
    self.navMap = navMap
    self.buttons = buttons.map { $0.view }
    buttonsStackView = GMSNavigationHidingStackView(position: .bottom, alignment: .trailing)
    self.topLevelViews = topLevelViews
    // Call activate() to add the views to their superviews so that the caller can then create
    // and activate the constraints.
    activate()
  }

  public func activate() {
    topLevelViews.forEach { navMap.addSubview($0) }
    buttonsStackView.arrangedSubviews = buttons
    navMap.addSubview(buttonsStackView)
    constraints.forEach { $0.isActive = true }
  }

  public func deactivate() {
    constraints.forEach { $0.isActive = false }
    buttonsStackView.removeFromSuperview()
    buttonsStackView.arrangedSubviews = []
    topLevelViews.forEach { $0.removeFromSuperview() }
  }

}
