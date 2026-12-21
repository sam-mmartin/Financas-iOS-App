//
//  ApuracaoTests.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ApuracaoTests {
    private func apuracao(receitas: [(String, Bool)] = [], despesas: [(String, Bool)] = []) -> Apuracao {
        Apuracao(receitas: receitas.map { Apuracao.ItemReceita(valor: d($0.0), recebida: $0.1) },
                 despesas: despesas.map { Apuracao.ItemDespesa(valor: d($0.0), paga: $0.1) })
    }

    @Test func semLancamentosTudoZero() {
        let a = apuracao()
        #expect(a.totalReceitas == 0)
        #expect(a.totalDespesas == 0)
        #expect(a.saldoPrevisto == 0)
        #expect(a.saldoRealizado == 0)
    }

    @Test func separaRecebidoDeAReceber() {
        let a = apuracao(receitas: [("1000", true), ("500", false)])
        #expect(a.totalReceitas == d("1500"))
        #expect(a.totalRecebido == d("1000"))
        #expect(a.totalAReceber == d("500"))
    }

    @Test func separaPagoDeAPagar() {
        let a = apuracao(despesas: [("300", true), ("400", false)])
        #expect(a.totalPago == d("300"))
        #expect(a.totalAPagar == d("400"))
    }

    @Test func saldosPrevistoERealizado() {
        let a = apuracao(receitas: [("1000", true), ("500", false)],
                         despesas: [("300", true), ("400", false)])
        #expect(a.saldoPrevisto == d("800"))     // 1500 − 700
        #expect(a.saldoRealizado == d("700"))    // 1000 − 300
    }

    @Test func saldoNegativo() {
        let a = apuracao(receitas: [("100", true)], despesas: [("250.75", true)])
        #expect(a.saldoRealizado == d("-150.75"))
    }

    @Test func centavosSomamExatamente() {
        let a = apuracao(despesas: [("0.1", true), ("0.1", true), ("0.1", true)])
        #expect(a.totalDespesas == d("0.3"))
    }
}
