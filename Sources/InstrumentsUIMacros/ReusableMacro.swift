//
//  ReusableMacro.swift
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

public struct ReusableMacro: MemberMacro, ExtensionMacro {
   public static func expansion(
      of node: AttributeSyntax,
      attachedTo declaration: some DeclGroupSyntax,
      providingExtensionsOf type: some TypeSyntaxProtocol,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [ExtensionDeclSyntax] {
      guard let view = declaration.as(ClassDeclSyntax.self) else { return [] }
      let access = view.modifiers.publicAccess
      let conformance = try ExtensionDeclSyntax("extension \(type): ReusableView") {
         try VariableDeclSyntax("\(raw: access)static var reuseIdentifier: String") {
            CodeBlockItemSyntax("String(reflecting: self)")
         }
      }
      return [conformance]
   }

   public static func expansion(
      of node: AttributeSyntax,
      providingMembersOf declaration: some DeclGroupSyntax,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      guard let view = declaration.as(ClassDeclSyntax.self) else {
         throw MacroExpansionErrorMessage("Use @Reusable on a UIView subclass")
      }
      return try ConditionalMembers(in: context).expand(view.memberBlock.members, for: .reusable) { members, conditions in
         try self.members(for: view, members: members, conditions: conditions, in: context)
      }
   }

   private static func members(
      for view: ClassDeclSyntax,
      members: [DeclSyntax],
      conditions: ConditionalMembers,
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      let methods = members.compactMap { $0.as(FunctionDeclSyntax.self) }.filter { !$0.modifiers.isTypeMember }
      let hasInitializer = members.contains { $0.is(InitializerDeclSyntax.self) }
      var result = hasInitializer ? [] : try initializers(for: view, methods: methods)
      var properties: [ContentProperty] = []
      var names: Set<String> = []
      for member in members {
         guard let field = member.as(VariableDeclSyntax.self),
            try !conditions.attributes(named: "Content", in: field.attributes).isEmpty
         else { continue }
         do {
            let property = try ContentProperty(field)
            guard names.insert(property.name).inserted else {
               throw MacroExpansionErrorMessage("Duplicate @Content property '\(property.name)'")
            }
            properties.append(property)
         } catch {
            if conditions.isConditional { throw error }
            context.addDiagnostics(from: error, node: field)
            return result
         }
      }
      guard !properties.isEmpty else { return result }

      let access = view.modifiers.publicAccess
      let content = members.first { $0.asProtocol(NamedDeclSyntax.self)?.name.text == "Content" }
      if content == nil {
         let protocolDecl = try ProtocolDeclSyntax("@MainActor \(raw: access)protocol Content") {
            for property in properties { property.requirement }
         }
         result.append(DeclSyntax(protocolDecl))
      }
      if !methods.contains(where: { $0.name.text == "configure" }) {
         let isProtocol = content?.is(ProtocolDeclSyntax.self) ?? true
         let contentType = isProtocol ? "any Content" : "Content"
         let configure = try FunctionDeclSyntax("\(raw: access)func configure(with content: \(raw: contentType))") {
            for property in properties { property.update }
         }
         result.append(DeclSyntax(configure))
      }
      return result
   }

   private static func initializers(
      for view: ClassDeclSyntax,
      methods: [FunctionDeclSyntax]
   ) throws -> [DeclSyntax] {
      let hooks = methods.filter { $0.name.text == "setup" }
      guard let setup = hooks.first else { return [] }
      guard hooks.count == 1, setup.signature.parameterClause.parameters.isEmpty,
         setup.signature.effectSpecifiers == nil, setup.signature.returnClause == nil,
         setup.genericParameterClause == nil
      else {
         throw MacroExpansionErrorMessage("Declare one synchronous setup() or provide a custom view initializer")
      }
      let superclass = view.inheritanceClause?.inheritedTypes.first?.type.trimmedDescription
      let access = view.modifiers.publicAccess
      let initializer: DeclSyntax
      let labels: String
      switch superclass?.split(separator: ".").last {
         case "UITableViewCell":
            labels = "style:reuseIdentifier:"
            initializer = """
               \(raw: access)override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
                  super.init(style: style, reuseIdentifier: reuseIdentifier)
                  self.setup()
               }
               """
         case "UITableViewHeaderFooterView":
            labels = "reuseIdentifier:"
            initializer = """
               \(raw: access)override init(reuseIdentifier: String?) {
                  super.init(reuseIdentifier: reuseIdentifier)
                  self.setup()
               }
               """
         case "UICollectionViewCell", "UICollectionViewListCell", "UICollectionReusableView", "UIView":
            labels = "frame:"
            initializer = """
               \(raw: access)override init(frame: CGRect) {
                  super.init(frame: frame)
                  self.setup()
               }
               """
         default:
            throw MacroExpansionErrorMessage("Provide a custom initializer and call setup() for this superclass")
      }
      let message = "Use \(view.name.text).init(\(labels)) instead."
      return [
         initializer,
         """
         @available(*, unavailable, message: \(literal: message))
         \(raw: access)required init?(coder: NSCoder) { nil }
         """
      ]
   }
}
