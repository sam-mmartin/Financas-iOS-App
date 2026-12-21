//
//  SimboloSFTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Testing
@testable import finance_app

@MainActor
@Suite struct SimboloSFTests {
    @Test func reconheceSimbolosQueExistem() {
        #expect(SimboloSF.existe("house"))
        #expect(SimboloSF.existe("house"))          // segunda vez, pelo cache
    }

    @Test(arguments: ["", "nao.existe.de.jeito.nenhum"])
    func recusaOQueNaoExiste(nome: String) {
        #expect(!SimboloSF.existe(nome))
        #expect(!SimboloSF.existe(nome))
    }
}
