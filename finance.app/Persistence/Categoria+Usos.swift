//
//  Categoria+Usos.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation
import SwiftData

/// O que usa uma categoria: as despesas e recorrências que ficam sem categoria
/// quando ela é excluída (.nullify).
struct UsosCategoria: Equatable {
    let despesas: Int
    let recorrencias: Int
    
    var aviso: String {
        var usos: [String] = []
        
        if despesas > 0 {
            usos.append("\(despesas) despesa(s)")
        }
        
        if recorrencias > 0 {
            usos.append("\(recorrencias) recorrência(s)")
        }
        
        return usos.isEmpty
        ? "Nenhuma despesa ou recorrência usa esta categoria."
        : usos.joined(separator: " e ") + " ficarão sem categoria."
    }
    
    /// Quando a contagem falha: nunca dizer que nada usa a categoria sem saber.
    static let avisoSemContagem = "Não deu para contar o que usa esta categoria. Ao excluir, as despesas e recorrências dela ficarão sem categoria."
}

extension Categoria {
    /// Conta no banco, sem carregar os lançamentos. Lança o erro em vez de devolver 0:
    /// um zero inventado diria que a exclusão não afeta nada.
    func usos(em contexto: ModelContext) throws -> UsosCategoria {
        let id = persistentModelID
        
        let despesas = FetchDescriptor<Despesa>(predicate: #Predicate {
            $0.categoria?.persistentModelID == id
        })
        let recorrencias = FetchDescriptor<Recorrencia>(predicate: #Predicate {
            $0.categoria?.persistentModelID == id
        })
        
        return UsosCategoria(despesas: try contexto.fetchCount(despesas),
                             recorrencias: try contexto.fetchCount(recorrencias))
    }
}
