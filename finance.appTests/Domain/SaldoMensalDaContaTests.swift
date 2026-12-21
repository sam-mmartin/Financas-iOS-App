//
//  SaldoMensalDaContaTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import Testing
import UIKit
@testable import finance_app

@Suite struct SaldoMensalDaContaTests {
    typealias Movimento = SaldoMensalDaConta.Movimento
    
    let calendario = calendarioSaoPaulo()
    
    private func mes(_ ano: Int, _ numero: Int) -> Mes {
        Mes(contendo: dia(ano, numero, 15), calendario: calendario)
    }
    
    private let movimentos: [Movimento] = [
        .receita(d("7300"), vencimento: dia(2026, 11, 5), recebidaEm: dia(2026, 11, 5)),   // salário
        .despesa(d("990"), vencimento: dia(2026, 11, 5), pagaEm: dia(2026, 11, 5)),        // aluguel
        .despesa(d("120"), vencimento: dia(2026, 11, 20), pagaEm: dia(2026, 12, 2)),       // luz, paga em dez
        .despesa(d("100"), vencimento: dia(2026, 11, 25), pagaEm: nil),                    // internet, atrasada
        .receita(d("800"), vencimento: dia(2026, 11, 28), recebidaEm: nil),                // freela, a receber
        .despesa(d("200"), vencimento: dia(2026, 12, 3), pagaEm: dia(2026, 12, 3)),        // mercado
    ]
    
    private func saldo(_ m: Mes) -> SaldoMensalDaConta {
        SaldoMensalDaConta(mes: m, inicial: d("1000"), movimentos: movimentos)
    }
    
    // MARK: - Mês a mês
    
    @Test func novembro() {
        let s = saldo(mes(2026, 11))
        
        #expect(s.abertura == d("1000"))
        #expect(s.entradas == d("7300"))
        #expect(s.saidas == d("990"))                 // a luz só sai em dezembro
        #expect(s.atual == d("7310"))
        #expect(s.previsto == d("7890"))              // − luz − internet + freela
        #expect(s.pendente == d("580"))
    }
    
    @Test func dezembroAbreComOFechamentoDeNovembro() {
        let s = saldo(mes(2026, 12))
        
        #expect(s.abertura == saldo(mes(2026, 11)).atual)
        #expect(s.entradas == 0)
        #expect(s.saidas == d("320"))                 // luz (paga em 2/12) + mercado
        #expect(s.atual == d("6990"))
        #expect(s.previsto == d("7690"))              // internet e freela seguem pendentes
        #expect(s.pendente == d("700"))
    }
    
    @Test func janeiroSemMovimentoTransportaTudo() {
        let s = saldo(mes(2027, 1))
        
        #expect(s.abertura == d("6990"))
        #expect(s.entradas == 0)
        #expect(s.saidas == 0)
        #expect(s.atual == d("6990"))
        #expect(s.previsto == d("7690"))
    }
    
    @Test func antesDeQualquerMovimentoEhOSaldoInicial() {
        let s = saldo(mes(2026, 10))
        
        #expect(s.abertura == d("1000"))
        #expect(s.atual == d("1000"))
        #expect(s.previsto == d("1000"))
    }
    
    // MARK: - Casos
    
    @Test func pagaAdiantadoContaNoMesDoPagamento() {
        let adiantada = [Movimento.despesa(d("300"), vencimento: dia(2026, 12, 5), pagaEm: dia(2026, 11, 28))]
        let novembro = SaldoMensalDaConta(mes: mes(2026, 11), inicial: 0, movimentos: adiantada)
        let dezembro = SaldoMensalDaConta(mes: mes(2026, 12), inicial: 0, movimentos: adiantada)
        
        #expect(novembro.atual == d("-300"))
        #expect(novembro.previsto == d("-300"))
        #expect(dezembro.saidas == 0)
        #expect(dezembro.abertura == d("-300"))
    }
    
    @Test func cartaoFicaNegativo() {
        let compras = [Movimento.despesa(d("230.50"), vencimento: dia(2026, 11, 3), pagaEm: dia(2026, 11, 3)),
                       Movimento.despesa(d("100"), vencimento: dia(2026, 11, 10), pagaEm: nil)]
        let s = SaldoMensalDaConta(mes: mes(2026, 11), inicial: 0, movimentos: compras)
        
        #expect(s.atual == d("-230.50"))
        #expect(s.previsto == d("-330.50"))
    }
    
    // MARK: - Tipo de conta
    
    @MainActor
    @Test func iconesDosTiposExistem() {
        let faltando = TipoConta.allCases.map(\.icone).filter { UIImage(systemName: $0) == nil }
        #expect(faltando.isEmpty, "Símbolos que não existem: \(faltando)")
    }
    
    // MARK: - Saldo num instante
    
    @Test func saldoNumInstanteContaSoOQueJaAconteceu() {
        #expect(SaldoMensalDaConta.saldo(em: dia(2026, 12, 1), inicial: d("1000"), movimentos: movimentos)
                == d("7310"))                     // a luz ainda não foi paga
        #expect(SaldoMensalDaConta.saldo(em: dia(2026, 12, 2), inicial: d("1000"), movimentos: movimentos)
                == d("7190"))                     // luz paga às 12h de 2/12
        #expect(SaldoMensalDaConta.saldo(em: dia(2026, 12, 31), inicial: d("1000"), movimentos: movimentos)
                == d("6990"))                     // igual ao atual de dezembro
    }
    
    @Test func pendenteNuncaEntraNoSaldoNumInstante() {
        let pendentes = [Movimento.receita(d("800"), vencimento: dia(2026, 11, 28), recebidaEm: nil)]
        
        #expect(SaldoMensalDaConta.saldo(em: dia(2027, 6, 1), inicial: d("50"), movimentos: pendentes)
                == d("50"))
    }
}
