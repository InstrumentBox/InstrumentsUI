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
      let conditions = ConditionalMembers(in: context)
      guard let method = member.as(FunctionDeclSyntax.self),
         try conditions.contains("Action", in: method.attributes, where: { $0.argumentsList.isEmpty }),
         try !conditions.contains("objc", in: method.attributes)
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
      let access = controller.modifiers.publicAccess
      let conditions = ConditionalMembers(in: context)
      let overrides = try conditions.expand(controller.memberBlock.members, for: .controller) { members, active in
         let body = try loadViewBody(
            for: root, members: members, passController: passController == "true", conditions: active, in: context
         )
         let loadView = try FunctionDeclSyntax("\(raw: access)override func loadView()") { body }
         return [DeclSyntax(loadView)]
      }
      return [
         """
         \(raw: access)final class __OutletAccess: Sendable {
            fileprivate static let __shared = __OutletAccess()
            private init() {}
         }
         """,
         "var \(raw: root.property): \(raw: root.type) { view as! \(raw: root.type) }"
      ] + overrides
   }

   private static func loadViewBody(
      for root: RootViewName,
      members: [DeclSyntax],
      passController: Bool,
      conditions: ConditionalMembers,
      in context: some MacroExpansionContext
   ) throws -> CodeBlockItemListSyntax {
      var children: [String] = []
      var arguments = passController ? ["controller: self"] : []
      var labels: Set<String> = passController ? ["controller"] : []
      for member in members {
         guard let field = member.as(VariableDeclSyntax.self),
            try !conditions.attributes(named: "Child", in: field.attributes).isEmpty,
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
      body += try actions(for: root, members: members, conditions: conditions, in: context)
      return CodeBlockItemListSyntax(body)
   }

   private static func actions(
      for root: RootViewName,
      members: [DeclSyntax],
      conditions: ConditionalMembers,
      in context: some MacroExpansionContext
   ) throws -> [CodeBlockItemSyntax] {
      var body: [CodeBlockItemSyntax] = []
      var controls: [[String]: TokenSyntax] = [:]
      for member in members {
         if let directive = member.as(IfConfigDeclSyntax.self) {
            var clauses = Array(directive.clauses)
            for index in clauses.indices {
               guard case .decls(let nested) = clauses[index].elements else { continue }
               let branch = try conditions.members(in: nested, for: .controller)
               let statements = try actions(for: root, members: branch, conditions: conditions, in: context)
               clauses[index].elements = .statements(CodeBlockItemListSyntax(statements))
            }
            let conditional = IfConfigDeclSyntax(clauses: IfConfigClauseListSyntax(clauses))
            body.append(CodeBlockItemSyntax(item: .decl(DeclSyntax(conditional)), trailingTrivia: .newline))
            continue
         }
         guard let method = member.as(FunctionDeclSyntax.self) else { continue }
         let bindings = try conditions.attributes(named: "Action", in: method.attributes).compactMap(\.actionBinding)
         guard !bindings.isEmpty else { continue }
         let call: ExprSyntax = method.signature.effectSpecifiers?.asyncSpecifier == nil
            ? "self?.\(method.name.trimmed)()"
            : "Task(priority: .userInitiated) { [weak self] in await self?.\(method.name.trimmed)() }"
         // UIControl deduplicates the same action when two paths resolve to one control.
         let action = context.makeUniqueName("__action")
         body.append("let \(action) = UIAction { [weak self] _ in \(call) }")
         for binding in bindings {
            var event: ExprSyntax = binding.event ?? ".touchUpInside"
            if binding.controls.count > 1, let expression = binding.event {
               let sharedEvent = context.makeUniqueName("__event")
               body.append("let \(sharedEvent): UIControl.Event = \(expression.trimmed)\n")
               event = "\(sharedEvent)"
            }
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
      }
      return body
   }
}
