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

extension AttributeSyntax {
   var argumentsList: [ExprSyntax] {
      arguments?.as(LabeledExprListSyntax.self)?.map(\.expression) ?? []
   }

   var actionBinding: (controls: [String], event: ExprSyntax?)? {
      guard let arguments = arguments?.as(LabeledExprListSyntax.self) else { return nil }
      var controls: [String] = []
      var event: ExprSyntax?
      for argument in arguments {
         if argument.label?.text == "for" {
            event = argument.expression
            continue
         }
         guard let path = argument.expression.as(KeyPathExprSyntax.self),
            path.root == nil, path.components.count == 1,
            case .property(let property) = path.components.first?.component,
            property.declName.argumentNames == nil, property.genericArgumentClause == nil
         else { return nil }
         let name = property.declName.baseName.bindingName
         if !controls.contains(name) {
            controls.append(name)
         }
      }
      return controls.isEmpty ? nil : (controls, event)
   }
}

struct RootViewName {
   let type: String
   let property: String

   func read(_ name: String) -> ExprSyntax {
      "\(raw: type).__read\(raw: name)(self.\(raw: property), Self.__OutletAccess.__shared)"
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
         controller.attributes.attribute("Controller") != nil
      else {
         throw MacroExpansionErrorMessage("Declare this member directly in a @Controller class")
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
