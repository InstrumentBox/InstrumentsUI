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

   private lazy var _transitionView = RootTransitionView()
   private var _contentViewController: UIViewController?
   private var _isTransitioning = false
   private var _pendingTransition: (content: UIViewController?, animated: Bool)?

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
      let rootView = UIView()
      rootView.addSubview(_transitionView)
      activateConstraints {
         _transitionView.edgesAnchor.constraints(equalTo: rootView.edgesAnchor)
      }
      view = rootView

      guard !_isTransitioning, let content = _contentViewController,
         content.parent == nil || content.parent === self
      else { return }
      _isTransitioning = true
      let needsContainment = content.parent == nil
      if needsContainment {
         addChild(content)
      }
      _embedView(of: content)
      if needsContainment {
         content.didMove(toParent: self)
      }
      _finishTransition()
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

   /// Replaces the current child without loading the root view.
   /// During a transition, only the latest request is applied after the current one finishes.
   @objc(setContentViewController:animated:)
   open func setContentViewController(_ contentViewController: UIViewController?, animated: Bool) {
      guard contentViewController !== self else { return }
      if _isTransitioning {
         _pendingTransition = (contentViewController, animated)
         return
      }
      _replaceContent(with: contentViewController, animated: animated)
   }

   private func _replaceContent(with current: UIViewController?, animated: Bool) {
      guard current !== _contentViewController else { return }
      _isTransitioning = true
      let previous = _contentViewController?.parent === self ? _contentViewController : nil
      let wasLoaded = isViewLoaded
      if wasLoaded {
         delegate?.rootController?(self, willShow: current)
      }
      _contentViewController = current
      previous?.willMove(toParent: nil)

      guard wasLoaded else {
         previous?.viewIfLoaded?.removeFromSuperview()
         previous?.removeFromParent()
         _finishTransition()
         return
      }

      if let current {
         addChild(current)
      }
      let properties = delegate?.rootController?(
         self,
         propertiesForTransitionFrom: previous,
         to: current
      ) ?? .default

      let changes = { [self] in
         previous?.viewIfLoaded?.removeFromSuperview()
         if let current {
            _embedView(of: current)
         }
         _transitionView.layoutIfNeeded()
      }
      let completion = { [self] in
         previous?.removeFromParent()
         current?.didMove(toParent: self)
         delegate?.rootController?(self, didShow: current)
         _finishTransition()
      }
      guard animated, properties.duration > 0, UIView.areAnimationsEnabled else {
         UIView.performWithoutAnimation(changes)
         completion()
         return
      }
      UIView.transition(
         with: _transitionView,
         duration: properties.duration,
         options: properties.options,
         animations: changes,
         completion: { _ in completion() }
      )
   }

   private func _embedView(of content: UIViewController) {
      guard let contentView = content.view, contentView.superview !== _transitionView else { return }
      _transitionView.addSubview(contentView)
      prepareForConstraints(contentView)
      activateConstraints {
         contentView.edgesAnchor.constraints(equalTo: _transitionView.edgesAnchor)
      }
   }

   private func _finishTransition() {
      _isTransitioning = false
      guard let pending = _pendingTransition else { return }
      _pendingTransition = nil
      _replaceContent(with: pending.content, animated: pending.animated)
   }
}

#endif
