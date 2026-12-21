//
//  Distribuicao.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

nonisolated struct Distribuicao<Opcao: Hashable & CaseIterable>: Equatable {
    nonisolated struct Item: Equatable, Identifiable {
        let opcao: Opcao
        let valor: Decimal
        let fracao: Double
        var id: Opcao { opcao }
    }
    
    let itens: [Item]
    
    init(_ lancamentos: some Sequence<(Opcao, Decimal)>) {
        var somas: [Opcao: Decimal] = [:]
        
        for (opcao, valor) in lancamentos {
            somas[opcao, default: 0] += valor
        }
        
        let total = somas.values.reduce(0, +)
        
        itens = Opcao.allCases.enumerated()
            .compactMap { indice, opcao -> (indice: Int, item: Item)? in
                guard let valor = somas[opcao], valor != 0, total != 0 else {
                    return nil
                }
                let fracao = NSDecimalNumber(decimal: valor / total).doubleValue
                
                return (indice, Item(opcao: opcao,
                                     valor: valor,
                                     fracao: fracao))
            }
            .sorted { a, b in
                a.item.valor != b.item.valor
                ? a.item.valor > b.item.valor
                : a.indice < b.indice
            }
            .map(\.item)
    }
}
