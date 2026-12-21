//
//  Sincronizador.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import WidgetKit

@MainActor
final class Sincronizador {
    static let compartilhado = Sincronizador { contexto in
        await Notificador.sincronizar(contexto: contexto)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    private let espera: Duration
    private let acao: @MainActor (ModelContext) async -> Void
    private var tarefa: Task<Void, Never>?
    
    init(espera: Duration = .milliseconds(400), acao: @escaping @MainActor (ModelContext) async -> Void) {
        self.espera = espera
        self.acao = acao
    }
    
    func agendar(contexto: ModelContext) {
        let anterior = tarefa
        anterior?.cancel()
        
        tarefa = Task {
            await anterior?.value
            try? await Task.sleep(for: espera)
            
            guard !Task.isCancelled else {
                return
            }
            
            await executar(contexto)
        }
    }
    
    /// Para quem acabou de gravar despesas que podem avisar: pede a permissão de
    /// notificação (o iOS só pergunta na primeira vez) e então agenda. Sem a
    /// permissão, o lembrete ficaria salvo e nunca avisaria.
    func agendarPedindoPermissao(contexto: ModelContext) async {
        await Notificador.pedirPermissao()
        agendar(contexto: contexto)
    }
    
    func sincronizarAgora(contexto: ModelContext) async {
        let anterior = tarefa
        anterior?.cancel()
        
        let nova = Task {
            await anterior?.value
            await executar(contexto)
        }
        
        tarefa = nova
        await nova.value
    }
    
    func aguardar() async {
        while let atual = tarefa {
            await atual.value
            
            if tarefa == atual {
                return
            }
        }
    }
    
    private func executar(_ contexto: ModelContext) async {
        await Task {
            await acao(contexto)
        }.value
    }
}
