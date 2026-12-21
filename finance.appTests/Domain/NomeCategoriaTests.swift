//
//  NomeCategoriaTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Testing
@testable import finance_app

@Suite struct NomeCategoriaTests {
    @Test(arguments: ["Mercado", "mercado", "MERCADO", "  Mercado ", "mErCaDo\n"])
    func mesmaChaveSemMaiusculasNemEspacos(nome: String) {
        #expect(NomeCategoria.chave(nome) == NomeCategoria.chave("Mercado"))
    }

    @Test func acentoContinuaDistinguindo() {
        #expect(NomeCategoria.chave("Saude") != NomeCategoria.chave("Saúde"))
    }
}
