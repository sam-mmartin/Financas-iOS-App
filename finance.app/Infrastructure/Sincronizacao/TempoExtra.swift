//
//  TempoExtra.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
#if os(iOS)
import UIKit
#endif

/// Pede ao iOS alguns segundos a mais com o app já fora da tela. No Mac, o app continua
/// rodando, e isto não faz nada.
@MainActor
final class TempoExtra {
    #if os(iOS)
    private var tarefa = UIBackgroundTaskIdentifier.invalid
    
    init() {
        tarefa = UIApplication.shared.beginBackgroundTask(withName: "Sincronização") { [weak self] in
            // O tempo acabou. O iOS encerra o app se isto não for devolvido na hora.
            MainActor.assumeIsolated {
                self?.terminar()
            }
        }
    }
    
    func terminar() {
        guard tarefa != .invalid else {
            return
        }
        
        UIApplication.shared.endBackgroundTask(tarefa)
        tarefa = .invalid
    }
    #else
    func terminar() {}
    #endif
}
