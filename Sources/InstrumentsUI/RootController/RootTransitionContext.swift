//
//  RootTransitionContext.swift
//
//  Copyright © 2026 Aleksei Zaikin.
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

#if canImport(UIKit) && !os(watchOS)

import UIKit

/// A noninteractive transition between two children of the same container.
@MainActor
final class RootTransitionContext: NSObject, UIViewControllerContextTransitioning {
   let containerView: UIView
   let isAnimated = true
   let isInteractive = false
   let presentationStyle: UIModalPresentationStyle = .none
   let targetTransform = CGAffineTransform.identity
   private(set) var transitionWasCancelled = false

   private weak var _from: UIViewController?
   private weak var _to: UIViewController?
   private let _initialFrame: CGRect
   private var _completion: ((Bool) -> Void)?

   init(
      containerView: UIView,
      from previous: UIViewController?,
      to current: UIViewController?,
      completion: @escaping (Bool) -> Void
   ) {
      self.containerView = containerView
      _from = previous
      _to = current
      _initialFrame = previous?.viewIfLoaded?.frame ?? .zero
      // The animator owns both frames while the container's edge constraints are inactive.
      let source = previous?.viewIfLoaded.map(_ViewState.init)
      source?.view.translatesAutoresizingMaskIntoConstraints = true
      let destination = current?.view.map(_ViewState.init)
      destination?.view.translatesAutoresizingMaskIntoConstraints = true
      destination?.view.frame = containerView.bounds
      _completion = { completed in
         source?.restore()
         if !completed {
            destination?.restore()
         }
         completion(completed)
      }
      super.init()
   }

   func viewController(forKey key: UITransitionContextViewControllerKey) -> UIViewController? {
      switch key {
         case .from: _from
         case .to: _to
         default: nil
      }
   }

   func view(forKey key: UITransitionContextViewKey) -> UIView? {
      switch key {
         case .from: _from?.viewIfLoaded
         case .to: _to?.viewIfLoaded
         default: nil
      }
   }

   func initialFrame(for vc: UIViewController) -> CGRect {
      vc === _from ? _initialFrame : .zero
   }

   func finalFrame(for vc: UIViewController) -> CGRect {
      vc === _to ? containerView.bounds : .zero
   }

   func completeTransition(_ didComplete: Bool) {
      guard let completion = _completion else { return }
      _completion = nil
      transitionWasCancelled = !didComplete
      completion(didComplete)
   }

   // UIKit requires these methods even when no interaction controller is involved.
   func updateInteractiveTransition(_ percentComplete: CGFloat) {}
   func finishInteractiveTransition() {}
   func cancelInteractiveTransition() {}
   func pauseInteractiveTransition() {}

   @MainActor
   private struct _ViewState {
      let view: UIView
      let translatesAutoresizingMaskIntoConstraints: Bool
      let bounds: CGRect
      let center: CGPoint
      let alpha: CGFloat
      let transform: CGAffineTransform
      let isHidden: Bool

      init(_ view: UIView) {
         self.view = view
         translatesAutoresizingMaskIntoConstraints = view.translatesAutoresizingMaskIntoConstraints
         bounds = view.bounds
         center = view.center
         alpha = view.alpha
         transform = view.transform
         isHidden = view.isHidden
      }

      func restore() {
         view.translatesAutoresizingMaskIntoConstraints = translatesAutoresizingMaskIntoConstraints
         view.bounds = bounds
         view.center = center
         view.alpha = alpha
         view.transform = transform
         view.isHidden = isHidden
      }
   }
}

#endif
