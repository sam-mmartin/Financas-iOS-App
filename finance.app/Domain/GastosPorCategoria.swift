//
//  GastosPorCategoria.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import Foundation

nonisolated struct GastosPorCategoria<Chave: Hashable>: Equatable {
    nonisolated struct Linha: Equatable, Identifiable {
        let categoria: Chave?
        let gasto: Decimal
        let orcamento: Decimal?
        
        var id: Chave? { categoria }
        var restante: Decimal? {
            orcamento.map {
                $0 - gasto
            }
        }
        var excedeu: Bool {
            restante.map {
                $0 < 0
            } ?? false
        }
        var usoDoOrcamento: Double? {
            guard let orcamento, orcamento > 0 else {
                return nil
            }
            
            return NSDecimalNumber(decimal: gasto / orcamento).doubleValue
        }
    }
    
    let linhas: [Linha]
    var totalOrcado: Decimal {
        linhas.compactMap(\.orcamento).reduce(0, +)
    }
    
    init(categorias: [(Chave, Decimal?)],
         despesas: some Sequence<(Chave?, Decimal)>) {
        var gastos: [Chave: Decimal] = [:]
        var semCategoria: Decimal = 0
        
        for (categoria, valor) in despesas {
            if let categoria {
                gastos[categoria, default: 0] += valor
            } else {
                semCategoria += valor
            }
        }
        
        let comCategoria = categorias.enumerated()
            .compactMap { indice, par -> (indice: Int, linha: Linha)? in
                let (categoria, orcamento) = par
                let gasto = gastos[categoria] ?? 0
                guard gasto != 0 || orcamento != nil else {
                    return nil
                }
                
                return (indice, Linha(categoria: categoria,
                                      gasto: gasto,
                                      orcamento: orcamento))
            }
            .sorted { a, b in
                a.linha.gasto != b.linha.gasto
                ? a.linha.gasto > b.linha.gasto
                : a.indice < b.indice
            }
            .map(\.linha)
        
        linhas = semCategoria == 0
        ? comCategoria
        : comCategoria + [Linha(categoria: nil,
                                gasto: semCategoria,
                                orcamento: nil)]
    }
}
