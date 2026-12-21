//
//  DespesaRowView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI

struct DespesaRowView: View {
    let despesa: Despesa
    
    var body: some View {
        HStack {
            Image(systemName: despesa.formaPagamento.icone)
                .frame(width: 28)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(despesa.descricao)
                        .lineLimit(1)
                    
                    if despesa.latitude != nil {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Com local")
                    }
                    
                    if despesa.recorrencia != nil {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Recorrente")
                    }
                    
                    if !despesa.paga, let lembrete = despesa.lembrete, lembrete > .now {
                        Image(systemName: "bell")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Com lembrete")
                    }
                }
                
                // A data está no título da seção do dia.
                Text([despesa.formaPagamento.nome,
                      despesa.categoria?.nome]
                    .compactMap { $0 }
                    .joined(separator: " • "))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(despesa.valor, format: .reais)
                    .monospacedDigit()
                SeloStatusView(texto: despesa.paga ? "Paga" : "A pagar",
                               concluido: despesa.paga)
            }
        }
    }
}
