//
//  GastosPorCategoriaTests.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import Testing
@testable import finance_app

@Suite struct GastosPorCategoriaTests {
    private func gastos(_ categorias: [(String, String?)],
                        _ despesas: [(String?, String)]) -> GastosPorCategoria<String> {
        GastosPorCategoria(categorias: categorias.map { ($0.0, $0.1.map(d)) },
                           despesas: despesas.map { ($0.0, d($0.1)) })
    }

    @Test func somaPorCategoriaEOrdenaPeloGasto() {
        let g = gastos([("Casa", nil), ("Mercado", nil)],
                       [("Mercado", "50"), ("Casa", "30"), ("Mercado", "25")])
        #expect(g.linhas.map(\.categoria) == ["Mercado", "Casa"])
        #expect(g.linhas.map(\.gasto) == [d("75"), d("30")])
    }

    @Test func empateSegueAOrdemDasCategorias() {
        let g = gastos([("B", nil), ("A", nil)], [("A", "10"), ("B", "10")])
        #expect(g.linhas.map(\.categoria) == ["B", "A"])
    }

    @Test func categoriaSemGastoSoApareceComOrcamento() {
        let g = gastos([("Casa", "1000"), ("Lazer", nil)], [])
        #expect(g.linhas.map(\.categoria) == ["Casa"])
        #expect(g.linhas.first?.restante == d("1000"))
    }

    @Test func semCategoriaVemPorUltimo() {
        let g = gastos([("Casa", nil)], [(nil, "500"), ("Casa", "10")])
        #expect(g.linhas.map(\.categoria) == ["Casa", nil])
        #expect(g.linhas.last?.gasto == d("500"))
    }

    @Test func dentroDoOrcamento() throws {
        let linha = try #require(gastos([("Casa", "100")], [("Casa", "80")]).linhas.first)
        #expect(!linha.excedeu)
        #expect(linha.restante == d("20"))
        #expect(abs(try #require(linha.usoDoOrcamento) - 0.8) < 0.0001)
    }

    @Test func acimaDoOrcamento() throws {
        let linha = try #require(gastos([("Casa", "100")], [("Casa", "150")]).linhas.first)
        #expect(linha.excedeu)
        #expect(linha.restante == d("-50"))
        #expect(abs(try #require(linha.usoDoOrcamento) - 1.5) < 0.0001)
    }

    @Test func totalOrcadoSomaSoOsOrcamentos() {
        let g = gastos([("Casa", "1000"), ("Mercado", "800"), ("Lazer", nil)], [("Lazer", "50")])
        #expect(g.totalOrcado == d("1800"))
    }
}
