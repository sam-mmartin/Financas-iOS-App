//
//  ValidacaoTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ValidacaoTests {
    @Test(arguments: [("", "10"), ("   ", "10"), ("Mercado", "0"), ("Mercado", "-5")])
    func lancamentoInvalido(descricao: String, valor: String) {
        #expect(!Validacao.lancamento(descricao: descricao, valor: d(valor)))
    }

    @Test func lancamentoSemValorOuValido() {
        #expect(!Validacao.lancamento(descricao: "Mercado", valor: nil))
        #expect(Validacao.lancamento(descricao: " Mercado ", valor: d("0.01")))
    }
    
    @Test(arguments: ["10.005", "0.004", "0.001"])
    func lancamentoComMaisDeDuasCasasEInvalido(valor: String) {
        #expect(!Validacao.lancamento(descricao: "Mercado", valor: d(valor)))
    }

    @Test(arguments: ["0.01", "10.5", "10.05"])
    func lancamentoComAteDuasCasasEValido(valor: String) {
        #expect(Validacao.lancamento(descricao: "Mercado", valor: d(valor)))
    }

    @Test func orcamentoAusenteEValido() {
        #expect(Validacao.orcamento(nil))
    }

    @Test(arguments: ["0", "-1", "50.123"])
    func orcamentoInvalido(valor: String) {
        #expect(!Validacao.orcamento(d(valor)))
    }

    @Test(arguments: ["0.01", "500", "1234.56"])
    func orcamentoValido(valor: String) {
        #expect(Validacao.orcamento(d(valor)))
    }
    
    @Test func casasDemais() {
        #expect(Validacao.casasDemais(d("10.005")))
        #expect(!Validacao.casasDemais(d("10.05")))
        #expect(!Validacao.casasDemais(nil))
    }
}
