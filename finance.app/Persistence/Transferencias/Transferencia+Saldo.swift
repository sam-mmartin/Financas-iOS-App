//
//  Transferencia+Saldo.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData

extension Transferencia {
    /// A saída na conta de origem, já efetivada na data.
    var saida: SaldoMensalDaConta.Movimento {
        .despesa(valor, vencimento: data, pagaEm: data)
    }
    
    /// A entrada na conta de destino, já efetivada na data.
    var entrada: SaldoMensalDaConta.Movimento {
        .receita(valor, vencimento: data, recebidaEm: data)
    }
    
    /// As transferências da conta como movimentos do saldo: saída na origem,
    /// entrada no destino. Assim elas seguem a mesma regra de mês dos
    /// lançamentos, com o transporte para o mês seguinte.
    @MainActor
    static func movimentos(da conta: Conta, em contexto: ModelContext) throws -> [SaldoMensalDaConta.Movimento] {
        let id = conta.id
        let transferencias = try contexto.fetch(FetchDescriptor<Transferencia>(predicate: #Predicate {
            $0.origemID == id || $0.destinoID == id
        }))
        
        return transferencias.compactMap { transferencia in
            switch transferencia.sentido(para: conta) {
            case .saida: transferencia.saida
            case .entrada: transferencia.entrada
            case nil: nil
            }
        }
    }
}
