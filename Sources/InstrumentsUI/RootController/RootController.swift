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

#if canImport(UIKit) && !os(watchOS)

public import UIKit

@MainActor
open class RootController: UIViewController {
   private struct _Transition {
      let content: UIViewController?
      let animated: Bool
      let completion: (@MainActor (Bool) -> Void)?
   }

   private enum _Visibility {
      case hidden, appearing, visible, disappearing
   }

   open weak var delegate: (any Delegate)?

   private lazy var _transitionView = RootTransitionView()
   private var _contentViewController: UIViewController?
   private var _isTransitioning = false
   private var _pendingTransition: _Transition?
   private var _activeContext: RootTransitionContext?
   private var _visibility: _Visibility = .hidden
   private var _pendingAppearances: [UIViewController] = []

   // MARK: - Init

   public init() {
      super.init(nibName: nil, bundle: nil)
   }

   public init(contentViewController: UIViewController) {
      super.init(nibName: nil, bundle: nil)

      if _canContain(contentViewController) {
         _contentViewController = contentViewController
      }
   }

   public required init?(coder: NSCoder) {
      super.init(coder: coder)
   }

   // MARK: - View Lifecycle

   open override func loadView() {
      let rootView = UIView()
      rootView.addSubview(_transitionView)
      activateConstraints {
         _transitionView.edgesAnchor.constraints(equalTo: rootView.edgesAnchor)
      }
      view = rootView

      guard
         !_isTransitioning,
         let content = _contentViewController
      else {
         return
      }

      guard _canContain(content) else {
         _contentViewController = nil
         return
      }

      _isTransitioning = true
      let needsContainment = content.parent == nil
      if needsContainment {
         addChild(content)
      }
      _transitionView.embed(content.view)
      if needsContainment {
         content.didMove(toParent: self)
      }
      _updateSystemPreferences()
      _finishTransition()
   }

   // MARK: - Child Appearance

   open override var shouldAutomaticallyForwardAppearanceMethods: Bool { false }

   open override func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      _visibility = .appearing
      _beginAppearance(of: _contentViewController, appearing: true, animated: animated)
   }

   open override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      _visibility = .visible
      if !_isTransitioning {
         _endAppearances()
      }
   }

   open override func viewWillDisappear(_ animated: Bool) {
      super.viewWillDisappear(animated)
      _visibility = .disappearing
      _beginAppearance(of: _contentViewController, appearing: false, animated: animated)
   }

   open override func viewDidDisappear(_ animated: Bool) {
      super.viewDidDisappear(animated)
      _visibility = .hidden
      _endAppearances()
   }

   private func _beginAppearance(of child: UIViewController?, appearing: Bool, animated: Bool) {
      guard let child else { return }
      // A reversal needs one end per child, in the order of the new transition.
      _pendingAppearances.removeAll { $0 === child }
      _pendingAppearances.append(child)
      child.beginAppearanceTransition(appearing, animated: animated)
   }

   private func _switchAppearance(from previous: UIViewController?, to current: UIViewController?, animated: Bool) {
      guard _visibility == .visible || _visibility == .appearing else { return }
      _beginAppearance(of: previous, appearing: false, animated: animated)
      _beginAppearance(of: current, appearing: true, animated: animated)
   }

   private func _endAppearances() {
      // If the root itself is changing visibility, its did callback finishes the remaining child.
      let deferred = _visibility == .appearing || _visibility == .disappearing ? _contentViewController : nil
      let finished = _pendingAppearances.filter { $0 !== deferred }
      _pendingAppearances.removeAll { $0 !== deferred }
      for child in finished {
         child.endAppearanceTransition()
      }
   }

   // MARK: - System Preferences

#if os(iOS)
   open override var childForStatusBarStyle: UIViewController? {
      contentViewController
   }

   open override var childForStatusBarHidden: UIViewController? {
      contentViewController
   }

   open override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
      contentViewController?.preferredStatusBarUpdateAnimation ?? super.preferredStatusBarUpdateAnimation
   }
#elseif os(tvOS)
   open override var childViewControllerForUserInterfaceStyle: UIViewController? {
      contentViewController
   }
#endif

#if os(iOS) || os(visionOS)
   open override var childForHomeIndicatorAutoHidden: UIViewController? {
      contentViewController
   }

   open override var childForScreenEdgesDeferringSystemGestures: UIViewController? {
      contentViewController
   }

   open override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
      contentViewController?.supportedInterfaceOrientations ?? super.supportedInterfaceOrientations
   }

   open override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
      contentViewController?.preferredInterfaceOrientationForPresentation
         ?? super.preferredInterfaceOrientationForPresentation
   }
#endif

   private func _updateSystemPreferences() {
#if os(iOS)
      setNeedsStatusBarAppearanceUpdate()
#elseif os(tvOS)
      setNeedsUserInterfaceAppearanceUpdate()
#endif
#if os(iOS) || os(visionOS)
      setNeedsUpdateOfHomeIndicatorAutoHidden()
      setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
      setNeedsUpdateOfSupportedInterfaceOrientations()
#endif
   }

   // MARK: - Content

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
   open func setContentViewController(_ contentViewController: UIViewController?, animated: Bool) {
      setContentViewController(contentViewController, animated: animated, completion: nil)
   }

   /// For animated changes, `delegate` can supply a custom animator.
   /// The animator must call `completeTransition(_:)` on its context, including on cancellation.
   /// Completion receives true when the requested content is selected, including a repeated selection.
   /// Requests for an ancestor or a child of another container are rejected.
   /// A rejected, cancelled or superseded request completes with false.
   open func setContentViewController(
      _ contentViewController: UIViewController?,
      animated: Bool,
      completion: (@MainActor (Bool) -> Void)?
   ) {
      _requestTransition(_Transition(
         content: contentViewController,
         animated: animated,
         completion: completion
      ))
   }

   // MARK: - Transitions

   private func _canContain(_ content: UIViewController) -> Bool {
      guard content.parent == nil || content.parent === self else { return false }
      var ancestor: UIViewController? = self
      while let controller = ancestor {
         if controller === content { return false }
         ancestor = controller.parent
      }
      return true
   }

   private func _requestTransition(_ transition: _Transition) {
      if let content = transition.content, !_canContain(content) {
         transition.completion?(false)
         return
      }
      if _isTransitioning {
         let superseded = _pendingTransition
         _pendingTransition = transition
         superseded?.completion?(false)
         return
      }
      let current = transition.content
      guard current !== _contentViewController else {
         transition.completion?(true)
         return
      }
      _isTransitioning = true
      let previous = _contentViewController?.parent === self ? _contentViewController : nil
      let wasLoaded = isViewLoaded
      if wasLoaded {
         delegate?.rootController(self, willShow: current)
      }
      _contentViewController = current
      previous?.willMove(toParent: nil)

      guard wasLoaded else {
         if previous != nil {
            _transitionView.unpinContent()
         }
         previous?.viewIfLoaded?.removeFromSuperview()
         previous?.removeFromParent()
         _finishTransition()
         transition.completion?(true)
         return
      }

      if let current {
         addChild(current)
      }
      _updateSystemPreferences()
      let animated = transition.animated && UIView.areAnimationsEnabled
      _switchAppearance(from: previous, to: current, animated: animated)
      if animated, let animator = _animator(from: previous, to: current) {
         _performCustomTransition(transition, from: previous, using: animator)
         return
      }

      _performDefaultTransition(transition, from: previous, animated: animated)
   }

   private func _performDefaultTransition(
      _ transition: _Transition,
      from previous: UIViewController?,
      animated: Bool
   ) {
      let current = transition.content
      let changes = { [self] in
         // Keep the child's initial layout out of the container's cross-dissolve.
         UIView.performWithoutAnimation {
            previous?.viewIfLoaded?.removeFromSuperview()
            _transitionView.embed(current?.view)
            _transitionView.layoutIfNeeded()
         }
      }
      let complete = { [self] in
         _endAppearances()
         previous?.removeFromParent()
         current?.didMove(toParent: self)
         _didShowContent(transition, completed: true)
      }
      guard animated else {
         changes()
         complete()
         return
      }
      UIView.transition(
         with: _transitionView,
         duration: 0.25,
         options: [.transitionCrossDissolve, .allowAnimatedContent, .beginFromCurrentState],
         animations: changes,
         completion: { _ in complete() }
      )
   }

   private func _animator(
      from previous: UIViewController?,
      to current: UIViewController?
   ) -> (any UIViewControllerAnimatedTransitioning)? {
      let operation: Operation
      switch (previous, current) {
         case (nil, .some): operation = .insert
         case (.some, .some): operation = .replace
         case (.some, nil): operation = .remove
         case (nil, nil): return nil
      }
      return delegate?.rootController(self, animationControllerFor: operation, from: previous, to: current)
   }

   private func _performCustomTransition(
      _ transition: _Transition,
      from previous: UIViewController?,
      using animator: any UIViewControllerAnimatedTransitioning
   ) {
      viewIfLoaded?.layoutIfNeeded()
      _transitionView.unpinContent()
      let current = transition.content
      let context = RootTransitionContext(containerView: _transitionView, from: previous, to: current) {
         [weak self] completed in
         guard let self else { return }
         _activeContext = nil
         if !completed {
            _contentViewController = previous
            current?.willMove(toParent: nil)
            _switchAppearance(from: current, to: previous, animated: true)
         }
         let removed = completed ? previous : current
         let visible = completed ? current : previous
         UIView.performWithoutAnimation {
            removed?.viewIfLoaded?.removeFromSuperview()
            _transitionView.embed(visible?.view)
            _transitionView.layoutIfNeeded()
         }
         _endAppearances()
         removed?.removeFromParent()
         visible?.didMove(toParent: self)
         if !completed {
            _updateSystemPreferences()
         }
         animator.animationEnded?(completed)
         _didShowContent(transition, completed: completed)
      }
      _activeContext = context
      if animator.transitionDuration(using: context) > 0 {
         animator.animateTransition(using: context)
      } else {
         UIView.performWithoutAnimation {
            animator.animateTransition(using: context)
         }
      }
   }

   private func _didShowContent(_ transition: _Transition, completed: Bool) {
      delegate?.rootController(self, didShow: _contentViewController)
      transition.completion?(completed)
      _finishTransition()
   }

   private func _finishTransition() {
      _isTransitioning = false
      guard let pending = _pendingTransition else { return }
      _pendingTransition = nil
      _requestTransition(pending)
   }
}

#endif
