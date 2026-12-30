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

/// Pairs a view named `SomeView` with `SomeViewController` in the same module.
/// When the view has no initializers, its `setup` method defines the generated initializer.
@attached(member, names: arbitrary)
public macro View() = #externalMacro(module: "InstrumentsUIMacros", type: "ViewMacro")

/// Generates the typed root view getter, `loadView()`, child containment and action registration.
/// Set `passController` to pass `controller: self` before any child views.
@attached(member, names: named(__OutletAccess), named(loadView), arbitrary)
@attached(memberAttribute)
public macro Controller(passController: Bool = false) = #externalMacro(
   module: "InstrumentsUIMacros",
   type: "ControllerMacro"
)

/// Embeds a child controller and passes its view to the root initializer in declaration order.
/// The label drops one leading underscore and shortens a trailing `ViewController` to `View`.
/// Both `otherViewController` and `_otherViewController` produce `otherView:`.
@attached(peer)
public macro Child() = #externalMacro(module: "InstrumentsUIMacros", type: "ChildMacro")

/// Reads a private stored property of the current root view.
/// The name can omit one leading underscore. An exact name takes precedence.
@attached(accessor)
public macro Outlet() = #externalMacro(module: "InstrumentsUIMacros", type: "OutletMacro")

/// Exposes a synchronous method to Objective-C for manual target registration.
@attached(peer)
public macro Action() = #externalMacro(module: "InstrumentsUIMacros", type: "ActionMacro")

/// Provides the implicit key path root for action names. The macro resolves the control at compile time.
@dynamicMemberLookup
public struct __ActionControls {
   public subscript(dynamicMember name: String) -> String { name }
}

/// Connects a parameterless method to one or more private controls on the root view.
/// Each path can omit one leading underscore. An exact name takes precedence.
/// Multiple paths to the same control trigger the handler once per event.
/// The same event applies to every control. Outlets are optional. Async methods run in a task.
@attached(peer)
public macro Action(
   _ path: KeyPath<__ActionControls, String>,
   _ additionalPaths: KeyPath<__ActionControls, String>...,
   for event: UIControl.Event = .touchUpInside
) = #externalMacro(module: "InstrumentsUIMacros", type: "ActionMacro")

#endif
