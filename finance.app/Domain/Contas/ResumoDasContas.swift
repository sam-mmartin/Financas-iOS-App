//
//  ResumoDasContas.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation

/// As contas no mês e o total do dinheiro nelas.
nonisolated struct ResumoDasContas: Equatable, Sendable {
    nonisolated struct Linha: Equatable, Sendable, Identifiable {
        let id: UUID
        let nome: String
        let tipo: TipoConta
        let saldo: SaldoMensalDaConta
    }
    
    let linhas: [Linha]
    
    var temContas: Bool {
        !linhas.isEmpty
    }
    
    /// O dinheiro nas contas, com o que já entrou e saiu.
    var disponivel: Decimal {
        linhas.reduce(0) { $0 + $1.saldo.atual }
    }
    
    var disponivelPrevisto: Decimal {
        linhas.reduce(0) { $0 + $1.saldo.previsto }
    }
}
