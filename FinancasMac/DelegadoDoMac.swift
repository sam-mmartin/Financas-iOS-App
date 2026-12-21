//
//  DelegadoDoMac.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import AppKit
import SwiftData

/// Ao encerrar, espera o envio do que mudou há pouco. Sem isto, uma despesa lançada
/// antes de fechar o app só chegaria ao iPhone quando ele fosse aberto de novo.
@MainActor
final class DelegadoDoMac: NSObject, NSApplicationDelegate {
    private static let limite: Duration = .seconds(10)
    
    private var respondeu = false
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
    
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let contexto = try? Banco.compartilhado.mainContext else {
            return .terminateNow
        }
        
        let painel = PainelDaSincronizacao.doApp
        
        // Uma exclusão ainda na janela do "Desfazer" só está na memória.
        let faltavaGravar = contexto.hasChanges
        contexto.salvarAgora()
        
        guard faltavaGravar || painel.temPendencia else {
            return .terminateNow
        }
        
        Task {
            await painel.concluir(contexto)
            encerrar(sender)
        }
        
        // Sem internet, ou com ela lenta, o app fecha mesmo assim: o que faltou vai na
        // próxima vez.
        Task {
            try? await Task.sleep(for: Self.limite)
            encerrar(sender)
        }
        
        return .terminateLater
    }
    
    private func encerrar(_ app: NSApplication) {
        guard !respondeu else {
            return
        }
        
        respondeu = true
        app.reply(toApplicationShouldTerminate: true)
    }
}
