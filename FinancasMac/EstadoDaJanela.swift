//
//  EstadoDaJanela.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import AppKit
import Observation
import SwiftData

nonisolated enum NovoLancamento: Identifiable {
    case despesa, receita, transferencia
    
    var id: Self { self }
}

/// O que a janela mostra. Fica fora dela porque os menus também mudam isto.
@MainActor
@Observable
final class EstadoDaJanela {
    var tela: Tela? = .resumo
    var mes = Mes()
    var novo: NovoLancamento?
    var erro: String?
    
    /// Com um formulário aberto, os menus esperam: trocar de tela o fecharia e
    /// perderia o que foi digitado.
    private var livre: Bool {
        guard !FormulariosAbertos.doApp.algum else {
            NSSound.beep()
            return false
        }
        
        return true
    }
    
    func ir(para tela: Tela) {
        if livre {
            self.tela = tela
        }
    }
    
    func mostrar(_ mes: Mes) {
        if livre {
            self.mes = mes
        }
    }
    
    func criar(_ novo: NovoLancamento) {
        guard livre else {
            return
        }
        
        // Sem duas contas não há o que transferir: a tela explica o que falta.
        if novo == .transferencia, quantidadeDeContas < 2 {
            tela = .transferencias
            return
        }
        
        self.novo = novo
    }
    
    func sincronizar() {
        let painel = PainelDaSincronizacao.doApp
        
        Task {
            await painel.conferir()
            
            guard painel.conectada == true, painel.codigo != nil else {
                ir(para: .sincronizacao)
                return
            }
            
            do {
                try await painel.sincronizar(try Banco.compartilhado.mainContext)
            } catch {
                erro = error.localizedDescription
            }
        }
    }
    
    private var quantidadeDeContas: Int {
        (try? Banco.compartilhado.mainContext.fetchCount(FetchDescriptor<Conta>())) ?? 0
    }
}
