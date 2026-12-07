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

/// Layout delegate samples use this protocol to provide their orientation preferences.
///
/// For documentation see the methods of the same name on UIViewController.
@MainActor public protocol SampleLayoutDelegate {
  var supportedInterfaceOrientations: UIInterfaceOrientationMask { get }
  var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { get }
}

