//
//  ApuracaoDoMesTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ApuracaoDoMesTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let hoje = dia(2026, 12, 2)                 // dezembro começou, o app ainda não abriu

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }
    private var dezembro: Mes { Mes(contendo: hoje, calendario: calendario) }

    /// Aluguel que o app já gerou até novembro.
    @discardableResult
    private func aluguel(inicio: Date = dia(2026, 11, 5),
                         geradoAte: Date? = dia(2026, 11, 1, hora: 0)) -> Recorrencia {
        let recorrencia = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                      diaDoMes: 5, inicio: inicio)
        recorrencia.ultimoMesGerado = geradoAte
        contexto.insert(recorrencia)
        return recorrencia
    }

    private func apuracao() throws -> Apuracao? {
        try Apuracao.doMes(dezembro, em: contexto, hoje: hoje, calendario: calendario)
    }

    @Test func recorrenciaAindaNaoGeradaEntraComoAPagar() throws {
        aluguel()
        contexto.insert(Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 12, 1),
                                origem: .salario, dataRecebimento: dia(2026, 12, 1)))
        try contexto.save()

        let resultado = try #require(try apuracao())

        #expect(resultado.totalDespesas == d("990"))
        #expect(resultado.totalAPagar == d("990"))
        #expect(resultado.saldoPrevisto == d("6310"))
    }

    @Test func depoisDeGeradaNaoContaDuasVezes() throws {
        aluguel()
        try contexto.save()
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: hoje, calendario: calendario)

        let resultado = try #require(try apuracao())

        #expect(resultado.totalDespesas == d("990"))
    }

    @Test func recorrenciaQueComecaDepoisNaoEntra() throws {
        aluguel(inicio: dia(2027, 1, 5), geradoAte: nil)
        try contexto.save()

        #expect(try apuracao() == nil)
    }

    @Test func encerradaNaoEntra() throws {
        aluguel().encerrar(calendario: calendario)
        try contexto.save()

        #expect(try apuracao() == nil)
    }

    @Test func mesVazioNaoTemApuracao() throws {
        #expect(try apuracao() == nil)
    }
    
    @Test func mesDeMaisDeCincoAnosNaoContaComoPendente() {
        let antiga = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                 diaDoMes: 5, inicio: dia(2010, 1, 5))
        let junho2015 = Mes(contendo: dia(2015, 6, 15), calendario: calendario)

        #expect(!antiga.lancamentoPendente(em: junho2015, hoje: hoje, calendario: calendario))
    }
}
