//
//  ContentMacro.swift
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

public struct ContentMacro: PeerMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingPeersOf declaration: some DeclSyntaxProtocol,
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      guard let view = context.lexicalContext.first?.as(ClassDeclSyntax.self),
         try ConditionalMembers(in: context).contains("Reusable", in: view.attributes), declaration.is(VariableDeclSyntax.self)
      else {
         throw MacroExpansionErrorMessage("Declare @Content on a stored property directly in a @Reusable class")
      }
      return []
   }
}

struct ContentProperty {
   let name: String
   let requirement: DeclSyntax
   let update: CodeBlockItemSyntax

   init(_ field: VariableDeclSyntax) throws {
      guard !field.modifiers.isTypeMember, field.bindings.count == 1,
         let binding = field.bindings.first, binding.accessorBlock == nil,
         let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.trimmed
      else {
         throw MacroExpansionErrorMessage("Use @Content on a single stored instance property")
      }
      let control = try Control(binding)
      var name = identifier.text
      if name.hasPrefix("_") { name.removeFirst() }
      if let suffix = control.suffixes.first(where: { name.hasSuffix($0) && name != $0 }) {
         name.removeLast(suffix.count)
      }
      let property: DeclSyntax = "var \(raw: name): \(raw: control.contentType) { get }"
      guard !property.hasError, name != "_" else {
         throw MacroExpansionErrorMessage("Cannot derive a valid content property name from '\(identifier.text)'")
      }
      self.name = name
      requirement = property
      switch control {
         case .label:
            update = "self.\(identifier).text = content.\(raw: name)"
         case .image:
            update = "self.\(identifier).image = content.\(raw: name)"
         case .progress:
            update = "self.\(identifier).progress = content.\(raw: name)"
         case .indicator:
            update = """
               if content.\(raw: name) {
                  self.\(identifier).startAnimating()
               } else {
                  self.\(identifier).stopAnimating()
               }
               """
      }
   }

   private enum Control: String {
      case label = "UILabel"
      case image = "UIImageView"
      case indicator = "UIActivityIndicatorView"
      case progress = "UIProgressView"

      init(_ binding: PatternBindingSyntax) throws {
         let constructor = binding.initializer?.value.as(FunctionCallExprSyntax.self)?.calledExpression
         let type = binding.typeAnnotation?.type.trimmedDescription ?? constructor?.trimmedDescription
         guard let name = type?.split(separator: ".").last, let control = Control(rawValue: String(name)) else {
            throw MacroExpansionErrorMessage(
               "Use @Content with an explicit type or constructor for UILabel, UIImageView, UIActivityIndicatorView or UIProgressView")
         }
         self = control
      }

      var suffixes: [String] {
         switch self {
            case .label: ["Label"]
            case .image: ["ImageView"]
            case .indicator: ["ActivityIndicatorView", "ActivityIndicator", "IndicatorView", "Indicator"]
            case .progress: ["View"]
         }
      }

      var contentType: String {
         switch self {
            case .label: "String?"
            case .image: "UIImage?"
            case .indicator: "Bool"
            case .progress: "Float"
         }
      }
   }
}
