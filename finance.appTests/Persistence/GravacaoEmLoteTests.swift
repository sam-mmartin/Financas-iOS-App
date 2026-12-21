//
//  GravacaoEmLoteTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct GravacaoEmLoteTests {
    struct Falha: Error {}
    
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func salario() -> Receita {
        Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 11, 5), origem: .salario)
    }
    
    @Test func falhaNoMeioNaoDeixaNadaNemEntraNoDesfazer() throws {
        let desfazer = UndoManager()
        contexto.undoManager = desfazer
        
        #expect(throws: Falha.self) {
            try contexto.gravarEmLote {
                contexto.insert(salario())
                throw Falha()
            }
        }
        
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 0)
        #expect(!contexto.hasChanges)
        #expect(!desfazer.canUndo)
    }
    
    @Test func sucessoSalvaEDevolveOResultadoForaDoDesfazer() throws {
        let desfazer = UndoManager()
        contexto.undoManager = desfazer
        
        let total = try contexto.gravarEmLote {
            contexto.insert(salario())
            return 1
        }
        
        #expect(total == 1)
        #expect(!contexto.hasChanges)
        #expect(!desfazer.canUndo)
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 1)
    }
    
    /// O rollback desfaz só o lote: o que estava pendente antes continua lá.
    @Test func pendenteDeAntesDoLoteNaoSePerdeNaFalha() throws {
        contexto.insert(Despesa(descricao: "Digitada antes", valor: d("10"), data: dia(2026, 11, 5),
                                formaPagamento: .pix))
        
        #expect(throws: Falha.self) {
            try contexto.gravarEmLote {
                contexto.insert(salario())
                throw Falha()
            }
        }
        
        #expect(try contexto.fetch(FetchDescriptor<Despesa>()).map(\.descricao) == ["Digitada antes"])
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 0)
    }
}
