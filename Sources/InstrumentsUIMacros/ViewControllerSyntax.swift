//
//  ViewControllerSyntax.swift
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

import SwiftSyntax
import SwiftSyntaxMacros

extension TokenSyntax {
   // Generated identifiers use the unescaped name, even for a Swift keyword.
   var bindingName: String {
      Identifier(self)?.name ?? text
   }
}

extension AttributeListSyntax {
   func attribute(_ name: String) -> AttributeSyntax? {
      compactMap { $0.as(AttributeSyntax.self) }.first {
         $0.attributeName.trimmedDescription.split(separator: ".").last == Substring(name)
      }
   }
}

extension ExprSyntax {
   var viewPath: [String]? {
      guard let path = self.as(KeyPathExprSyntax.self),
         path.root == nil, !path.components.isEmpty
      else { return nil }
      var names: [String] = []
      for component in path.components {
         guard case .property(let property) = component.component,
            property.declName.argumentNames == nil, property.genericArgumentClause == nil
         else { return nil }
         names.append(property.declName.baseName.bindingName)
      }
      return names
   }
}

extension AttributeSyntax {
   var argumentsList: [ExprSyntax] {
      arguments?.as(LabeledExprListSyntax.self)?.map(\.expression) ?? []
   }

   var actionBinding: (controls: [[String]], event: ExprSyntax?)? {
      guard let arguments = arguments?.as(LabeledExprListSyntax.self) else { return nil }
      var controls: [[String]] = []
      var event: ExprSyntax?
      for argument in arguments {
         if argument.label?.text == "for" {
            event = argument.expression
            continue
         }
         guard let path = argument.expression.viewPath else { return nil }
         if !controls.contains(path) {
            controls.append(path)
         }
      }
      return controls.isEmpty ? nil : (controls, event)
   }
}

struct RootViewName {
   let type: String
   let property: String

   func read(
      _ path: [String],
      into body: inout [CodeBlockItemSyntax],
      in context: some MacroExpansionContext
   ) -> ExprSyntax {
      let key: ExprSyntax = "Self.__OutletAccess.__shared"
      var value: ExprSyntax = "\(raw: type).__read_\(raw: path[0])(self.\(raw: property), \(key))"
      // Keep each inferred type and pass only the shared subview key beyond the root.
      for name in path.dropFirst() {
         let parent = context.makeUniqueName("__view")
         body.append("let \(parent) = \(value)")
         value = "Swift.type(of: \(parent)).__read_\(raw: name)(\(parent), \(key) as any InstrumentsUI.__ViewAccess)"
      }
      return value
   }

   init(_ controller: ClassDeclSyntax) throws {
      let name = controller.name.text
      guard name.hasSuffix("ViewController"), name != "ViewController" else {
         throw MacroExpansionErrorMessage(
            "Expected a name ending in ViewController, for example SomeViewController for SomeView")
      }
      type = String(name.dropLast("Controller".count))
      property = type.prefix(1).lowercased() + type.dropFirst()
   }

   init(in context: some MacroExpansionContext) throws {
      guard let controller = context.lexicalContext.first?.as(ClassDeclSyntax.self),
         controller.attributes.attribute("ViewController") != nil
      else {
         throw MacroExpansionErrorMessage("Declare this member directly in a @ViewController class")
      }
      try self.init(controller)
   }
}

extension DeclModifierListSyntax {
   var isTypeMember: Bool {
      contains { $0.name.tokenKind == .keyword(.static) || $0.name.tokenKind == .keyword(.class) }
   }

   var publicAccess: String {
      contains { $0.name.tokenKind == .keyword(.open) || $0.name.tokenKind == .keyword(.public) } ? "public " : ""
   }
}
