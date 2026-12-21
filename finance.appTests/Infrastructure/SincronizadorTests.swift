//
//  SincronizadorTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct SincronizadorTests {
    @MainActor
    final class Registro {
        var execucoes = 0
        var emAndamento = 0
        var maximoSimultaneo = 0
        
        func comecou() {
            execucoes += 1
            emAndamento += 1
            maximoSimultaneo = max(maximoSimultaneo, emAndamento)
        }
        
        func terminou() {
            emAndamento -= 1
        }
    }
    
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func gravacoesSeguidasViramUmaSincronizacao() async {
        let registro = Registro()
        let fila = Sincronizador(espera: .milliseconds(20)) { _ in
            registro.comecou()
            registro.terminou()
        }
        
        for _ in 1...5 {
            fila.agendar(contexto: contexto)
        }
        await fila.aguardar()
        
        #expect(registro.execucoes == 1)
    }
    
    @Test func agoraRodaNaHoraESubstituiAPendente() async {
        let registro = Registro()
        let fila = Sincronizador(espera: .seconds(10)) { _ in
            registro.comecou()
            registro.terminou()
        }
        
        fila.agendar(contexto: contexto)
        await fila.sincronizarAgora(contexto: contexto)
        
        #expect(registro.execucoes == 1)
        await fila.aguardar()
        #expect(registro.execucoes == 1)
    }
    
    @Test func nuncaDuasAoMesmoTempo() async {
        let registro = Registro()
        let (portao, abrirPortao) = AsyncStream.makeStream(of: Void.self)
        
        let fila = Sincronizador(espera: .zero) { _ in
            registro.comecou()
            
            if registro.execucoes == 1 {
                for await _ in portao { break }      // a primeira fica presa até o teste liberar
            }
            
            registro.terminou()
        }
        
        fila.agendar(contexto: contexto)
        
        while registro.execucoes == 0 {              // espera a primeira começar, sem relógio
            await Task.yield()
        }
        
        fila.agendar(contexto: contexto)
        
        for _ in 0..<100 {                           // dá à segunda a chance de começar antes da hora
            await Task.yield()
        }
        #expect(registro.execucoes == 1)
        
        abrirPortao.yield()
        abrirPortao.finish()
        await fila.aguardar()
        
        #expect(registro.execucoes == 2)
        #expect(registro.maximoSimultaneo == 1)
    }
}
