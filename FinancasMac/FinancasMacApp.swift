//
//  FinancasMacApp.swift
//  FinancasMac
//
//  Created by Samuel on 21/12/26.
//
import SwiftData
import SwiftUI

@main
struct FinancasMacApp: App {
    @NSApplicationDelegateAdaptor(DelegadoDoMac.self) private var delegado
    @State private var abertura = Banco.abertura
    @State private var estado = EstadoDaJanela()
    
    init() {
        Self.ligarDesfazer(Banco.abertura)
    }
    
    var body: some Scene {
        // Uma janela só: duas poderiam editar o mesmo item ao mesmo tempo.
        Window("Finanças", id: "principal") {
            switch abertura {
            case .success(let container):
                JanelaPrincipal(estado: estado)
                    .modelContainer(container)
            case .failure(let erro):
                ErroBancoView(erro: erro,
                              aoTentarDeNovo: reabrir,
                              aoRecomecar: reabrir)
            }
        }
        .defaultSize(width: 1080, height: 720)
        .commands {
            MenusDoApp(estado: estado)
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
    
    private func reabrir() {
        abertura = Banco.tentarDeNovo()
        Self.ligarDesfazer(abertura)
    }
}
