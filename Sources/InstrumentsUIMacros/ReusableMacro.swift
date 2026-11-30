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

public enum ReusableMacroError: Error, CustomStringConvertible {
   case mutualExclusion(appliedName: String, conflictingName: String)

   // MARK: - CustomStringConvertible

   public var description: String {
      switch self {
         case let .mutualExclusion(appliedName, conflictingName):
            return "@\(appliedName) can't be applied at the same time with @\(conflictingName)"
      }
   }
}

public struct ReusableMacro: ExtensionMacro {
   public static func expansion(
      of node: AttributeSyntax,
      attachedTo declaration: some DeclGroupSyntax,
      providingExtensionsOf type: some TypeSyntaxProtocol,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [ExtensionDeclSyntax] {
      let reusableClassName = "ReusableClass"
      let reusableNibName = "ReusableNib"

      guard let appliedName = node.attributeName.as(IdentifierTypeSyntax.self)?.name.text else {
         return []
      }

      let exclusionName: String? = if appliedName == reusableClassName {
         reusableNibName
      } else if appliedName == reusableNibName {
         reusableClassName
      } else {
         nil
      }

      guard let exclusionName else {
         return []
      }

      for attribute in declaration.attributes {
         guard
            let attr = attribute.as(AttributeSyntax.self),
            let name = attr.attributeName.as(IdentifierTypeSyntax.self)?.name.text
         else {
            continue
         }

         if name == exclusionName {
            throw ReusableMacroError.mutualExclusion(
               appliedName: appliedName,
               conflictingName: exclusionName
            )
         }
      }

      var isPublic = false
      let publicityModifiers: Set<String> = ["open", "public"]
      for modifier in declaration.modifiers {
         if publicityModifiers.contains(modifier.name.text) {
            isPublic = true
            break
         }
      }

      return if appliedName == reusableClassName {
         try _generateReusableClassConformance(for: type, isPublic: isPublic)
      } else if appliedName == reusableNibName {
         try _generateReusableNibConformance(for: type, isPublic: isPublic)
      } else {
         []
      }
   }

   private static func _generateReusableClassConformance(
      for type: some TypeSyntaxProtocol,
      isPublic: Bool
   ) throws -> [ExtensionDeclSyntax] {
      let extensionDecl = try ExtensionDeclSyntax("extension \(type): ReusableView") {
         try VariableDeclSyntax("\(raw: isPublic ? "public " : "")static var reuseIdentifier: String") {
            CodeBlockItemSyntax(#""\(\#(type).self)""#)
         }
      }
      return [extensionDecl]
   }

   private static func _generateReusableNibConformance(
      for type: some TypeSyntaxProtocol,
      isPublic: Bool
   ) throws -> [ExtensionDeclSyntax] {
      let extensionDecl = try ExtensionDeclSyntax("extension \(type): NibReusableView") {
         try VariableDeclSyntax("\(raw: isPublic ? "public " : "")static var reuseIdentifier: String") {
            CodeBlockItemSyntax(#""\(\#(type).self)""#)
         }
         try VariableDeclSyntax("\(raw: isPublic ? "public " : "")static var nibName: String") {
            CodeBlockItemSyntax(#""\(\#(type).self)""#)
         }
         try VariableDeclSyntax("\(raw: isPublic ? "public " : "")static var nibBundle: Bundle") {
            CodeBlockItemSyntax(#"Bundle(for: \#(type).self)"#)
         }
      }
      return [extensionDecl]
   }
}
