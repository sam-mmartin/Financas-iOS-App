//
//  AgendaRecorrenciaTests.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct AgendaRecorrenciaTests {
    let calendario = calendarioSaoPaulo()
    
    private func mes(_ ano: Int, _ numero: Int) -> Date { dia(ano, numero, 1, hora: 0) }
    
    private func pendentes(inicio: Date, fim: Date? = nil, ultimoGerado: Date? = nil, hoje: Date) -> [Date] {
        AgendaRecorrencia.mesesPendentes(inicio: inicio, fim: fim, ultimoGerado: ultimoGerado,
                                         hoje: hoje, calendario: calendario).map(\.inicio)
    }
    
    @Test func semPrazoGeraDoInicioAteOMesAtual() {
        #expect(pendentes(inicio: dia(2026, 9, 5), hoje: dia(2026, 11, 10))
                == [mes(2026, 9), mes(2026, 10), mes(2026, 11)])
    }
    
    @Test func continuaDepoisDoUltimoGerado() {
        #expect(pendentes(inicio: dia(2026, 9, 5), ultimoGerado: mes(2026, 10), hoje: dia(2026, 11, 10))
                == [mes(2026, 11)])
    }
    
    @Test func nadaQuandoOMesAtualJaFoiGerado() {
        #expect(pendentes(inicio: dia(2026, 9, 5), ultimoGerado: mes(2026, 11), hoje: dia(2026, 11, 30)).isEmpty)
    }
    
    @Test func inicioNoFuturoNaoGera() {
        #expect(pendentes(inicio: dia(2026, 12, 5), hoje: dia(2026, 11, 10)).isEmpty)
    }
    
    @Test func prazoFinalLimita() {
        #expect(pendentes(inicio: dia(2026, 9, 5), fim: mes(2026, 10), hoje: dia(2027, 1, 10))
                == [mes(2026, 9), mes(2026, 10)])
    }
    
    @Test(arguments: [(2026, 11, 30), (2027, 2, 28), (2028, 2, 29), (2026, 12, 31)])
    func dia31ViraOUltimoDiaDoMes(ano: Int, numero: Int, esperado: Int) {
        let alvo = Mes(contendo: dia(ano, numero, 15), calendario: calendario)
        #expect(AgendaRecorrencia.data(diaDoMes: 31, em: alvo, calendario: calendario) == dia(ano, numero, esperado))
    }
    
    @Test func fimPeloTotalDeLancamentosEOInverso() {
        let fim = AgendaRecorrencia.fim(inicio: dia(2026, 11, 5), totalDeLancamentos: 3, calendario: calendario)
        #expect(fim == dia(2027, 1, 1))                     // meio-dia do dia 1
        #expect(AgendaRecorrencia.totalDeLancamentos(inicio: dia(2026, 11, 5), fim: fim, calendario: calendario) == 3)
    }
    
    /// Gerado em São Paulo, aberto na Califórnia: com a meia-noite, novembro
    /// viraria outubro e o lançamento de novembro seria criado de novo.
    @Test func mudarDeFusoNaoRepeteOMes() throws {
        var oeste = Calendar(identifier: .gregorian)
        oeste.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let novembro = Mes(contendo: dia(2026, 11, 10), calendario: calendario)
        
        let pendentes = AgendaRecorrencia.mesesPendentes(inicio: dia(2026, 9, 5), fim: nil,
                                                         ultimoGerado: novembro.referencia,
                                                         hoje: dia(2026, 11, 20), calendario: oeste)
        #expect(pendentes.isEmpty)
    }
    
    @Test func encerrarSemNadaGeradoNaoGeraNunca() {
        let fim = AgendaRecorrencia.fimAoEncerrar(inicio: dia(2026, 12, 5), ultimoGerado: nil, calendario: calendario)
        #expect(pendentes(inicio: dia(2026, 12, 5), fim: fim, hoje: dia(2027, 3, 1)).isEmpty)
    }
    
    @Test func encerrarDepoisDeGerarParaNoUltimo() {
        let fim = AgendaRecorrencia.fimAoEncerrar(inicio: dia(2026, 9, 5), ultimoGerado: mes(2026, 11), calendario: calendario)
        #expect(pendentes(inicio: dia(2026, 9, 5), fim: fim, ultimoGerado: mes(2026, 11), hoje: dia(2027, 2, 1)).isEmpty)
    }
    
    // MARK: - Situação
    
    private func situacao(inicio: Date = dia(2026, 9, 5),
                          fim: Date?,
                          ultimoGerado: Date? = nil,
                          hoje: Date = dia(2026, 11, 10)) -> AgendaRecorrencia.Situacao {
        AgendaRecorrencia.situacao(inicio: inicio, fim: fim, ultimoGerado: ultimoGerado,
                                   hoje: hoje, calendario: calendario)
    }
    
    @Test func semFimNaoTemPrazo() {
        #expect(situacao(fim: nil) == .semPrazo)
    }
    
    @Test func prazoComMesesAGerarContinuaAtivo() {
        #expect(situacao(fim: mes(2027, 1), ultimoGerado: mes(2026, 11)) == .ate(mes(2027, 1)))
        // O último lançamento é o deste mês e ainda não foi gerado.
        #expect(situacao(fim: mes(2026, 11), ultimoGerado: mes(2026, 10)) == .ate(mes(2026, 11)))
    }
    
    @Test func ultimoLancamentoJaGeradoEncerra() {
        #expect(situacao(fim: mes(2026, 11), ultimoGerado: mes(2026, 11)) == .encerrada)
    }
    
    @Test func prazoQueJaPassouEncerra() {
        #expect(situacao(fim: mes(2026, 10), ultimoGerado: mes(2026, 10)) == .encerrada)
    }
    
    @Test func encerrarAgoraValeNaHora() {
        let fim = AgendaRecorrencia.fimAoEncerrar(inicio: dia(2026, 9, 5), ultimoGerado: mes(2026, 11),
                                                  calendario: calendario)
        #expect(situacao(fim: fim, ultimoGerado: mes(2026, 11)) == .encerrada)
    }
    
    @Test func encerrarAntesDoPrimeiroLancamentoValeNaHora() {
        let inicio = dia(2026, 12, 5)
        let fim = AgendaRecorrencia.fimAoEncerrar(inicio: inicio, ultimoGerado: nil, calendario: calendario)
        #expect(situacao(inicio: inicio, fim: fim) == .encerrada)
    }
    
    @Test func adiarOInicioPausaAteLa() {
        let inicio = dia(2027, 3, 5)
        #expect(pendentes(inicio: inicio, ultimoGerado: mes(2026, 11), hoje: dia(2027, 1, 10)).isEmpty)
        #expect(pendentes(inicio: inicio, ultimoGerado: mes(2026, 11), hoje: dia(2027, 3, 10)) == [mes(2027, 3)])
    }
    
    @Test func anteciparOInicioNaoRefazMeses() {
        #expect(pendentes(inicio: dia(2026, 6, 5), ultimoGerado: mes(2026, 11), hoje: dia(2026, 11, 20)).isEmpty)
    }
    
    @Test func inicioMaisAntigoEhOMesDeCincoAnosAtras() {
        #expect(AgendaRecorrencia.inicioMaisAntigo(hoje: dia(2026, 11, 9), calendario: calendario)
                == mes(2021, 11))
    }
}
