//
//  NotificadorAvisoTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//

import Foundation
import Testing
@testable import finance_app

@MainActor
@Suite struct NotificadorAvisoTests {
    let calendario = calendarioSaoPaulo()
    
    private func pendente(lembrete: Date, valor: String = "120") -> Lembretes.Pendente {
        Lembretes.Pendente(id: "abc", descricao: "Luz", valor: d(valor),
                           vencimento: dia(2026, 12, 5), lembrete: lembrete)
    }
    
    private func aviso(_ pendente: Lembretes.Pendente) -> Lembretes.Aviso {
        Notificador.aviso(de: pendente, calendario: calendario, locale: Locale(identifier: "pt_BR"))
    }
    
    @Test func avisoComPrefixoTituloECorpo() {
        let resultado = aviso(pendente(lembrete: dia(2026, 12, 4, hora: 9)))
        
        #expect(resultado.id == "despesa-abc")
        #expect(resultado.titulo == "Luz")
        #expect(resultado.corpo.hasPrefix("Vence em 5 de dezembro • "))
    }
    
    /// O gatilho guarda até o minuto: os segundos não podem tornar o aviso "diferente".
    @Test func horarioCortadoNoMinuto() {
        let comSegundos = dia(2026, 12, 4, hora: 9).addingTimeInterval(37.5)
        #expect(aviso(pendente(lembrete: comSegundos)).quando == dia(2026, 12, 4, hora: 9))
    }
    
    @Test func valorNovoMudaOAviso() {
        let antes = aviso(pendente(lembrete: dia(2026, 12, 4, hora: 9)))
        let depois = aviso(pendente(lembrete: dia(2026, 12, 4, hora: 9), valor: "135"))
        
        #expect(antes != depois)
        #expect(Lembretes.diferenca(agendados: [antes], desejados: [depois]).agendar == [depois])
    }
}
