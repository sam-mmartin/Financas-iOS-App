//
//  Backup+Conferencia.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData

extension Backup {
    /// A mesma conferência de `problemaParaRestaurar(em:)`, sem travar a tela:
    /// despesas e receitas são lidas em lotes, devolvendo a vez à interface entre
    /// um lote e outro, e a validação roda fora da thread principal. Para no meio
    /// se a tela sair (a tarefa é cancelada).
    @MainActor
    static func problemaParaRestaurarEmPartes(em contexto: ModelContext, lote: Int = 500) async -> String? {
        do {
            let copia = try await lerEmPartes(de: contexto, lote: lote)
            return await validarForaDaTela(copia)
        } catch is CancellationError {
            return nil
        } catch {
            return error.localizedDescription
        }
    }
    
    /// Como `init(de:)`, com despesas e receitas lidas em lotes de `lote`.
    @MainActor
    static func lerEmPartes(de contexto: ModelContext, lote: Int = 500, geradaEm: Date = .now) async throws -> Backup {
        let categorias = try contexto.fetch(FetchDescriptor<Categoria>(sortBy: ordemCategorias))
            .map { CategoriaSalva($0) }
        let contas = try contexto.fetch(FetchDescriptor<Conta>(sortBy: ordemContas))
            .map { ContaSalva($0) }
        let recorrencias = try contexto.fetch(FetchDescriptor<Recorrencia>(sortBy: ordemRecorrencias))
            .map { RecorrenciaSalva($0) }
        let despesas = try await emLotes(Despesa.descritor(ordem: Despesa.cronologica),
                                         lote: lote, em: contexto) { DespesaSalva($0) }
        let receitas = try await emLotes(FetchDescriptor<Receita>(sortBy: Receita.cronologica),
                                         lote: lote, em: contexto) { ReceitaSalva($0) }
        let transferencias = try contexto.fetch(FetchDescriptor<Transferencia>(sortBy: ordemTransferencias))
            .map { TransferenciaSalva($0) }
        
        return Backup(geradaEm: geradaEm,
                      categorias: categorias,
                      contas: contas,
                      recorrencias: recorrencias,
                      despesas: despesas,
                      receitas: receitas,
                      transferencias: transferencias)
    }
    
    /// Busca de `lote` em `lote`, na ordem do descritor (que precisa ser estável:
    /// as ordens do backup terminam no id). Entre um lote e outro, a interface
    /// tem a vez.
    @MainActor
    private static func emLotes<Modelo: PersistentModel, Salvo>(_ base: FetchDescriptor<Modelo>,
                                                               lote: Int,
                                                               em contexto: ModelContext,
                                                               _ converter: (Modelo) -> Salvo) async throws -> [Salvo] {
        var descritor = base
        descritor.fetchLimit = lote
        var salvos: [Salvo] = []
        
        while true {
            try Task.checkCancellation()
            descritor.fetchOffset = salvos.count
            
            let parte = try contexto.fetch(descritor)
            salvos += parte.map(converter)
            
            guard parte.count == lote else {
                return salvos
            }
            
            await Task.yield()
        }
    }
    
    /// Só tipos de valor: pode sair da thread principal.
    @concurrent
    nonisolated private static func validarForaDaTela(_ copia: Backup) async -> String? {
        do {
            try copia.validar()
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}
