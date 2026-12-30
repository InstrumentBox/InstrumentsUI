//
//  ViewControllerMacros.swift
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

public import UIKit

/// Generates a setup-based initializer and allows paths through this reusable subview.
/// A nested view has no controller of its own.
@attached(member, names: arbitrary)
public macro View() = #externalMacro(module: "InstrumentsUIMacros", type: "ViewMacro")

/// Pairs a root view named `SomeView` with `SomeViewController` in the same module.
/// When the view has no initializers, its `setup` method defines the generated initializer.
@attached(member, names: arbitrary)
public macro RootView() = #externalMacro(module: "InstrumentsUIMacros", type: "RootViewMacro")

/// Generates the typed root view getter, `loadView()`, child containment and action registration.
/// Set `passController` to pass `controller: self` before any child views.
@attached(member, names: named(__OutletAccess), named(loadView), arbitrary)
@attached(memberAttribute)
@attached(extension, conformances: __ViewController)
public macro ViewController(passController: Bool = false) = #externalMacro(
   module: "InstrumentsUIMacros",
   type: "ViewControllerMacro"
)

/// Embeds a child controller and passes its view to the root initializer in declaration order.
/// The label drops one leading underscore and shortens a trailing `ViewController` to `View`.
/// Both `otherViewController` and `_otherViewController` produce `otherView:`.
@attached(peer)
public macro Child() = #externalMacro(module: "InstrumentsUIMacros", type: "ChildMacro")

/// Associates each controller with its own file-scoped key.
@_documentation(visibility: internal)
@MainActor
public protocol __ViewController: UIViewController {
   associatedtype __OutletAccess: AnyObject, Sendable
}

/// Only a reader can pass a value to the next component of a binding.
@_documentation(visibility: internal)
@MainActor
public struct __ViewAccess<Value> {
   public let __value: Value
   fileprivate let controller: UIViewController

   fileprivate init(_ value: Value, controller: UIViewController) {
      __value = value
      self.controller = controller
   }
}

/// A root reader starts at the paired controller. A subview reader can only continue a path.
@_documentation(visibility: internal)
@MainActor
public struct __ViewReader<Parent, Value> {
   private let path: KeyPath<Parent, Value>

   public init(_ path: KeyPath<Parent, Value>) {
      self.path = path
   }

   public func callAsFunction(
      _ controller: Parent, _: Parent.__OutletAccess
   ) -> __ViewAccess<Value> where Parent: __ViewController {
      __ViewAccess(controller[keyPath: path], controller: controller)
   }

   public func callAsFunction<Subview: UIView>(
      _ parent: __ViewAccess<Subview>
   ) -> __ViewAccess<Value> where Parent: UIView {
      guard let access = __read(parent) else {
         preconditionFailure("The subview must belong to the controller that owns the binding.")
      }
      return access
   }

   package func __read<Subview: UIView>(
      _ parent: __ViewAccess<Subview>
   ) -> __ViewAccess<Value>? where Parent: UIView {
      // The reader may be inherited from a superclass of the stored view.
      guard let view = parent.__value as? Parent else { return nil }
      // A detached view has no owner yet. Otherwise the nearest controller owns it.
      var responder = view.next
      while let current = responder {
         if let owner = current as? UIViewController {
            guard owner === parent.controller else { return nil }
            break
         }
         responder = current.next
      }
      return __ViewAccess(view[keyPath: path], controller: parent.controller)
   }
}

/// Supplies the implicit key path root. The macros resolve each component at compile time.
@_documentation(visibility: internal)
@dynamicMemberLookup
public struct __ViewPath {
   public subscript(dynamicMember _: String) -> Self { self }
}

/// Reads a private stored property of the current root view.
/// The name can omit one leading underscore. An exact name takes precedence.
@attached(accessor)
public macro Outlet() = #externalMacro(module: "InstrumentsUIMacros", type: "OutletMacro")

/// Reads a property by path from the current root view, for example `@Outlet(\.header.titleLabel)`.
/// Each intermediate view must use `@View`. The outlet's own name can differ from the property's.
@attached(accessor)
public macro Outlet(_ path: KeyPath<__ViewPath, __ViewPath>) = #externalMacro(
   module: "InstrumentsUIMacros",
   type: "OutletMacro"
)

/// Exposes a synchronous method to Objective-C for manual target registration.
@attached(peer)
public macro Action() = #externalMacro(module: "InstrumentsUIMacros", type: "ActionMacro")

/// Connects a parameterless method to one or more private controls on the root view.
/// Paths start at the root and can traverse nested `@View` properties.
/// Each component can omit one leading underscore. An exact name takes precedence.
/// Each attribute applies one event to all its controls. Repeat it to bind other events.
/// Multiple paths to the same control trigger the handler once per event, even across attributes.
/// Outlets are optional.
/// Async methods run in a task with `.userInitiated` priority.
@attached(peer)
public macro Action(
   _ path: KeyPath<__ViewPath, __ViewPath>,
   _ additionalPaths: KeyPath<__ViewPath, __ViewPath>...,
   for event: UIControl.Event = .touchUpInside
) = #externalMacro(module: "InstrumentsUIMacros", type: "ActionMacro")

#endif
