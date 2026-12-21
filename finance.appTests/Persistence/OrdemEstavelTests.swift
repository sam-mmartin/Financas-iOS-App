//
//  OrdemEstavelTests.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

/// Dois lançamentos iguais no mesmo dia não trocam de lugar.
/// O `id` desempata nas listas e no CSV.
@MainActor
@Suite struct OrdemEstavelTests {
    let container: ModelContainer
    let fevereiro = Mes(contendo: dia(2026, 2, 15), calendario: calendarioSaoPaulo())
    let primeiro = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    let segundo = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    /// Mesma data e descrição; o id maior entra primeiro, de propósito.
    private func despesasEmpatadas() throws {
        for id in [segundo, primeiro] {
            let despesa = Despesa(descricao: "Café", valor: d("5"), data: dia(2026, 2, 10), formaPagamento: .pix)
            despesa.id = id
            contexto.insert(despesa)
        }
        try contexto.save()
    }
    
    private func receitasEmpatadas() throws {
        for id in [segundo, primeiro] {
            let receita = Receita(descricao: "Freela", valor: d("100"), data: dia(2026, 2, 10), origem: .outra)
            receita.id = id
            contexto.insert(receita)
        }
        try contexto.save()
    }
    
    @Test func listaDeDespesasDesempataPeloId() throws {
        try despesasEmpatadas()
        
        let despesas = try contexto.fetch(Despesa.descritor(Despesa.doMes(fevereiro),
                                                            ordem: Despesa.maisRecentesPrimeiro))
        
        #expect(despesas.map(\.id) == [primeiro, segundo])
    }
    
    @Test func arquivoDeDespesasDesempataPeloId() throws {
        try despesasEmpatadas()
        
        let despesas = try contexto.fetch(Despesa.descritor(ordem: Despesa.cronologica))
        
        #expect(despesas.map(\.id) == [primeiro, segundo])
    }
    
    @Test func listaDeReceitasDesempataPeloId() throws {
        try receitasEmpatadas()
        
        let receitas = try contexto.fetch(FetchDescriptor(predicate: Receita.doMes(fevereiro),
                                                          sortBy: Receita.maisRecentesPrimeiro))
        
        #expect(receitas.map(\.id) == [primeiro, segundo])
    }
    
    @Test func arquivoDeReceitasDesempataPeloId() throws {
        try receitasEmpatadas()
        
        let receitas = try contexto.fetch(FetchDescriptor(sortBy: Receita.cronologica))
        
        #expect(receitas.map(\.id) == [primeiro, segundo])
    }
}
