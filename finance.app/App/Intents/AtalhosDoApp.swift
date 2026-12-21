//
//  AtalhosDoApp.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import AppIntents

nonisolated struct AtalhosDoApp: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AdicionarDespesaIntent(),
                    phrases: [
                        "Adicionar despesa no \(.applicationName)",
                        "Registrar gasto no \(.applicationName)",
                        "Nova despesa no \(.applicationName)",
                    ],
                    shortTitle: "Adicionar despesa",
                    systemImageName: "plus.circle")
    }
}
