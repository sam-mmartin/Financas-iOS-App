//
//  ResumoDasContasTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ResumoDasContasTests {
    typealias Movimento = SaldoMensalDaConta.Movimento
    
    let novembro = Mes(contendo: dia(2026, 11, 15), calendario: calendarioSaoPaulo())
    
    private func linha(_ nome: String, _ tipo: TipoConta, inicial: String,
                       _ movimentos: [Movimento] = []) -> ResumoDasContas.Linha {
        .init(id: UUID(), nome: nome, tipo: tipo,
              saldo: SaldoMensalDaConta(mes: novembro, inicial: d(inicial), movimentos: movimentos))
    }
    
    @Test func disponivelSomaTodasAsContas() {
        let resumo = ResumoDasContas(linhas: [
            linha("Banco", .corrente, inicial: "1000",
                  [.despesa(d("120"), vencimento: dia(2026, 11, 20), pagaEm: nil)]),     // pendente
            linha("Carteira", .carteira, inicial: "150"),
            linha("Cheque especial", .outra, inicial: "-300"),
        ])
        
        #expect(resumo.temContas)
        #expect(resumo.disponivel == d("850"))
        #expect(resumo.disponivelPrevisto == d("730"))
    }
    
    @Test func semContasTudoZero() {
        let vazio = ResumoDasContas(linhas: [])
        
        #expect(!vazio.temContas)
        #expect(vazio.disponivel == 0 && vazio.disponivelPrevisto == 0)
    }
}
