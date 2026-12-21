//
//  EvolucaoMensalTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct EvolucaoMensalTests {
    let calendario = calendarioSaoPaulo()
    
    private func mes(_ ano: Int, _ numero: Int) -> Mes {
        Mes(contendo: dia(ano, numero, 15), calendario: calendario)
    }
    
    // MARK: - Meses
    
    @Test func seisMesesAtravessandoOAnoDoMaisAntigoAoMaisRecente() {
        let meses = EvolucaoMensal.meses(terminandoEm: mes(2027, 1), quantidade: 6)
        
        #expect(meses == [mes(2026, 8), mes(2026, 9), mes(2026, 10),
                          mes(2026, 11), mes(2026, 12), mes(2027, 1)])
    }
    
    @Test func quantidadeMinimaEhUmMes() {
        #expect(EvolucaoMensal.meses(terminandoEm: mes(2026, 11), quantidade: 0) == [mes(2026, 11)])
    }
    
    // MARK: - Pontos
    
    @Test func somaPorMesEIgnoraOQueFicaFora() {
        let meses = [mes(2026, 10), mes(2026, 11)]
        let pontos = EvolucaoMensal.pontos(
            meses: meses,
            receitas: [(dia(2026, 10, 5), d("7000")), (dia(2026, 11, 5), d("7300"))],
            despesas: [(dia(2026, 10, 1, hora: 0), d("990")),            // começo de outubro: entra
                       (dia(2026, 10, 20), d("300")),
                       (dia(2026, 11, 30, hora: 23, minuto: 59), d("50")),
                       (dia(2026, 12, 1, hora: 0), d("999"))])           // dezembro: fora
        
        #expect(pontos.map(\.mes) == [mes(2026, 10).inicio, mes(2026, 11).inicio])
        #expect(pontos.map(\.receitas) == [d("7000"), d("7300")])
        #expect(pontos.map(\.despesas) == [d("1290"), d("50")])
        #expect(pontos.map(\.saldo) == [d("5710"), d("7250")])
    }
    
    @Test func mesSemLancamentosFicaComZero() {
        let pontos = EvolucaoMensal.pontos(meses: [mes(2026, 10), mes(2026, 11)],
                                           receitas: [(dia(2026, 11, 5), d("100"))],
                                           despesas: [(Date, Decimal)]())
        
        #expect(pontos.first == PontoMensal(mes: mes(2026, 10).inicio, receitas: 0, despesas: 0))
    }
    
    @Test func saldoNegativo() {
        let ponto = PontoMensal(mes: mes(2026, 11).inicio, receitas: d("100"), despesas: d("250"))
        #expect(ponto.saldo == d("-150"))
    }
}
