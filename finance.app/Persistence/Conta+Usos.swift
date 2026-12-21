//
//  Conta+Usos.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

/// O que usa uma conta: os lançamentos e as recorrências que ficam sem conta
/// quando ela é excluída (.nullify).
struct UsosConta: Equatable {
    let despesas: Int
    let receitas: Int
    let recorrencias: Int
    
    var aviso: String {
        var usos: [String] = []
        
        if despesas > 0 {
            usos.append("\(despesas) despesa(s)")
        }
        
        if receitas > 0 {
            usos.append("\(receitas) receita(s)")
        }
        
        if recorrencias > 0 {
            usos.append("\(recorrencias) recorrência(s)")
        }
        
        guard let ultimo = usos.last else {
            return "Nenhum lançamento ou recorrência usa esta conta."
        }
        
        let lista = usos.count == 1
        ? ultimo
        : usos.dropLast().joined(separator: ", ") + " e " + ultimo
        
        return lista + " ficarão sem conta."
    }
    
    /// Quando a contagem falha: nunca dizer que nada usa a conta sem saber.
    static let avisoSemContagem = "Não deu para contar o que usa esta conta. Ao excluir, os lançamentos e recorrências dela ficarão sem conta, e as transferências dela serão apagadas."
}

extension Conta {
    /// Conta no banco, sem carregar os lançamentos. Lança o erro em vez de devolver 0:
    /// um zero inventado diria que a exclusão não afeta nada.
    func usos(em contexto: ModelContext) throws -> UsosConta {
        let id = persistentModelID
        
        let despesas = FetchDescriptor<Despesa>(predicate: #Predicate {
            $0.conta?.persistentModelID == id
        })
        let receitas = FetchDescriptor<Receita>(predicate: #Predicate {
            $0.conta?.persistentModelID == id
        })
        let recorrencias = FetchDescriptor<Recorrencia>(predicate: #Predicate {
            $0.conta?.persistentModelID == id
        })
        
        return UsosConta(despesas: try contexto.fetchCount(despesas),
                         receitas: try contexto.fetchCount(receitas),
                         recorrencias: try contexto.fetchCount(recorrencias))
    }
}
