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

/// Runs the view animations requested by the sample layout delegates.
///
/// The methods of this protocol are workalikes for the `UIView` class methods of the same names;
/// consult Apple's documentation for `UIView` for details. `UIKitViewAnimator` is the production
/// implementation, which simply calls those `UIView` class methods. Tests can supply their own
/// implementation in order to control when the animation and completion blocks run.
@MainActor public protocol ViewAnimator {
  /// Animates changes to one or more views using the specified duration, delay, options, and
  /// completion handler.
  func animate(
    withDuration duration: TimeInterval,
    delay: TimeInterval,
    options: UIView.AnimationOptions,
    animations: @escaping () -> Void,
    completion: ((Bool) -> Void)?)
}

extension ViewAnimator {
  /// Animates changes to one or more views using the specified duration and completion handler.
  ///
  /// Like the `UIView` class method of the same name, this runs the animations immediately with
  /// no delay and the default options.
  public func animate(
    withDuration duration: TimeInterval,
    animations: @escaping () -> Void,
    completion: ((Bool) -> Void)?
  ) {
    animate(
      withDuration: duration, delay: 0, options: [], animations: animations,
      completion: completion)
  }

  /// Animates changes to one or more views using the specified duration, without a completion
  /// handler.
  ///
  /// Like the `UIView` class method of the same name, this runs the animations immediately with
  /// no delay and the default options.
  public func animate(withDuration duration: TimeInterval, animations: @escaping () -> Void) {
    animate(withDuration: duration, animations: animations, completion: nil)
  }
}

