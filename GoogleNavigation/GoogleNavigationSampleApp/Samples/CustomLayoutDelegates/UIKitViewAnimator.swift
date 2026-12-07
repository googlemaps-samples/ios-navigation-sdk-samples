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

/// The production implementation of `ViewAnimator`, which simply calls the corresponding
/// `UIView` class methods.
///
/// Use the common instance `shared` rather than creating new instances.
@MainActor public final class UIKitViewAnimator: ViewAnimator {
  /// The common instance of `UIKitViewAnimator`.
  ///
  /// Like all Swift static stored properties, this is initialized lazily on first access, so no
  /// instance is created unless `shared` is used.
  public static let shared = UIKitViewAnimator()

  private init() {}

  public func animate(
    withDuration duration: TimeInterval,
    delay: TimeInterval,
    options: UIView.AnimationOptions,
    animations: @escaping () -> Void,
    completion: ((Bool) -> Void)?
  ) {
    UIView.animate(
      withDuration: duration, delay: delay, options: options, animations: animations,
      completion: completion)
  }
}


