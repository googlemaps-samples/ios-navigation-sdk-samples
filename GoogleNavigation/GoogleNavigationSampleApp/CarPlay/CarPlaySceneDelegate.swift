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

import CarPlay
import UIKit

/// The scene delegate for the app's CarPlay scene.
///
/// This class is referenced by name from the `UIApplicationSceneManifest` in Info.plist. The
/// explicit Objective-C name keeps that reference independent of the Swift module name, which
/// differs between the Xcode and Blaze builds.
@objc(CarPlaySceneDelegate)
class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

  private var interfaceController: CPInterfaceController?

  func templateApplicationScene(
    _ templateApplicationScene: CPTemplateApplicationScene,
    didConnect interfaceController: CPInterfaceController, to window: CPWindow
  ) {
    self.interfaceController = interfaceController
    let informationTemplate =
      CarPlayApplicationSceneInformationController.makeInformationTemplate(window: window)
    interfaceController.setRootTemplate(informationTemplate, animated: false) { _, _ in }
  }

  func templateApplicationScene(
    _ templateApplicationScene: CPTemplateApplicationScene,
    didDisconnect interfaceController: CPInterfaceController, from window: CPWindow
  ) {
    self.interfaceController = nil
  }
}
