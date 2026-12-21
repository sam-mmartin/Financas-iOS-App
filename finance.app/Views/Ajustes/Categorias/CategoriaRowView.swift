//
//  CategoriaRowView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI

struct CategoriaRowView: View {
    let categoria: Categoria
    
    var body: some View {
        LabeledContent {
            if let orcamento = categoria.orcamentoMensal {
                Text(orcamento, format: .reais)
                    .monospacedDigit()
            }
        } label: {
            Label(categoria.nome, simbolo: categoria.icone)
        }
    }
}
