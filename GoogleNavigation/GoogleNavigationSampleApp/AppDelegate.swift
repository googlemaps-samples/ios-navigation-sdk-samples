/// Copyright 2020 Google LLC. All rights reserved.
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

/// The application delegate.
///
/// The app uses the scene-based life cycle: UI setup happens in `SceneDelegate` (for the main
/// window) and `CarPlaySceneDelegate` (for CarPlay), both of which are declared in the
/// `UIApplicationSceneManifest` in Info.plist. This delegate only handles process-wide setup.
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let isTesting =
      ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
      || CommandLine.arguments.contains("-UITesting")
    let resolvedAPIKey = apiKey.isEmpty && isTesting ? "TEST_API_KEY" : apiKey
    GMSServices.provideAPIKey(resolvedAPIKey)
    return true
  }
}
