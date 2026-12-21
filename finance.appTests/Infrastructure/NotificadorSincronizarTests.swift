//
//  NotificadorSincronizarTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct NotificadorSincronizarTests {
    @MainActor
    final class CentralFalsa: CentralDeAvisos {
        struct Falha: Error {}
        
        var permitida = true
        var pendentes: [Lembretes.Aviso] = []
        var falhar: Set<String> = []
        private(set) var removidos: [String] = []
        private(set) var novos: [Lembretes.Aviso] = []
        
        func autorizada() async -> Bool { permitida }
        func agendados() async -> [Lembretes.Aviso] { pendentes }
        
        func remover(_ ids: [String]) {
            removidos += ids
            pendentes.removeAll { ids.contains($0.id) }
        }
        
        func agendar(_ aviso: Lembretes.Aviso) async throws {
            if falhar.contains(aviso.id) {
                throw Falha()
            }
            
            novos.append(aviso)
            pendentes.removeAll { $0.id == aviso.id }
            pendentes.append(aviso)
        }
    }
    
    let container: ModelContainer
    let central = CentralFalsa()
    let agora = dia(2026, 11, 10)
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func luz() throws -> Despesa {
        let despesa = Despesa(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 13), formaPagamento: .pix)
        despesa.lembrete = dia(2026, 11, 12, hora: 9)
        contexto.insert(despesa)
        try contexto.save()
        return despesa
    }
    
    private func sincronizar() async {
        await Notificador.sincronizar(contexto: contexto,
                                      agora: agora,
                                      central: central)
    }
    
    @Test func semPermissaoNaoAgendaNada() async throws {
        _ = try luz()
        central.permitida = false
        
        await sincronizar()
        
        #expect(central.novos.isEmpty)
    }
    
    @Test func agendaODesejadoERemoveOQueSaiu() async throws {
        let despesa = try luz()
        central.pendentes = [Lembretes.Aviso(id: "despesa-antiga", titulo: "Antiga", corpo: "",
                                             quando: dia(2026, 11, 11, hora: 9))]
        
        await sincronizar()
        
        #expect(central.removidos == ["despesa-antiga"])
        #expect(central.novos.map(\.id) == ["despesa-\(despesa.id.uuidString)"])
    }
    
    @Test func semMudancaASegundaVezNaoFazNada() async throws {
        _ = try luz()
        
        await sincronizar()
        await sincronizar()
        
        #expect(central.novos.count == 1)
        #expect(central.removidos.isEmpty)
    }
    
    /// Sem aviso previsto: uma recorrência cujo lançamento ainda não existe não agenda nada.
    @Test func recorrenciaSemLancamentoNaoAgendaAviso() async throws {
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 9, 5))
        aluguel.ultimoMesGerado = dia(2026, 11, 1)          // dezembro ainda não foi gerado
        contexto.insert(aluguel)
        try contexto.save()
        
        await sincronizar()
        
        #expect(central.novos.isEmpty)
    }
    
    /// Um aviso que falha não impede os seguintes de serem agendados.
    @Test func falhaNumAvisoNaoImpedeOsOutros() async throws {
        let conta = try luz()
        let agua = Despesa(descricao: "Água",
                           valor: d("80"),
                           data: dia(2026, 11, 14),
                           formaPagamento: .pix)
        
        agua.lembrete = dia(2026, 11, 13, hora: 9)
        contexto.insert(agua)
        try contexto.save()
        central.falhar = ["despesa-\(conta.id.uuidString)"]
        
        await sincronizar()
        
        #expect(central.pendentes.map(\.id) == ["despesa-\(agua.id.uuidString)"])
    }
}
