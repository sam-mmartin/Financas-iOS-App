//
//  SaldoDoResumoTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct SaldoDoResumoTests {
    typealias Movimento = SaldoMensalDaConta.Movimento
    
    let novembro = Mes(contendo: dia(2026, 11, 15), calendario: calendarioSaoPaulo())
    
    private func apuracao(recebido: String = "0", aReceber: String = "0",
                          pago: String = "0", aPagar: String = "0") -> Apuracao {
        Apuracao(receitas: [Apuracao.ItemReceita(valor: d(recebido), recebida: true),
                            Apuracao.ItemReceita(valor: d(aReceber), recebida: false)],
                 despesas: [Apuracao.ItemDespesa(valor: d(pago), paga: true),
                            Apuracao.ItemDespesa(valor: d(aPagar), paga: false)])
    }
    
    private func linha(_ nome: String, _ tipo: TipoConta, inicial: String,
                       _ movimentos: [Movimento] = []) -> ResumoDasContas.Linha {
        .init(id: UUID(), nome: nome, tipo: tipo,
              saldo: SaldoMensalDaConta(mes: novembro, inicial: d(inicial), movimentos: movimentos))
    }
    
    @Test func semContasFicaComoAntes() {
        let saldo = SaldoDoResumo(semConta: apuracao(recebido: "1000", pago: "300", aPagar: "200"),
                                  contas: nil)
        
        #expect(saldo.realizado == d("700"))
        #expect(saldo.previsto == d("500"))
    }
    
    @Test func somaAsContasComunsEOsLancamentosSemConta() {
        let contas = ResumoDasContas(linhas: [
            linha("Banco", .corrente, inicial: "1000",
                  [.despesa(d("120"), vencimento: dia(2026, 11, 20), pagaEm: nil)]),
            linha("Carteira", .carteira, inicial: "50"),
        ])
        let saldo = SaldoDoResumo(semConta: apuracao(recebido: "200", aPagar: "80"), contas: contas)
        
        #expect(saldo.realizado == d("1250"))   // 200 + 1000 + 50
        #expect(saldo.previsto == d("1050"))    // (200 − 80) + (1000 − 120) + 50
    }
    
    @Test func recorrenciaAGerarNaContaSaiSoDoPrevisto() {
        let contas = ResumoDasContas(linhas: [linha("Banco", .corrente, inicial: "2000")])
        let saldo = SaldoDoResumo(semConta: apuracao(), contas: contas, aGerarNasContas: d("990"))
        
        #expect(saldo.previsto == d("1010"))
        #expect(saldo.realizado == d("2000"))
    }
}
