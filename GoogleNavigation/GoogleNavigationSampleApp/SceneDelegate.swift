/// Copyright 2024 Google LLC. All rights reserved.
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

/// A Navigation Controller that lets the topmost VC control available orientations.
class OrientationNavigationController: UINavigationController {
  override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
    guard let topViewController else { return .all }
    return topViewController.supportedInterfaceOrientations
  }

  override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
    guard let topViewController else { return .portrait }
    return topViewController.preferredInterfaceOrientationForPresentation
  }
}

/// The scene delegate for the app's main window on iPhone and iPad.
///
/// This class is referenced by name from the `UIApplicationSceneManifest` in Info.plist.
@objc(SceneDelegate)
class SceneDelegate: UIResponder, UIWindowSceneDelegate {

  var window: UIWindow?

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene else { return }

    let navigationController = OrientationNavigationController(
      rootViewController: SampleListViewController())
    navigationController.navigationBar.isTranslucent = false
    // With an opaque navigation bar, content is laid out below the bar, so whatever sits behind the
    // bar (the navigation controller's view, then the window) shows through it. Neither has a
    // background color by default, which renders as black.
    navigationController.view.backgroundColor = .systemBackground

    let navBarAppearance = UINavigationBarAppearance()
    navBarAppearance.configureWithDefaultBackground()
    navigationController.navigationBar.standardAppearance = navBarAppearance
    navigationController.navigationBar.scrollEdgeAppearance = navBarAppearance

    let window = UIWindow(windowScene: windowScene)
    window.rootViewController = navigationController
    window.makeKeyAndVisible()
    self.window = window
  }
}
