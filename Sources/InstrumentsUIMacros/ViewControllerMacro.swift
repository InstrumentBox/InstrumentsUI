//
//  ViewControllerMacro.swift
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

public import SwiftSyntax
public import SwiftSyntaxMacros

public struct ViewControllerMacro: MemberMacro, MemberAttributeMacro, ExtensionMacro {
   public static func expansion(
      of node: AttributeSyntax,
      attachedTo declaration: some DeclGroupSyntax,
      providingExtensionsOf type: some TypeSyntaxProtocol,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [ExtensionDeclSyntax] {
      guard declaration.is(ClassDeclSyntax.self) else { return [] }
      return [try ExtensionDeclSyntax("extension \(type): InstrumentsUI.__ViewController {}")]
   }

   public static func expansion(
      of node: AttributeSyntax,
      attachedTo declaration: some DeclGroupSyntax,
      providingAttributesFor member: some DeclSyntaxProtocol,
      in context: some MacroExpansionContext
   ) throws -> [AttributeSyntax] {
      guard let method = member.as(FunctionDeclSyntax.self),
         let action = method.attributes.attribute("Action"), action.argumentsList.isEmpty,
         method.attributes.attribute("objc") == nil
      else { return [] }
      return ["@objc"]
   }

   public static func expansion(
      of node: AttributeSyntax,
      providingMembersOf declaration: some DeclGroupSyntax,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      guard let controller = declaration.as(ClassDeclSyntax.self) else {
         throw MacroExpansionErrorMessage("@ViewController requires a UIViewController subclass")
      }
      let root = try RootViewName(controller)
      let passController = node.argumentsList.first?.trimmedDescription ?? "false"
      guard passController == "true" || passController == "false" else {
         throw MacroExpansionErrorMessage("passController requires a Boolean literal")
      }
      let members = controller.memberBlock.members
      var children: [String] = []
      var arguments = passController == "true" ? ["controller: self"] : []
      var labels: Set<String> = passController == "true" ? ["controller"] : []
      for member in members {
         guard let field = member.decl.as(VariableDeclSyntax.self),
            field.attributes.attribute("Child") != nil,
            let name = field.bindings.first?.pattern.as(IdentifierPatternSyntax.self)?.identifier.text
         else { continue }
         var label = name.hasPrefix("_") ? String(name.dropFirst()) : name
         if label.hasSuffix("ViewController") {
            label.removeLast("Controller".count)
         }
         guard labels.insert(label).inserted else {
            throw MacroExpansionErrorMessage("Duplicate view initializer label '\(label)' from @Child \(name)")
         }
         children.append("self." + name)
         arguments.append("\(label): self.\(name).view")
      }
      let initializer = arguments.joined(separator: ", ")
      let access = controller.modifiers.publicAccess
      var body: [CodeBlockItemSyntax] = []
      if !children.isEmpty {
         body.append("let __children: [UIViewController] = [\(raw: children.joined(separator: ", "))]")
         body.append("let __newChildren = __children.filter { $0.parent !== self }")
         body.append("for __child in __newChildren { addChild(__child) }")
      }
      body.append("view = \(raw: root.type)(\(raw: initializer))")
      if !children.isEmpty {
         body.append("for __child in __newChildren { __child.didMove(toParent: self) }")
      }
      var controls: [[String]: TokenSyntax] = [:]
      for member in members {
         guard let method = member.decl.as(FunctionDeclSyntax.self),
            let binding = method.attributes.attribute("Action")?.actionBinding
         else { continue }

         var event: ExprSyntax = binding.event ?? ".touchUpInside"
         if binding.controls.count > 1, let expression = binding.event {
            let sharedEvent = context.makeUniqueName("__event")
            body.append("let \(sharedEvent): UIControl.Event = \(expression.trimmed)\n")
            event = "\(sharedEvent)"
         }
         let call: ExprSyntax = method.signature.effectSpecifiers?.asyncSpecifier == nil
            ? "self?.\(method.name.trimmed)()"
            : "Task(priority: .userInitiated) { [weak self] in await self?.\(method.name.trimmed)() }"
         // UIControl deduplicates the same action when two paths resolve to one control.
         let action = context.makeUniqueName("__action")
         body.append("let \(action) = UIAction { [weak self] _ in \(call) }")
         for path in binding.controls {
            let control: TokenSyntax
            if let existing = controls[path] {
               control = existing
            } else {
               control = context.makeUniqueName("__control")
               let value = root.read(path, into: &body, in: context)
               body.append("let \(control): UIControl = \(value)\n")
               controls[path] = control
            }
            body.append("\(control).addAction(\(action), for: \(event))")
         }
      }
      return [
         """
         \(raw: access)final class __OutletAccess: Sendable {
            fileprivate static let __shared = __OutletAccess()
            private init() {}
         }
         """,
         "var \(raw: root.property): \(raw: root.type) { view as! \(raw: root.type) }",
         "\(raw: access)override func loadView() { \(CodeBlockItemListSyntax(body)) }"
      ]
   }
}
