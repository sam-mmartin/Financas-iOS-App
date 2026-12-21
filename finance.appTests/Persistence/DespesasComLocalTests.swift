//
//  DespesasComLocalTests.swift
//  finance.app
//
//  Created by Samuel on 14/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

/// O mapa mostra as despesas com local do mês escolhido.
@MainActor
@Suite struct DespesasComLocalTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @discardableResult
    private func despesa(_ descricao: String, data: Date = dia(2026, 11, 4)) -> Despesa {
        let nova = Despesa(descricao: descricao, valor: d("10"), data: data, formaPagamento: .pix)
        contexto.insert(nova)
        return nova
    }
    
    @Test func soEntramAsDespesasComLatitudeELongitude() throws {
        despesa("Padaria").local = Local(latitude: -23.55, longitude: -46.63, nome: "Padaria")
        despesa("Mercado em outubro", data: dia(2026, 10, 2)).local = Local(latitude: -23.56, longitude: -46.64, nome: nil)
        despesa("Sem local")
        despesa("Só latitude").latitude = -23.5
        try contexto.save()
        
        let despesas = try contexto.fetch(Despesa.descritor(Despesa.comLocal,
                                                            ordem: Despesa.maisRecentesPrimeiro))
        
        #expect(despesas.map(\.descricao) == ["Padaria", "Mercado em outubro"])
    }
    
    @Test func soEntramAsDespesasComLocalDoMes() throws {
        let saoPaulo = Local(latitude: -23.55, longitude: -46.63, nome: nil)
        
        despesa("Padaria").local = saoPaulo
        despesa("Farmácia", data: dia(2026, 11, 30)).local = saoPaulo
        despesa("Mercado em outubro", data: dia(2026, 10, 31)).local = saoPaulo
        despesa("Cinema em dezembro", data: dia(2026, 12, 1)).local = saoPaulo
        despesa("Sem local")
        try contexto.save()
        
        let novembro = Mes(contendo: dia(2026, 11, 4), calendario: calendarioSaoPaulo())
        let despesas = try contexto.fetch(Despesa.descritor(Despesa.comLocal(no: novembro),
                                                            ordem: Despesa.maisRecentesPrimeiro))
        
        #expect(despesas.map(\.descricao) == ["Farmácia", "Padaria"])
    }
}
