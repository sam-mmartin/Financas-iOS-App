//
//  PreviaImportacaoViagemTests.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//

import Foundation
import SwiftData
import Testing
import ContratoViagemFinancas
@testable import finance_app

@MainActor
@Suite struct PreviaImportacaoViagemTests {
    let container: ModelContainer

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }

    private func item(_ categoria: String, valor: String = "10") -> PacoteDespesasViagem.Item {
        .init(id: UUID(), categoria: categoria, descricao: "Despesa", valor: valor, data: dia(2026, 11, 20))
    }

    private func pacote(_ itens: [PacoteDespesasViagem.Item]) -> PacoteDespesasViagem {
        .init(viagem: .init(chave: 1, nome: "Floripa", rota: "SP -> Floripa"), despesas: itens)
    }

    @Test func bancoVazioTudoENovo() throws {
        let previa = try PreviaImportacaoViagem(pacote([item("hotel"), item("pedagio")]), em: contexto)

        #expect(previa.novas.count == 2)
        #expect(previa.quantasJaImportadas == 0)
    }

    @Test func mesmoIdNoBancoEhJaImportada() throws {
        let repetido = item("hotel")
        let gravada = Despesa(descricao: "Pousada", valor: 300, data: dia(2026, 11, 20), formaPagamento: .credito)
        gravada.id = repetido.id
        contexto.insert(gravada)
        try contexto.save()

        let previa = try PreviaImportacaoViagem(pacote([repetido, item("pedagio")]), em: contexto)

        #expect(previa.linhas.map(\.situacao) == [.jaImportada, .nova])
        #expect(previa.quantasJaImportadas == 1)
    }

    @Test func bancoComOutrosLancamentosNaoAtrapalha() throws {
        contexto.insert(Despesa(descricao: "Mercado", valor: 50, data: dia(2026, 11, 1), formaPagamento: .pix))
        contexto.insert(Receita(descricao: "Salário", valor: 7300, data: dia(2026, 11, 5), origem: .salario))
        try contexto.save()

        let previa = try PreviaImportacaoViagem(pacote([item("hotel")]), em: contexto)

        #expect(previa.novas.count == 1)
    }

    @Test func valorVemComoDecimal() throws {
        let previa = try PreviaImportacaoViagem(pacote([item("hotel", valor: "230.5")]), em: contexto)
        #expect(previa.linhas.first?.valor == d("230.5"))
    }

    @Test func codigosDasNovasSemRepetirNaOrdem() throws {
        let previa = try PreviaImportacaoViagem(
            pacote([item("pedagio"), item("hotel"), item("pedagio"), item("combustivel")]), em: contexto)

        #expect(previa.codigosDasNovas == ["pedagio", "hotel", "combustivel"])
    }

    @Test func pacoteVazioNaoConsultaNada() throws {
        let previa = try PreviaImportacaoViagem(pacote([]), em: contexto)
        #expect(previa.linhas.isEmpty)
    }
}
