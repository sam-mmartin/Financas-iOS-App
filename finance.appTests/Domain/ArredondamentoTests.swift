//
//  ArredondamentoTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ArredondamentoTests {
    @Test(arguments: [(230.5, "230.5"), (0.1 + 0.2, "0.3"), (19.999, "20"), (10.004, "10")])
    func centavosExatos(entrada: Double, esperado: String) {
        #expect(Arredondamento.reais(entrada) == d(esperado))
    }

    @Test(arguments: [Double.infinity, -Double.infinity, Double.nan])
    func naoFinitoNaoViraValor(entrada: Double) {
        #expect(Arredondamento.reais(entrada) == nil)
    }

    // Antes, a conversão para Int estourava e o app parava.
    @Test(arguments: [1e13, -1e13, 1e20, Double.greatestFiniteMagnitude])
    func acimaDoLimiteNaoViraValor(entrada: Double) {
        #expect(Arredondamento.reais(entrada) == nil)
    }

    @Test func noLimiteAindaVale() {
        #expect(Arredondamento.reais(Arredondamento.limite) == d("1000000000000"))
    }
    
    @Test(arguments: ["10", "10.5", "10.05", "10.500", "0.01", "-10.5"])
    func cabeEmCentavos(texto: String) {
        #expect(Arredondamento.temNoMaximoCentavos(d(texto)))
    }

    @Test(arguments: ["10.005", "0.001", "0.004", "230.505"])
    func naoCabeEmCentavos(texto: String) {
        #expect(!Arredondamento.temNoMaximoCentavos(d(texto)))
    }
}
