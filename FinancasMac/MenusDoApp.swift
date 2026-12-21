//
//  MenusDoApp.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import SwiftUI

struct MenusDoApp: Commands {
    let estado: EstadoDaJanela
    
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Nova despesa") {
                estado.criar(.despesa)
            }
            .keyboardShortcut("n")
            
            Button("Nova receita") {
                estado.criar(.receita)
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
            
            Button("Nova transferência") {
                estado.criar(.transferencia)
            }
            .keyboardShortcut("n", modifiers: [.command, .option])
            
            Divider()
            
            Button("Sincronizar agora") {
                estado.sincronizar()
            }
            .keyboardShortcut("r")
        }
        
        CommandMenu("Ir") {
            ForEach(Array(Tela.doMes.enumerated()), id: \.element) { indice, tela in
                Button(tela.titulo) {
                    estado.ir(para: tela)
                }
                .keyboardShortcut(KeyEquivalent(Character("\(indice + 1)")))
            }
            
            Divider()
            
            Button("Mês anterior") {
                estado.mostrar(estado.mes.anterior)
            }
            .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
            
            Button("Próximo mês") {
                estado.mostrar(estado.mes.seguinte)
            }
            .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
            
            Button("Mês atual") {
                estado.mostrar(Mes())
            }
            .keyboardShortcut("t")
        }
    }
}
