//
//  LinhaOrcamentoView.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import SwiftUI

struct LinhaOrcamentoView: View {
    let linha: GastosPorCategoria<Categoria>.Linha
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent {
                Text(linha.gasto, format: .reais)
                    .monospacedDigit()
            } label: {
                Label(linha.categoria?.nome ?? "Sem categoria",
                      simbolo: linha.categoria?.icone ?? "questionmark.circle")
            }
            
            if let orcamento = linha.orcamento,
               let uso = linha.usoDoOrcamento,
               let restante = linha.restante {
                ProgressView(value: min(uso, 1))
                    .tint(linha.excedeu ? .red : .accentColor)
                
                HStack {
                    Text("de \(orcamento.formatted(.reais))")
                    Spacer()
                    Text(linha.excedeu
                         ? "\((-restante).formatted(.reais)) acima"
                         : "\(restante.formatted(.reais)) restantes")
                    .foregroundStyle(linha.excedeu ? .red : .secondary)
                }
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
