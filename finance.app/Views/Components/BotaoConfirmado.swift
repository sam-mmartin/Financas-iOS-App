//
//  BotaoConfirmado.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

struct BotaoConfirmado: View {
    private let titulo: String
    private let pergunta: String
    private let confirmar: String
    private let mensagem: String?
    private let aoPedir: () -> Void
    private let acao: () -> Void
    
    @State private var confirmando = false
    
    /// - Parameter aoPedir: roda antes de a confirmação aparecer, por exemplo para
    ///   contar o que a exclusão vai afetar e mostrar na `mensagem`.
    init(_ titulo: String,
         pergunta: String,
         confirmar: String = "Excluir",
         mensagem: String? = nil,
         aoPedir: @escaping () -> Void = {},
         acao: @escaping () -> Void) {
        self.titulo = titulo
        self.pergunta = pergunta
        self.confirmar = confirmar
        self.mensagem = mensagem
        self.aoPedir = aoPedir
        self.acao = acao
    }
    
    var body: some View {
        Button(titulo, role: .destructive) {
            aoPedir()
            confirmando = true
        }
        .confirmationDialog(pergunta,
                            isPresented: $confirmando,
                            titleVisibility: .visible) {
            Button(confirmar, role: .destructive, action: acao)
        } message: {
            if let mensagem {
                Text(mensagem)
            }
        }
    }
}
