//
//  DescritorDespesaTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct DescritorDespesaTests {
    let container: ModelContainer
    let marco = Mes(contendo: dia(2026, 3, 15), calendario: calendarioSaoPaulo())
    
    init() throws {
        container = try Banco.emMemoria()
        let contexto = container.mainContext
        let mercado = Categoria(nome: "Mercado")
        contexto.insert(mercado)
        
        contexto.insert(Despesa(descricao: "A", valor: d("1"), data: dia(2026, 3, 2),
                                formaPagamento: .pix, categoria: mercado))
        contexto.insert(Despesa(descricao: "C", valor: d("3"), data: dia(2026, 3, 31, hora: 23, minuto: 30),
                                formaPagamento: .pix))
        contexto.insert(Despesa(descricao: "B", valor: d("2"), data: dia(2026, 3, 10),
                                formaPagamento: .pix, categoria: mercado))
        contexto.insert(Despesa(descricao: "Abril", valor: d("9"), data: dia(2026, 4, 1),
                                formaPagamento: .pix))
        try contexto.save()
    }
    
    @Test func filtraOMesEOrdenaDoMaisRecente() throws {
        let descritor = Despesa.descritor(Despesa.doMes(marco),
                                          ordem: [SortDescriptor(\.data, order: .reverse)])
        let despesas = try container.mainContext.fetch(descritor)
        
        #expect(despesas.map(\.descricao) == ["C", "B", "A"])
        #expect(despesas.compactMap(\.categoria?.nome) == ["Mercado", "Mercado"])
    }
    
    @Test func semPredicadoTrazTudo() throws {
        let despesas = try container.mainContext.fetch(Despesa.descritor(ordem: [SortDescriptor(\.data)]))
        #expect(despesas.map(\.descricao) == ["A", "B", "C", "Abril"])
    }
    
    @Test func preCarregaCategoriaERecorrencia() {
        let caminhos = Despesa.descritor().relationshipKeyPathsForPrefetching
        #expect(caminhos.contains(\Despesa.categoria))
        #expect(caminhos.contains(\Despesa.recorrencia))
    }
    
    @Test func mesmaDataSaiEmOrdemDeDescricao() throws {
        let contexto = container.mainContext
        
        for descricao in ["Luz", "Feira", "Internet"] {
            contexto.insert(Despesa(descricao: descricao, valor: d("1"), data: dia(2026, 3, 20),
                                    formaPagamento: .pix))
        }
        try contexto.save()
        
        let despesas = try contexto.fetch(Despesa.descritor(Despesa.doMes(marco),
                                                            ordem: Despesa.maisRecentesPrimeiro))
        
        #expect(despesas.map(\.descricao) == ["C", "Feira", "Internet", "Luz", "B", "A"])
    }
}
