//
//  RecalculoSobDemanda.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation

/// Quando recalcular um valor caro de uma tela: na hora, se ela está visível; se
/// está escondida (outra aba), só quando voltar, e só se algo mudou nesse tempo.
nonisolated struct RecalculoSobDemanda: Equatable {
    private(set) var visivel = false
    /// Começa pendente: a primeira aparição sempre calcula.
    private(set) var pendente = true
    
    /// A tela apareceu. Devolve se precisa recalcular.
    mutating func apareceu() -> Bool {
        visivel = true
        let precisa = pendente
        pendente = false
        return precisa
    }
    
    mutating func sumiu() {
        visivel = false
    }
    
    /// O banco mudou. Devolve se precisa recalcular agora; escondida, fica para depois.
    mutating func mudou() -> Bool {
        guard visivel else {
            pendente = true
            return false
        }
        
        return true
    }
}
