//
//  ReceitaRowView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI

struct ReceitaRowView: View {
    let receita: Receita
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: receita.origem.icone)
                .frame(width: 28)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(receita.descricao)
                    .lineLimit(1)
                // A data está no título da seção do dia.
                Text(receita.origem.nome)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(receita.valor, format: .reais)
                    .monospacedDigit()
                    .foregroundStyle(.green)
                SeloStatusView(texto: receita.recebida ? "Recebida" : "A receber",
                               concluido: receita.recebida)
            }
        }
    }
}
