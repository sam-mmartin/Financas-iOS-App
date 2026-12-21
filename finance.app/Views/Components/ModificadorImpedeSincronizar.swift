//
//  ModificadorImpedeSincronizar.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import SwiftUI

private struct ModificadorImpedeSincronizar: ViewModifier {
    @State private var presenca: FormulariosAbertos.Presenca?
    
    func body(content: Content) -> some View {
        content.onAppear {
            // Volta a aparecer ao fechar uma tela por cima: continua sendo o mesmo.
            if presenca == nil {
                presenca = FormulariosAbertos.doApp.abrir()
            }
        }
    }
}

extension View {
    /// Para as telas que editam ou usam um item do banco: enquanto a tela existir, a
    /// sincronização não grava.
    func impedeSincronizar() -> some View {
        modifier(ModificadorImpedeSincronizar())
    }
}
