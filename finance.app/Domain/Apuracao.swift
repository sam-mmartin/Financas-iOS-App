//
//  Apuracao.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

nonisolated struct Apuracao: Equatable {
    nonisolated struct ItemDespesa: Equatable {
        let valor: Decimal
        let paga: Bool
    }
    
    nonisolated struct ItemReceita: Equatable {
        let valor: Decimal
        let recebida: Bool
    }
    
    let totalReceitas: Decimal
    let totalDespesas: Decimal
    let totalRecebido: Decimal
    let totalPago: Decimal
    
    var totalAReceber: Decimal {
        totalReceitas - totalRecebido
    }
    
    var totalAPagar: Decimal {
        totalDespesas - totalPago
    }
    
    var saldoPrevisto: Decimal {
        totalReceitas - totalDespesas
    }
    
    var saldoRealizado: Decimal {
        totalRecebido - totalPago
    }
    
    init(receitas: some Sequence<ItemReceita>, despesas: some Sequence<ItemDespesa>) {
        let somaReceitas = Self.somar(receitas.lazy.map {
            ($0.valor, $0.recebida)
        })
        let somaDespesas = Self.somar(despesas.lazy.map {
            ($0.valor, $0.paga)
        })
        totalReceitas = somaReceitas.total
        totalRecebido = somaReceitas.efetivado
        totalDespesas = somaDespesas.total
        totalPago = somaDespesas.efetivado
    }
    
    private static func somar(_ itens: some Sequence<(Decimal, Bool)>) -> (total: Decimal, efetivado: Decimal) {
        var total: Decimal = 0
        var efetivado: Decimal = 0
        
        for (valor, efetivo) in itens {
            total += valor
            
            if efetivo {
                efetivado += valor
            }
        }
        
        return (total, efetivado)
    }
}
