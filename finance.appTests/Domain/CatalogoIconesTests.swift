//
//  CatalogoIconesTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Testing
import UIKit
@testable import finance_app

@MainActor
@Suite struct CatalogoIconesTests {
    private func inexistentes(_ simbolos: [String]) -> [String] {
        simbolos.filter { UIImage(systemName: $0) == nil }
    }

    @Test func todosOsSimbolosDoCatalogoExistem() {
        let faltando = inexistentes(CatalogoIcones.grupos.flatMap(\.icones).map(\.simbolo))
        #expect(faltando.isEmpty, "Símbolos que não existem nesta versão do iOS: \(faltando)")
    }

    @Test func iconesDasCategoriasSugeridasExistem() {
        let faltando = inexistentes(OpcoesCategoria.sugeridas.map(\.icone))
        #expect(faltando.isEmpty, "Símbolos que não existem: \(faltando)")
    }

    @Test func iconesDasFormasEOrigensExistem() {
        let simbolos = FormaPagamento.allCases.map(\.icone) + OrigemReceita.allCases.map(\.icone)
        let faltando = inexistentes(simbolos)
        #expect(faltando.isEmpty, "Símbolos que não existem: \(faltando)")
    }

    @Test(arguments: [("casa", "house"), ("remedio", "pills"), ("REMÉDIO", "pills"),
                      ("gasolina", "fuelpump"), ("cachorro", "dog"), ("  luz ", "bolt")])
    func buscaEmPortugues(termo: String, esperado: String) {
        #expect(CatalogoIcones.buscar(termo).map(\.simbolo).contains(esperado))
    }

    @Test func buscaPeloNomeDoSimbolo() {
        #expect(CatalogoIcones.buscar("fork").map(\.simbolo).contains("fork.knife"))
    }

    @Test func buscaNaoRepeteIcones() {
        let resultado = CatalogoIcones.buscar("mercado").map(\.simbolo)
        #expect(Set(resultado).count == resultado.count)
    }

    @Test func buscaVaziaOuSemResultado() {
        #expect(CatalogoIcones.buscar("   ").isEmpty)
        #expect(CatalogoIcones.buscar("xyzw").isEmpty)
    }
}
