//
//  OpcaoExibivel.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import Foundation

nonisolated protocol OpcaoExibivel: CaseIterable, Identifiable, Hashable {
    var nome: String { get }
    var icone: String { get }
}
