//
//  AjusteDeSaldoTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct AjusteDeSaldoTests {
    @Test func realMaiorViraReceita() {
        #expect(AjusteDeSaldo.lancamento(registrado: d("1000"), real: d("1050.25")) == .receita(d("50.25")))
    }
    
    @Test func realMenorViraDespesa() {
        #expect(AjusteDeSaldo.lancamento(registrado: d("1000"), real: d("920")) == .despesa(d("80")))
    }
    
    @Test func igualNaoLancaNada() {
        #expect(AjusteDeSaldo.lancamento(registrado: d("1000"), real: d("1000.00")) == .nenhum)
    }
    
    @Test func saldosNegativosDoCartao() {
        #expect(AjusteDeSaldo.lancamento(registrado: d("-230.50"), real: d("-250")) == .despesa(d("19.50")))
        #expect(AjusteDeSaldo.lancamento(registrado: d("-230.50"), real: d("-200")) == .receita(d("30.50")))
    }
    
    // MARK: - Resumo
    
    @Test func resumoDizOQueVaiSerLancado() {
        let ptBR = Locale(identifier: "pt_BR")
        
        let receita = AjusteDeSaldo.resumo(.receita(d("50")), locale: ptBR)
        #expect(receita.contains("receita “Desconhecido”"))
        #expect(receita.contains("50,00"))
        
        let despesa = AjusteDeSaldo.resumo(.despesa(d("19.50")), locale: ptBR)
        #expect(despesa.contains("despesa “Desconhecido”"))
        #expect(despesa.contains("19,50"))
        
        #expect(AjusteDeSaldo.resumo(.nenhum).contains("nada será lançado"))
    }
    
    // MARK: - Sinal
    
    @Test func valorDigitadoGanhaOSinalDoInterruptor() {
        #expect(AjusteDeSaldo.comSinal(d("310.40"), negativo: false) == d("310.40"))
        #expect(AjusteDeSaldo.comSinal(d("310.40"), negativo: true) == d("-310.40"))
        #expect(AjusteDeSaldo.comSinal(d("-50"), negativo: false) == d("50"))      // colado com menos
        #expect(AjusteDeSaldo.comSinal(nil, negativo: true) == nil)
    }
}
