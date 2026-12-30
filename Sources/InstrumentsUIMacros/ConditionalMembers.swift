//
//  ConditionalMembers.swift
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

import SwiftIfConfig
import SwiftSyntax
import SwiftSyntaxMacros

/// Selects declarations and attributes using the client's build configuration.
struct ConditionalMembers {
   private let configuration: (any BuildConfiguration)?
   private var selections: [[String]: Int] = [:]

   init(in context: some MacroExpansionContext) {
      configuration = context.buildConfiguration
   }

   var isConditional: Bool { !selections.isEmpty }

   private struct Unresolved: Error {
      let directive: IfConfigDeclSyntax
      let conditions: [String]
   }

   private func activeClause(_ directive: IfConfigDeclSyntax) throws -> IfConfigClauseSyntax? {
      if let configuration {
         let (clause, diagnostics) = directive.activeClause(in: configuration)
         if diagnostics.isEmpty { return clause }
      }

      // Static build configurations cannot evaluate canImport. Use the same choice for
      // repeated guards, including guards shared by a declaration and an attribute.
      let conditions = directive.clauses.compactMap { $0.condition?.trimmedDescription }
      guard let index = selections[conditions] else {
         throw Unresolved(directive: directive, conditions: conditions)
      }
      return directive.clauses.dropFirst(index).first
   }

   enum Role {
      case controller, view, reusable
   }

   func members(in list: MemberBlockItemListSyntax, for role: Role) throws -> [DeclSyntax] {
      var result: [DeclSyntax] = []
      for item in list {
         guard let directive = item.decl.as(IfConfigDeclSyntax.self) else {
            result.append(item.decl)
            continue
         }
         let clause: IfConfigClauseSyntax?
         do {
            clause = try activeClause(directive)
         } catch let unresolved as Unresolved {
            // Ignore unrelated guards. Independent actions can keep their own #if in loadView.
            let names = directive.memberNames
            switch role {
               case .controller:
                  if names.contains("Child") { throw unresolved }
                  if names.contains("Action") { result.append(item.decl) }
               case .view:
                  if !names.isDisjoint(with: ["private", "setup", "init"]) { throw unresolved }
               case .reusable:
                  if !names.isDisjoint(with: ["Content", "setup", "init", "configure"]) { throw unresolved }
            }
            continue
         }
         if case .decls(let nested) = clause?.elements {
            result += try members(in: nested, for: role)
         }
      }
      return result
   }

   func attributes(named name: String, in list: AttributeListSyntax) throws -> [AttributeSyntax] {
      var result: [AttributeSyntax] = []
      for item in list {
         switch item {
            case .attribute(let attribute):
               if attribute.attributeName.trimmedDescription.split(separator: ".").last == Substring(name) {
                  result.append(attribute)
               }
            case .ifConfigDecl(let directive):
               guard directive.tokens(viewMode: .sourceAccurate).contains(where: { $0.text == name }) else { continue }
               if case .attributes(let nested) = try activeClause(directive)?.elements {
                  result += try attributes(named: name, in: nested)
               }
            @unknown default: break
         }
      }
      return result
   }

   // A member-attribute macro can only add an unconditional attribute, such as @objc.
   func contains(
      _ name: String,
      in list: AttributeListSyntax,
      where matches: (AttributeSyntax) -> Bool = { _ in true }
   ) throws -> Bool {
      do {
         return try attributes(named: name, in: list).contains(where: matches)
      } catch let unresolved as Unresolved {
         var answers: Set<Bool> = []
         for index in 0...unresolved.conditions.count {
            var branch = self
            branch.selections[unresolved.conditions] = index
            answers.insert(try branch.contains(name, in: list, where: matches))
         }
         guard answers.count == 1 else {
            throw MacroExpansionErrorMessage("Place the entire declaration inside #if when conditionally applying @\(name)")
         }
         return answers.contains(true)
      }
   }

   func expand(
      _ list: MemberBlockItemListSyntax,
      for role: Role,
      generate: ([DeclSyntax], ConditionalMembers) throws -> [DeclSyntax]
   ) throws -> [DeclSyntax] {
      do {
         return try generate(members(in: list, for: role), self)
      } catch let unresolved as Unresolved {
         // Preserve the directive in the expansion so only the compiler's active branch
         // contributes members or diagnostics. A missing else still needs the common members.
         var clauses = Array(unresolved.directive.clauses)
         if clauses.last?.condition != nil {
            clauses.append(IfConfigClauseSyntax(poundKeyword: .poundElseToken()))
         }
         for index in clauses.indices {
            var branch = self
            branch.selections[unresolved.conditions] = index
            let generated = try branch.expand(list, for: role, generate: generate)
            let members = generated.map { MemberBlockItemSyntax(decl: $0) }
            clauses[index].elements = .decls(MemberBlockItemListSyntax(members))
         }
         return [DeclSyntax(IfConfigDeclSyntax(clauses: IfConfigClauseListSyntax(clauses)))]
      } catch let error as MacroExpansionErrorMessage where isConditional {
         return ["#error(\(literal: error.message))"]
      }
   }
}

private extension IfConfigDeclSyntax {
   // Inspect only the declarations directly in each branch, never nested types or method bodies.
   var memberNames: Set<String> {
      var names: Set<String> = []
      for clause in clauses {
         guard case .decls(let members) = clause.elements else { continue }
         for member in members {
            let declaration = member.decl
            if let nested = declaration.as(IfConfigDeclSyntax.self) {
               names.formUnion(nested.memberNames)
            } else if let field = declaration.as(VariableDeclSyntax.self) {
               if field.modifiers.contains(where: { $0.name.text == "private" }) { names.insert("private") }
               names.formUnion(field.attributes.tokens(viewMode: .sourceAccurate).map(\.text))
            } else if declaration.is(InitializerDeclSyntax.self) {
               names.insert("init")
            } else if let named = declaration.asProtocol(NamedDeclSyntax.self) {
               names.insert(named.name.text)
               if let method = declaration.as(FunctionDeclSyntax.self) {
                  names.formUnion(method.attributes.tokens(viewMode: .sourceAccurate).map(\.text))
               }
            }
         }
      }
      return names
   }
}
