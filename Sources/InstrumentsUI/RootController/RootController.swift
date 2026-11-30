//
//  RootController.swift
//
//  Copyright © 2022 Aleksei Zaikin.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NON-INFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

#if canImport(UIKit)

public import UIKit

@objc(IURootController)
@MainActor
open class RootController: UIViewController {
   @IBOutlet
   open weak var delegate: (any Delegate)?

   private let _transitionView = RootTransitionView()
   private var _contentViewController: UIViewController?

   // MARK: - Init

   @objc(initWithContentViewController:)
   public init(contentViewController: UIViewController) {
      super.init(nibName: nil, bundle: nil)

      _contentViewController = contentViewController
   }

   @objc
   public required init?(coder: NSCoder) {
      super.init(coder: coder)
   }

   // MARK: - View Lifecycle

   @objc
   open override func loadView() {
      view = UIView()

      view.backgroundColor = nil
      view.addSubview(_transitionView)
      activateConstraints {
         _transitionView.edgesAnchor.constraints(equalTo: view.edgesAnchor)
      }

      if let _contentViewController, _contentViewController.parent == nil {
         addChild(_contentViewController)
         _transitionView.addSubview(_contentViewController.view)
         prepareForConstraints(_contentViewController.view)
         activateConstraints {
            _contentViewController.view.edgesAnchor.constraints(equalTo: _transitionView.edgesAnchor)
         }
         _contentViewController.didMove(toParent: self)
      }
   }

   // MARK: - Content Controller Managing

   @objc
   open var contentViewController: UIViewController? {
      get {
         _contentViewController
      }
      set {
         setContentViewController(newValue, animated: false)
      }
   }

   @objc(setContentViewController:animated:)
   open func setContentViewController(_ contentViewController: UIViewController?, animated: Bool) {
      if isViewLoaded {
         delegate?.rootController?(self, willShow: contentViewController)
      }

      let previousContentViewController = _contentViewController
      _contentViewController = contentViewController

      guard isViewLoaded else {
         return
      }

      _performTransition(
         from: previousContentViewController,
         to: _contentViewController,
         animated: animated
      ) { [self] in
         delegate?.rootController?(self, didShow: contentViewController)
      }
   }

   private func _performTransition(
      from previous: UIViewController?,
      to current: UIViewController?,
      animated: Bool,
      completion: @escaping () -> Void
   ) {
      previous?.willMove(toParent: nil)
      if let current {
         addChild(current)
         _transitionView.addSubview(current.view)
         prepareForConstraints(current.view)
         activateConstraints {
            current.view.edgesAnchor.constraints(equalTo: _transitionView.edgesAnchor)
         }
      }

      let properties = delegate?.rootController?(
         self,
         propertiesForTransitionFrom: previous,
         to: current
      ) ?? .default

      UIView.transition(
         with: _transitionView,
         duration: animated ? properties.duration : 0.0,
         options: properties.options,
         animations: {
            previous?.view.removeFromSuperview()
         },
         completion: { [self] _ in
            previous?.removeFromParent()
            current?.didMove(toParent: self)
            completion()
         }
      )
   }
}

#endif
