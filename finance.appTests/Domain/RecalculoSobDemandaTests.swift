//
//  RecalculoSobDemandaTests.swift
//  finance.app
//
import Testing
@testable import finance_app

/// As funções são `mutating`: o resultado é guardado antes do `#expect`, que não
/// aceita alterar o valor dentro da expressão.
@Suite struct RecalculoSobDemandaTests {
    @Test func primeiraAparicaoCalcula() {
        var recalculo = RecalculoSobDemanda()
        
        let calcula = recalculo.apareceu()
        #expect(calcula)
    }
    
    @Test func visivelRecalculaNaHora() {
        var recalculo = RecalculoSobDemanda()
        _ = recalculo.apareceu()
        
        let primeira = recalculo.mudou()
        let segunda = recalculo.mudou()
        #expect(primeira)
        #expect(segunda)
    }
    
    @Test func escondidaDeixaParaQuandoVoltar() {
        var recalculo = RecalculoSobDemanda()
        _ = recalculo.apareceu()
        recalculo.sumiu()
        
        let primeiraGravacao = recalculo.mudou()
        let segundaGravacao = recalculo.mudou()
        let aoVoltar = recalculo.apareceu()
        let aoVoltarDeNovo = recalculo.apareceu()
        
        #expect(!primeiraGravacao)
        #expect(!segundaGravacao)                    // várias gravações, um recálculo só
        #expect(aoVoltar)
        #expect(!aoVoltarDeNovo)                     // voltou de novo, sem mudança
    }
    
    @Test func voltarSemMudancaNaoRecalcula() {
        var recalculo = RecalculoSobDemanda()
        _ = recalculo.apareceu()
        recalculo.sumiu()
        
        let aoVoltar = recalculo.apareceu()
        #expect(!aoVoltar)
    }
    
    @Test func mudancaAntesDaPrimeiraAparicaoNaoCalculaNaHora() {
        var recalculo = RecalculoSobDemanda()
        
        let naHora = recalculo.mudou()
        let aoAparecer = recalculo.apareceu()
        #expect(!naHora)
        #expect(aoAparecer)
    }
}
