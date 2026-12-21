//
//  Local.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import Foundation

nonisolated struct Local: Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double
    var nome: String?
}

extension Local {
    nonisolated static let precisaMaxima: Double = 100
    
    nonisolated static func precisaoSuficiente(_ metros: Double) -> Bool {
        metros >= 0 && metros <= precisaMaxima
    }
}
