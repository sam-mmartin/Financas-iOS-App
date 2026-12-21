//
//  GeracaoAoAtivarTests.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct GeracaoAoAtivarTests {
    let calendario = calendarioSaoPaulo()
    
    private func mes(_ ano: Int, _ numero: Int, dia numeroDoDia: Int = 15) -> Mes {
        Mes(contendo: dia(ano, numero, numeroDoDia), calendario: calendario)
    }
    
    @Test func primeiraAtivacaoGera() {
        #expect(GeracaoAoAtivar().precisaGerar(em: mes(2026, 11)))
    }
    
    @Test func voltarNoMesmoMesNaoGeraDeNovo() {
        var controle = GeracaoAoAtivar()
        controle.registrar(mes(2026, 11, dia: 1))
        
        #expect(!controle.precisaGerar(em: mes(2026, 11, dia: 30)))
    }
    
    @Test func mesNovoGera() {
        var controle = GeracaoAoAtivar()
        controle.registrar(mes(2026, 11))
        
        #expect(controle.precisaGerar(em: mes(2026, 12)))
    }
    
    @Test func viradaDeAnoGera() {
        var controle = GeracaoAoAtivar()
        controle.registrar(mes(2026, 12))
        
        #expect(controle.precisaGerar(em: mes(2027, 1)))
    }
}
