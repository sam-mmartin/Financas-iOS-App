//
//  Arredondamento.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation

nonisolated enum Arredondamento {
    static let limite: Double = 1_000_000_000_000
    
    static func reais(_ valor: Double) -> Decimal? {
        guard valor.isFinite, abs(valor) <= limite else {
            return nil
        }
        
        return Decimal(Int((valor * 100).rounded())) / 100
    }
    
    /// Se o valor cabe em centavos: arredondado para duas casas, continua igual.
    /// Não usa `exponent`, porque um Decimal nem sempre vem normalizado
    /// (`10.500` pode ter expoente -3 e ainda assim valer 10,50).
    static func temNoMaximoCentavos(_ valor: Decimal) -> Bool {
        var original = valor
        var arredondado = Decimal()
        NSDecimalRound(&arredondado, &original, 2, .plain)
        
        return arredondado == valor
    }
}
