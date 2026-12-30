//
//  ControllerMemberMacros.swift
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

public struct ChildMacro: PeerMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingPeersOf declaration: some DeclSyntaxProtocol,
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      _ = try RootViewName(in: context)
      guard let field = declaration.as(VariableDeclSyntax.self),
         field.bindingSpecifier.text == "let", field.bindings.count == 1,
         field.bindings.first?.accessorBlock == nil,
         field.bindings.first?.pattern.is(IdentifierPatternSyntax.self) == true,
         !field.modifiers.isTypeMember
      else {
         throw MacroExpansionErrorMessage(
            "Use @Child on a single stored instance let in the controller")
      }
      return []
   }
}

public struct OutletMacro: AccessorMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingAccessorsOf declaration: some DeclSyntaxProtocol,
      in context: some MacroExpansionContext
   ) throws -> [AccessorDeclSyntax] {
      let root = try RootViewName(in: context)
      guard let variable = declaration.as(VariableDeclSyntax.self),
         !variable.modifiers.isTypeMember, variable.bindingSpecifier.text == "var",
         variable.bindings.count == 1,
         let binding = variable.bindings.first, binding.initializer == nil,
         binding.accessorBlock == nil, binding.typeAnnotation != nil,
         let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier
      else {
         throw MacroExpansionErrorMessage("Use @Outlet on a single typed var without an initializer")
      }
      let path: [String]
      if let argument = node.argumentsList.first {
         guard let components = argument.viewPath else {
            throw MacroExpansionErrorMessage(#"Use a property path for @Outlet, for example \.header.titleLabel"#)
         }
         path = components
      } else {
         path = [name.bindingName]
      }
      var body: [CodeBlockItemSyntax] = []
      let value = root.read(path, into: &body, in: context)
      body.append("return \(value)")
      return ["get { \(CodeBlockItemListSyntax(body)) }"]
   }
}

public struct ActionMacro: PeerMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingPeersOf declaration: some DeclSyntaxProtocol,
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      _ = try RootViewName(in: context)
      guard let method = declaration.as(FunctionDeclSyntax.self),
         !method.modifiers.isTypeMember, method.genericParameterClause == nil,
         method.signature.parameterClause.parameters.isEmpty,
         method.signature.effectSpecifiers?.throwsClause == nil,
         method.signature.returnClause == nil
      else {
         throw MacroExpansionErrorMessage(
            "Use @Action on a nonthrowing instance method with no parameters or return clause")
      }
      if node.argumentsList.isEmpty {
         if method.signature.effectSpecifiers?.asyncSpecifier != nil {
            throw MacroExpansionErrorMessage("An async action requires a control key path")
         }
      } else if node.actionBinding == nil {
         throw MacroExpansionErrorMessage(#"Use property paths for @Action, for example \.header.button"#)
      }
      return []
   }
}
