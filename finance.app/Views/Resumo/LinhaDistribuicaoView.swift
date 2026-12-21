//
//  LinhaDistribuicaoView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

struct LinhaDistribuicaoView<Opcao: OpcaoExibivel & Hashable & CaseIterable>: View {
    let item: Distribuicao<Opcao>.Item
    
    /// Um valor pequeno viraria "0%", como se não houvesse nada.
    private var porcentagem: String {
        item.fracao < 0.01
        ? "< 1%"
        : item.fracao.formatted(.percent.precision(.fractionLength(0)))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent {
                Text(item.valor, format: .reais)
            } label: {
                Label(item.opcao)
            }
            
            HStack {
                ProgressView(value: item.fracao)
                Text(porcentagem)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
