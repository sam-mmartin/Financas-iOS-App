//
//  DistribuicaoTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct DistribuicaoTests {
    /// Enum próprio: o teste não depende das opções do app.
    enum Cor: CaseIterable, Hashable {
        case azul, verde, vermelho
    }

    private func distribuicao(_ lancamentos: [(Cor, String)]) -> Distribuicao<Cor> {
        let valores: [(Cor, Decimal)] = lancamentos.map { ($0.0, d($0.1)) }
        return Distribuicao(valores)
    }

    @Test func somaPorOpcaoEOrdenaDoMaiorParaOMenor() {
        let resultado = distribuicao([(.verde, "10"), (.azul, "30"), (.verde, "5")])

        #expect(resultado.itens.map(\.opcao) == [.azul, .verde])
        #expect(resultado.itens.map(\.valor) == [d("30"), d("15")])
    }

    @Test func empateSegueAOrdemDoEnum() {
        let resultado = distribuicao([(.vermelho, "10"), (.azul, "10")])
        #expect(resultado.itens.map(\.opcao) == [.azul, .vermelho])
    }

    @Test func opcoesZeradasSaoOmitidas() {
        let resultado = distribuicao([(.azul, "10"), (.verde, "5"), (.verde, "-5")])
        #expect(resultado.itens.map(\.opcao) == [.azul])
    }

    @Test func fracoesSaoAParteDeCadaUmNoTotal() throws {
        let resultado = distribuicao([(.azul, "1"), (.verde, "3")])

        let verde = try #require(resultado.itens.first)
        let azul = try #require(resultado.itens.last)
        #expect(abs(verde.fracao - 0.75) < 0.0001)
        #expect(abs(azul.fracao - 0.25) < 0.0001)
    }

    @Test func semLancamentosNaoHaItens() {
        #expect(distribuicao([]).itens.isEmpty)
    }
}
