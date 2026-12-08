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

/// An example of an application-specific bottom sheet with a grabber.
public class BottomSheet: UIView {
  /// Explicit detents for the bottom sheet, measured from the bottom of the map view.
  public static let explicitDetents: [CGFloat] = [150, 250, 500]

  /// Return the default detent for the bottom sheet.
  public static var defaultDetent: CGFloat { BottomSheet.explicitDetents[0] }

  required public init() {
    super.init(frame: .zero)
    backgroundColor = UIColor(red: 0.855, green: 0.647, blue: 0.125, alpha: 1.0)
    translatesAutoresizingMaskIntoConstraints = false
    heightAnchor.constraint(equalToConstant: 1500).isActive = true
    tag = 1333
    layer.cornerRadius = 25
    clipsToBounds = true

    addSubview(self.grabberView)
    NSLayoutConstraint.activate([
      self.grabberView.topAnchor.constraint(equalTo: self.topAnchor),
      self.grabberView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
      self.grabberView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
    ])
  }

  required init(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  public lazy var grabberView: UIView = {
    let view = UIView()
    view.backgroundColor = UIColor(white: 1.0, alpha: 0.3)
    view.translatesAutoresizingMaskIntoConstraints = false
    view.heightAnchor.constraint(equalToConstant: 25).isActive = true
    view.tag = 1334

    let grabber = UIView()
    grabber.backgroundColor = UIColor(white: 1.0, alpha: 1.0)
    grabber.translatesAutoresizingMaskIntoConstraints = false
    grabber.layer.cornerRadius = 5
    view.addSubview(grabber)
    NSLayoutConstraint.activate([
      grabber.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      grabber.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      grabber.widthAnchor.constraint(equalToConstant: 100),
      grabber.heightAnchor.constraint(equalToConstant: 10),
    ])
    return view
  }()

  /// Returns the closest detent to the given offset from the provided list of detents.
  ///
  /// - Parameters:
  ///   - topOffset: The current top constraint offset of the bottom sheet, which is a negative
  ///     value measured from the bottom of the containing view.
  ///   - view: The containing view whose bounds height is used as an implicit full-height detent.
  ///   - detents: The available detents, specified as positive distances from the bottom of the
  ///     view. Defaults to `BottomSheet.explicitDetents`.
  /// - Returns: The positive distance from the bottom of the view corresponding to the closest
  ///   detent.
  public func closestDetent(
    to topOffset: CGFloat,
    in view: UIView,
    detents: [CGFloat] = BottomSheet.explicitDetents
  ) -> CGFloat {
    // Add an implicit detent at full height.
    let allDetents = detents + [view.bounds.size.height]
    return allDetents.min(
      by: { abs($0 + topOffset) < abs($1 + topOffset) }
    ) ?? (detents.first ?? BottomSheet.defaultDetent)
  }
}
