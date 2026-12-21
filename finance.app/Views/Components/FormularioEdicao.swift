//
//  FormularioEdicao.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

private struct ModificadorFormularioEdicao: ViewModifier {
    let titulo: String
    let podeSalvar: Bool
    let salvar: () -> Void
    let altura: CGFloat
    
    @Environment(\.dismiss) private var dismiss
    
    func body(content: Content) -> some View {
        content
            .navigationTitle(titulo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar", action: salvar)
                        .disabled(!podeSalvar)
                }
            }
            .impedeSincronizar()
            .estiloDeFormulario()
            .tamanhoDaFolha(altura: altura)
    }
}

extension View {
    /// - Parameter altura: a da folha no Mac. No iPhone, não tem efeito.
    func formularioEdicao(_ titulo: String,
                          podeSalvar: Bool,
                          salvar: @escaping () -> Void,
                          altura: CGFloat = 560) -> some View {
        modifier(ModificadorFormularioEdicao(titulo: titulo,
                                             podeSalvar: podeSalvar,
                                             salvar: salvar,
                                             altura: altura))
    }
}
