//
//  FormulariosAbertos.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// Se há um formulário aberto agora. Enquanto houver, a sincronização não grava: ela
/// poderia excluir o item que está sendo editado.
@MainActor
final class FormulariosAbertos {
    /// O formulário guarda isto enquanto existir.
    final class Presenca {}
    
    private struct Referencia {
        weak var presenca: Presenca?
    }
    
    static let doApp = FormulariosAbertos()
    
    private var referencias: [Referencia] = []
    
    /// Referência fraca: quando a tela some, a presença some junto, e ninguém precisa
    /// lembrar de avisar que fechou.
    func abrir() -> Presenca {
        let presenca = Presenca()
        referencias.append(Referencia(presenca: presenca))
        
        return presenca
    }
    
    var algum: Bool {
        referencias.removeAll { $0.presenca == nil }
        return !referencias.isEmpty
    }
}
