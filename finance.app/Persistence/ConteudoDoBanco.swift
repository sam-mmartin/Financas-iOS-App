//
//  ConteudoDoBanco.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData

struct ConteudoDoBanco: Equatable {
    var temDespesas = false
    var temReceitas = false
    var temRecorrencias = false
    var temCategorias = false
    var temContas = false
    var temTransferencias = false
    
    /// Categorias e contas podem existir: a importação as reaproveita pelo nome.
    /// Transferências não: importar por cima delas duplicaria o dinheiro movido.
    var aceitaImportacao: Bool {
        !temDespesas && !temReceitas && !temRecorrencias && !temTransferencias
    }
    
    var temOQueGuardarNoBackup: Bool {
        !aceitaImportacao || temCategorias || temContas
    }
    
    var temOQueGuardarNasPlanilhas: Bool {
        temDespesas || temReceitas
    }
    
    @MainActor
    static func ler(_ contexto: ModelContext) throws -> ConteudoDoBanco {
        ConteudoDoBanco(temDespesas: try existe(Despesa.self, em: contexto),
                        temReceitas: try existe(Receita.self, em: contexto),
                        temRecorrencias: try existe(Recorrencia.self, em: contexto),
                        temCategorias: try existe(Categoria.self, em: contexto),
                        temContas: try existe(Conta.self, em: contexto),
                        temTransferencias: try existe(Transferencia.self, em: contexto))
    }
    
    @MainActor
    private static func existe<Modelo: PersistentModel>(_ tipo: Modelo.Type, em contexto: ModelContext) throws -> Bool {
        var descritor = FetchDescriptor<Modelo>()
        descritor.fetchLimit = 1
        
        return try contexto.fetchCount(descritor) > 0
    }
}
