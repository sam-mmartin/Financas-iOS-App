//
//  DespesaRegistroTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct DespesaRegistroTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let agora = dia(2026, 11, 7)
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func registrar(descricao: String = "Mercado",
                           data: Date = dia(2026, 12, 5),
                           lembrete: Despesa.LembreteInicial = .padrao) -> Despesa {
        Despesa.registrar(descricao: descricao, valor: d("10"), data: data, forma: .pix,
                          lembrete: lembrete, em: contexto, agora: agora, calendario: calendario)
    }
    
    @Test func padraoUmDiaAntesAsNove() {
        #expect(registrar().lembrete == dia(2026, 12, 4, hora: 9))
    }
    
    @Test func padraoDeHojeDepoisDasNoveFicaSemLembrete() {
        #expect(registrar(data: dia(2026, 11, 7)).lembrete == nil)   // agora: 7/11, 12h
    }
    
    @Test func lembreteFixoOuNenhum() {
        #expect(registrar(lembrete: .em(dia(2026, 12, 1, hora: 18))).lembrete == dia(2026, 12, 1, hora: 18))
        #expect(registrar(lembrete: .nenhum).lembrete == nil)
    }
    
    @Test func limpaADescricao() {
        #expect(registrar(descricao: "  Mercado \n").descricao == "Mercado")
    }
    
    @Test func ligaLocalERecorrenciaEInsereSemSalvar() {
        let recorrencia = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                      diaDoMes: 5, inicio: dia(2026, 11, 5))
        contexto.insert(recorrencia)
        let local = Local(latitude: -23.55, longitude: -46.63, nome: "Centro")
        
        let despesa = Despesa.registrar(descricao: "Aluguel", valor: d("990"), data: dia(2026, 12, 5),
                                        forma: .pix, local: local, recorrencia: recorrencia,
                                        em: contexto, agora: agora, calendario: calendario)
        
        #expect(despesa.local == local)
        #expect(despesa.recorrencia === recorrencia)
        #expect(contexto.hasChanges)          // inseriu, mas quem salva é quem chamou
    }
    
    @Test func ligaAConta() {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        
        let despesa = Despesa.registrar(descricao: "Mercado", valor: d("10"), data: dia(2026, 12, 5),
                                        forma: .pix, conta: banco, em: contexto,
                                        agora: agora, calendario: calendario)
        
        #expect(despesa.conta === banco)
    }
}
