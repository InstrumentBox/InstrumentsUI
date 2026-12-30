//
//  ViewMacro.swift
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

public struct RootViewMacro: MemberMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingMembersOf declaration: some DeclGroupSyntax,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      guard let view = declaration.as(ClassDeclSyntax.self),
         view.name.text.hasSuffix("View"), view.name.text != "View"
      else {
         throw MacroExpansionErrorMessage("Use @RootView on a class named SomeView paired with SomeViewController")
      }
      return try ConditionalMembers(in: context).expand(view.memberBlock.members, for: .view) { members, _ in
         try ViewMacro.members(for: view, isRoot: true, members: members)
      }
   }
}

public struct ViewMacro: MemberMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingMembersOf declaration: some DeclGroupSyntax,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      guard let view = declaration.as(ClassDeclSyntax.self) else {
         throw MacroExpansionErrorMessage("@View requires a UIView subclass")
      }
      return try ConditionalMembers(in: context).expand(view.memberBlock.members, for: .view) { members, _ in
         try self.members(for: view, isRoot: false, members: members)
      }
   }

   fileprivate static func members(
      for view: ClassDeclSyntax,
      isRoot: Bool,
      members: [DeclSyntax]
   ) throws -> [DeclSyntax] {
      var readers: [DeclSyntax] = []
      let source: String
      if isRoot {
         readers.append("typealias __Controller = \(view.name.trimmed)Controller")
         source = "__Controller." + RootViewName(viewName: view.name.text).property
      } else {
         source = view.name.text
      }
      var names: Set<String> = []
      for member in members {
         guard let field = member.as(VariableDeclSyntax.self),
            field.modifiers.contains(where: { $0.name.text == "private" && $0.detail == nil }),
            !field.modifiers.isTypeMember
         else { continue }
         for binding in field.bindings {
            guard binding.accessorBlock == nil,
               let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.trimmed
            else { continue }
            let name = identifier.bindingName
            names.insert(name)
            // Form the key path here, where private properties and their inferred types are visible.
            readers.append("static let __read_\(raw: name) = InstrumentsUI.__ViewReader(\\\(raw: source).\(identifier))")
         }
      }
      // Resolve aliases after collecting every exact name, regardless of declaration order.
      for name in names.sorted() where name.hasPrefix("_") {
         let alias = String(name.dropFirst())
         guard !alias.isEmpty, !names.contains(alias) else { continue }
         readers.append("static let __read_\(raw: alias) = __read_\(raw: name)")
      }
      return readers + (try initializers(for: view, members: members))
   }

   private static func initializers(for view: ClassDeclSyntax, members: [DeclSyntax]) throws -> [DeclSyntax] {
      guard !members.contains(where: { $0.is(InitializerDeclSyntax.self) }) else { return [] }
      let hooks = members.compactMap { $0.as(FunctionDeclSyntax.self) }.filter {
         $0.name.text == "setup" && !$0.modifiers.isTypeMember
      }
      guard let setup = hooks.first else { return [] }
      guard hooks.count == 1, setup.signature.effectSpecifiers == nil,
         setup.genericParameterClause == nil, setup.signature.returnClause == nil
      else {
         throw MacroExpansionErrorMessage(
            "Declare one synchronous setup method or provide a custom initializer")
      }
      let clause = setup.signature.parameterClause
      let forwarded = try clause.parameters.map { parameter -> String in
         let label = parameter.firstName.text
         let local = parameter.secondName?.text ?? label
         guard label != "_", local != "_" else {
            throw MacroExpansionErrorMessage(
               "Use named parameters in setup for the generated view initializer")
         }
         return "\(label): \(local)"
      }
      let access = view.modifiers.publicAccess
      let noArguments = forwarded.isEmpty
      let signature = noArguments ? "override init(frame: CGRect = .zero)" : "init" + clause.trimmedDescription
      let frame = noArguments ? "frame" : ".zero"
      let labels = noArguments ? "frame:" : clause.parameters.map { $0.firstName.text + ":" }.joined()
      let message = "Use \(view.name.text).init(\(labels)) instead."
      return [
         """
         \(raw: access)\(raw: signature) {
            super.init(frame: \(raw: frame))

            #if !os(tvOS)
            self.backgroundColor = .systemBackground
            #endif
            self.setup(\(raw: forwarded.joined(separator: ", ")))
         }
         """,
         """
         @available(*, unavailable, message: \(literal: message))
         \(raw: access)required init?(coder: NSCoder) { nil }
         """,
      ]
   }
}
