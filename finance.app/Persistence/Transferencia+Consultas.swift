//
//  Transferencia+Consultas.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData

extension Transferencia {
    static func doMes(_ mes: Mes) -> Predicate<Transferencia> {
        let inicio = mes.inicio
        let fim = mes.fim
        
        return #Predicate {
            $0.data >= inicio && $0.data < fim
        }
    }
    
    /// A ordem da lista: a mais recente primeiro e, no empate, o id, para as
    /// linhas nunca trocarem de lugar.
    static var maisRecentesPrimeiro: [SortDescriptor<Transferencia>] {
        [SortDescriptor(\.data, order: .reverse), SortDescriptor(\.id)]
    }
}
