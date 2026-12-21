//
//  SecoesPorDiaTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct SecoesPorDiaTests {
    struct Item {
        let nome: String
        let data: Date
    }
    
    let calendario = calendarioSaoPaulo()
    
    private func agrupar(_ itens: [Item]) -> [SecaoDoDia<Item>] {
        SecoesPorDia.agrupar(itens, calendario: calendario) { $0.data }
    }
    
    // MARK: - Agrupamento
    
    @Test func diasConsecutivosViramSecoesNaOrdemRecebida() {
        let secoes = agrupar([
            Item(nome: "c", data: dia(2026, 11, 9, hora: 18)),
            Item(nome: "b", data: dia(2026, 11, 9, hora: 8)),
            Item(nome: "a", data: dia(2026, 11, 7)),
            Item(nome: "z", data: dia(2026, 11, 2)),
        ])
        
        #expect(secoes.map(\.dia) == [dia(2026, 11, 9, hora: 0), dia(2026, 11, 7, hora: 0), dia(2026, 11, 2, hora: 0)])
        #expect(secoes.map { $0.itens.map(\.nome) } == [["c", "b"], ["a"], ["z"]])
    }
    
    @Test func comecoEFimDoMesmoDiaFicamJuntos() {
        let secoes = agrupar([
            Item(nome: "noite", data: dia(2026, 11, 9, hora: 23, minuto: 50)),
            Item(nome: "madrugada", data: dia(2026, 11, 9, hora: 0, minuto: 10)),
        ])
        
        #expect(secoes.count == 1)
    }
    
    @Test func semItensNaoHaSecoes() {
        #expect(agrupar([]).isEmpty)
    }
    
    // MARK: - Título
    
    @Test(arguments: [(9, "Hoje"), (8, "Ontem"), (10, "Amanhã")])
    func diasProximosTemNome(numero: Int, esperado: String) {
        let titulo = SecoesPorDia.titulo(dia(2026, 11, numero),
                                         hoje: dia(2026, 11, 9, hora: 15),
                                         calendario: calendario)
        #expect(titulo == esperado)
    }
    
    @Test func outrosDiasPorExtensoComMaiuscula() {
        let titulo = SecoesPorDia.titulo(dia(2026, 11, 9),
                                         hoje: dia(2026, 11, 20),
                                         calendario: calendario,
                                         locale: Locale(identifier: "pt_BR"))
        
        #expect(titulo.hasPrefix("Segunda"))
        #expect(titulo.contains("9 de novembro"))
    }
}
