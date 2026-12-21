//
//  TransferenciaConsultasTests.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct TransferenciaConsultasTests {
    let container: ModelContainer
    let novembro = Mes(contendo: dia(2026, 11, 15), calendario: calendarioSaoPaulo())
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func doMesFiltraEOrdenaDaMaisRecente() throws {
        let origem = UUID(), destino = UUID()
        
        for (valor, data) in [("1", dia(2026, 10, 31, hora: 23, minuto: 59)),     // outubro: fora
                              ("2", dia(2026, 11, 1, hora: 0)),                   // começo: entra
                              ("3", dia(2026, 11, 30, hora: 23, minuto: 59)),
                              ("4", dia(2026, 11, 15)),
                              ("5", dia(2026, 12, 1, hora: 0))] {                // dezembro: fora
            contexto.insert(Transferencia(data: data, valor: d(valor), origemID: origem, destinoID: destino))
        }
        try contexto.save()
        
        let doMes = try contexto.fetch(FetchDescriptor(predicate: Transferencia.doMes(novembro),
                                                       sortBy: Transferencia.maisRecentesPrimeiro))
        
        #expect(doMes.map(\.valor) == [d("3"), d("4"), d("2")])
    }
    
    @Test func mesmaDataDesempataPeloId() throws {
        let primeiro = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let segundo = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        
        for id in [segundo, primeiro] {
            contexto.insert(Transferencia(id: id, data: dia(2026, 11, 10), valor: d("10"),
                                          origemID: UUID(), destinoID: UUID()))
        }
        try contexto.save()
        
        let doMes = try contexto.fetch(FetchDescriptor(predicate: Transferencia.doMes(novembro),
                                                       sortBy: Transferencia.maisRecentesPrimeiro))
        
        #expect(doMes.map(\.id) == [primeiro, segundo])
    }
}
