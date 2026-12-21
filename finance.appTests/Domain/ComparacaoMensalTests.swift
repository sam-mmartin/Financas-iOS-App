//
//  ComparacaoMensalTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ComparacaoMensalTests {
    private func apuracao(receitas: [String], despesas: [String]) -> Apuracao {
        Apuracao(receitas: receitas.map { Apuracao.ItemReceita(valor: d($0), recebida: true) },
                 despesas: despesas.map { Apuracao.ItemDespesa(valor: d($0), paga: true) })
    }
    
    // MARK: - Variação
    
    @Test func subidaEmReaisEPercentual() throws {
        let variacao = Variacao(atual: d("1200"), anterior: d("1000"))
        
        #expect(variacao.diferenca == d("200"))
        #expect(abs(try #require(variacao.percentual) - 0.2) < 0.0001)
    }
    
    @Test func quedaFicaNegativa() throws {
        let variacao = Variacao(atual: d("750"), anterior: d("1000"))
        
        #expect(variacao.diferenca == d("-250"))
        #expect(abs(try #require(variacao.percentual) + 0.25) < 0.0001)
    }
    
    @Test func mesAnteriorZeradoNaoTemPercentual() {
        let variacao = Variacao(atual: d("500"), anterior: 0)
        
        #expect(variacao.diferenca == d("500"))
        #expect(variacao.percentual == nil)
    }
    
    @Test func saldoQueSaiDoNegativoSobe() throws {
        let variacao = Variacao(atual: d("100"), anterior: d("-100"))
        
        #expect(variacao.diferenca == d("200"))
        #expect(abs(try #require(variacao.percentual) - 2) < 0.0001)     // +200%, não –200%
    }
    
    // MARK: - Comparação
    
    @Test func comparaReceitasDespesasESaldoPrevisto() {
        let comparacao = ComparacaoMensal(
            atual: apuracao(receitas: ["7300"], despesas: ["990", "500"]),
            anterior: apuracao(receitas: ["7000"], despesas: ["990", "300"]))
        
        #expect(comparacao.receitas.diferenca == d("300"))
        #expect(comparacao.despesas.diferenca == d("200"))
        #expect(comparacao.saldoPrevisto == Variacao(atual: d("5810"), anterior: d("5710")))
    }
}
