//
//  BuscaTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Testing
@testable import finance_app

@Suite struct BuscaTests {
    @Test(arguments: ["", "   ", "\n"])
    func semTermo(texto: String) {
        #expect(Busca.termo(texto) == nil)
    }

    @Test func tiraEspacosDasPontas() {
        #expect(Busca.termo("  mercado ") == "mercado")
    }

    // MARK: - Pausa

    @Test func digitarEsperaAPausa() {
        #expect(Busca.pausa(para: "merc") == .milliseconds(300))
    }

    @Test(arguments: ["", "   ", "\n"])
    func apagarValeNaHora(texto: String) {
        #expect(Busca.pausa(para: texto) == .zero)
    }

    @Test func pausaPodeSerOutra() {
        #expect(Busca.pausa(para: "merc", padrao: .milliseconds(500)) == .milliseconds(500))
    }
}
