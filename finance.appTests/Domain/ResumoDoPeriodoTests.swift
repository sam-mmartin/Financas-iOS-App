//
//  ResumoDoPeriodoTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ResumoDoPeriodoTests {
    typealias Lancamento = ResumoDoPeriodo.Lancamento
    
    let calendario = calendarioSaoPaulo()
    
    private func mes(_ ano: Int, _ numero: Int) -> Mes {
        Mes(contendo: dia(ano, numero, 15), calendario: calendario)
    }
    
    private func lancamento(_ ano: Int, _ numero: Int, _ diaDoMes: Int,
                            _ valor: String, efetivado: Bool = true) -> Lancamento {
        Lancamento(data: dia(ano, numero, diaDoMes), valor: d(valor), efetivado: efetivado)
    }
    
    @Test func mesComDadosApuraSoOMesDaTela() {
        let resumo = ResumoDoPeriodo(
            mes: mes(2026, 11),
            receitas: [lancamento(2026, 10, 5, "7000"),
                       lancamento(2026, 11, 5, "7300"),
                       lancamento(2026, 11, 20, "800", efetivado: false),
                       lancamento(2026, 12, 5, "9999")],                 // fora do período
            despesas: [lancamento(2026, 10, 10, "990"),
                       lancamento(2026, 11, 5, "990"),
                       lancamento(2026, 11, 25, "120", efetivado: false)])
        
        let esperada = Apuracao(
            receitas: [Apuracao.ItemReceita(valor: d("7300"), recebida: true),
                       Apuracao.ItemReceita(valor: d("800"), recebida: false)],
            despesas: [Apuracao.ItemDespesa(valor: d("990"), paga: true),
                       Apuracao.ItemDespesa(valor: d("120"), paga: false)])
        
        #expect(!resumo.mesVazio)
        #expect(resumo.apuracao == esperada)
        #expect(resumo.pontos.count == 6)
        #expect(Array(resumo.pontos.map(\.saldo).suffix(2)) == [d("6010"), d("6990")])
        #expect(resumo.mesAnterior == mes(2026, 10))
        #expect(resumo.comparacao?.receitas == Variacao(atual: d("8100"), anterior: d("7000")))
        #expect(resumo.comparacao?.despesas == Variacao(atual: d("1110"), anterior: d("990")))
    }
    
    @Test func mesVazioComMesesAnterioresPreenchidos() {
        let resumo = ResumoDoPeriodo(mes: mes(2026, 11),
                                     receitas: [lancamento(2026, 9, 5, "7000")],
                                     despesas: [lancamento(2026, 10, 10, "990")])
        
        #expect(resumo.mesVazio)
        #expect(resumo.apuracao.saldoPrevisto == 0)
        #expect(resumo.pontos.last == PontoMensal(mes: mes(2026, 11).inicio, receitas: 0, despesas: 0))
        #expect(resumo.pontos.map(\.saldo).contains(d("7000")))
    }
    
    @Test func mesAnteriorVazioNaoTemComparacao() {
        let resumo = ResumoDoPeriodo(mes: mes(2026, 11),
                                     receitas: [lancamento(2026, 11, 5, "7300")],
                                     despesas: [lancamento(2026, 9, 10, "990")])
        
        #expect(!resumo.mesVazio)
        #expect(resumo.comparacao == nil)
    }
    
    @Test func viradaDeAno() {
        let resumo = ResumoDoPeriodo(mes: mes(2027, 1),
                                     receitas: [lancamento(2026, 12, 5, "7000"),
                                                lancamento(2027, 1, 5, "7300")],
                                     despesas: [])
        
        #expect(resumo.mesAnterior == mes(2026, 12))
        #expect(resumo.comparacao?.receitas.diferenca == d("300"))
    }
    
    @Test func periodoVazioSoQuandoNenhumDosSeisMesesTemLancamento() {
        let vazio = ResumoDoPeriodo(mes: mes(2026, 11), receitas: [], despesas: [])
        let comHistorico = ResumoDoPeriodo(mes: mes(2026, 11),
                                           receitas: [lancamento(2026, 9, 5, "7000")],
                                           despesas: [])

        #expect(vazio.periodoVazio)
        #expect(comHistorico.mesVazio)
        #expect(!comHistorico.periodoVazio)
    }
}
