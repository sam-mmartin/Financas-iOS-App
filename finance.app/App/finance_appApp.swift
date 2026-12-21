//
//  finance_appApp.swift
//  finance.app
//
//  Created by Samuel on 30/10/26.
//
import SwiftUI
import SwiftData
import ContratoViagemFinancas

#if os(iOS)
@main
struct finance_appApp: App {
    @State private var abertura = Banco.abertura
    
    init() {
        Self.ligarDesfazer(Banco.abertura)
    }
    
    var body: some Scene {
        WindowGroup {
            switch abertura {
            case .success(let container):
                ContentView()
                    .modelContainer(container)
            case .failure(let erro):
                ErroBancoView(erro: erro,
                              aoTentarDeNovo: reabrir,
                              aoRecomecar: reabrir)
            }
        }
    }
    
    private static func ligarDesfazer(_ abertura: Result<ModelContainer, any Error>) {
        guard case .success(let container) = abertura,
              container.mainContext.undoManager == nil else {
            return
        }
        
        let desfazer = UndoManager()
        desfazer.levelsOfUndo = 10
        container.mainContext.undoManager = desfazer
    }
    
    /// Tenta abrir o banco de novo. Com sucesso, a tela de erro dá lugar ao app;
    /// com falha, ela continua, mostrando o erro novo.
    private func reabrir() {
        abertura = Banco.tentarDeNovo()
        Self.ligarDesfazer(abertura)
    }
}
#endif
