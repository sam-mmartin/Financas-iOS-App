//
//  ResumoDoBancoTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

/// A consulta do mês (antes) e o período filtrado em memória (depois)
/// dão os mesmos totais, sobre o mesmo banco.
@MainActor
@Suite struct ResumoDoBancoTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func periodoFiltradoDaOsMesmosTotaisDaConsultaDoMes() throws {
        let novembro = Mes(contendo: dia(2026, 11, 15), calendario: calendario)
        
        contexto.insert(Receita(descricao: "Salário", valor: d("7000"), data: dia(2026, 10, 5),
                                origem: .salario, dataRecebimento: dia(2026, 10, 5)))
        contexto.insert(Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 11, 5),
                                origem: .salario, dataRecebimento: dia(2026, 11, 5)))
        contexto.insert(Receita(descricao: "Freela", valor: d("800"), data: dia(2026, 11, 30, hora: 23, minuto: 59),
                                origem: .freelance))
        contexto.insert(Despesa(descricao: "Aluguel", valor: d("990"), data: dia(2026, 11, 1, hora: 0),
                                formaPagamento: .pix, dataPagamento: dia(2026, 11, 1)))
        contexto.insert(Despesa(descricao: "Luz", valor: d("120.50"), data: dia(2026, 11, 20),
                                formaPagamento: .boleto))
        contexto.insert(Despesa(descricao: "Dezembro", valor: d("50"), data: dia(2026, 12, 1, hora: 0),
                                formaPagamento: .pix))
        try contexto.save()
        
        let antes = Apuracao(receitas: try contexto.fetch(FetchDescriptor(predicate: Receita.doMes(novembro))),
                             despesas: try contexto.fetch(FetchDescriptor(predicate: Despesa.doMes(novembro))))
        
        let receitas = try contexto.fetch(FetchDescriptor<Receita>()).map { ResumoDoPeriodo.Lancamento($0) }
        let despesas = try contexto.fetch(FetchDescriptor<Despesa>()).map { ResumoDoPeriodo.Lancamento($0) }
        let depois = ResumoDoPeriodo(mes: novembro, receitas: receitas, despesas: despesas)
        
        #expect(depois.apuracao == antes)
        #expect(depois.apuracao.totalReceitas == d("8100"))
        #expect(depois.apuracao.totalAPagar == d("120.50"))
    }
}
