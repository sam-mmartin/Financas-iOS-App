//
//  LembretesDiferencaTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct LembretesDiferencaTests {
    private func aviso(_ id: String,
                       corpo: String = "Vence em 5 de dezembro • R$ 10,00",
                       quando: Date = dia(2026, 12, 4, hora: 9)) -> Lembretes.Aviso {
        Lembretes.Aviso(id: id, titulo: id, corpo: corpo, quando: quando)
    }
    
    @Test func nadaMudouNadaAFazer() {
        let avisos = [aviso("a"), aviso("b")]
        #expect(Lembretes.diferenca(agendados: avisos, desejados: avisos).vazia)
    }
    
    @Test func valorAlteradoReagendaSoAquele() {
        let alterado = aviso("b", corpo: "Vence em 5 de dezembro • R$ 12,00")
        let diferenca = Lembretes.diferenca(agendados: [aviso("a"), aviso("b")],
                                            desejados: [aviso("a"), alterado])
        
        #expect(diferenca.remover.isEmpty)
        #expect(diferenca.agendar == [alterado])
    }
    
    @Test func horarioAlteradoReagenda() {
        let alterado = aviso("a", quando: dia(2026, 12, 5, hora: 9))
        let diferenca = Lembretes.diferenca(agendados: [aviso("a")], desejados: [alterado])
        
        #expect(diferenca.agendar == [alterado])
    }
    
    @Test func pagaOuExcluidaSaiDaAgenda() {
        let diferenca = Lembretes.diferenca(agendados: [aviso("a"), aviso("b"), aviso("c")],
                                            desejados: [aviso("b")])
        
        #expect(diferenca.remover == ["a", "c"])
        #expect(diferenca.agendar.isEmpty)
    }
    
    @Test func novaDespesaEntra() {
        let diferenca = Lembretes.diferenca(agendados: [aviso("a")], desejados: [aviso("a"), aviso("b")])
        
        #expect(diferenca.remover.isEmpty)
        #expect(diferenca.agendar.map(\.id) == ["b"])
    }
    
    /// No limite, um aviso novo e mais próximo empurra o mais distante para fora:
    /// só esses dois mudam.
    @Test func noLimiteOMaisDistanteSaiQuandoChegaUmMaisProximo() {
        func pendente(_ numero: Int) -> Lembretes.Pendente {
            Lembretes.Pendente(id: "dia \(numero)", descricao: "dia \(numero)", valor: 10,
                               vencimento: dia(2026, 11, numero), lembrete: dia(2026, 11, numero, hora: 9))
        }
        func avisos(_ pendentes: [Lembretes.Pendente]) -> [Lembretes.Aviso] {
            pendentes.map { Lembretes.Aviso(id: $0.id, titulo: $0.descricao, corpo: "", quando: $0.lembrete) }
        }
        
        let antes = [pendente(11), pendente(12), pendente(13)]
        let agora = Lembretes.agenda(antes + [pendente(10)], agora: dia(2026, 11, 1), limite: 3)
        
        let diferenca = Lembretes.diferenca(agendados: avisos(antes), desejados: avisos(agora))
        
        #expect(diferenca.remover == ["dia 13"])
        #expect(diferenca.agendar.map(\.id) == ["dia 10"])
    }
}
